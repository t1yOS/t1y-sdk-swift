import Foundation

// MARK: - T1YType Namespace

/// Namespace for special type markers recognized by the t1yOS server.
///
/// These helpers produce string markers that the server converts to typed values
/// (e.g. MongoDB ObjectIDs, dates, timestamps, typed numbers).
///
/// Use them as field values when inserting or updating documents:
/// ```swift
/// try await db.insertOne([
///     "userId": try T1YType.objectID("507f1f77bcf86cd799439011"),
///     "birthday": T1YType.date("2000-01-01T00:00:00Z"),
///     "active": T1YType.boolean(true),
///     "createdAt": T1YType.time.now(),
/// ])
/// ```
public enum T1YType {

    // MARK: - ObjectID

    /// Create an ObjectID marker string.
    ///
    /// Server converts this to a MongoDB ObjectID.
    /// - Parameter id: 24-character hex string.
    /// - Returns: ObjectID marker string, e.g. `ObjectID('507f1f77bcf86cd799439011')`.
    /// - Throws: `ValidationError` if the string is not a valid 24-char hex ObjectID.
    public static func objectID(_ id: String) throws -> String {
        try _validateObjectID(id)
        return "ObjectID('\(id)')"
    }

    // MARK: - Date / Time Types

    /// Create a Date marker string.
    /// - Parameter value: ISO 8601 date string.
    public static func date(_ value: String) -> String { "Date('\(value)')" }

    /// Create a DateTime marker string.
    /// - Parameter value: ISO 8601 datetime string.
    public static func dateTime(_ value: String) -> String { "DateTime('\(value)')" }

    /// Create a Timestamp marker string (Unix timestamp in seconds).
    /// - Parameter value: Unix timestamp as Int.
    public static func timestamp(_ value: Int) -> String { "Timestamp(\(value))" }

    // MARK: - Numeric Types

    /// Create a Boolean marker string.
    public static func boolean(_ value: Bool) -> String { "Boolean(\(value))" }

    /// Create an Integer marker string.
    public static func integer(_ value: Int) -> String { "Integer(\(value))" }

    /// Create a Bigint marker string.
    public static func bigint(_ value: Int64) -> String { "Bigint(\(value))" }

    /// Create a Float marker string.
    public static func float(_ value: Double) -> String { "Float(\(value))" }

    /// Create a Double marker string.
    public static func double(_ value: Double) -> String { "Double(\(value))" }

    // MARK: - Collection Types

    /// Create an Array marker string.
    /// - Parameter value: Array of any values.
    public static func array(_ value: [Any]) -> String {
        let jsonData = try? JSONSerialization.data(withJSONObject: value, options: [])
        let jsonString = jsonData.flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return "Array(\(jsonString))"
    }

    /// Create a Map marker string.
    /// - Parameter value: Dictionary of key-value pairs.
    public static func map(_ value: [String: Any]) -> String {
        let jsonData = try? JSONSerialization.data(withJSONObject: value, options: [])
        let jsonString = jsonData.flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return "Map(\(jsonString))"
    }

    /// Create a MapArray marker string.
    /// - Parameter value: Array of dictionaries.
    public static func mapArray(_ value: [[String: Any]]) -> String {
        let jsonData = try? JSONSerialization.data(withJSONObject: value, options: [])
        let jsonString = jsonData.flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return "MapArray(\(jsonString))"
    }

    // MARK: - Null / Sentinel Values

    /// Null value marker — server converts to nil.
    public static let null: String = "Null"

    /// None value marker — server converts to nil.
    public static let none: String = "None"

    /// Nil value marker — server converts to nil.
    public static let nilValue: String = "Nil"

    /// Empty value marker — represents an empty value.
    public static let empty: String = "Empty"

    /// Undefined value marker — server converts to nil.
    public static let undefined: String = "Undefined"

    // MARK: - Server-Time Helpers

    /// Server-time helper functions that produce markers resolved at execution time.
    public enum time {
        /// Server's `time.Now()`.
        public static func now() -> String { "timeNow.Now()" }

        /// Server's `time.Now().Unix()`.
        public static func nowUnix() -> String { "timeNow.NowUnix()" }

        /// Server's `time.Now().UnixNano()`.
        public static func nowUnixNano() -> String { "timeNow.NowUnixNano()" }

        /// Server's `time.Now().Weekday()` (English).
        public static func nowWeekday() -> String { "timeNow.NowWeekday()" }

        /// Server's `time.Now().Weekday()` (Chinese).
        public static func nowWeekdayChinese() -> String { "timeNow.NowWeekdayChinese()" }
    }

    // MARK: - Top-level time-now functions (convenience)

    /// Create a `timeNow.Now()` marker — server replaces with its `time.Now()`.
    public static func timeNow() -> String { time.now() }

    /// Create a `timeNow.NowUnix()` marker — server replaces with its `time.Now().Unix()`.
    public static func timeNowUnix() -> String { time.nowUnix() }

    /// Create a `timeNow.NowUnixNano()` marker — server replaces with its `time.Now().UnixNano()`.
    public static func timeNowUnixNano() -> String { time.nowUnixNano() }

    /// Create a `timeNow.NowWeekday()` marker — server replaces with its `time.Now().Weekday()` (English).
    public static func timeNowWeekday() -> String { time.nowWeekday() }

    /// Create a `timeNow.NowWeekdayChinese()` marker — server replaces with Chinese weekday.
    public static func timeNowWeekdayChinese() -> String { time.nowWeekdayChinese() }
}

// MARK: - Deprecated Global Aliases (backward compatibility)

/// Deprecated — use `T1YType.objectID(_:)` instead.
@available(*, deprecated, renamed: "T1YType.objectID(_:)")
public func ObjectID(_ id: String) throws -> String {
    try T1YType.objectID(id)
}

@available(*, deprecated, renamed: "T1YType.date(_:)")
public func Date(_ value: String) -> String { T1YType.date(value) }

@available(*, deprecated, renamed: "T1YType.dateTime(_:)")
public func DateTime(_ value: String) -> String { T1YType.dateTime(value) }

@available(*, deprecated, renamed: "T1YType.timestamp(_:)")
public func Timestamp(_ value: Int) -> String { T1YType.timestamp(value) }

@available(*, deprecated, renamed: "T1YType.boolean(_:)")
public func Boolean(_ value: Bool) -> String { T1YType.boolean(value) }

@available(*, deprecated, renamed: "T1YType.integer(_:)")
public func Integer(_ value: Int) -> String { T1YType.integer(value) }

@available(*, deprecated, renamed: "T1YType.bigint(_:)")
public func Bigint(_ value: Int64) -> String { T1YType.bigint(value) }

@available(*, deprecated, renamed: "T1YType.float(_:)")
public func Float(_ value: Double) -> String { T1YType.float(value) }

@available(*, deprecated, renamed: "T1YType.double(_:)")
public func Double(_ value: Double) -> String { T1YType.double(value) }

@available(*, deprecated, renamed: "T1YType.array(_:)")
public func Array(_ value: [Any]) -> String { T1YType.array(value) }

@available(*, deprecated, renamed: "T1YType.map(_:)")
public func Map(_ value: [String: Any]) -> String { T1YType.map(value) }

@available(*, deprecated, renamed: "T1YType.mapArray(_:)")
public func MapArray(_ value: [[String: Any]]) -> String { T1YType.mapArray(value) }

@available(*, deprecated, renamed: "T1YType.null")
public let Null: String = T1YType.null

@available(*, deprecated, renamed: "T1YType.none")
public let None: String = T1YType.none

@available(*, deprecated, renamed: "T1YType.nilValue")
public let Nil: String = T1YType.nilValue

@available(*, deprecated, renamed: "T1YType.empty")
public let Empty: String = T1YType.empty

@available(*, deprecated, renamed: "T1YType.undefined")
public let Undefined: String = T1YType.undefined

@available(*, deprecated, renamed: "T1YType.undefined")
public let UNDEFINED: String = T1YType.undefined

@available(*, deprecated, renamed: "T1YType.timeNow()")
public func TimeNow() -> String { T1YType.timeNow() }

@available(*, deprecated, renamed: "T1YType.timeNowUnix()")
public func TimeNowUnix() -> String { T1YType.timeNowUnix() }

@available(*, deprecated, renamed: "T1YType.timeNowUnixNano()")
public func TimeNowUnixNano() -> String { T1YType.timeNowUnixNano() }

@available(*, deprecated, renamed: "T1YType.timeNowWeekday()")
public func TimeNowWeekday() -> String { T1YType.timeNowWeekday() }

@available(*, deprecated, renamed: "T1YType.timeNowWeekdayChinese()")
public func TimeNowWeekdayChinese() -> String { T1YType.timeNowWeekdayChinese() }

/// Deprecated — use `T1YType.time.now()` instead.
@available(*, deprecated, renamed: "T1YType.time")
public struct timeNow {
    public static func Now() -> String { T1YType.time.now() }
    public static func NowUnix() -> String { T1YType.time.nowUnix() }
    public static func NowUnixNano() -> String { T1YType.time.nowUnixNano() }
    public static func NowWeekday() -> String { T1YType.time.nowWeekday() }
    public static func NowWeekdayChinese() -> String { T1YType.time.nowWeekdayChinese() }
}
