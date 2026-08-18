import Foundation
import SwiftData

@Model
public final class ProjectMoment {
    public var id: UUID
    public var date: Date
    public var title: String
    public var notes: String
    public var momentType: MomentType

    public init(date: Date = Date(), title: String, notes: String = "", momentType: MomentType = .milestone) {
        self.id = UUID()
        self.date = date
        self.title = title
        self.notes = notes
        self.momentType = momentType
    }
}

public enum MomentType: String, Codable {
    case milestone = "Mijlpaal"
    case deadline = "Deadline"
    case review = "Review"
    case meeting = "Belangrijke Meeting"
    case delivery = "Oplevering"
    case other = "Overig"

    public var icon: String {
        switch self {
        case .milestone: return "flag.fill"
        case .deadline: return "clock.fill"
        case .review: return "checkmark.seal.fill"
        case .meeting: return "calendar"
        case .delivery: return "shippingbox.fill"
        case .other: return "star.fill"
        }
    }

    public var color: String {
        switch self {
        case .milestone: return "purple"
        case .deadline: return "red"
        case .review: return "green"
        case .meeting: return "blue"
        case .delivery: return "orange"
        case .other: return "gray"
        }
    }
}

