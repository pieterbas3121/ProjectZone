//
//  ContactMomentenView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore

struct ContactMomentenView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    @Query private var allPendingImports: [PendingImport]
    
    @State private var showingAddContact = false
    @State private var showingImportReview = false
    @State private var isFetching = false
    @State private var fetchError: String?
    @State private var showingError = false
    @State private var showingDemoModeAlert = false
    @State private var editingContact: ContactMoment?
    
    var pendingImportsCount: Int {
        allPendingImports.filter { 
            $0.project?.id == project.id && !$0.isApproved && !$0.isRejected
        }.count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Action buttons
            HStack(spacing: 12) {
                // Add contact button
                Button(action: { showingAddContact = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(.blue)
                        Text("Nieuw contactmoment toevoegen")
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
                
                // Import from Outlook button
                Button(action: { fetchFromOutlook() }) {
                    HStack(spacing: 6) {
                        if isFetching {
                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(width: 16, height: 16)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundStyle(.purple)
                        }
                        
                        if pendingImportsCount > 0 {
                            ZStack(alignment: .topTrailing) {
                                Text("Outlook")
                                    .font(.system(size: 14, weight: .medium))
                                
                                Text("\(pendingImportsCount)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(4)
                                    .background(Circle().fill(.red))
                                    .offset(x: 10, y: -8)
                            }
                        } else {
                            Text("Outlook")
                                .font(.system(size: 14, weight: .medium))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.purple.opacity(0.1))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(.purple.opacity(0.3), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isFetching)
                .help("Ophalen contactmomenten en documenten uit Outlook")
            }
            
            // Contacts list
            if project.contactMoments.isEmpty {
                emptyState
            } else {
                ForEach(project.contactMoments.sorted(by: { $0.date > $1.date }), id: \.id) { contact in
                    ContactRowView(contact: contact, onDelete: {
                        if let index = project.contactMoments.firstIndex(where: { $0.id == contact.id }) {
                            project.contactMoments.remove(at: index)
                        }
                    }, onEdit: {
                        editingContact = contact
                    })
                }
            }
        }
        .padding(24)
        .sheet(isPresented: $showingAddContact) {
            AddContactMomentView(project: project, isPresented: $showingAddContact)
        }
        .sheet(isPresented: $showingImportReview) {
            ImportReviewView(project: project)
        }
        .sheet(item: $editingContact) { contact in
            EditContactMomentView(contact: contact, isPresented: $editingContact)
        }
        .alert("Fout bij ophalen", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(fetchError ?? "Onbekende fout")
        }
        .alert("Geen emails gevonden", isPresented: $showingDemoModeAlert) {
            Button("Annuleer", role: .cancel) { }
            Button("Demo Mode") {
                createDemoEmails()
            }
        } message: {
            Text("Er zijn geen emails gevonden voor deze contactpersonen. Wil je de demo mode proberen om de functionaliteit te testen?")
        }
        .onChange(of: pendingImportsCount) { oldValue, newValue in
            // Automatically show review sheet when new imports arrive
            if newValue > 0 && oldValue == 0 {
                showingImportReview = true
            }
        }
    }
    
    private func fetchFromOutlook() {
        isFetching = true
        
        Task {
            do {
                // Check if Outlook is available with detailed status
                let status = OutlookIntegration.shared.getOutlookStatus()
                guard status.available else {
                    await MainActor.run {
                        fetchError = status.message
                        showingError = true
                        isFetching = false
                    }
                    return
                }
                
                // Get all contact emails from project's contact persons
                let contactEmails = project.contacts.compactMap { contact in
                    contact.email.isEmpty ? nil : contact.email
                }.filter { !$0.isEmpty }
                
                guard !contactEmails.isEmpty else {
                    await MainActor.run {
                        fetchError = "Geen contactpersonen gevonden. Voeg eerst contactpersonen toe aan het project (in de Contactpersonen sectie)."
                        showingError = true
                        isFetching = false
                    }
                    return
                }
                
                // Check if we have any emails at all
                let testEmails = try await OutlookIntegration.shared.fetchEmails(forContactEmails: contactEmails, limit: 1)
                if testEmails.isEmpty {
                    // Show demo mode option
                    await MainActor.run {
                        showingDemoModeAlert = true
                        isFetching = false
                    }
                    return
                }
                
                // Fetch emails from Outlook
                let emails = try await OutlookIntegration.shared.fetchEmails(forContactEmails: contactEmails)
                
                // Process each email
                for email in emails {
                    // Check if we already have this email
                    let existingImport = allPendingImports.first { $0.outlookEmailID == email.id }
                    if existingImport == nil {
                        // Create pending import for email
                        let pendingEmail = PendingImport.fromEmail(email, project: project)
                        await MainActor.run {
                            modelContext.insert(pendingEmail)
                        }
                        
                        // Fetch and create pending imports for attachments
                        let attachments = try await OutlookIntegration.shared.fetchAttachments(forEmailID: email.id)
                        
                        for attachment in attachments {
                            // Save attachment to temp location
                            let tempDir = FileManager.default.temporaryDirectory
                            let tempPath = tempDir.appendingPathComponent(attachment.name)
                            
                            try await OutlookIntegration.shared.saveAttachment(
                                emailID: email.id,
                                attachmentName: attachment.name,
                                to: tempPath
                            )
                            
                            // Create pending import for attachment
                            var attachmentWithPath = attachment
                            attachmentWithPath = OutlookAttachment(
                                id: attachment.id,
                                name: attachment.name,
                                size: attachment.size,
                                tempPath: tempPath.path
                            )
                            
                            let pendingAttachment = PendingImport.fromAttachment(attachmentWithPath, email: email, project: project)
                            await MainActor.run {
                                modelContext.insert(pendingAttachment)
                            }
                        }
                    }
                }
                
                await MainActor.run {
                    try? modelContext.save()
                    isFetching = false
                    
                    // Show review sheet
                    if pendingImportsCount > 0 {
                        showingImportReview = true
                    }
                }
                
            } catch {
                await MainActor.run {
                    fetchError = error.localizedDescription
                    showingError = true
                    isFetching = false
                }
            }
        }
    }
    
    private func createDemoEmails() {
        // Create demo emails for testing
        let demoEmails = [
            ("Project Update", "Status update van het project. Alles loopt volgens planning."),
            ("Meeting Request", "Kunnen we volgende week een meeting plannen om de voortgang te bespreken?"),
            ("Document Review", "Hierbij de laatste versie van het document voor review."),
            ("Budget Approval", "Goedkeuring van het budget voor Q4 is binnen."),
            ("Timeline Change", "Er is een kleine wijziging in de timeline. Zie bijlage voor details.")
        ]
        
        for (index, (subject, body)) in demoEmails.enumerated() {
            let demoEmail = PendingImport(
                type: .contactMoment,
                emailSubject: subject,
                emailSender: project.contacts.first?.fullName ?? "Demo Contact",
                emailSenderEmail: project.contacts.first?.email ?? "demo@example.com",
                emailReceivedDate: Calendar.current.date(byAdding: .day, value: -index, to: Date()) ?? Date(),
                emailBody: body,
                project: project
            )
            modelContext.insert(demoEmail)
        }
        
        try? modelContext.save()
        showingImportReview = true
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            
            Text("Geen contactmomenten")
                .font(.headline)
            
            Text("Voeg een contactmoment toe om te beginnen")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

struct ContactRowView: View {
    let contact: ContactMoment
    let onDelete: () -> Void
    let onEdit: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.blue.opacity(0.2))
                
                Image(systemName: contact.contactType.icon)
                    .foregroundStyle(.blue)
            }
            .frame(width: 40, height: 40)
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(contact.title)
                        .font(.system(size: 14, weight: .medium))
                    
                    Spacer()
                    
                    Text(contact.date, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if !contact.participants.isEmpty {
                    Text("Met: \(contact.participants)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if !contact.notes.isEmpty {
                    Text(contact.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Text(contact.contactType.rawValue)
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(.blue.opacity(0.2)))
            }
            
            HStack(spacing: 8) {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
                
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(.ultraThinMaterial)
        )
    }
}

struct AddContactMomentView: View {
    @Bindable var project: Project
    @Binding var isPresented: Bool
    
    @State private var title = ""
    @State private var notes = ""
    @State private var participants = ""
    @State private var contactType: ContactType = .meeting
    @State private var date = Date()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Nieuw Contactmoment")
                .font(.title2.bold())
            
            Form {
                TextField("Titel", text: $title)
                
                Picker("Type", selection: $contactType) {
                    ForEach([ContactType.meeting, .call, .email, .other], id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                
                DatePicker("Datum", selection: $date, displayedComponents: [.date, .hourAndMinute])
                
                TextField("Deelnemers", text: $participants)
                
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
                    addContact()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(30)
        .frame(width: 500, height: 450)
    }
    
    private func addContact() {
        let newContact = ContactMoment(
            date: date,
            title: title,
            notes: notes,
            participants: participants,
            contactType: contactType
        )
        project.contactMoments.append(newContact)
        isPresented = false
    }
}

struct EditContactMomentView: View {
    @Bindable var contact: ContactMoment
    @Binding var isPresented: ContactMoment?
    
    @State private var title: String
    @State private var notes: String
    @State private var participants: String
    @State private var contactType: ContactType
    @State private var date: Date
    
    init(contact: ContactMoment, isPresented: Binding<ContactMoment?>) {
        self.contact = contact
        self._isPresented = isPresented
        self._title = State(initialValue: contact.title)
        self._notes = State(initialValue: contact.notes)
        self._participants = State(initialValue: contact.participants)
        self._contactType = State(initialValue: contact.contactType)
        self._date = State(initialValue: contact.date)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Bewerk Contactmoment")
                .font(.title2.bold())
            
            Form {
                TextField("Titel", text: $title)
                
                Picker("Type", selection: $contactType) {
                    ForEach([ContactType.meeting, .call, .email, .other], id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                
                DatePicker("Datum", selection: $date, displayedComponents: [.date, .hourAndMinute])
                
                TextField("Deelnemers", text: $participants)
                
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
        contact.title = title
        contact.notes = notes
        contact.participants = participants
        contact.contactType = contactType
        contact.date = date
        
        isPresented = nil
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Project.self, configurations: config)
    let project = Project(name: "Test Project")
    
    return ContactMomentenView(project: project)
        .modelContainer(container)
}

