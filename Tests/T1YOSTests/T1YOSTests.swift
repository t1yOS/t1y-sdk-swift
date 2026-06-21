import XCTest
@testable import T1YOS

final class T1YOSTests: XCTestCase {

    // MARK: - Configuration Tests

    func testValidConfiguration() throws {
        let config = T1YOSConfig(
            appId: 1001,
            apiKey: "4fd7448cdc684431a62d8a0111dc6973",
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )
        let client = try T1YOS(config: config)
        XCTAssertNotNil(client)
    }

    func testInvalidAppId() {
        XCTAssertThrowsError(try T1YOS(config: T1YOSConfig(
            appId: 100, // Below minimum 1001
            apiKey: "4fd7448cdc684431a62d8a0111dc6973",
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )))
    }

    func testInvalidApiKeyLength() {
        XCTAssertThrowsError(try T1YOS(config: T1YOSConfig(
            appId: 1001,
            apiKey: "too-short",
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )))
    }

    func testInvalidSecretKeyLength() {
        XCTAssertThrowsError(try T1YOS(config: T1YOSConfig(
            appId: 1001,
            apiKey: "4fd7448cdc684431a62d8a0111dc6973",
            secretKey: "too-short"
        )))
    }

    func testInvalidBaseURL() {
        XCTAssertThrowsError(try T1YOS(config: T1YOSConfig(
            baseUrl: "invalid-url",
            appId: 1001,
            apiKey: "4fd7448cdc684431a62d8a0111dc6973",
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )))
    }

    func testCustomBaseURL() throws {
        let config = T1YOSConfig(
            baseUrl: "https://custom.t1y.net",
            appId: 1001,
            apiKey: "4fd7448cdc684431a62d8a0111dc6973",
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )
        let client = try T1YOS(config: config)
        XCTAssertNotNil(client)
    }

    // MARK: - Crypto Tests

    func testSHA256() {
        let hash = sha256Hex("hello")
        XCTAssertEqual(hash, "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824")
    }

    func testSHA256EmptyString() {
        let hash = sha256Hex("")
        XCTAssertEqual(hash, "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
    }

    func testHMACSHA256() {
        let signature = hmacSHA256Hex(secret: "secret", message: "hello")
        XCTAssertEqual(signature, "88aab3ede8d3adf94d26ab90d3bafd4a2083070c3bcce9c014ee04a443847c0b")
    }

    func testVerifyHMACSHA256() {
        let secret = "test-secret"
        let message = "test-message"
        let signature = hmacSHA256Hex(secret: secret, message: message)
        XCTAssertTrue(_verifyHmacSHA256(secret: secret, message: message, signature: signature))
        XCTAssertFalse(_verifyHmacSHA256(secret: secret, message: message, signature: "bad-signature"))
    }

    func testCreateSignature() {
        let input = SignatureInput(
            method: "POST",
            pathAndQuery: "/v5/classes/users",
            body: "{\"name\":\"Alice\"}",
            appId: 1001,
            timestamp: 1705312200,
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )
        let signature = createSignature(input: input)
        XCTAssertEqual(signature.count, 64)
    }

    func testAESGCMEncryptDecrypt() throws {
        let keyBytes = Data("abcdefghijklmnopqrstuvwxyz123456".utf8) // 32 bytes
        let plaintext = "Hello, World!"
        let encrypted = try encryptAESGCM(data: plaintext, keyBytes: keyBytes)
        let decrypted = try decryptAESGCM(jsonPayload: encrypted, keyBytes: keyBytes)
        XCTAssertEqual(plaintext, decrypted)
    }

    // MARK: - Validation Tests

    func testValidObjectID() throws {
        XCTAssertTrue(try _validateObjectID("507f1f77bcf86cd799439011"))
    }

    func testInvalidObjectID() {
        XCTAssertThrowsError(try _validateObjectID("invalid"))
        XCTAssertThrowsError(try _validateObjectID("too-short"))
        XCTAssertThrowsError(try _validateObjectID("507f1f77bcf86cd799439011extra"))
    }

    func testObjectIDFunction() throws {
        let marker = try ObjectID("507f1f77bcf86cd799439011")
        XCTAssertEqual(marker, "ObjectID('507f1f77bcf86cd799439011')")
    }

    // MARK: - Type Checking Tests

    func testIsNonEmptyObject() {
        XCTAssertTrue(_isNonEmptyObject(["key": "value"]))
        XCTAssertFalse(_isNonEmptyObject([:]))
        XCTAssertFalse(_isNonEmptyObject(nil))
        XCTAssertFalse(_isNonEmptyObject(["not", "a", "dict"]))
    }

    func testIsPlainObject() {
        XCTAssertTrue(_isPlainObject(["key": "value"]))
        XCTAssertTrue(_isPlainObject([:]))
        XCTAssertFalse(_isPlainObject(nil))
        XCTAssertFalse(_isPlainObject(["array"]))
    }

    func testIsNonEmptyArrayWithNonEmptyObjects() {
        XCTAssertTrue(_isNonEmptyArrayWithNonEmptyObjects([["a": 1], ["b": 2]]))
        XCTAssertFalse(_isNonEmptyArrayWithNonEmptyObjects([[:]]))
        XCTAssertFalse(_isNonEmptyArrayWithNonEmptyObjects([]))
        XCTAssertFalse(_isNonEmptyArrayWithNonEmptyObjects(nil))
    }

    // MARK: - Special Types Tests

    func testDateMarkers() {
        XCTAssertEqual(Date("2000-01-01T00:00:00Z"), "Date('2000-01-01T00:00:00Z')")
        XCTAssertEqual(DateTime("2024-06-15T14:30:00Z"), "DateTime('2024-06-15T14:30:00Z')")
        XCTAssertEqual(Timestamp(1705312200), "Timestamp(1705312200)")
    }

    func testNumericMarkers() {
        XCTAssertEqual(Boolean(true), "Boolean(true)")
        XCTAssertEqual(Boolean(false), "Boolean(false)")
        XCTAssertEqual(Integer(42), "Integer(42)")
        XCTAssertEqual(Bigint(9007199254740991), "Bigint(9007199254740991)")
        XCTAssertEqual(Float(4.5), "Float(4.5)")
        XCTAssertEqual(Double(3.141592653589793), "Double(3.141592653589793)")
    }

    func testNullMarkers() {
        XCTAssertEqual(Null, "Null")
        XCTAssertEqual(None, "None")
        XCTAssertEqual(Nil, "Nil")
        XCTAssertEqual(Empty, "Empty")
        XCTAssertEqual(Undefined, "Undefined")
    }

    func testTimeNowMarkers() {
        XCTAssertEqual(TimeNow(), "timeNow.Now()")
        XCTAssertEqual(TimeNowUnix(), "timeNow.NowUnix()")
        XCTAssertEqual(TimeNowUnixNano(), "timeNow.NowUnixNano()")
    }

    func testTimeNowStruct() {
        XCTAssertEqual(timeNow.Now(), "timeNow.Now()")
        XCTAssertEqual(timeNow.NowUnix(), "timeNow.NowUnix()")
    }

    // MARK: - Time Format Tests

    func testFormatLocalTime() {
        let result = formatLocalTime("2024-06-15T14:30:00Z", format: "YYYY-MM-DD HH:mm:ss")
        // Just verify it doesn't crash and returns a string
        XCTAssertFalse(result.isEmpty)
    }

    // MARK: - Database Accessor Tests

    func testDatabaseAccessor() throws {
        let config = T1YOSConfig(
            appId: 1001,
            apiKey: "4fd7448cdc684431a62d8a0111dc6973",
            secretKey: "17b784e359c946ffa65eebbf9ce29752"
        )
        let client = try T1YOS(config: config)
        let collection = client.db.collection("users")
        XCTAssertNotNil(collection)
    }
}
