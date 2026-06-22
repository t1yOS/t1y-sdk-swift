import Foundation

/// Configuration for initializing the T1YOS client.
public struct T1YOSConfig: Sendable {
    /// Base URL of the t1yOS platform. Default: "https://myapp.t1y.net"
    public let baseUrl: String
    /// Application ID. Must be an integer >= 1001
    public let appId: Int
    /// API Key. Must be exactly 32 characters
    public let apiKey: String
    /// Secret Key. Must be exactly 32 characters
    public let secretKey: String
    /// Application version. Default: 0
    public let version: Int
    /// Whether to enable safe mode (AES-256-GCM encryption). Default: false
    public let isSafeMode: Bool
    /// Time format for createdAt/updatedAt fields. Default: "YYYY-MM-DD HH:mm:ss"
    public let timeFormat: String
    /// Time offset in seconds between client and server. Default: 0
    public let offset: Int
    /// Request timeout in seconds. Default: 300 (5 minutes)
    public let requestTimeout: TimeInterval

    public init(
        baseUrl: String = Constants.defaultBaseURL,
        appId: Int,
        apiKey: String,
        secretKey: String,
        version: Int = Constants.defaultVersion,
        isSafeMode: Bool = Constants.defaultSafeMode,
        timeFormat: String = Constants.defaultTimeFormat,
        offset: Int = Constants.defaultOffset,
        requestTimeout: TimeInterval = Constants.requestTimeoutMs
    ) {
        self.baseUrl = baseUrl
        self.appId = appId
        self.apiKey = apiKey
        self.secretKey = secretKey
        self.version = version
        self.isSafeMode = isSafeMode
        self.timeFormat = timeFormat
        self.offset = offset
        self.requestTimeout = requestTimeout
    }
}

/// Internal configuration with mutable fields that may change after init().
final class InternalConfig: @unchecked Sendable {
    let baseUrl: String
    let appId: Int
    let apiKey: String
    let secretKey: String
    let version: Int
    var isSafeMode: Bool
    let timeFormat: String
    var offset: Int
    let requestTimeout: TimeInterval

    init(from config: T1YOSConfig) {
        self.baseUrl = config.baseUrl
        self.appId = config.appId
        self.apiKey = config.apiKey
        self.secretKey = config.secretKey
        self.version = config.version
        self.isSafeMode = config.isSafeMode
        self.timeFormat = config.timeFormat
        self.offset = config.offset
        self.requestTimeout = config.requestTimeout
    }
}

/// SDK constants matching the JS SDK defaults.
public enum Constants {
    public static let defaultBaseURL = "https://myapp.t1y.net"
    public static let minAppID = 1001
    public static let apiKeyLength = 32
    public static let secretKeyLength = 32
    public static let defaultVersion = 0
    public static let defaultTimeFormat = "YYYY-MM-DD HH:mm:ss"
    public static let defaultOffset = 0
    public static let defaultSafeMode = false
    public static let maxTimeDiff = 10
    public static let requestTimeoutMs: TimeInterval = 5 * 60
    public static let maxPageSize = 100
    public static let defaultPageSize = 10
    public static let objectIDLength = 24
    public static let objectIDPattern = try! NSRegularExpression(pattern: "^[0-9a-fA-F]{24}$")
    public static let apiVersion = "v5"
}
