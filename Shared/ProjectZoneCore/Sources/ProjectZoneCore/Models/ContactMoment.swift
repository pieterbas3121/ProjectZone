import Foundation
import SwiftData

@Model
public final class ContactMoment {
    public var id: UUID
    public var date: Date
    public var title: String
    public var notes: String
    public var participants: String
    public var contactType: ContactType

    public init(date: Date = Date(), title: String, notes: String = "", participants: String = "", contactType: ContactType = .meeting) {
        self.id = UUID()
        self.date = date
        self.title = title
        self.notes = notes
        self.participants = participants
        self.contactType = contactType
    }
}

public enum ContactType: String, Codable {
    case meeting = "Meeting"
    case call = "Telefoongesprek"
    case email = "Email"
    case other = "Overig"

    public var icon: String {
        switch self {
        case .meeting: return "person.2.fill"
        case .call: return "phone.fill"
        case .email: return "envelope.fill"
        case .other: return "bubble.left.fill"
        }
    }
}

