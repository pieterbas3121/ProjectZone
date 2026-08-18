//
//  ProjectMomentenView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import AppKit
import SwiftData
import ProjectZoneCore
import EventKit

struct ProjectMomentenView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    @State private var showingAddMoment = false
    @State private var showingExportSuccess = false
    @State private var editingMoment: ProjectMoment?
    @State private var isImportingFromCalendar = false
    @State private var showingCalendarImportError = false
    @State private var calendarImportErrorMessage = ""
    
    var sortedMoments: [ProjectMoment] {
        project.projectMoments.sorted(by: { $0.date < $1.date })
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with Add and Export buttons
            HStack(spacing: 12) {
                // Add moment button
                Button(action: { showingAddMoment = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(.purple)
                        Text("Nieuw projectmoment toevoegen")
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.ultraThinMaterial)
                    )
                }
                .buttonStyle(.plain)
                
                // Import from Apple Calendar (same matching rule as StickyNotes)
                Button(action: {
                    Task { await importFromAppleCalendar() }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(.green)
                        Text(isImportingFromCalendar ? "Importeren..." : "Importeer uit Apple Calendar")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.green.opacity(0.1))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(.green.opacity(0.3), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .help("Zoekt events waarvan de notes token 'sticky=<tag>' bevatten. Zet de tag bij het project in 'Bewerk Project'.")
                .disabled(isImportingFromCalendar || (project.calendarTag ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                // Export to Calendar Button
                if !project.projectMoments.isEmpty {
                    Button(action: exportToCalendar) {
                        HStack(spacing: 6) {
                            Image(systemName: "calendar.badge.plus")
                                .foregroundStyle(.blue)
                            Text("Exporteer naar Outlook")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.blue.opacity(0.1))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(.blue.opacity(0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Exporteer alle projectmomenten naar een .ics bestand dat je kunt importeren in Outlook, Apple Calendar, of Google Calendar")
                }
            }
            
            // Timeline view
            if project.projectMoments.isEmpty {
                emptyState
            } else {
                TimelineView(
                    moments: sortedMoments,
                    onDelete: { moment in
                        if let index = project.projectMoments.firstIndex(where: { $0.id == moment.id }) {
                            project.projectMoments.remove(at: index)
                        }
                    },
                    onEdit: { moment in
                        editingMoment = moment
                    }
                )
            }
        }
        .padding(24)
        .sheet(isPresented: $showingAddMoment) {
            AddProjectMomentView(project: project, isPresented: $showingAddMoment)
        }
        .sheet(item: $editingMoment) { moment in
            EditProjectMomentView(moment: moment, isPresented: $editingMoment)
        }
        .alert("Export Geslaagd!", isPresented: $showingExportSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Het .ics bestand is succesvol opgeslagen. Je kunt het nu importeren in Outlook, Apple Calendar of Google Calendar.")
        }
        .alert("Calendar import fout", isPresented: $showingCalendarImportError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(calendarImportErrorMessage)
        }
    }
    
    private func exportToCalendar() {
        let icsContent = CalendarExporter.exportToICS(
            projectMoments: project.projectMoments,
            projectName: project.name
        )
        
        if let _ = CalendarExporter.saveICSFile(content: icsContent, projectName: project.name) {
            showingExportSuccess = true
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "flag.fill")
                .font(.system(size: 48))
                .foregroundStyle(.purple)
            
            Text("Geen projectmomenten")
                .font(.headline)
            
            Text("Voeg belangrijke momenten toe om het project te bewaken")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }

    @MainActor
    private func importFromAppleCalendar() async {
        let tag = (project.calendarTag ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tag.isEmpty else {
            calendarImportErrorMessage = "Geen calendar tag ingesteld. Open 'Bewerk Project' en zet een tag (die matcht met calendar event notes: sticky=<tag>)."
            showingCalendarImportError = true
            return
        }

        isImportingFromCalendar = true
        defer { isImportingFromCalendar = false }

        let service = ProjectCalendarImportService.shared
        await service.requestAccessIfNeeded()

        guard service.authorization == .fullAccess || service.authorization == .authorized else {
            calendarImportErrorMessage = service.lastError ?? "Geen toegang tot Apple Calendar. Geef ProjectZone kalender-toegang in Systeeminstellingen."
            showingCalendarImportError = true
            return
        }

        let events = await service.events(matchingTag: tag)
        if events.isEmpty {
            calendarImportErrorMessage = "Geen events gevonden voor tag '\(tag)'. Zorg dat je calendar event notes de token 'sticky=\(tag)' bevatten."
            showingCalendarImportError = true
            return
        }

        var added = 0
        for event in events {
            let alreadyExists = project.projectMoments.contains { moment in
                moment.title == event.title && abs(moment.date.timeIntervalSince(event.startDate)) < 60
            }
            guard !alreadyExists else { continue }

            let notesParts: [String] = [
                event.location.map { "Locatie: \($0)" },
                "Kalender: \(event.calendarTitle)"
            ].compactMap { $0 }

            let moment = ProjectMoment(
                date: event.startDate,
                title: event.title,
                notes: notesParts.joined(separator: "\n"),
                momentType: .meeting
            )
            project.projectMoments.append(moment)
            added += 1
        }

        do {
            try modelContext.save()
        } catch {
            calendarImportErrorMessage = "Import gelukt maar opslaan faalde: \(error.localizedDescription)"
            showingCalendarImportError = true
            return
        }

        if added == 0 {
            calendarImportErrorMessage = "Events gevonden, maar alles was al geïmporteerd (geen nieuwe projectmomenten)."
            showingCalendarImportError = true
        }
    }
}

struct TimelineView: View {
    let moments: [ProjectMoment]
    let onDelete: (ProjectMoment) -> Void
    let onEdit: (ProjectMoment) -> Void
    
    private let today = Date()
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(moments.enumerated()), id: \.element.id) { index, moment in
                    TimelineItemView(
                        moment: moment,
                        isToday: Calendar.current.isDateInToday(moment.date),
                        isPast: moment.date < today,
                        isLast: index == moments.count - 1,
                        onDelete: { onDelete(moment) },
                        onEdit: { onEdit(moment) }
                    )
                }
            }
        }
    }
}

struct TimelineItemView: View {
    let moment: ProjectMoment
    let isToday: Bool
    let isPast: Bool
    let isLast: Bool
    let onDelete: () -> Void
    let onEdit: () -> Void
    
    private var relativeDate: String {
        let calendar = Calendar.current
        let now = Date()
        
        if calendar.isDateInToday(moment.date) {
            return "Vandaag"
        } else if calendar.isDateInTomorrow(moment.date) {
            return "Morgen"
        } else if calendar.isDateInYesterday(moment.date) {
            return "Gisteren"
        } else {
            let components = calendar.dateComponents([.day], from: now, to: moment.date)
            if let days = components.day {
                if days > 0 {
                    return "Over \(days) dag\(days == 1 ? "" : "en")"
                } else {
                    return "\(-days) dag\(days == -1 ? "" : "en") geleden"
                }
            }
        }
        return ""
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Timeline track with indicator
            VStack(spacing: 0) {
                // Top line (if not first)
                Rectangle()
                    .fill(isPast ? Color.secondary.opacity(0.3) : Color.blue.opacity(0.5))
                    .frame(width: 2, height: 20)
                    .opacity(0)
                
                // Indicator dot
                ZStack {
                    Circle()
                        .fill(isToday ? Color.green : (isPast ? Color.secondary.opacity(0.3) : momentColor))
                        .frame(width: isToday ? 20 : 16, height: isToday ? 20 : 16)
                    
                    if isToday {
                        Circle()
                            .stroke(Color.green, lineWidth: 3)
                            .frame(width: 28, height: 28)
                    }
                    
                    Image(systemName: moment.momentType.icon)
                        .font(.system(size: isToday ? 10 : 8, weight: .bold))
                        .foregroundColor(.white)
                }
                
                // Bottom line
                if !isLast {
                    Rectangle()
                        .fill(isPast ? Color.secondary.opacity(0.3) : Color.blue.opacity(0.5))
                        .frame(width: 2)
                }
            }
            .frame(width: 40)
            
            // Content card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(moment.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(isPast ? .secondary : .primary)
                        
                        HStack(spacing: 8) {
                            Text(moment.date, style: .date)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if !relativeDate.isEmpty {
                                Text("•")
                                    .foregroundColor(.secondary)
                                Text(relativeDate)
                                    .font(.caption)
                                    .foregroundColor(isToday ? .green : (isPast ? .secondary : .blue))
                                    .fontWeight(isToday ? .bold : .regular)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 8) {
                        Button(action: onEdit) {
                            Image(systemName: "pencil")
                                .foregroundStyle(.blue)
                                .font(.caption)
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                if !moment.notes.isEmpty {
                    Text(moment.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                }
                
                HStack(spacing: 6) {
                    Image(systemName: moment.momentType.icon)
                        .font(.caption2)
                    Text(moment.momentType.rawValue)
                        .font(.caption)
                }
                .foregroundColor(momentColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(momentColor.opacity(0.15)))
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isToday ? Color.green.opacity(0.1) : (isPast ? Color.secondary.opacity(0.05) : Color.blue.opacity(0.05)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(isToday ? Color.green.opacity(0.3) : Color.clear, lineWidth: 2)
            )
        }
        .padding(.bottom, isLast ? 0 : 20)
        .opacity(isPast && !isToday ? 0.6 : 1.0)
    }
    
    private var momentColor: Color {
        switch moment.momentType {
        case .milestone: return .purple
        case .deadline: return .red
        case .review: return .green
        case .meeting: return .blue
        case .delivery: return .orange
        case .other: return .gray
        }
    }
}

struct ProjectMomentRowView: View {
    let moment: ProjectMoment
    let onDelete: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon with color
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(momentColor.opacity(0.2))
                
                Image(systemName: moment.momentType.icon)
                    .foregroundStyle(momentColor)
            }
            .frame(width: 40, height: 40)
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(moment.title)
                        .font(.system(size: 14, weight: .medium))
                    
                    Spacer()
                    
                    Text(moment.date, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if !moment.notes.isEmpty {
                    Text(moment.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                HStack(spacing: 6) {
                    Image(systemName: moment.momentType.icon)
                        .font(.caption2)
                    Text(moment.momentType.rawValue)
                        .font(.caption)
                }
                .foregroundColor(momentColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(Capsule().fill(momentColor.opacity(0.2)))
            }
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(.ultraThinMaterial)
        )
    }
    
    private var momentColor: Color {
        switch moment.momentType {
        case .milestone: return .purple
        case .deadline: return .red
        case .review: return .green
        case .meeting: return .blue
        case .delivery: return .orange
        case .other: return .gray
        }
    }
}

struct AddProjectMomentView: View {
    @Bindable var project: Project
    @Binding var isPresented: Bool
    
    @State private var title = ""
    @State private var notes = ""
    @State private var momentType: MomentType = .milestone
    @State private var date = Date()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Nieuw Projectmoment")
                .font(.title2.bold())
            
            Form {
                TextField("Titel", text: $title)
                
                Picker("Type", selection: $momentType) {
                    ForEach([MomentType.milestone, .deadline, .review, .meeting, .delivery, .other], id: \.self) { type in
                        HStack {
                            Image(systemName: type.icon)
                            Text(type.rawValue)
                        }
                        .tag(type)
                    }
                }
                
                DatePicker("Datum", selection: $date, displayedComponents: [.date])
                
                TextField("Notities", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
            .formStyle(.grouped)
            
            HStack(spacing: 12) {
                Button("Annuleer") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Voeg toe") {
                    addMoment()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(30)
        .frame(width: 500, height: 450)
    }
    
    private func addMoment() {
        let newMoment = ProjectMoment(
            date: date,
            title: title,
            notes: notes,
            momentType: momentType
        )
        project.projectMoments.append(newMoment)
        isPresented = false
    }
}

struct EditProjectMomentView: View {
    @Bindable var moment: ProjectMoment
    @Binding var isPresented: ProjectMoment?
    
    @State private var title: String
    @State private var notes: String
    @State private var momentType: MomentType
    @State private var date: Date
    
    init(moment: ProjectMoment, isPresented: Binding<ProjectMoment?>) {
        self.moment = moment
        self._isPresented = isPresented
        self._title = State(initialValue: moment.title)
        self._notes = State(initialValue: moment.notes)
        self._momentType = State(initialValue: moment.momentType)
        self._date = State(initialValue: moment.date)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Bewerk Projectmoment")
                .font(.title2.bold())
            
            Form {
                TextField("Titel", text: $title)
                
                Picker("Type", selection: $momentType) {
                    ForEach([MomentType.milestone, .deadline, .review, .meeting, .delivery, .other], id: \.self) { type in
                        HStack {
                            Image(systemName: type.icon)
                            Text(type.rawValue)
                        }
                        .tag(type)
                    }
                }
                
                DatePicker("Datum", selection: $date, displayedComponents: [.date])
                
                TextField("Notities", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
            .formStyle(.grouped)
            
            HStack(spacing: 12) {
                Button("Annuleer") {
                    isPresented = nil
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Opslaan") {
                    saveChanges()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(30)
        .frame(width: 500, height: 450)
    }
    
    private func saveChanges() {
        moment.title = title
        moment.notes = notes
        moment.momentType = momentType
        moment.date = date
        
        isPresented = nil
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Project.self, configurations: config)
    let project = Project(name: "Test Project")
    
    return ProjectMomentenView(project: project)
        .modelContainer(container)
}

