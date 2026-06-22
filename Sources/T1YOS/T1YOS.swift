import Foundation

/// T1YOS — Main client class for the t1yOS Serverless Platform SDK.
///
/// Provides:
/// - Initialization with server time sync
/// - Chainable database operations via `db.collection(name)`
/// - Cloud function invocation
/// - Metadata retrieval
/// - Cryptographic utilities
///
/// ## Usage
/// ```swift
/// import T1YOS
///
/// let client = T1YOS(config: T1YOSConfig(
///     appId: 1001,
///     apiKey: "4fd7448cdc684431a62d8a0111dc6973",
///     secretKey: "17b784e359c946ffa65eebbf9ce29752"
/// ))
///
/// try await client.init()
///
/// // Database operations
/// try await client.db.collection("users").insertOne([
///     "name": "Alice",
///     "age": 25
/// ])
/// ```
public final class T1YOS: @unchecked Sendable {
    /// Internal configuration (mutable fields are updated after init()).
    let config: InternalConfig

    /// Database accessor providing chainable collection operations.
    ///
    /// ```swift
    /// try await client.db.collection("users").insertOne(["name": "Alice"])
    /// try await client.db.collection("users").findOne(["name": "Alice"])
    /// ```
    public private(set) lazy var db: DatabaseAccessor = {
        DatabaseAccessor(client: self)
    }()

    /// Create a new T1YOS client instance.
    ///
    /// - Parameter config: Client configuration (appId, apiKey, secretKey are required).
    /// - Throws: `ValidationError` if required parameters are invalid.
    public init(config: T1YOSConfig) throws {
        // Validate required parameters
        try validateInitConfig(config)

        self.config = InternalConfig(from: config)
    }

    // MARK: - Initialization

    /// Initialize the SDK by syncing with the server.
    ///
    /// Calls `GET /init/:appId` to:
    /// 1. Get the server's current UTC Unix timestamp
    /// 2. Get the server's isSafeMode setting
    ///
    /// The time offset is computed as: `server.unix - client.unix`
    /// This offset is used for all subsequent request signing to prevent clock skew issues.
    ///
    /// - Throws: `T1YError` if the server returns an error (e.g., app not found, app disabled).
    public func initialize() async {
        do {
            let response: [String: Any] = try await request(
                method: .get,
                path: "/init/\(config.appId)",
                params: nil,
                encryption: false
            )
            guard let data = response["data"] as? [String: Any],
                  let unix = data["unix"] as? Int,
                  let isSafeMode = data["is_safe_mode"] as? Bool else {
                config.isSafeMode = false
                config.offset = 0
                return
            }
            config.isSafeMode = isSafeMode
            config.offset = unix - Int(Date().timeIntervalSince1970)
        } catch {
            print("Failed to get time offset from server, defaulting to 0. Error: \(error)")
            config.isSafeMode = false
            config.offset = 0
        }
    }

    /// Convenience alias for `initialize()` matching the JS SDK API.
    public func `init`() async {
        await initialize()
    }

    // MARK: - Metadata

    /// Get application metadata.
    ///
    /// - Parameter field: Optional field name to retrieve a specific metadata field.
    /// - Returns: Metadata as key-value pairs, or a single field value if `field` is specified.
    ///
    /// ```swift
    /// // Get all metadata
    /// let response = try await client.getMeta()
    /// // response["results"] = ["version": 1, "collections": [...]]
    ///
    /// // Get a specific field
    /// let response = try await client.getMeta("version")
    /// // response["result"] = 1
    /// ```
    public func getMeta(_ field: String? = nil) async throws -> [String: Any] {
        let queryPath: String
        if let field = field, !field.isEmpty {
            let encoded = field.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? field
            queryPath = "?field=\(encoded)"
        } else {
            queryPath = ""
        }
        let response: [String: Any] = try await request(
            method: .get,
            path: "/v5/meta\(queryPath)"
        )
        return response["data"] as? [String: Any] ?? [:]
    }

    /// Check if there's a newer version of the application available.
    ///
    /// Compares the server's `version` metadata field against the configured `version`.
    ///
    /// - Returns: `true` if the server version is greater than the client version.
    public func checkUpdate() async throws -> Bool {
        do {
            let meta = try await getMeta("version")
            if let result = meta["result"] as? Int {
                return result > config.version
            }
            return false
        } catch {
            return false
        }
    }

    // MARK: - Cloud Functions

    /// Call a cloud function (`.jsc` file).
    ///
    /// If `name` doesn't end with `.jsc`, it's auto-appended.
    /// If `name` ends with `/`, `index.jsc` is appended.
    /// If `name` ends with `.js`, it's replaced with `.jsc`.
    ///
    /// - Parameters:
    ///   - name: Function name or path (e.g., "hello" or "hello.jsc").
    ///   - params: Parameters to pass to the function.
    ///   - enableSafeMode: Override safe mode for this call (defaults to client setting).
    ///
    /// ```swift
    /// let response = try await client.callFunc("hello", params: ["name": "World"])
    /// ```
    @discardableResult
    public func callFunc(
        _ name: String,
        params: Any? = nil,
        enableSafeMode: Bool? = nil
    ) async throws -> [String: Any] {
        return try await request(
            method: .post,
            path: "/\(config.appId)/\(ensureJscExtension(name))",
            params: params,
            encryption: enableSafeMode
        )
    }

    // MARK: - Core Request

    /// Core HTTP request method with full authentication and encryption.
    ///
    /// - Parameters:
    ///   - method: HTTP method (GET, POST, PUT, DELETE).
    ///   - path: API path (e.g., /v5/classes/users).
    ///   - params: Request parameters/body.
    ///   - encryption: Override encryption (defaults to client.isSafeMode).
    ///   - timeout: Request timeout in seconds (defaults to `config.requestTimeout`).
    /// - Returns: Response dictionary.
    ///
    /// - Throws: `T1YError` on API errors (non-2xx responses).
    /// - Throws: `Error` on network errors or timeouts.
    public func request(
        method: HttpMethod,
        path: String,
        params: Any? = nil,
        encryption: Bool? = nil,
        timeout: TimeInterval? = nil
    ) async throws -> [String: Any] {
        return try await executeRequest(
            config: config,
            options: RequestOptions(
                method: method,
                path: path,
                params: params,
                encryption: encryption,
                timeout: timeout
            )
        )
    }

    // MARK: - Utilities

    /// Validate an ObjectID hex string.
    ///
    /// - Parameters:
    ///   - idStr: 24-character hex string to validate.
    ///   - name: Optional name for error messages (default: "ObjectID").
    /// - Returns: `true` if valid.
    /// - Throws: `ValidationError` if the string is not a valid ObjectID.
    @discardableResult
    public func assertObjectID(_ idStr: String, name: String = "ObjectID") throws -> Bool {
        return try _validateObjectID(idStr, name: name)
    }

    /// Check if a value is a non-null dictionary with at least one key.
    public func isNonEmptyObject(_ value: Any?) -> Bool {
        return _isNonEmptyObject(value)
    }

    /// Check if a value is a dictionary.
    public func isPlainObject(_ value: Any?) -> Bool {
        return _isPlainObject(value)
    }

    /// Check if a value is a non-empty array where every element is a non-empty dictionary.
    public func isNonEmptyArrayWithNonEmptyObjects(_ value: Any?) -> Bool {
        return _isNonEmptyArrayWithNonEmptyObjects(value)
    }

    // MARK: - Crypto Utilities

    /// Compute HMAC-SHA256 hash and return hex digest.
    ///
    /// - Parameters:
    ///   - secret: The secret key.
    ///   - message: The message to sign.
    /// - Returns: 64-character hex-encoded HMAC-SHA256.
    public func hmacSHA256(secret: String, message: String) -> String {
        return hmacSHA256Hex(secret: secret, message: message)
    }

    /// Verify an HMAC-SHA256 signature using constant-time comparison.
    ///
    /// - Parameters:
    ///   - secret: The secret key.
    ///   - message: The message that was signed.
    ///   - signature: The expected signature (hex string).
    /// - Returns: `true` if the signature matches.
    public func verifyHmacSHA256(secret: String, message: String, signature: String) -> Bool {
        return _verifyHmacSHA256(secret: secret, message: message, signature: signature)
    }

    // MARK: - Private Helpers

    /// Ensure a function name has the .jsc extension.
    private func ensureJscExtension(_ input: String) -> String {
        let path = input.hasPrefix("/") ? String(input.dropFirst()) : input

        // Separate hash fragment
        let hashIndex = path.firstIndex(of: "#")
        let hash = hashIndex.map { String(path[$0...]) } ?? ""
        let withoutHash: String
        if let idx = hashIndex {
            withoutHash = String(path[..<idx])
        } else {
            withoutHash = path
        }

        // Separate query string
        let qIndex = withoutHash.firstIndex(of: "?")
        let query = qIndex.map { String(withoutHash[$0...]) } ?? ""
        var mainPath: String
        if let idx = qIndex {
            mainPath = String(withoutHash[..<idx])
        } else {
            mainPath = withoutHash
        }

        // Apply extension rules
        if mainPath.hasSuffix("/") {
            mainPath = mainPath + "index.jsc"
        } else if mainPath.hasSuffix(".jsc") {
            // Already has .jsc
        } else if mainPath.hasSuffix(".js") {
            mainPath = String(mainPath.dropLast(3)) + ".jsc"
        } else {
            mainPath = mainPath + ".jsc"
        }

        return mainPath + query + hash
    }
}

// MARK: - Database Accessor

/// Database accessor providing chainable collection operations.
///
/// Created via `client.db` — never instantiated directly.
public final class DatabaseAccessor: @unchecked Sendable {
    private let client: T1YOS

    init(client: T1YOS) {
        self.client = client
    }

    /// Get a collection instance for chainable database operations.
    ///
    /// - Parameter name: The collection (table) name.
    /// - Returns: A `T1Collection` instance for the named collection.
    ///
    /// ```swift
    /// try await client.db.collection("users").insertOne(["name": "Alice"])
    /// ```
    public func collection(_ name: String) -> T1Collection {
        return T1Collection(client: client, name: name)
    }

    /// Create an ObjectID marker string from a 24-char hex ID.
    ///
    /// - Parameter id: 24-character hex string.
    /// - Returns: ObjectID marker string.
    /// - Throws: `ValidationError` if the string is not a valid ObjectID.
    public func toObjectID(_ id: String) throws -> String {
        try T1YType.objectID(id)
    }

    /// Get all collections (tables) in the application's database.
    ///
    /// - Returns: Array of collection names.
    ///
    /// ```swift
    /// let collections = try await client.db.getCollections()
    /// print(collections) // ["users", "orders", "products"]
    /// ```
    public func getCollections() async throws -> [String] {
        let response: [String: Any] = try await client.request(
            method: .get,
            path: "/v5/schemas"
        )
        guard let data = response["data"] as? [String: Any],
              let results = data["results"] as? [String] else {
            throw T1YError(code: 0, message: "Unexpected response format from getCollections")
        }
        return results
    }
}

// Default export typealias
public typealias T1YOSClient = T1YOS
