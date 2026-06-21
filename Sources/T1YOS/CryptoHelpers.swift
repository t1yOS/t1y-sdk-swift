import Foundation
import CryptoKit

// MARK: - SHA-256

/// Compute the SHA-256 hash of a string and return the hex digest.
/// - Parameter data: Input string to hash (UTF-8).
/// - Returns: Hex-encoded SHA-256 hash (64 hex characters).
func sha256Hex(_ data: String) -> String {
    let inputData = Data(data.utf8)
    let hash = SHA256.hash(data: inputData)
    return hash.compactMap { String(format: "%02x", $0) }.joined()
}

/// Compute the SHA-256 hash of raw bytes and return hex digest.
/// - Parameter bytes: Raw bytes to hash.
/// - Returns: Hex-encoded SHA-256 hash (64 hex characters).
func sha256RawBytesHex(_ bytes: Data) -> String {
    let hash = SHA256.hash(data: bytes)
    return hash.compactMap { String(format: "%02x", $0) }.joined()
}

// MARK: - HMAC-SHA256

/// Compute HMAC-SHA256 and return hex digest using CryptoKit.
/// - Parameters:
///   - secret: The secret key (UTF-8 string).
///   - message: The message to sign (UTF-8 string).
/// - Returns: Hex-encoded HMAC-SHA256 signature (64 hex characters).
func hmacSHA256Hex(secret: String, message: String) -> String {
    let key = SymmetricKey(data: Data(secret.utf8))
    let messageData = Data(message.utf8)
    let signature = HMAC<SHA256>.authenticationCode(for: messageData, using: key)
    return Data(signature).compactMap { String(format: "%02x", $0) }.joined()
}

/// Verify an HMAC-SHA256 signature using constant-time comparison.
/// - Parameters:
///   - secret: The secret key.
///   - message: The message that was signed.
///   - signature: The expected signature (hex string).
/// - Returns: `true` if the signature matches.
func _verifyHmacSHA256(secret: String, message: String, signature: String) -> Bool {
    let expected = hmacSHA256Hex(secret: secret, message: message)
    return timingSafeEqual(expected, signature.lowercased())
}

/// Constant-time string comparison.
private func timingSafeEqual(_ a: String, _ b: String) -> Bool {
    guard a.count == b.count else { return false }
    var result: UInt8 = 0
    let aBytes = Array(a.utf8)
    let bBytes = Array(b.utf8)
    for i in 0..<aBytes.count {
        result |= aBytes[i] ^ bBytes[i]
    }
    return result == 0
}

// MARK: - Request Signing

/// Parameters for creating a request signature.
struct SignatureInput {
    /// HTTP method in uppercase (GET, POST, PUT, DELETE).
    let method: String
    /// URL path including query string, e.g. /v5/classes/users?field=name.
    let pathAndQuery: String
    /// Request body as a raw string (empty string for GET requests).
    let body: String
    /// Application ID.
    let appId: Int
    /// 10-digit Unix timestamp (UTC + offset).
    let timestamp: Int
    /// 32-character Secret Key.
    let secretKey: String
}

/// Create an HMAC-SHA256 signature for a T1Y API request.
///
/// The message format is (each line separated by \n):
///   1. HTTP method (uppercase)
///   2. URL path + query string
///   3. SHA-256 hex digest of the request body
///   4. Application ID (as string)
///   5. Unix timestamp (as string)
///
/// - Parameter input: Signature parameters.
/// - Returns: 64-character hex-encoded HMAC-SHA256 signature.
func createSignature(input: SignatureInput) -> String {
    let bodyHash = sha256Hex(input.body)

    let message = [
        input.method.uppercased(),
        input.pathAndQuery,
        bodyHash,
        String(input.appId),
        String(input.timestamp),
    ].joined(separator: "\n")

    return hmacSHA256Hex(secret: input.secretKey, message: message)
}

/// Get the current UTC Unix timestamp adjusted by the given offset.
/// - Parameter offset: Time offset in seconds (from server init).
/// - Returns: 10-digit Unix timestamp.
func getSafeTimestamp(offset: Int) -> Int {
    Int(Date().timeIntervalSince1970) + offset
}

// MARK: - AES-256-GCM Encryption

/// AES-256-GCM encryption and decryption compatible with the t1yOS Go server.
/// Payload format: { "n": "<nonce base64>", "j": "<ciphertext base64>", "t": "<tag base64>" }

/// AES-GCM encrypted payload structure matching the Go server.
struct AESGCMPayload: Codable {
    /// Base64-encoded nonce.
    let n: String
    /// Base64-encoded ciphertext.
    let j: String
    /// Base64-encoded authentication tag.
    let t: String
}

/// Encrypt data using AES-256-GCM.
/// - Parameters:
///   - data: The plaintext data to encrypt.
///   - keyBytes: 32-byte encryption key.
/// - Returns: JSON string of { n, j, t } payload.
func encryptAESGCM(data: String, keyBytes: Data) throws -> String {
    guard keyBytes.count == 32 else {
        throw ValidationError("key length must be 32 bytes for AES-256-GCM")
    }

    let key = SymmetricKey(data: keyBytes)
    let nonce = AES.GCM.Nonce()

    let plaintext = Data(data.utf8)
    let sealedBox = try AES.GCM.seal(plaintext, using: key, nonce: nonce)

    let payload = AESGCMPayload(
        n: sealedBox.nonce.withUnsafeBytes { Data($0).base64EncodedString() },
        j: sealedBox.ciphertext.base64EncodedString(),
        t: sealedBox.tag.base64EncodedString()
    )

    let jsonData = try JSONEncoder().encode(payload)
    return String(data: jsonData, encoding: .utf8)!
}

/// Decrypt data using AES-256-GCM.
/// - Parameters:
///   - jsonPayload: JSON string of { n, j, t } payload.
///   - keyBytes: 32-byte decryption key.
/// - Returns: Decrypted plaintext string.
func decryptAESGCM(jsonPayload: String, keyBytes: Data) throws -> String {
    guard keyBytes.count == 32 else {
        throw ValidationError("key length must be 32 bytes for AES-256-GCM")
    }

    guard let payloadData = jsonPayload.data(using: .utf8) else {
        throw T1YError(code: 400, message: "Invalid JSON payload encoding")
    }

    let payload = try JSONDecoder().decode(AESGCMPayload.self, from: payloadData)

    guard let nonceData = Data(base64Encoded: payload.n),
          let ciphertext = Data(base64Encoded: payload.j),
          let tag = Data(base64Encoded: payload.t) else {
        throw T1YError(code: 400, message: "Invalid base64 in AES-GCM payload")
    }

    let key = SymmetricKey(data: keyBytes)

    let nonce = try AES.GCM.Nonce(data: nonceData)
    let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)
    let decrypted = try AES.GCM.open(sealedBox, using: key)

    return String(data: decrypted, encoding: .utf8) ?? ""
}
