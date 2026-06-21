import Foundation

// MARK: - Special Type Markers

/// Special type markers that the server recognizes and converts to typed values.
/// These are sendable as values in document fields when inserting/updating data.

/// Create an ObjectID marker string.
/// Server converts this to a MongoDB ObjectID.
///
/// - Parameter id: 24-character hex string.
/// - Returns: ObjectID marker string, e.g. `ObjectID('507f1f77bcf86cd799439011')`.
public func ObjectID(_ id: String) throws -> String {
    try _validateObjectID(id)
    return "ObjectID('\(id)')"
}

/// Create a Date marker string.
/// - Parameter value: ISO 8601 date string.
/// - Returns: Date marker string.
public func Date(_ value: String) -> String {
    "Date('\(value)')"
}

/// Create a DateTime marker string.
/// - Parameter value: ISO 8601 datetime string.
/// - Returns: DateTime marker string.
public func DateTime(_ value: String) -> String {
    "DateTime('\(value)')"
}

/// Create a Timestamp marker string (Unix timestamp in seconds).
/// - Parameter value: Unix timestamp as Int.
/// - Returns: Timestamp marker string.
public func Timestamp(_ value: Int) -> String {
    "Timestamp(\(value))"
}

/// Create a Boolean marker string.
/// - Parameter value: Bool value.
/// - Returns: Boolean marker string.
public func Boolean(_ value: Bool) -> String {
    "Boolean(\(value))"
}

/// Create an Integer marker string.
/// - Parameter value: Int value.
/// - Returns: Integer marker string.
public func Integer(_ value: Int) -> String {
    "Integer(\(value))"
}

/// Create a Bigint marker string.
/// - Parameter value: Int64 value.
/// - Returns: Bigint marker string.
public func Bigint(_ value: Int64) -> String {
    "Bigint(\(value))"
}

/// Create a Float marker string.
/// - Parameter value: Float value.
/// - Returns: Float marker string.
public func Float(_ value: Double) -> String {
    "Float(\(value))"
}

/// Create a Double marker string.
/// - Parameter value: Double value.
/// - Returns: Double marker string.
public func Double(_ value: Double) -> String {
    "Double(\(value))"
}

/// Create an Array marker string.
/// - Parameter value: Array of any values.
/// - Returns: Array marker string.
public func Array(_ value: [Any]) -> String {
    let jsonData = try? JSONSerialization.data(withJSONObject: value, options: [])
    let jsonString = jsonData.flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    return "Array(\(jsonString))"
}

/// Create a Map marker string.
/// - Parameter value: Dictionary of key-value pairs.
/// - Returns: Map marker string.
public func Map(_ value: [String: Any]) -> String {
    let jsonData = try? JSONSerialization.data(withJSONObject: value, options: [])
    let jsonString = jsonData.flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    return "Map(\(jsonString))"
}

/// Create a MapArray marker string.
/// - Parameter value: Array of dictionaries.
/// - Returns: MapArray marker string.
public func MapArray(_ value: [[String: Any]]) -> String {
    let jsonData = try? JSONSerialization.data(withJSONObject: value, options: [])
    let jsonString = jsonData.flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    return "MapArray(\(jsonString))"
}

/// Null value marker — server converts to nil.
public let Null: String = "Null"

/// None value marker — server converts to nil.
public let None: String = "None"

/// Nil value marker — server converts to nil.
public let Nil: String = "Nil"

/// Empty value marker — represents an empty value.
public let Empty: String = "Empty"

/// Undefined value marker — server converts to nil.
public let Undefined: String = "Undefined"

/// Alternative uppercase Undefined marker.
public let UNDEFINED: String = "Undefined"

// MARK: - Time Now Helpers

/// Create a timeNow.Now() marker — server replaces with its `time.Now()`.
public func TimeNow() -> String {
    "timeNow.Now()"
}

/// Create a timeNow.NowUnix() marker — server replaces with its `time.Now().Unix()`.
public func TimeNowUnix() -> String {
    "timeNow.NowUnix()"
}

/// Create a timeNow.NowUnixNano() marker — server replaces with its `time.Now().UnixNano()`.
public func TimeNowUnixNano() -> String {
    "timeNow.NowUnixNano()"
}

/// Create a timeNow.NowWeekday() marker — server replaces with its `time.Now().Weekday()` (English).
public func TimeNowWeekday() -> String {
    "timeNow.NowWeekday()"
}

/// Create a timeNow.NowWeekdayChinese() marker — server replaces with Chinese weekday.
public func TimeNowWeekdayChinese() -> String {
    "timeNow.NowWeekdayChinese()"
}

/// Convenience struct grouping all timeNow helpers.
public struct timeNow {
    /// Server's time.Now().
    public static func Now() -> String { TimeNow() }

    /// Server's time.Now().Unix().
    public static func NowUnix() -> String { TimeNowUnix() }

    /// Server's time.Now().UnixNano().
    public static func NowUnixNano() -> String { TimeNowUnixNano() }

    /// Server's time.Now().Weekday() (English).
    public static func NowWeekday() -> String { TimeNowWeekday() }

    /// Server's time.Now().Weekday() (Chinese).
    public static func NowWeekdayChinese() -> String { TimeNowWeekdayChinese() }
}
