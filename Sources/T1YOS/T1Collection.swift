import Foundation

/// T1Collection — Database collection class providing chainable CRUD and schema operations.
///
/// Created via `client.db.collection(name)` — never instantiated directly.
public final class T1Collection: @unchecked Sendable {
    /// The parent T1YOS client.
    private let client: T1YOS
    /// The collection (table) name.
    private let name: String

    /// @internal — Use `client.db.collection(name)` instead.
    init(client: T1YOS, name: String) {
        self.client = client
        self.name = name
    }

    // MARK: - Single Document Operations

    /// Insert one document into the collection.
    ///
    /// - Parameter data: Document data (must be a non-empty dictionary).
    /// - Returns: Response with the inserted document's ObjectID.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").insertOne([
    ///     "name": "Alice",
    ///     "age": 25
    /// ])
    /// print(response.data.objectId) // "507f1f77bcf86cd799439011"
    /// ```
    @discardableResult
    public func insertOne(_ data: [String: Any]) async throws -> InsertResult {
        guard _isNonEmptyObject(data) else {
            throw ValidationError("insertOne data must be a non-empty dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)",
            params: data
        )
        guard let dataDict = response["data"] as? [String: Any],
              let objectId = dataDict["objectId"] as? String else {
            throw T1YError(code: 0, message: "Unexpected response format from insertOne")
        }
        return InsertResult(objectId: objectId)
    }

    /// Delete one document by ObjectID.
    ///
    /// - Parameter objectId: 24-character hex ObjectID string.
    /// - Returns: Response with deleted count.
    ///
    /// ```swift
    /// try await client.db.collection("users").deleteById("507f1f77bcf86cd799439011")
    /// ```
    @discardableResult
    public func deleteById(_ objectId: String) async throws -> DeleteResult {
        try _validateObjectID(objectId)
        let response: [String: Any] = try await client.request(
            method: .delete,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/\(objectId)"
        )
        guard let dataDict = response["data"] as? [String: Any],
              let deletedCount = dataDict["deletedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from deleteById")
        }
        return DeleteResult(deletedCount: deletedCount)
    }

    /// Update one document by ObjectID.
    ///
    /// - Parameters:
    ///   - objectId: 24-character hex ObjectID string.
    ///   - data: Update data (must be a non-empty dictionary).
    /// - Returns: Response with modified count.
    ///
    /// ```swift
    /// try await client.db.collection("users").updateById("507f1f77bcf86cd799439011", [
    ///     "$set": ["name": "Bob"]
    /// ])
    /// ```
    @discardableResult
    public func updateById(_ objectId: String, _ data: [String: Any]) async throws -> UpdateResult {
        try _validateObjectID(objectId)
        guard _isNonEmptyObject(data) else {
            throw ValidationError("update data must be a non-empty dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .put,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/\(objectId)",
            params: data
        )
        guard let dataDict = response["data"] as? [String: Any],
              let modifiedCount = dataDict["modifiedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from updateById")
        }
        return UpdateResult(modifiedCount: modifiedCount)
    }

    /// Find one document by ObjectID.
    ///
    /// - Parameter objectId: 24-character hex ObjectID string.
    /// - Returns: Response with the found document.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").findById("507f1f77bcf86cd799439011")
    /// print(response.data.result) // ["_id": "507f1f77...", "name": "Alice", ...]
    /// ```
    public func findById(_ objectId: String) async throws -> FindResult {
        try _validateObjectID(objectId)
        let response: [String: Any] = try await client.request(
            method: .get,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/\(objectId)"
        )
        let dataDict = response["data"] as? [String: Any]
        let result = dataDict?["result"] as? [String: Any]
        return FindResult(result: result)
    }

    // MARK: - Filter-based Single Operations

    /// Delete one document matching the filter.
    ///
    /// - Parameter filter: Query filter (must be a non-empty dictionary).
    /// - Returns: Response with deleted count.
    ///
    /// ```swift
    /// try await client.db.collection("users").deleteOne(["name": "Alice"])
    /// ```
    @discardableResult
    public func deleteOne(_ filter: [String: Any]) async throws -> DeleteResult {
        guard _isNonEmptyObject(filter) else {
            throw ValidationError("deleteOne filter must be a non-empty dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .delete,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/one",
            params: filter
        )
        guard let dataDict = response["data"] as? [String: Any],
              let deletedCount = dataDict["deletedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from deleteOne")
        }
        return DeleteResult(deletedCount: deletedCount)
    }

    /// Update one document matching the filter.
    ///
    /// - Parameters:
    ///   - filter: Query filter to find the document.
    ///   - body: Update data (MongoDB update operators like $set, $inc, etc.).
    /// - Returns: Response with modified count.
    ///
    /// ```swift
    /// try await client.db.collection("users").updateOne(
    ///     ["name": "Alice"],
    ///     body: ["$set": ["age": 26]]
    /// )
    /// ```
    @discardableResult
    public func updateOne(_ filter: [String: Any], body: [String: Any]) async throws -> UpdateResult {
        guard _isNonEmptyObject(filter) else {
            throw ValidationError("updateOne filter must be a non-empty dictionary")
        }
        guard _isNonEmptyObject(body) else {
            throw ValidationError("updateOne body must be a non-empty dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .put,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/one",
            params: ["filter": filter, "body": body]
        )
        guard let dataDict = response["data"] as? [String: Any],
              let modifiedCount = dataDict["modifiedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from updateOne")
        }
        return UpdateResult(modifiedCount: modifiedCount)
    }

    /// Find one document matching the filter.
    ///
    /// - Parameter filter: Query filter.
    /// - Returns: Response with the found document (or nil if not found).
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").findOne(["name": "Alice"])
    /// ```
    public func findOne(_ filter: [String: Any]) async throws -> FindResult {
        guard _isNonEmptyObject(filter) else {
            throw ValidationError("findOne filter must be a non-empty dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/one",
            params: filter
        )
        let dataDict = response["data"] as? [String: Any]
        let result = dataDict?["result"] as? [String: Any]
        return FindResult(result: result)
    }

    // MARK: - Bulk Operations

    /// Insert multiple documents into the collection.
    ///
    /// - Parameter dataList: Array of document data (each must be a non-empty dictionary).
    /// - Returns: Response with inserted ObjectIDs and count.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").insertMany([
    ///     ["name": "Alice", "age": 25],
    ///     ["name": "Bob", "age": 30]
    /// ])
    /// print(response.data.insertedCount) // 2
    /// ```
    @discardableResult
    public func insertMany(_ dataList: [[String: Any]]) async throws -> InsertManyResult {
        guard _isNonEmptyArrayWithNonEmptyObjects(dataList) else {
            throw ValidationError("insertMany dataList must be a non-empty array of non-empty dictionaries")
        }
        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/many",
            params: dataList
        )
        guard let dataDict = response["data"] as? [String: Any],
              let objectIds = dataDict["objectIds"] as? [String],
              let insertedCount = dataDict["insertedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from insertMany")
        }
        return InsertManyResult(objectIds: objectIds, insertedCount: insertedCount)
    }

    /// Delete multiple documents matching the filter.
    ///
    /// - Parameter filter: Query filter (can be an empty dictionary to match all).
    /// - Returns: Response with deleted count.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").deleteMany(["age": ["$lt": 18]])
    /// print(response.data.deletedCount) // 5
    /// ```
    @discardableResult
    public func deleteMany(_ filter: [String: Any]) async throws -> DeleteManyResult {
        guard _isPlainObject(filter) else {
            throw ValidationError("deleteMany filter must be a dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .delete,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/many",
            params: filter
        )
        guard let dataDict = response["data"] as? [String: Any],
              let deletedCount = dataDict["deletedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from deleteMany")
        }
        return DeleteManyResult(deletedCount: deletedCount)
    }

    /// Update multiple documents matching the filter.
    ///
    /// - Parameters:
    ///   - filter: Query filter to match documents.
    ///   - body: Update data (MongoDB update operators).
    /// - Returns: Response with modified count.
    ///
    /// ```swift
    /// try await client.db.collection("users").updateMany(
    ///     ["status": "inactive"],
    ///     body: ["$set": ["status": "archived"]]
    /// )
    /// ```
    @discardableResult
    public func updateMany(_ filter: [String: Any], body: [String: Any]) async throws -> UpdateManyResult {
        guard _isPlainObject(filter) else {
            throw ValidationError("updateMany filter must be a dictionary")
        }
        guard _isNonEmptyObject(body) else {
            throw ValidationError("updateMany body must be a non-empty dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .put,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/many",
            params: ["filter": filter, "body": body]
        )
        guard let dataDict = response["data"] as? [String: Any],
              let modifiedCount = dataDict["modifiedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from updateMany")
        }
        return UpdateManyResult(modifiedCount: modifiedCount)
    }

    // MARK: - Advanced Queries

    /// Paginated find query with sorting and filtering.
    ///
    /// - Parameters:
    ///   - page: Page number (1-based, default: 1).
    ///   - size: Page size (1-100, default: 10).
    ///   - sort: Sort specification, e.g. `["createdAt": -1]` for newest first.
    ///   - filter: Query filter.
    /// - Returns: Response with paginated results and pagination metadata.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").find(
    ///     page: 1,
    ///     size: 20,
    ///     sort: ["createdAt": -1],
    ///     filter: ["age": ["$gte": 18]]
    /// )
    /// print(response.data.results)     // Array of documents
    /// print(response.data.pagination)  // (totalItems: 100, totalPages: 5)
    /// ```
    public func find(
        page: Int = 1,
        size: Int = 10,
        sort: [String: Int] = ["createdAt": -1],
        filter: [String: Any] = [:]
    ) async throws -> PaginationResult {
        guard page >= 1 else {
            throw ValidationError("find page must be a positive integer")
        }
        guard size >= 1 else {
            throw ValidationError("find size must be a positive integer")
        }
        guard _isNonEmptyObject(sort) else {
            throw ValidationError("find sort must be a non-empty dictionary")
        }
        guard _isPlainObject(filter) else {
            throw ValidationError("find filter must be a dictionary")
        }

        let effectiveSize = min(size, Constants.maxPageSize)

        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/find",
            params: [
                "page": page,
                "size": effectiveSize,
                "sort": sort,
                "filter": filter,
            ]
        )

        guard let dataDict = response["data"] as? [String: Any],
              let results = dataDict["results"] as? [[String: Any]],
              let responsePage = dataDict["page"] as? Int,
              let responseSize = dataDict["size"] as? Int,
              let paginationDict = dataDict["pagination"] as? [String: Any],
              let totalItems = paginationDict["totalItems"] as? Int,
              let totalPages = paginationDict["totalPages"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from find")
        }

        return PaginationResult(
            results: results,
            page: responsePage,
            size: responseSize,
            pagination: Pagination(totalItems: totalItems, totalPages: totalPages)
        )
    }

    /// Execute a MongoDB aggregation pipeline.
    ///
    /// - Parameter pipeline: Array of aggregation stages.
    /// - Returns: Response with aggregation results.
    ///
    /// ```swift
    /// let response = try await client.db.collection("orders").aggregate([
    ///     ["$match": ["status": "completed"]],
    ///     ["$group": ["_id": "$category", "total": ["$sum": "$amount"]]],
    ///     ["$sort": ["total": -1]]
    /// ])
    /// ```
    public func aggregate(_ pipeline: [[String: Any]]) async throws -> AggregateResult {
        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/aggregate",
            params: pipeline
        )
        guard let dataDict = response["data"] as? [String: Any],
              let results = dataDict["results"] as? [[String: Any]] else {
            throw T1YError(code: 0, message: "Unexpected response format from aggregate")
        }
        return AggregateResult(results: results)
    }

    /// Count documents matching a filter.
    ///
    /// Uses `POST /v5/classes/:name/count` with the filter as the request body.
    ///
    /// - Parameter filter: Query filter (can be an empty dictionary for total count).
    /// - Returns: Response with `data.count`.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").count(["status": "active"])
    /// print(response.count) // 42
    /// ```
    public func count(_ filter: [String: Any] = [:]) async throws -> Int {
        guard _isPlainObject(filter) else {
            throw ValidationError("count filter must be a dictionary")
        }
        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/count",
            params: filter
        )
        guard let dataDict = response["data"] as? [String: Any],
              let count = dataDict["count"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from count")
        }
        return count
    }

    /// Get distinct values for a field, optionally filtered.
    ///
    /// Uses `POST /v5/classes/:name/distinct/:field` with the filter as the request body.
    ///
    /// - Parameters:
    ///   - fieldName: The field to get distinct values for.
    ///   - filter: Optional filter to narrow the documents.
    /// - Returns: Array of distinct values.
    ///
    /// ```swift
    /// let response = try await client.db.collection("users").distinct("city")
    /// print(response) // ["Beijing", "Shanghai", ...]
    /// ```
    public func distinct(_ fieldName: String, filter: [String: Any] = [:]) async throws -> [Any] {
        guard !fieldName.isEmpty else {
            throw ValidationError("distinct fieldName must be a non-empty string")
        }
        guard _isPlainObject(filter) else {
            throw ValidationError("distinct filter must be a dictionary")
        }
        let encodedField = fieldName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? fieldName
        let response: [String: Any] = try await client.request(
            method: .post,
            path: "/v5/classes/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)/distinct/\(encodedField)",
            params: filter
        )
        guard let dataDict = response["data"] as? [String: Any],
              let results = dataDict["results"] as? [Any] else {
            throw T1YError(code: 0, message: "Unexpected response format from distinct")
        }
        return results
    }

    // MARK: - Schema Management

    /// Create this collection (table) in the application's database.
    ///
    /// ```swift
    /// try await client.db.collection("posts").create()
    /// ```
    public func create() async throws {
        _ = try await client.request(
            method: .post,
            path: "/v5/schemas/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)"
        )
    }

    /// Clear all documents from this collection without dropping it.
    ///
    /// - Returns: The number of deleted documents.
    ///
    /// ```swift
    /// let deletedCount = try await client.db.collection("temp").clear()
    /// print(deletedCount) // 150
    /// ```
    @discardableResult
    public func clear() async throws -> Int {
        let response: [String: Any] = try await client.request(
            method: .put,
            path: "/v5/schemas/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)"
        )
        guard let dataDict = response["data"] as? [String: Any],
              let deletedCount = dataDict["deletedCount"] as? Int else {
            throw T1YError(code: 0, message: "Unexpected response format from clear")
        }
        return deletedCount
    }

    /// Drop (delete) this collection entirely.
    ///
    /// ```swift
    /// try await client.db.collection("old_collection").drop()
    /// ```
    public func drop() async throws {
        _ = try await client.request(
            method: .delete,
            path: "/v5/schemas/\(name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name)"
        )
    }
}
