// Services/CSVExportService.swift
import Foundation

struct CSVExportService {

    /// Export Items to a CSV-formatted string.
    /// Callers write this to a temp file and present a share sheet.
    static func csvString(from items: [Item]) -> String {
        var lines = ["id,title,notes,createdAt,updatedAt"]

        let formatter = ISO8601DateFormatter()

        for item in items {
            let id        = item.id.uuidString
            let title     = csvEscape(item.title)
            let notes     = csvEscape(item.notes)
            let created   = formatter.string(from: item.createdAt)
            let updated   = formatter.string(from: item.updatedAt)
            lines.append("\(id),\(title),\(notes),\(created),\(updated)")
        }

        return lines.joined(separator: "\n")
    }

    /// Writes CSV to a temporary file and returns its URL for sharing.
    static func temporaryCSVFile(from items: [Item]) throws -> URL {
        let csv      = csvString(from: items)
        let filename = "export-\(Date().ISO8601Format()).csv"
        let url      = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // Escape double quotes and wrap fields containing commas or newlines.
    private static func csvEscape(_ field: String) -> String {
        let escaped = field.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\n") || escaped.contains("\"") {
            return "\"\(escaped)\""
        }
        return escaped
    }
}
