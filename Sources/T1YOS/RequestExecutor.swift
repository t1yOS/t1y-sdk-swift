import Foundation

// MARK: - Request Options

/// Options for a single HTTP request.
struct RequestOptions {
    /// HTTP method.
    let method: HttpMethod
    /// API path (e.g., /v5/classes/users).
    let path: String
    /// Request parameters/body.
    let params: Any?
    /// Override encryption for this request (defaults to client.isSafeMode).
    let encryption: Bool?
    /// Request timeout in seconds (default: 5 minutes).
    let timeout: TimeInterval?

    init(
        method: HttpMethod,
        path: String,
        params: Any? = nil,
        encryption: Bool? = nil,
        timeout: TimeInterval? = nil
    ) {
        self.method = method
        self.path = path
        self.params = params
        self.encryption = encryption
        self.timeout = timeout
    }
}

// MARK: - Request Executor

/// Execute an HTTP request to the t1yOS API with full auth and encryption handling.
///
/// - Parameters:
///   - config: Internal client configuration.
///   - options: Request options.
/// - Returns: The processed API response as a dictionary.
func executeRequest(
    config: InternalConfig,
    options: RequestOptions
) async throws -> [String: Any] {
    let isSafeMode = options.encryption ?? config.isSafeMode

    // Normalize base URL
    var baseUrl = config.baseUrl
    while baseUrl.hasSuffix("/") {
        baseUrl = String(baseUrl.dropLast())
    }

    // Build URL
    guard var urlComponents = URLComponents(string: baseUrl + options.path) else {
        throw T1YError(code: 0, message: "Invalid URL: \(baseUrl)\(options.path)")
    }

    // Handle params
    let reqParams = options.params
    var rawBodyString = ""
    var bodyData: Data?

    if options.method != .get {
        // For non-GET requests, the body is the params
        if let params = reqParams {
            let jsonData = try JSONSerialization.data(withJSONObject: params, options: [])
            let jsonString = String(data: jsonData, encoding: .utf8) ?? ""

            if isSafeMode {
                let keyBytes = Data(config.secretKey.utf8)
                let encrypted = try encryptAESGCM(data: jsonString, keyBytes: keyBytes)
                bodyData = encrypted.data(using: .utf8)
                rawBodyString = encrypted
            } else {
                bodyData = jsonData
                rawBodyString = jsonString
            }
        } else {
            rawBodyString = ""
        }
    } else if let params = reqParams as? [String: Any], !params.isEmpty {
        // For GET requests, append params as query string
        var queryItems: [URLQueryItem] = urlComponents.queryItems ?? []
        for (key, value) in params {
            if value is NSNull { continue }
            let stringValue: String
            if let str = value as? String {
                stringValue = str
            } else {
                stringValue = String(describing: value)
            }
            queryItems.append(URLQueryItem(name: key, value: stringValue))
        }
        urlComponents.queryItems = queryItems.isEmpty ? nil : queryItems
    }

    guard let fullURL = urlComponents.url else {
        throw T1YError(code: 0, message: "Failed to build URL")
    }

    // Compute timestamp with offset
    let timestamp = getSafeTimestamp(offset: config.offset)

    // Get the path + query for signing
    let pathAndQuery: String
    if let query = fullURL.query, !query.isEmpty {
        pathAndQuery = fullURL.path + "?" + query
    } else {
        pathAndQuery = fullURL.path
    }

    // Create the HMAC-SHA256 signature
    let sign = createSignature(input: SignatureInput(
        method: options.method.rawValue,
        pathAndQuery: pathAndQuery,
        body: rawBodyString,
        appId: config.appId,
        timestamp: timestamp,
        secretKey: config.secretKey
    ))

    // Build request
    var request = URLRequest(url: fullURL)
    request.httpMethod = options.method.rawValue
    request.setValue(String(config.appId), forHTTPHeaderField: "X-T1Y-Application-ID")
    request.setValue(config.apiKey, forHTTPHeaderField: "X-T1Y-API-Key")
    request.setValue(String(timestamp), forHTTPHeaderField: "X-T1Y-Safe-Timestamp")
    request.setValue(sign, forHTTPHeaderField: "X-T1Y-Safe-Sign")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    if options.method != .get {
        request.httpBody = bodyData
    }

    // Set timeout: use per-request override, then config-level timeout, then constant default
    request.timeoutInterval = options.timeout ?? config.requestTimeout

    // Execute request
    let (data, response): (Data, URLResponse)
    do {
        (data, response) = try await URLSession.shared.data(for: request)
    } catch let error as URLError {
        if error.code == .timedOut {
            throw T1YError(code: 408, message: "Request timeout")
        }
        throw T1YError(code: 0, message: error.localizedDescription)
    } catch {
        throw T1YError(code: 0, message: error.localizedDescription)
    }

    return try await handleResponse(
        data: data,
        response: response,
        isSafeMode: isSafeMode,
        secretKey: config.secretKey,
        timeFormat: config.timeFormat
    )
}

// MARK: - Response Handling

/// Process a raw HTTP response into the SDK's standard dictionary format.
///
/// Handles:
/// 1. JSON parsing or string fallback
/// 2. Safe mode AES-GCM decryption
/// 3. Timestamp formatting (createdAt/updatedAt → local time)
/// 4. Error wrapping for non-2xx status codes
func handleResponse(
    data: Data,
    response: URLResponse,
    isSafeMode: Bool,
    secretKey: String,
    timeFormat: String
) async throws -> [String: Any] {
    guard let httpResponse = response as? HTTPURLResponse else {
        throw T1YError(code: 0, message: "Invalid response type")
    }

    let statusCode = httpResponse.statusCode
    let contentType = httpResponse.allHeaderFields["Content-Type"] as? String ?? ""
    let responseText = String(data: data, encoding: .utf8) ?? ""

    // Parse response body
    var rawData: Any
    if contentType.contains("application/json") {
        if let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []) {
            rawData = jsonObject
        } else {
            rawData = responseText
        }
    } else {
        rawData = responseText
    }

    // If safe mode is on and the response data looks encrypted (has `j` field), decrypt it
    if isSafeMode,
       let dict = rawData as? [String: Any],
       dict["j"] is String {
        do {
            let jsonPayload = String(data: try JSONSerialization.data(withJSONObject: dict, options: []), encoding: .utf8) ?? ""
            let keyBytes = Data(secretKey.utf8)
            let decrypted = try decryptAESGCM(jsonPayload: jsonPayload, keyBytes: keyBytes)

            if let decryptedData = decrypted.data(using: .utf8),
               let parsedJSON = try? JSONSerialization.jsonObject(with: decryptedData, options: []) {
                rawData = parsedJSON
            } else {
                rawData = decrypted
            }
        } catch let error as T1YError {
            throw error
        } catch {
            throw T1YError(code: 400, message: "AES-256-GCM decryption failed", data: error.localizedDescription)
        }
    }

    // If the response is a standard ApiResponse wrapper, format timestamps
    if var apiResp = rawData as? [String: Any],
       apiResp["data"] != nil {
        if let dataField = apiResp["data"] {
            apiResp["data"] = formatTimestampsToLocal(dataField, format: timeFormat)
        }

        // If the status code is not 2xx, throw a T1YError
        if !(200...299).contains(statusCode) {
            let code = apiResp["code"] as? Int ?? statusCode
            let message = apiResp["message"] as? String ?? HTTPURLResponse.localizedString(forStatusCode: statusCode)
            throw T1YError(code: code, message: message, data: apiResp["data"])
        }

        return apiResp
    }

    // Handle non-standard responses
    if !(200...299).contains(statusCode) {
        throw T1YError(code: statusCode, message: HTTPURLResponse.localizedString(forStatusCode: statusCode), data: rawData)
    }

    // Raw success response — wrap in ApiResponse shape
    return [
        "code": 0,
        "message": "ok",
        "data": formatTimestampsToLocal(rawData, format: timeFormat) ?? rawData,
    ]
}
