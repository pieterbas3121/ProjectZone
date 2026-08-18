import Foundation
import Combine
import EventKit
import OSLog

@MainActor
final class ProjectCalendarImportService: ObservableObject {
    static let shared = ProjectCalendarImportService()

    @Published private(set) var authorization: EKAuthorizationStatus
    @Published private(set) var lastError: String?

    private let store = EKEventStore()
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "ProjectZone", category: "ProjectCalendarImport")

    private init() {
        self.authorization = EKEventStore.authorizationStatus(for: .event)
    }

    func refreshAuthorization() {
        authorization = EKEventStore.authorizationStatus(for: .event)
    }

    func requestAccessIfNeeded() async {
        refreshAuthorization()
        guard authorization == .notDetermined else { return }

        do {
            if #available(macOS 14.0, *) {
                _ = try await store.requestFullAccessToEvents()
            } else {
                _ = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Bool, Error>) in
                    store.requestAccess(to: .event) { ok, err in
                        if let err { cont.resume(throwing: err) }
                        else { cont.resume(returning: ok) }
                    }
                }
            }
            lastError = nil
        } catch {
            let ns = error as NSError
            lastError = "\(ns.domain) \(ns.code): \(ns.localizedDescription)"
            log.error("Calendar access error: \(self.lastError ?? "unknown", privacy: .public)")
        }

        refreshAuthorization()
    }

    struct MatchedEvent: Equatable {
        let title: String
        let startDate: Date
        let endDate: Date
        let location: String?
        let calendarTitle: String
    }

    func events(matchingTag tag: String) async -> [MatchedEvent] {
        let tagKey = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !tagKey.isEmpty else { return [] }

        refreshAuthorization()
        guard authorization == .fullAccess || authorization == .authorized else { return [] }

        let now = Date()
        let end = Calendar.current.date(byAdding: .day, value: 120, to: now) ?? now.addingTimeInterval(60 * 60 * 24 * 120)
        let predicate = store.predicateForEvents(withStart: now, end: end, calendars: nil)
        let events = store.events(matching: predicate)

        let noteToken = "sticky=\(tagKey)"
        let matches = events
            .filter { !$0.isAllDay }
            .sorted(by: { $0.startDate < $1.startDate })
            .filter { event in
                let notes = (event.notes ?? "").lowercased()
                guard !notes.isEmpty else { return false }
                let tokens = notes
                    .split(whereSeparator: { ch in
                        !(ch.isLetter || ch.isNumber || ch == "=")
                    })
                    .map { $0.lowercased() }
                return tokens.contains(noteToken)
            }
            .map {
                MatchedEvent(
                    title: $0.title,
                    startDate: $0.startDate,
                    endDate: $0.endDate,
                    location: $0.location,
                    calendarTitle: $0.calendar.title
                )
            }

        return matches
    }
}

