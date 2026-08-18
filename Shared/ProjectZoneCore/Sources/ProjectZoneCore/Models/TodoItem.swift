import Foundation
import SwiftData

@Model
public final class TodoItem {
    public var id: UUID
    public var title: String
    public var isCompleted: Bool
    public var createdDate: Date

    public init(title: String, isCompleted: Bool = false) {
        self.id = UUID()
        self.title = title
        self.isCompleted = isCompleted
        self.createdDate = Date()
    }
}

