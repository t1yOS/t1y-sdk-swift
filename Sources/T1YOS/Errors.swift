import Foundation

/// Custom error type for t1yOS SDK errors.
/// Wraps API error responses with code, message, and data.
public struct T1YError: Error, LocalizedError, CustomStringConvertible {
    /// HTTP status or error code
    public let code: Int
    /// Human-readable error message
    public let message: String
    /// Optional response data from server (stored as string representation)
    public let data: String?

    public init(code: Int, message: String, data: Any? = nil) {
        self.code = code
        self.message = message
        if let data = data {
            self.data = String(describing: data)
        } else {
            self.data = nil
        }
    }

    public var errorDescription: String? {
        message
    }

    public var description: String {
        var result = "T1YError(code: \(code), message: \"\(message)\""
        if let data = data {
            result += ", data: \(data)"
        }
        result += ")"
        return result
    }
}

/// Validation error thrown when configuration parameters are invalid.
public struct ValidationError: Error, LocalizedError, CustomStringConvertible, Sendable {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var errorDescription: String? {
        message
    }

    public var description: String {
        "ValidationError: \(message)"
    }
}
