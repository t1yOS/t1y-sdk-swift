import Foundation

/// Validate that the application ID is a valid integer >= minAppID.
func validateAppId(_ appId: Int) throws {
    if appId < Constants.minAppID {
        throw ValidationError("appId must be >= \(Constants.minAppID)")
    }
}

/// Validate that the API Key is exactly the required length.
func validateApiKey(_ apiKey: String) throws {
    if apiKey.count != Constants.apiKeyLength {
        throw ValidationError(
            "apiKey must be exactly \(Constants.apiKeyLength) characters (got \(apiKey.count))"
        )
    }
}

/// Validate that the Secret Key is exactly the required length.
func validateSecretKey(_ secretKey: String) throws {
    if secretKey.count != Constants.secretKeyLength {
        throw ValidationError(
            "secretKey must be exactly \(Constants.secretKeyLength) characters (got \(secretKey.count))"
        )
    }
}

/// Validate the base URL format.
func validateBaseUrl(_ baseUrl: String) throws {
    guard let url = URL(string: baseUrl),
          let scheme = url.scheme?.lowercased(),
          scheme == "http" || scheme == "https" else {
        throw ValidationError("baseUrl must start with \"http://\" or \"https://\"")
    }
}

/// Validate all configuration parameters at once.
func validateInitConfig(_ config: T1YOSConfig) throws {
    try validateBaseUrl(config.baseUrl)
    try validateAppId(config.appId)
    try validateApiKey(config.apiKey)
    try validateSecretKey(config.secretKey)

    if config.version < 0 {
        throw ValidationError("version must be a non-negative integer")
    }
}

/// Validate an ObjectID hex string.
/// Returns true if valid, throws otherwise.
@discardableResult
func _validateObjectID(_ idStr: String, name: String = "ObjectID") throws -> Bool {
    let range = NSRange(location: 0, length: idStr.utf16.count)
    if Constants.objectIDPattern.firstMatch(in: idStr, options: [], range: range) == nil {
        throw ValidationError("Invalid \(name) string: \"\(idStr)\"")
    }
    return true
}

// MARK: - Type Checking Helpers

/// Check if a value is a non-null, non-array object with at least one key.
func _isNonEmptyObject(_ value: Any?) -> Bool {
    guard let dict = value as? [String: Any] else { return false }
    return !dict.isEmpty
}

/// Check if a value is a plain dictionary.
func _isPlainObject(_ value: Any?) -> Bool {
    return value is [String: Any]
}

/// Check if a value is a non-empty array where every element is a non-empty dictionary.
func _isNonEmptyArrayWithNonEmptyObjects(_ value: Any?) -> Bool {
    guard let array = value as? [[String: Any]] else { return false }
    return !array.isEmpty && array.allSatisfy { !$0.isEmpty }
}
