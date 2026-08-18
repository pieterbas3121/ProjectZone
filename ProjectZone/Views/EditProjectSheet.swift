//
//  EditProjectSheet.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore
import UniformTypeIdentifiers

struct EditProjectSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    
    @State private var projectName: String
    @State private var calendarTag: String
    @State private var selectedImage: NSImage?
    @State private var showingImagePicker = false
    @State private var hasChangedImage = false
    
    init(project: Project) {
        self.project = project
        self._projectName = State(initialValue: project.name)
        self._calendarTag = State(initialValue: project.calendarTag ?? "")
        
        // Load existing icon if available
        if let iconPath = project.iconImagePath,
           let image = AppSettings.shared.loadProjectIcon(iconPath: iconPath) {
            self._selectedImage = State(initialValue: image)
        }
    }
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Bewerk Project")
                .font(.title2.bold())
            
            // Image picker
            VStack(spacing: 12) {
                if let image = selectedImage {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 100, height: 100)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.blue.opacity(0.3), lineWidth: 2)
                        )
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.secondary.opacity(0.2))
                            .frame(width: 100, height: 100)
                        
                        Image(systemName: "photo")
                            .font(.system(size: 32))
                            .foregroundStyle(.secondary)
                    }
                }
                
                HStack(spacing: 12) {
                    Button(action: { showingImagePicker = true }) {
                        Label(
                            selectedImage == nil ? "Kies Project Icoon" : "Wijzig Icoon",
                            systemImage: "photo.badge.plus"
                        )
                    }
                    .buttonStyle(.bordered)
                    
                    if selectedImage != nil {
                        Button(action: {
                            selectedImage = nil
                            hasChangedImage = true
                        }) {
                            Label("Verwijder", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }
                }
            }
            
            // Name field
            TextField("Projectnaam", text: $projectName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 300)

            TextField("Calendar tag (sticky=...)", text: $calendarTag)
                .textFieldStyle(.roundedBorder)
                .frame(width: 300)
                .help("Projectmomenten import: events met notes token 'sticky=<tag>' matchen deze projecttag.")

            Toggle("Toon in StickyNotes", isOn: $project.showInStickyNotes)
                .frame(width: 300, alignment: .leading)
            
            // Buttons
            HStack(spacing: 12) {
                Button("Annuleer") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Bewaar") {
                    saveChanges()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(projectName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(40)
        .frame(minWidth: 450, idealWidth: 450, maxWidth: 450, minHeight: 400, idealHeight: 400, maxHeight: 400)
        .fixedSize()
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    // Request access to security-scoped resource
                    let gotAccess = url.startAccessingSecurityScopedResource()
                    defer {
                        if gotAccess {
                            url.stopAccessingSecurityScopedResource()
                        }
                    }
                    
                    // Load the image
                    if let image = NSImage(contentsOf: url) {
                        selectedImage = image
                        hasChangedImage = true
                    }
                }
            case .failure(let error):
                print("Error selecting image: \(error)")
            }
        }
    }
    
    private func saveChanges() {
        let trimmedName = projectName.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }
        
        print("💾 Saving changes for project: \(project.name)")
        
        let oldName = project.name
        let nameChanged = oldName != trimmedName
        
        // Handle directory rename if name changed
        if nameChanged {
            print("🔄 Project name changed from '\(oldName)' to '\(trimmedName)', moving directory...")
            
            guard let baseDir = AppSettings.shared.baseProjectDirectory else {
                print("❌ Could not get base directory")
                return
            }
            
            let oldSafeName = AppSettings.sanitizeFileName(oldName)
            let newSafeName = AppSettings.sanitizeFileName(trimmedName)
            let oldProjectDir = baseDir.appendingPathComponent(oldSafeName)
            let newProjectDir = baseDir.appendingPathComponent(newSafeName)
            
            // Check if old directory exists
            if FileManager.default.fileExists(atPath: oldProjectDir.path) {
                // Check if new directory already exists
                if FileManager.default.fileExists(atPath: newProjectDir.path) {
                    print("⚠️ New directory already exists, skipping rename")
                } else {
                    do {
                        // Move the directory
                        try FileManager.default.moveItem(at: oldProjectDir, to: newProjectDir)
                        print("✅ Directory renamed from '\(oldSafeName)' to '\(newSafeName)'")
                    } catch {
                        print("❌ Failed to rename directory: \(error)")
                        // Continue anyway - icon will be saved to new location
                    }
                }
            }
        }
        
        // Update project name
        project.name = trimmedName
        print("📝 Updated project name to: \(trimmedName)")

        let trimmedTag = calendarTag.trimmingCharacters(in: .whitespacesAndNewlines)
        project.calendarTag = trimmedTag.isEmpty ? nil : trimmedTag
        
        // Update icon if changed
        if hasChangedImage {
            print("🖼️ Icon has been changed, updating...")
            
            if let image = selectedImage {
                // Save new icon - use new name for directory
                guard let projectDir = AppSettings.shared.getProjectDirectory(for: trimmedName) else {
                    print("❌ Could not get project directory for: \(trimmedName)")
                    return
                }
                
                // Create directory if it doesn't exist
                if !FileManager.default.fileExists(atPath: projectDir.path) {
                    do {
                        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)
                        print("📁 Created project directory: \(projectDir.path)")
                    } catch {
                        print("❌ Failed to create project directory: \(error)")
                        return
                    }
                }
                
                let iconURL = projectDir.appendingPathComponent("icon.png")
                print("💾 Saving icon to: \(iconURL.path)")
                
                if let tiffData = image.tiffRepresentation,
                   let bitmapImage = NSBitmapImageRep(data: tiffData),
                   let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                    do {
                        try pngData.write(to: iconURL)
                        // Store relative path for better portability
                        project.iconImagePath = "icon.png"
                        print("✅ Icon saved successfully, path set to: icon.png")
                    } catch {
                        print("❌ Failed to save icon: \(error)")
                    }
                }
            } else {
                // Remove icon
                print("🗑️ Removing icon...")
                if let iconPath = project.iconImagePath {
                    // Try to remove the old icon file - use current name (might be new if renamed)
                    if let projectDir = AppSettings.shared.getProjectDirectory(for: trimmedName) {
                        let iconURL = projectDir.appendingPathComponent(iconPath)
                        try? FileManager.default.removeItem(at: iconURL)
                        print("🗑️ Removed old icon file: \(iconURL.path)")
                    }
                }
                project.iconImagePath = nil
                print("✅ Icon path cleared")
            }
        }
        
        // Explicitly save the model context to ensure changes are persisted
        do {
            try modelContext.save()
            print("✅ Model context saved successfully")
        } catch {
            print("❌ Failed to save model context: \(error)")
        }
        
        print("✅ All changes saved for project: \(trimmedName)")
        dismiss()
    }
}

#Preview {
    let project = Project(name: "Test Project", aiSummary: "Test")
    
    return EditProjectSheet(project: project)
}

