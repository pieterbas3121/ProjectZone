import Foundation
import SwiftData

@Model
public final class Document {
    public var id: UUID
    public var name: String
    public var fileURL: URL
    public var addedDate: Date
    public var category: DocumentCategory
    public var fileType: String

    public init(name: String, fileURL: URL, category: DocumentCategory = .document) {
        self.id = UUID()
        self.name = name
        self.fileURL = fileURL
        self.addedDate = Date()
        self.category = category
        self.fileType = fileURL.pathExtension
    }

    public var icon: String {
        switch category {
        case .document:
            switch fileType.lowercased() {
            case "pdf": return "doc.fill"
            case "doc", "docx": return "doc.text.fill"
            case "txt", "md": return "doc.plaintext.fill"
            default: return "doc.fill"
            }
        case .link:
            return "link"
        case .email:
            return "envelope.fill"
        case .other:
            return "doc.fill"
        }
    }
}

public enum DocumentCategory: String, Codable {
    case document = "Document"
    case link = "Link"
    case email = "Email"
    case other = "Overig"
}

