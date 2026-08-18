//
//  SettingsView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import UniformTypeIdentifiers
import SwiftData
import ProjectZoneCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]
    
    @State private var currentPath: String = ""
    @State private var showingFolderPicker = false
    @State private var showingConfirmation = false
    @State private var newSelectedPath: URL?
    @State private var isMigrating = false
    @State private var migrationProgress: String = ""
    @State private var showingError = false
    @State private var errorMessage = ""
    
    // Export/Import states
    // Export/Import state variables removed - using shared directory approach instead
    
    var body: some View {
        VStack(spacing: 0) {
            // Header - Fixed at top
            HStack {
                Text("Instellingen")
                    .font(.title.bold())
                Spacer()
                Button(action: { 
                    // Reset states before dismissing
                    isMigrating = false
                    dismiss() 
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 30)
            .padding(.top, 20)
            .padding(.bottom, 16)
            .background(.ultraThinMaterial)
            
            // Scrollable content
            ScrollView {
                VStack(spacing: 24) {
            
            // Storage location section
            VStack(alignment: .leading, spacing: 16) {
                Text("Projecten Opslaglocatie")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Huidige locatie:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundStyle(.blue)
                        
                        Text(currentPath)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                            .lineLimit(2)
                            .truncationMode(.middle)
                        
                        Spacer()
                        
                        Button(action: { 
                            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: currentPath)
                        }) {
                            Image(systemName: "arrow.up.forward.app")
                        }
                        .buttonStyle(.plain)
                        .help("Open in Finder")
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.quaternary)
                    )
                }
                
                Button(action: { showingFolderPicker = true }) {
                    HStack {
                        Image(systemName: "folder.badge.gear")
                        Text("Wijzig Locatie...")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .disabled(isMigrating)
                
                if isMigrating {
                    VStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text(migrationProgress)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.blue.opacity(0.1))
                    )
                } else {
                    Text("Let op: Alle bestaande projecten en documenten worden automatisch verplaatst naar de nieuwe locatie.")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            // Shared Directory Info
            VStack(alignment: .leading, spacing: 16) {
                Text("Lokale Data Locatie")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Projecten worden ook lokaal opgeslagen voor offline toegang.")
                        .font(.caption)
                    
                    Text("Locatie: /Users/Shared/ProjectZone")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(.blue.opacity(0.1))
                        )
                }
                .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Info section
            VStack(alignment: .leading, spacing: 12) {
                Label("Belangrijk", systemImage: "info.circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("• Projectbestanden worden opgeslagen in de gekozen locatie")
                        .font(.caption)
                    Text("• Bij het wijzigen van de locatie worden alle bestanden automatisch gekopieerd")
                        .font(.caption)
                    Text("• Zorg dat je lees- en schrijftoegang hebt tot beide locaties")
                        .font(.caption)
                    Text("• Oude bestanden blijven behouden als backup")
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(.blue.opacity(0.1))
            )
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 30)
            }
        }
        .frame(width: 600, height: 500)
        .onAppear {
            updateCurrentPath()
        }
        .fileImporter(
            isPresented: $showingFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    newSelectedPath = url
                    showingConfirmation = true
                }
            case .failure(let error):
                print("Error selecting folder: \(error)")
            }
        }
        .alert("Locatie wijzigen?", isPresented: $showingConfirmation) {
            Button("Annuleer", role: .cancel) {
                newSelectedPath = nil
            }
            Button("Wijzig en Verplaats", role: .destructive) {
                if let newPath = newSelectedPath {
                    Task {
                        await migrateStorageLocation(to: newPath)
                    }
                }
            }
        } message: {
            if let path = newSelectedPath {
                let projectCount = projects.count
                let documentCount = projects.reduce(0) { $0 + $1.documents.count }
                Text("Weet je zeker dat je de opslaglocatie wilt wijzigen naar:\n\n\(path.path)\n\nAlle \(projectCount) project(en) en \(documentCount) document(en) worden automatisch verplaatst naar de nieuwe locatie.")
            }
        }
        .alert("Fout", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        // Export/Import fileImporter and alerts removed - using shared directory approach instead
    }
    
    private func updateCurrentPath() {
        if let path = AppSettings.shared.baseProjectDirectory {
            currentPath = path.path
        } else {
            currentPath = "Niet ingesteld"
        }
    }
    
    @MainActor
    private func migrateStorageLocation(to newURL: URL) async {
        guard let oldBaseDirectory = AppSettings.shared.baseProjectDirectory else {
            errorMessage = "Oude opslaglocatie niet gevonden."
            showingError = true
            newSelectedPath = nil
            return
        }
        
        // Check if new location is the same as old
        if oldBaseDirectory.path == newURL.path {
            newSelectedPath = nil
            return
        }
        
        isMigrating = true
        migrationProgress = "Voorbereiden migratie..."
        
        // Start accessing both old and new security-scoped resources
        let gotNewAccess = newURL.startAccessingSecurityScopedResource()
        let gotOldAccess = oldBaseDirectory.startAccessingSecurityScopedResource()
        
        defer {
            if gotNewAccess {
                newURL.stopAccessingSecurityScopedResource()
            }
            if gotOldAccess {
                oldBaseDirectory.stopAccessingSecurityScopedResource()
            }
        }
        
        do {
            let fileManager = FileManager.default
            
            // Verify we have access to both directories
            guard fileManager.isReadableFile(atPath: oldBaseDirectory.path) else {
                throw NSError(domain: "ProjectZone", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: "Geen leestoegang tot oude locatie: \(oldBaseDirectory.path)"
                ])
            }
            
            // Create new base directory if it doesn't exist
            if !fileManager.fileExists(atPath: newURL.path) {
                do {
                    try fileManager.createDirectory(at: newURL, withIntermediateDirectories: true)
                } catch {
                    throw NSError(domain: "ProjectZone", code: 2, userInfo: [
                        NSLocalizedDescriptionKey: "Kan nieuwe map niet aanmaken. Controleer of je schrijftoegang hebt tot: \(newURL.path)"
                    ])
                }
            }
            
            // Verify we can write to new directory
            guard fileManager.isWritableFile(atPath: newURL.path) else {
                throw NSError(domain: "ProjectZone", code: 3, userInfo: [
                    NSLocalizedDescriptionKey: "Geen schrijftoegang tot nieuwe locatie: \(newURL.path)"
                ])
            }
            
            var migratedProjects = 0
            var migratedDocuments = 0
            
            // Migrate each project
            for project in projects {
                migrationProgress = "Verplaatsen project '\(project.name)' (\(migratedProjects + 1)/\(projects.count))..."
                
                // Sanitize project name for safe filesystem use
                let safeProjectName = AppSettings.sanitizeFileName(project.name)
                let oldProjectDir = oldBaseDirectory.appendingPathComponent(safeProjectName)
                let newProjectDir = newURL.appendingPathComponent(safeProjectName)
                
                // Create new project directory
                if !fileManager.fileExists(atPath: newProjectDir.path) {
                    do {
                        try fileManager.createDirectory(at: newProjectDir, withIntermediateDirectories: true)
                    } catch {
                        throw NSError(domain: "ProjectZone", code: 4, userInfo: [
                            NSLocalizedDescriptionKey: "Kan projectmap niet aanmaken voor '\(project.name)': \(error.localizedDescription)"
                        ])
                    }
                }
                
                // Migrate project icon if it exists
                if let iconPath = project.iconImagePath,
                   !iconPath.isEmpty {
                    let oldIconURL = URL(fileURLWithPath: iconPath)
                    
                    if fileManager.fileExists(atPath: oldIconURL.path) {
                        let iconFileName = oldIconURL.lastPathComponent
                        let newIconURL = newProjectDir.appendingPathComponent(iconFileName)
                        
                        do {
                            if !fileManager.fileExists(atPath: newIconURL.path) {
                                try fileManager.copyItem(at: oldIconURL, to: newIconURL)
                            }
                            project.iconImagePath = newIconURL.path
                        } catch {
                            print("Error copying icon for \(project.name): \(error)")
                        }
                    } else {
                        // Icon path doesn't exist, try to find it in old project directory
                        let oldIconInProjectDir = oldProjectDir.appendingPathComponent(URL(fileURLWithPath: iconPath).lastPathComponent)
                        if fileManager.fileExists(atPath: oldIconInProjectDir.path) {
                            let iconFileName = oldIconInProjectDir.lastPathComponent
                            let newIconURL = newProjectDir.appendingPathComponent(iconFileName)
                            
                            do {
                                if !fileManager.fileExists(atPath: newIconURL.path) {
                                    try fileManager.copyItem(at: oldIconInProjectDir, to: newIconURL)
                                }
                                project.iconImagePath = newIconURL.path
                            } catch {
                                print("Error copying icon from old project dir for \(project.name): \(error)")
                            }
                        }
                    }
                }
                
                // Migrate documents
                for document in project.documents {
                    let oldDocURL = document.fileURL
                    
                    do {
                        // Check if the file exists at the old location
                        if fileManager.fileExists(atPath: oldDocURL.path) {
                            let fileName = oldDocURL.lastPathComponent
                            let newDocURL = newProjectDir.appendingPathComponent(fileName)
                            
                            // Copy file to new location (don't move yet, for safety)
                            if !fileManager.fileExists(atPath: newDocURL.path) {
                                try fileManager.copyItem(at: oldDocURL, to: newDocURL)
                            }
                            
                            // Update document URL in database
                            document.fileURL = newDocURL
                            migratedDocuments += 1
                        } else {
                            // Try to find in old project directory
                            let fileName = oldDocURL.lastPathComponent
                            let oldDocInProjectDir = oldProjectDir.appendingPathComponent(fileName)
                            
                            if fileManager.fileExists(atPath: oldDocInProjectDir.path) {
                                let newDocURL = newProjectDir.appendingPathComponent(fileName)
                                
                                if !fileManager.fileExists(atPath: newDocURL.path) {
                                    try fileManager.copyItem(at: oldDocInProjectDir, to: newDocURL)
                                }
                                
                                document.fileURL = newDocURL
                                migratedDocuments += 1
                            }
                        }
                    } catch {
                        print("Error migrating document \(document.name): \(error)")
                    }
                }
                
                migratedProjects += 1
                
                // Small delay to allow UI updates
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1 second
            }
            
            // Save changes to database
            migrationProgress = "Opslaan wijzigingen..."
            try modelContext.save()
            
            // Update the base directory in settings
            AppSettings.shared.baseProjectDirectory = newURL
            
            // Update UI
            updateCurrentPath()
            
            migrationProgress = "Migratie voltooid! \(migratedProjects) project(en) en \(migratedDocuments) document(en) verplaatst."
            
            // Show success for a moment before resetting
            try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
            
            isMigrating = false
            migrationProgress = ""
            newSelectedPath = nil
            
        } catch {
            let detailedError = """
            Fout bij migreren: \(error.localizedDescription)
            
            Mogelijke oplossingen:
            • Controleer of je toegang hebt tot beide locaties
            • Probeer de app opnieuw op te starten
            • Kies een andere locatie met volledige toegangsrechten
            • Controleer of de map niet alleen-lezen is
            """
            errorMessage = detailedError
            showingError = true
            isMigrating = false
            migrationProgress = ""
            newSelectedPath = nil
        }
    }
}

#Preview {
    SettingsView()
}

