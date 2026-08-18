//
//  NewProjectSheet.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import UniformTypeIdentifiers
import ProjectZoneCore

struct NewProjectSheet: View {
    @Binding var isPresented: Bool
    let onCreate: (Project) -> Void
    
    @State private var projectName = ""
    @State private var selectedImage: NSImage?
    @State private var showingImagePicker = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Nieuw Project")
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
                
                Button(action: { showingImagePicker = true }) {
                    Label(
                        selectedImage == nil ? "Kies Project Icoon" : "Wijzig Icoon",
                        systemImage: "photo.badge.plus"
                    )
                }
                .buttonStyle(.bordered)
            }
            
            // Name field
            TextField("Projectnaam", text: $projectName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 300)
            
            // Buttons
            HStack(spacing: 12) {
                Button("Annuleer") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Button("Maak aan") {
                    createProject()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(projectName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(40)
        .frame(minWidth: 450, idealWidth: 450, maxWidth: 450, minHeight: 400, idealHeight: 400, maxHeight: 400)
        .fixedSize()
        .alert("Fout", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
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
                    }
                }
            case .failure(let error):
                print("Error selecting image: \(error)")
            }
        }
    }
    
    private func createProject() {
        let trimmedName = projectName.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }
        
        // Check if base directory is set
        guard AppSettings.shared.baseProjectDirectory != nil else {
            errorMessage = "Geen basis directory ingesteld. Herstart de app om de onboarding opnieuw te doorlopen."
            showingError = true
            return
        }
        
        // Create project directory
        guard let projectDirectory = AppSettings.shared.createProjectDirectory(for: trimmedName) else {
            errorMessage = "Kon projectmap niet aanmaken. Controleer of je schrijfrechten hebt voor de gekozen locatie."
            showingError = true
            return
        }
        
        // Save icon image if selected
        var iconImagePath: String?
        if let image = selectedImage {
            let iconURL = projectDirectory.appendingPathComponent("icon.png")
            if let tiffData = image.tiffRepresentation,
               let bitmapImage = NSBitmapImageRep(data: tiffData),
               let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                try? pngData.write(to: iconURL)
                // Store relative path for better portability
                iconImagePath = "icon.png"
            }
        }
        
        // Create project
        let newProject = Project(
            name: trimmedName,
            aiSummary: "Project is net aangemaakt. Voeg projectmomenten, taken en contactmomenten toe voor een gedetailleerde AI samenvatting.",
            iconImagePath: iconImagePath
        )
        
        onCreate(newProject)
        
        // Reset form
        projectName = ""
        selectedImage = nil
        isPresented = false
    }
}

#Preview {
    @Previewable @State var isPresented = true
    NewProjectSheet(isPresented: $isPresented) { _ in }
}

