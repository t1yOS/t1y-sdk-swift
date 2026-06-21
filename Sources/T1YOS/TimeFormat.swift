import Foundation

/// Format a UTC date string to local time using the given format template.
///
/// Format tokens:
///   YYYY - 4-digit year
///   MM   - 2-digit month (01-12)
///   DD   - 2-digit day (01-31)
///   HH   - 2-digit hour (00-23)
///   mm   - 2-digit minute (00-59)
///   ss   - 2-digit second (00-59)
func formatLocalTime(_ utcString: String, format: String) -> String {
    // Try ISO 8601 parsing first
    let isoFormatter = ISO8601DateFormatter()
    isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

    var date: Date?
    date = isoFormatter.date(from: utcString)

    if date == nil {
        isoFormatter.formatOptions = [.withInternetDateTime]
        date = isoFormatter.date(from: utcString)
    }

    if date == nil {
        // Try common date formats
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd",
        ]
        let fallbackFormatter = DateFormatter()
        fallbackFormatter.locale = Locale(identifier: "en_US_POSIX")
        fallbackFormatter.timeZone = TimeZone(abbreviation: "UTC")

        for fmt in formats {
            fallbackFormatter.dateFormat = fmt
            if let d = fallbackFormatter.date(from: utcString) {
                date = d
                break
            }
        }
    }

    guard let validDate = date else {
        return utcString
    }

    let cal = Calendar.current
    let components = cal.dateComponents(
        [.year, .month, .day, .hour, .minute, .second],
        from: validDate
    )

    let pad: (Int) -> String = { String(format: "%02d", $0) }

    return format
        .replacingOccurrences(of: "YYYY", with: String(components.year ?? 0))
        .replacingOccurrences(of: "MM", with: pad(components.month ?? 1))
        .replacingOccurrences(of: "DD", with: pad(components.day ?? 1))
        .replacingOccurrences(of: "HH", with: pad(components.hour ?? 0))
        .replacingOccurrences(of: "mm", with: pad(components.minute ?? 0))
        .replacingOccurrences(of: "ss", with: pad(components.second ?? 0))
}

/// Recursively convert all `createdAt` and `updatedAt` fields in a data structure
/// from UTC strings to local time formatted strings.
///
/// - Parameters:
///   - data: The data to format.
///   - format: Time format string (default: "YYYY-MM-DD HH:mm:ss").
/// - Returns: Data with timestamps converted to local time.
func formatTimestampsToLocal(_ data: Any?, format: String = Constants.defaultTimeFormat) -> Any? {
    func traverse(_ value: Any?) -> Any? {
        if let array = value as? [Any] {
            return array.map { traverse($0) as Any }
        }
        if let dict = value as? [String: Any] {
            var result: [String: Any] = [:]
            for (key, val) in dict {
                if key == "createdAt" || key == "updatedAt" {
                    if let timeStr = val as? String {
                        result[key] = formatLocalTime(timeStr, format: format)
                    } else {
                        result[key] = traverse(val)
                    }
                } else {
                    result[key] = traverse(val)
                }
            }
            return result
        }
        return value
    }

    return traverse(data)
}
