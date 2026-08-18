//
//  ContactsView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore
import AppKit
import UniformTypeIdentifiers

struct ContactsView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    
    @State private var showingAddContact = false
    @State private var selectedContact: Contact?
    @State private var showingEditContact = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Add contact button
            Button(action: { showingAddContact = true }) {
                HStack {
                    Image(systemName: "person.badge.plus.fill")
                        .foregroundStyle(.green)
                    Text("Nieuwe contactpersoon toevoegen")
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
            
            // Contacts grid
            if project.contacts.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 16),
                        GridItem(.flexible(), spacing: 16)
                    ], spacing: 16) {
                        ForEach(project.contacts.sorted(by: { $0.fullName < $1.fullName }), id: \.id) { contact in
                            ContactCardView(
                                contact: contact,
                                onEdit: {
                                    selectedContact = contact
                                    showingEditContact = true
                                },
                                onDelete: {
                                    if let index = project.contacts.firstIndex(where: { $0.id == contact.id }) {
                                        project.contacts.remove(at: index)
                                        try? modelContext.save()
                                    }
                                }
                            )
                        }
                    }
                }
            }
        }
        .padding(24)
        .sheet(isPresented: $showingAddContact) {
            AddContactView(project: project, isPresented: $showingAddContact)
        }
        .sheet(isPresented: $showingEditContact) {
            if let contact = selectedContact {
                EditContactView(contact: contact, isPresented: $showingEditContact)
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            
            Text("Geen contactpersonen")
                .font(.headline)
            
            Text("Voeg contactpersonen toe om emails en documenten uit Outlook op te halen")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

// MARK: - Contact Card

struct ContactCardView: View {
    let contact: Contact
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                // Photo
                if let photoPath = contact.photoPath, !photoPath.isEmpty,
                   let image = NSImage(contentsOfFile: photoPath) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 60, height: 60)
                        .clipShape(Circle())
                } else {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.2))
                            .frame(width: 60, height: 60)
                        
                        Text(contact.fullName.prefix(1).uppercased())
                            .font(.title.bold())
                            .foregroundStyle(.blue)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(contact.fullName)
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1)
                    
                    if !contact.email.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "envelope.fill")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(contact.email)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    
                    if !contact.phone.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "phone.fill")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(contact.phone)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                
                Spacer()
            }
            
            if !contact.notes.isEmpty {
                Text(contact.notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            // Actions
            HStack(spacing: 8) {
                Button(action: onEdit) {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                        Text("Bewerk")
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
                
                Button(action: { showingDeleteConfirmation = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                        Text("Verwijder")
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.quaternary, lineWidth: 1)
        )
        .alert("Contactpersoon verwijderen?", isPresented: $showingDeleteConfirmation) {
            Button("Annuleer", role: .cancel) { }
            Button("Verwijder", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("Weet je zeker dat je \(contact.fullName) wilt verwijderen? Deze actie kan niet ongedaan worden gemaakt.")
        }
    }
}

// MARK: - Add Contact View

struct AddContactView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    @Binding var isPresented: Bool
    
    @State private var fullName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var notes = ""
    @State private var photoPath: String?
    @State private var showingImagePicker = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Nieuwe Contactpersoon")
                .font(.title2.bold())
            
            ScrollView {
                VStack(spacing: 16) {
                    // Photo picker
                    Button(action: { showingImagePicker = true }) {
                        if let photoPath = photoPath, !photoPath.isEmpty,
                           let image = NSImage(contentsOfFile: photoPath) {
                            Image(nsImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                        } else {
                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.2))
                                    .frame(width: 100, height: 100)
                                
                                VStack(spacing: 4) {
                                    Image(systemName: "person.crop.circle.badge.plus")
                                        .font(.system(size: 32))
                                        .foregroundStyle(.blue)
                                    Text("Foto toevoegen")
                                        .font(.caption)
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    
                    Form {
                        TextField("Volledige naam *", text: $fullName)
                        TextField("Email *", text: $email)
                        TextField("Telefoon", text: $phone)
                        TextField("Notities", text: $notes, axis: .vertical)
                            .lineLimit(3...5)
                    }
                    .formStyle(.grouped)
                }
            }
            
            HStack(spacing: 12) {
                Button("Annuleer") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Voeg toe") {
                    addContact()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(fullName.trimmingCharacters(in: .whitespaces).isEmpty ||
                         email.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(30)
        .frame(width: 500, height: 550)
        .fixedSize()
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    let gotAccess = url.startAccessingSecurityScopedResource()
                    defer {
                        if gotAccess {
                            url.stopAccessingSecurityScopedResource()
                        }
                    }
                    
                    // Save image to project directory
                    if let projectDir = AppSettings.shared.getProjectDirectory(for: project.name) {
                        let fileName = "contact_\(UUID().uuidString).jpg"
                        let destinationURL = projectDir.appendingPathComponent(fileName)
                        
                        if let image = NSImage(contentsOf: url),
                           let tiffData = image.tiffRepresentation,
                           let bitmapImage = NSBitmapImageRep(data: tiffData),
                           let jpegData = bitmapImage.representation(using: .jpeg, properties: [:]) {
                            try? jpegData.write(to: destinationURL)
                            photoPath = destinationURL.path
                        }
                    }
                }
            case .failure(let error):
                print("Error selecting image: \(error)")
            }
        }
    }
    
    private func addContact() {
        let contact = Contact(
            fullName: fullName,
            email: email,
            phone: phone,
            photoPath: photoPath,
            notes: notes
        )
        project.contacts.append(contact)
        try? modelContext.save()
        isPresented = false
    }
}

// MARK: - Edit Contact View

struct EditContactView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var contact: Contact
    @Binding var isPresented: Bool
    
    @State private var showingImagePicker = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Contactpersoon Bewerken")
                .font(.title2.bold())
            
            ScrollView {
                VStack(spacing: 16) {
                    // Photo picker
                    Button(action: { showingImagePicker = true }) {
                        if let photoPath = contact.photoPath, !photoPath.isEmpty,
                           let image = NSImage(contentsOfFile: photoPath) {
                            Image(nsImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                        } else {
                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.2))
                                    .frame(width: 100, height: 100)
                                
                                VStack(spacing: 4) {
                                    Image(systemName: "person.crop.circle.badge.plus")
                                        .font(.system(size: 32))
                                        .foregroundStyle(.blue)
                                    Text("Foto wijzigen")
                                        .font(.caption)
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    
                    Form {
                        TextField("Volledige naam *", text: $contact.fullName)
                        TextField("Email *", text: $contact.email)
                        TextField("Telefoon", text: $contact.phone)
                        TextField("Notities", text: $contact.notes, axis: .vertical)
                            .lineLimit(3...5)
                    }
                    .formStyle(.grouped)
                }
            }
            
            HStack(spacing: 12) {
                Button("Annuleer") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Opslaan") {
                    try? modelContext.save()
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(contact.fullName.trimmingCharacters(in: .whitespaces).isEmpty ||
                         contact.email.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(30)
        .frame(width: 500, height: 550)
        .fixedSize()
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    let gotAccess = url.startAccessingSecurityScopedResource()
                    defer {
                        if gotAccess {
                            url.stopAccessingSecurityScopedResource()
                        }
                    }
                    
                    // Save image to project directory
                    if let project = contact.project,
                       let projectDir = AppSettings.shared.getProjectDirectory(for: project.name) {
                        let fileName = "contact_\(UUID().uuidString).jpg"
                        let destinationURL = projectDir.appendingPathComponent(fileName)
                        
                        if let image = NSImage(contentsOf: url),
                           let tiffData = image.tiffRepresentation,
                           let bitmapImage = NSBitmapImageRep(data: tiffData),
                           let jpegData = bitmapImage.representation(using: .jpeg, properties: [:]) {
                            try? jpegData.write(to: destinationURL)
                            contact.photoPath = destinationURL.path
                            try? modelContext.save()
                        }
                    }
                }
            case .failure(let error):
                print("Error selecting image: \(error)")
            }
        }
    }
}

#Preview {
    ContactsView(project: Project(name: "Test Project"))
}

