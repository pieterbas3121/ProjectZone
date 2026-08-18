import Foundation
import SwiftData

@Model
public final class Contact {
    public var id: UUID
    public var fullName: String
    public var email: String
    public var phone: String
    public var photoPath: String?
    public var notes: String
    public var createdDate: Date

    // Relationship to project
    public var project: Project?

    public init(
        fullName: String,
        email: String,
        phone: String = "",
        photoPath: String? = nil,
        notes: String = ""
    ) {
        self.id = UUID()
        self.fullName = fullName
        self.email = email
        self.phone = phone
        self.photoPath = photoPath
        self.notes = notes
        self.createdDate = Date()
    }
}

