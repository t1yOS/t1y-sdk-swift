import Foundation

// MARK: - HTTP Method

/// HTTP methods supported by the SDK.
public enum HttpMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

// MARK: - Generic API Response

/// Standard API response wrapper returned by the t1yOS server.
public struct ApiResponse<T: Sendable>: Sendable {
    public let code: Int
    public let message: String
    public let data: T
}

/// Type-erased API response for when the data type is unknown at compile time.
public struct AnyApiResponse {
    public let code: Int
    public let message: String
    public let data: Any

    internal init(code: Int, message: String, data: Any) {
        self.code = code
        self.message = message
        self.data = data
    }
}

// MARK: - Result Types

/// Response from insertOne.
public struct InsertResult: Sendable {
    public let objectId: String

    enum CodingKeys: String, CodingKey {
        case objectId
    }
}

/// Response from insertMany.
public struct InsertManyResult: Sendable {
    public let objectIds: [String]
    public let insertedCount: Int
}

/// Response from deleteOne / deleteById.
public struct DeleteResult: Sendable {
    public let deletedCount: Int
}

/// Response from deleteMany.
public struct DeleteManyResult: Sendable {
    public let deletedCount: Int
}

/// Response from updateOne / updateById.
public struct UpdateResult: Sendable {
    public let modifiedCount: Int
}

/// Response from updateMany.
public struct UpdateManyResult: Sendable {
    public let modifiedCount: Int
}

/// Response from findOne / findById.
public struct FindResult {
    public let result: [String: Any]?
}

/// Pagination metadata.
public struct Pagination: Sendable {
    public let totalItems: Int
    public let totalPages: Int
}

/// Response from find (paginated query).
public struct PaginationResult {
    public let results: [[String: Any]]
    public let page: Int
    public let size: Int
    public let pagination: Pagination
}

/// Response from aggregate.
public struct AggregateResult {
    public let results: [[String: Any]]
}

/// Init response from GET /init/:appId.
public struct InitResult: Sendable {
    public let unix: Int
    public let isSafeMode: Bool

    enum CodingKeys: String, CodingKey {
        case unix
        case isSafeMode = "is_safe_mode"
    }
}

// MARK: - Decodable Versions

/// Decodable wrappers for API responses.
struct DecodableApiResponse<T: Decodable & Sendable>: Decodable {
    let code: Int
    let message: String
    let data: T
}

struct DecodableInsertResult: Decodable, Sendable {
    let objectId: String
}

struct DecodableInsertManyResult: Decodable, Sendable {
    let objectIds: [String]
    let insertedCount: Int
}

struct DecodableDeleteResult: Decodable, Sendable {
    let deletedCount: Int
}

struct DecodableDeleteManyResult: Decodable, Sendable {
    let deletedCount: Int
}

struct DecodableUpdateResult: Decodable, Sendable {
    let modifiedCount: Int
}

struct DecodableUpdateManyResult: Decodable, Sendable {
    let modifiedCount: Int
}

struct DecodablePagination: Decodable, Sendable {
    let totalItems: Int
    let totalPages: Int
}

struct DecodablePaginationResult: Decodable, Sendable {
    let results: [AnyCodableDictionary]
    let page: Int
    let size: Int
    let pagination: DecodablePagination
}

struct DecodableAggregateResult: Decodable, Sendable {
    let results: [AnyCodableDictionary]
}

struct DecodableInitResult: Decodable, Sendable {
    let unix: Int
    let isSafeMode: Bool

    enum CodingKeys: String, CodingKey {
        case unix
        case isSafeMode = "is_safe_mode"
    }
}

struct DecodableCollectionsResult: Decodable, Sendable {
    let results: [String]
}

struct DecodableDistinctResult: Decodable, Sendable {
    let results: [AnyCodable]
}

struct DecodableCountResult: Decodable, Sendable {
    let count: Int
}

struct DecodableMetaResult: Decodable, Sendable {
    let results: AnyCodableDictionary?
    let result: AnyCodable?
}

struct DecodableClearResult: Decodable, Sendable {
    let deletedCount: Int
}

// MARK: - AnyCodable for flexible JSON decoding

/// A type that can hold any JSON-decodable value.
public enum AnyCodable: Decodable, Sendable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case dictionary([String: AnyCodable])
    case array([AnyCodable])
    case null

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let int = try? container.decode(Int.self) {
            self = .int(int)
        } else if let double = try? container.decode(Double.self) {
            self = .double(double)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else if let array = try? container.decode([AnyCodable].self) {
            self = .array(array)
        } else if let dictionary = try? container.decode([String: AnyCodable].self) {
            self = .dictionary(dictionary)
        } else {
            self = .null
        }
    }

    /// Convert to a plain Swift Any value.
    public var value: Any {
        switch self {
        case .string(let s): return s
        case .int(let i): return i
        case .double(let d): return d
        case .bool(let b): return b
        case .dictionary(let d): return d.mapValues { $0.value }
        case .array(let a): return a.map { $0.value }
        case .null: return NSNull()
        }
    }
}

/// A dictionary with String keys and AnyCodable values.
public struct AnyCodableDictionary: Decodable, Sendable {
    private var storage: [String: AnyCodable] = [:]

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        storage = try container.decode([String: AnyCodable].self)
    }

    /// Convert to a plain [String: Any] dictionary.
    public var value: [String: Any] {
        storage.mapValues { $0.value }
    }
}
