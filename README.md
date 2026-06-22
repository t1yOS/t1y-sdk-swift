# T1YOS SDK for Swift

[中文文档](./README.zh-CN.md)

[T1YOS](https://www.t1y.net) Serverless Platform Swift SDK — cloud database, metadata, and cloud functions client for Apple platforms.

## Requirements

- iOS 15.0+ / macOS 12.0+ / watchOS 8.0+ / tvOS 15.0+
- Swift 5.7+
- Xcode 14.0+

## Installation

### Swift Package Manager (SPM)

Add T1YOS to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/t1yOS/t1y-sdk-swift.git", from: "1.0.1")
]
```

Or in Xcode: **File → Add Packages...** and enter the repository URL.

## Quick Start

```swift
import T1YOS

// 1. Create client
let client = try T1YOS(config: T1YOSConfig(
    appId: 1001,                                           // Required: your application ID (>= 1001)
    apiKey: "4fd7448cdc684431a62d8a0111dc6973",           // Required: 32-character API Key
    secretKey: "17b784e359c946ffa65eebbf9ce29752",         // Required: 32-character Secret Key
    // Optional with defaults:
    // baseUrl: "https://myapp.t1y.net",
    // version: 0,
    // isSafeMode: false,
    // timeFormat: "YYYY-MM-DD HH:mm:ss",
    // offset: 0,
))

// 2. Initialize (syncs time offset and safe mode with server)
await client.init()

// 3. Use the database!
try await client.db.collection("users").insertOne([
    "name": "Alice",
    "age": 25,
    "active": true,
    "customTimeAt": T1YType.time.now(),
])
```

## Database Operations

### Single Document

```swift
let db = client.db.collection("users")

// Insert one
try await db.insertOne(["name": "Alice", "age": 25])
// Response: InsertResult(objectId: "507f1f77bcf86cd799439011")

// Find by ObjectID
let result = try await db.findById("507f1f77bcf86cd799439011")
// result.result = ["_id": "507f1f77...", "name": "Alice", ...]

// Update by ObjectID
try await db.updateById("507f1f77bcf86cd799439011", ["$set": ["age": 26]])

// Delete by ObjectID
try await db.deleteById("507f1f77bcf86cd799439011")
```

### Filter-based Operations

```swift
// Find one by filter
let result = try await db.findOne(["name": "Alice"])

// Update one by filter
try await db.updateOne(
    ["name": "Alice"],          // filter
    body: ["$set": ["age": 27]] // update body
)

// Delete one by filter
try await db.deleteOne(["name": "Alice"])
```

### Bulk Operations

```swift
// Insert many
try await db.insertMany([
    ["name": "Alice", "age": 25],
    ["name": "Bob", "age": 30],
])
// Response: InsertManyResult(objectIds: [...], insertedCount: 2)

// Delete many
try await db.deleteMany(["age": ["$lt": 18]])

// Update many
try await db.updateMany(
    ["status": "inactive"],
    body: ["$set": ["status": "archived"]]
)
```

### Advanced Queries

```swift
// Paginated find
let result = try await db.find(
    page: 1,                      // Page number (1-based)
    size: 20,                     // Page size (max 100)
    sort: ["createdAt": -1],      // Sort (newest first)
    filter: ["age": ["$gte": 18]] // Filter
)
// result.results     — Array of documents
// result.pagination  — Pagination(totalItems: 42, totalPages: 3)

// Aggregation pipeline
let aggResult = try await db.aggregate([
    ["$match": ["status": "completed"]],
    ["$group": ["_id": "$category", "total": ["$sum": "$amount"]]],
    ["$sort": ["total": -1]],
])

// Count
let count = try await db.count(["status": "active"])
// count = 42

// Distinct values
let values = try await db.distinct("city")
// With filter
let filteredValues = try await db.distinct("city", filter: ["country": "China"])
```

### Schema Management

```swift
// Get all collections
let collections = try await client.db.getCollections()
// collections = ["users", "orders", "products"]

// Create a collection
try await client.db.collection("posts").create()

// Clear a collection
let deletedCount = try await client.db.collection("posts").clear()

// Drop a collection
try await client.db.collection("posts").drop()
```

## Special Types

The SDK provides helper functions that produce server-recognized type markers:

```swift
import T1YOS

try await db.insertOne([
    // ObjectID reference
    "userId": try T1YType.objectID("507f1f77bcf86cd799439011"),

    // Date types
    "birthday": T1YType.date("2000-01-01T00:00:00Z"),
    "eventTime": T1YType.dateTime("2024-06-15T14:30:00Z"),
    "loginAt": T1YType.timestamp(1705312200),

    // Numeric types
    "active": T1YType.boolean(true),
    "quantity": T1YType.integer(42),
    "bigNumber": T1YType.bigint(9007199254740991),
    "rating": T1YType.float(4.5),
    "preciseValue": T1YType.double(3.141592653589793),

    // Structured types
    "tags": T1YType.array(["swift", "ios"]),
    "metadata": T1YType.map(["theme": "dark", "lang": "en"]),
    "history": T1YType.mapArray([["action": "login"], ["action": "logout"]]),

    // Null values
    "deletedAt": T1YType.null,    // server converts to nil
    "middleName": T1YType.none,   // server converts to nil

    // Server-time helpers
    "customTimeAt": T1YType.time.now(),       // server's time.Now()
    "unixCreatedAt": T1YType.time.nowUnix(),  // server's time.Now().Unix()
])
```

## Metadata

```swift
// Get all metadata
let meta = try await client.getMeta()
// meta["results"] = ["version": 1, "collections": [...], ...]

// Get specific field
let versionMeta = try await client.getMeta("version")
// versionMeta["result"] = 1

// Check for updates
let hasUpdate = try await client.checkUpdate()
```

## Cloud Functions

```swift
// Call a .jsc cloud function
let result = try await client.callFunc("hello", params: ["name": "World"])

// With safe mode enabled for this specific call
let safeResult = try await client.callFunc("secureFunc", params: params, enableSafeMode: true)
```

## Security

### Authentication Headers

Every request includes:

- `X-T1Y-Application-ID` — Your application ID
- `X-T1Y-API-Key` — Your 32-character API key
- `X-T1Y-Safe-Timestamp` — Unix timestamp (UTC + time offset from init)
- `X-T1Y-Safe-Sign` — HMAC-SHA256 signature (64 hex chars)

### Signature Algorithm

```
message = METHOD + "\n" + URL_PATH + "\n" + SHA256(body) + "\n" + appId + "\n" + timestamp
signature = HMAC-SHA256(secretKey, message)
```

### Safe Mode (AES-256-GCM)

When safe mode is enabled (via `isSafeMode: true` or auto-detected from `init()`), request bodies are encrypted with AES-256-GCM using your SecretKey, and server responses are decrypted automatically.

## API Reference

### T1YOS

| Method                                       | Description                                        |
| -------------------------------------------- | -------------------------------------------------- |
| `T1YOS(config:)`                             | Create client (validates appId, apiKey, secretKey) |
| `init()`                                     | Sync time offset and safe mode with server         |
| `db.collection(name)`                        | Get a collection instance (chainable)              |
| `db.toObjectID(id)`                          | Create ObjectID marker string                      |
| `db.getCollections()`                        | List all collections                               |
| `getMeta(_ field:)`                          | Get application metadata                           |
| `checkUpdate()`                              | Check if newer version exists                      |
| `callFunc(_ name:params:enableSafeMode:)`    | Call a cloud function                              |
| `request(method: path: params: encryption:)` | Raw authenticated request                          |

### T1Collection

| Method                            | HTTP   | Endpoint                            |
| --------------------------------- | ------ | ----------------------------------- |
| `insertOne(_ data:)`              | POST   | `/v5/classes/:name`                 |
| `deleteById(_ objectId:)`         | DELETE | `/v5/classes/:name/:objectId`       |
| `updateById(_: _:)`               | PUT    | `/v5/classes/:name/:objectId`       |
| `findById(_ objectId:)`           | GET    | `/v5/classes/:name/:objectId`       |
| `deleteOne(_ filter:)`            | DELETE | `/v5/classes/:name/one`             |
| `updateOne(_: body:)`             | PUT    | `/v5/classes/:name/one`             |
| `findOne(_ filter:)`              | POST   | `/v5/classes/:name/one`             |
| `insertMany(_ dataList:)`         | POST   | `/v5/classes/:name/many`            |
| `deleteMany(_ filter:)`           | DELETE | `/v5/classes/:name/many`            |
| `updateMany(_: body:)`            | PUT    | `/v5/classes/:name/many`            |
| `find(page: size: sort: filter:)` | POST   | `/v5/classes/:name/find`            |
| `aggregate(_ pipeline:)`          | POST   | `/v5/classes/:name/aggregate`       |
| `count(_ filter:)`                | POST   | `/v5/classes/:name/count`           |
| `distinct(_ fieldName:filter:)`   | POST   | `/v5/classes/:name/distinct/:field` |
| `create()`                        | POST   | `/v5/schemas/:name`                 |
| `clear()`                         | PUT    | `/v5/schemas/:name`                 |
| `drop()`                          | DELETE | `/v5/schemas/:name`                 |

### Database Accessor

| Method                | HTTP | Endpoint      |
| --------------------- | ---- | ------------- |
| `db.getCollections()` | GET  | `/v5/schemas` |

### Special Type Functions

All type markers are accessed through the `T1YType` namespace:

| Function                     | Description                            |
| ---------------------------- | -------------------------------------- |
| `T1YType.objectID(_:)`       | Create ObjectID marker (24-char hex)   |
| `T1YType.date(_:)`           | Create Date marker                     |
| `T1YType.dateTime(_:)`       | Create DateTime marker                 |
| `T1YType.timestamp(_:)`      | Create Timestamp marker (Unix seconds) |
| `T1YType.boolean(_:)`        | Create Boolean marker                  |
| `T1YType.integer(_:)`        | Create Integer marker                  |
| `T1YType.bigint(_:)`         | Create Bigint marker                   |
| `T1YType.float(_:)`          | Create Float marker                    |
| `T1YType.double(_:)`         | Create Double marker                   |
| `T1YType.array(_:)`          | Create Array marker                    |
| `T1YType.map(_:)`            | Create Map marker                      |
| `T1YType.mapArray(_:)`       | Create MapArray marker                 |
| `T1YType.null` / `.none`     | Null value markers (converted to nil)  |
| `T1YType.empty`              | Empty value marker                     |
| `T1YType.undefined`          | Undefined value marker                 |
| `T1YType.time.now()`         | Server time.Now() marker               |
| `T1YType.time.nowUnix()`     | Server time.Now().Unix() marker        |
| `T1YType.time.nowUnixNano()` | Server time.Now().UnixNano() marker    |

### Crypto Utilities

| Function                                      | Description                          |
| --------------------------------------------- | ------------------------------------ |
| `hmacSHA256Hex(secret:message:)`              | Compute HMAC-SHA256 hex digest       |
| `verifyHmacSHA256(secret:message:signature:)` | Verify HMAC-SHA256 signature         |
| `sha256Hex(_:)`                               | Compute SHA-256 hex digest           |
| `createSignature(input:)`                     | Create HMAC-SHA256 request signature |
| `encryptAESGCM(data:keyBytes:)`               | AES-256-GCM encrypt                  |
| `decryptAESGCM(jsonPayload:keyBytes:)`        | AES-256-GCM decrypt                  |

## Error Handling

The SDK uses structured error types:

```swift
do {
    try await client.db.collection("users").insertOne(["name": "Alice"])
} catch let error as T1YError {
    print("API Error: \(error.code) - \(error.message)")
    print(error.data ?? "")
} catch let error as ValidationError {
    print("Validation Error: \(error.message)")
} catch {
    print("Unexpected error: \(error)")
}
```

## License

MIT

Copyright (c) 2026 华易云联（杭州）网络科技有限责任公司
