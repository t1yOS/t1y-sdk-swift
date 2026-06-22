/**
 * T1YOS Swift SDK — Basic Usage Example
 *
 * Usage:
 *   cd t1y-sdk-swift
 *   swift run T1YOSExample
 *
 * Requirements:
 *   macOS 12.0+
 *   Swift 5.7+
 */

import Foundation
import T1YOS

@main
struct T1YOSExample {
    static func main() async throws {
        // 1. Create and initialize the client
        let client = try T1YOS(config: T1YOSConfig(
            appId: 1001,
            apiKey: "bfb15e6061e1430799302b9284df886f",
            secretKey: "80024f51c0dd403f815d57f51075b0b2"
            // baseUrl: "http://localhost:8082", // For local development
        ))

        print("Initializing SDK...")
        await client.initialize()
        print("SDK initialized successfully")

        let users = client.db.collection("users")

        // 2. Insert a document
        print("\n--- Insert ---")
        do {
            try await users.insertOne([
                "name": "WangHua",
                "email": "wwwanghua@outlook.com",
                "age": 23,
                "tags": ["developer", "tester"],
                "customTimeAt": T1YType.time.now(),
            ])
            print("Document inserted successfully")
        } catch {
            print("Insert failed: \(error.localizedDescription)")
        }

        // 3. Find documents
        print("\n--- Find ---")
        do {
            let result = try await users.find(
                page: 1,
                size: 10,
                sort: ["createdAt": -1],
                filter: [:]
            )
            print("Found \(result.pagination.totalItems) documents")
            print("Results: \(result.results.prefix(3))")
        } catch {
            print("Find failed: \(error.localizedDescription)")
        }

        // 4. Aggregation
        print("\n--- Aggregate ---")
        do {
            let aggResult = try await users.aggregate([
                ["$group": ["_id": NSNull(), "count": ["$sum": 1], "avgAge": ["$avg": "$age"]]],
            ])
            print("Aggregation results: \(aggResult.results)")
        } catch {
            print("Aggregate failed: \(error.localizedDescription)")
        }

        // 5. Get metadata
        print("\n--- Meta ---")
        do {
            let meta = try await client.getMeta()
            print("Metadata: \(meta)")
        } catch {
            print("Meta failed: \(error.localizedDescription)")
        }

        // 6. Call cloud function
        print("\n--- Cloud Function ---")
        do {
            let callback = try await client.callFunc("hello.jsc")
            print("Callback: \(callback)")
        } catch {
            print("Call cloud function failed: \(error.localizedDescription)")
        }

        // 7. List all collections
        print("\n--- Collections ---")
        do {
            let collections = try await client.db.getCollections()
            print("Collections: \(collections)")
        } catch {
            print("Get collections failed: \(error.localizedDescription)")
        }

        print("\nExample complete")
    }
}
