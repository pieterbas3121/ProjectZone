import Foundation
import SwiftData
import SwiftUI

@Model
public final class Project: Identifiable {
    public var id: UUID
    public var name: String
    public var createdDate: Date
    public var aiSummary: String
    public var iconImagePath: String?
    public var sortOrder: Int
    public var isArchived: Bool

    /// Controls whether this project appears in the StickyNotes menu bar app.
    public var showInStickyNotes: Bool

    /// Optional calendar tag used to match Apple Calendar events.
    /// Matching rule (same as StickyNotes): event notes contain token `sticky=<tag>`.
    public var calendarTag: String?

    @Relationship(deleteRule: .cascade)
    public var documents: [Document]

    @Relationship(deleteRule: .cascade)
    public var todoItems: [TodoItem]

    @Relationship(deleteRule: .cascade)
    public var contactMoments: [ContactMoment]

    @Relationship(deleteRule: .cascade)
    public var projectMoments: [ProjectMoment]

    @Relationship(deleteRule: .cascade)
    public var contacts: [Contact]

    public init(
        name: String,
        aiSummary: String = "",
        iconImagePath: String? = nil,
        sortOrder: Int = 0,
        showInStickyNotes: Bool = true,
        calendarTag: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.createdDate = Date()
        self.aiSummary = aiSummary
        self.iconImagePath = iconImagePath
        self.sortOrder = sortOrder
        self.isArchived = false
        self.showInStickyNotes = showInStickyNotes
        self.calendarTag = calendarTag
        self.documents = []
        self.todoItems = []
        self.contactMoments = []
        self.projectMoments = []
        self.contacts = []
    }

    public var lastContactMoment: ContactMoment? {
        do {
            return contactMoments.sorted { $0.date > $1.date }.first
        } catch {
            print("Error accessing contactMoments: \(error)")
            return nil
        }
    }

    public var daysSinceLastContact: Int? {
        guard let lastContact = lastContactMoment else { return nil }
        let calendar = Calendar.current
        let today = Date()
        let components = calendar.dateComponents([.day], from: lastContact.date, to: today)
        return components.day
    }

    public var lastContactColor: Color {
        guard let days = daysSinceLastContact else { return .secondary }
        if days < 7 {
            return .green
        } else if days <= 14 {
            return .orange
        } else {
            return .red
        }
    }

    public static func generateMockSummary() -> String {
        let summaries = [
            "Project loopt op schema. Laatste documenten zijn toegevoegd en team is actief bezig.",
            "Goede voortgang. 3 van 5 taken afgerond. Volgende meeting gepland voor volgende week.",
            "Aandacht nodig. Enkele deadlines naderen en er zijn nog openstaande actiepunten.",
            "Uitstekende status. Alle mijlpalen gehaald en stakeholders zijn tevreden.",
            "In voorbereiding. Documenten worden verzameld en eerste taken zijn opgezet."
        ]
        return summaries.randomElement() ?? summaries[0]
    }

    public func generateIntelligentSummary() -> String {
        var summaryComponents: [String] = []

        do {
            let totalMoments = projectMoments.count
            let completedMoments = projectMoments.filter { $0.date < Date() }.count
            let upcomingMoments = projectMoments.filter { $0.date >= Date() }.count

            if totalMoments > 0 {
                summaryComponents.append("Projectmomenten: \(completedMoments) van \(totalMoments) voltooid")

                let upcomingDeadlines = projectMoments.filter {
                    $0.momentType == .deadline && $0.date >= Date()
                }.sorted { $0.date < $1.date }

                if let nextDeadline = upcomingDeadlines.first {
                    let daysUntilDeadline = Calendar.current.dateComponents([.day], from: Date(), to: nextDeadline.date).day ?? 0
                    if daysUntilDeadline <= 7 {
                        summaryComponents.append("⚠️ Deadline '\(nextDeadline.title)' over \(daysUntilDeadline) dag\(daysUntilDeadline == 1 ? "" : "en")")
                    } else {
                        summaryComponents.append("📅 Volgende deadline: '\(nextDeadline.title)' over \(daysUntilDeadline) dagen")
                    }
                }

                if upcomingMoments > 0 {
                    let nextMoments = projectMoments
                        .filter { $0.date >= Date() }
                        .sorted { $0.date < $1.date }
                        .prefix(3)
                    let nextMomentTitles = nextMoments.map { $0.title }
                    if !nextMomentTitles.isEmpty {
                        summaryComponents.append("Aankomende momenten: \(nextMomentTitles.joined(separator: ", "))")
                    }
                }
            }

            let totalTodos = todoItems.count
            let completedTodos = todoItems.filter { $0.isCompleted }.count
            if totalTodos > 0 {
                summaryComponents.append("Taken: \(completedTodos) van \(totalTodos) afgerond")
            }

            let totalContacts = contactMoments.count
            let recentContacts = contactMoments.filter {
                Calendar.current.dateComponents([.day], from: $0.date, to: Date()).day ?? 0 <= 7
            }.count
            if totalContacts > 0 {
                summaryComponents.append("Contactmomenten: \(totalContacts) totaal, \(recentContacts) afgelopen week")
            }

            let totalDocuments = documents.count
            if totalDocuments > 0 {
                summaryComponents.append("Documenten: \(totalDocuments) beschikbaar")
            }
        } catch {
            print("Error accessing relationships in generateIntelligentSummary: \(error)")
            return "Er is een fout opgetreden bij het laden van projectgegevens."
        }

        if summaryComponents.isEmpty {
            return "Geen specifieke data beschikbaar. Voeg projectmomenten, taken en contactmomenten toe voor een gedetailleerde samenvatting."
        }
        return summaryComponents.joined(separator: ". ")
    }
}

