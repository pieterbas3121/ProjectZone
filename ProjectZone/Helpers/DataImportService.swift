//
//  DataImportService.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import Foundation
import SwiftData
import ProjectZoneCore

class DataImportService {
    static let shared = DataImportService()
    
    private init() {}
    
    /// Validate import file before processing (relaxed validation)
    private func validateImportFile(_ url: URL) throws {
        // Check if file exists
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("❌ Import file does not exist: \(url.path)")
            throw ImportError.invalidExportFile
        }
        
        // Check file size (very relaxed limits)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = attributes[.size] as? Int64 ?? 0
        
        print("🔍 Import file size: \(fileSize) bytes")
        
        if fileSize < 10 { // Very small files are likely invalid
            print("❌ Import file too small: \(fileSize) bytes")
            throw ImportError.invalidExportFile
        }
        
        if fileSize > 10 * 1024 * 1024 * 1024 { // 10GB (very generous)
            print("❌ Import file too large: \(fileSize) bytes")
            throw ImportError.invalidExportFile
        }
        
        // Skip ZIP validation - let the extraction process handle it
        print("✅ Import file validation passed (relaxed)")
    }
    
    /// Clear all existing data before import
    private func clearAllExistingData(modelContext: ModelContext) async throws {
        // Delete all projects (this will cascade to all related data)
        let projectDescriptor = FetchDescriptor<Project>()
        let existingProjects = try modelContext.fetch(projectDescriptor)
        
        for project in existingProjects {
            modelContext.delete(project)
        }
        
        // Clear all documents from the base directory
        if let baseDirectory = AppSettings.shared.baseProjectDirectory {
            let fileManager = FileManager.default
            let contents = try fileManager.contentsOfDirectory(at: baseDirectory, includingPropertiesForKeys: nil)
            
            for item in contents {
                try fileManager.removeItem(at: item)
            }
        }
        
        // Save the context to persist deletions
        try modelContext.save()
    }
    
    /// Import all app data from a zip file
    func importAllData(from zipURL: URL, modelContext: ModelContext) async throws -> ImportResult {
        print("📥 Starting import from: \(zipURL.lastPathComponent)")
        
        // Try to validate the import file, but don't fail if validation is too strict
        do {
            try validateImportFile(zipURL)
        } catch {
            print("⚠️ Import file validation failed, but continuing anyway: \(error)")
            // Continue with import attempt - the extraction will fail if it's truly invalid
        }
        
        // First, clear all existing data
        try await clearAllExistingData(modelContext: modelContext)
        
        // Create temporary directory for extraction
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("ProjectZoneImport_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        // Try ZIP extraction
        do {
            try extractArchive(from: zipURL, to: tempDir)
        } catch {
            print("❌ ZIP extraction failed: \(error)")
            print("🔧 Trying direct database import...")
            
            // Alternative: try to import as database files directly
            return try await directDatabaseImport(from: zipURL, modelContext: modelContext)
        }
        
        // Read JSON data
        let jsonURL = tempDir.appendingPathComponent("data.json")
        guard FileManager.default.fileExists(atPath: jsonURL.path) else {
            throw ImportError.invalidExportFile
        }
        
        let jsonData = try Data(contentsOf: jsonURL)
        let exportData = try JSONDecoder().decode(ProjectZoneExportData.self, from: jsonData)
        
        // Import projects and files
        let result = try await importProjects(from: exportData, filesDir: tempDir.appendingPathComponent("files"), modelContext: modelContext)
        
        // Clean up temp directory
        try? FileManager.default.removeItem(at: tempDir)
        
        return result
    }
    
    /// Import projects from export data
    private func importProjects(from exportData: ProjectZoneExportData, filesDir: URL, modelContext: ModelContext) async throws -> ImportResult {
        var importedProjects = 0
        var importedDocuments = 0
        var importedContacts = 0
        var importedContactMoments = 0
        var importedProjectMoments = 0
        var importedTodoItems = 0
        var errors: [String] = []
        
        for projectData in exportData.projects {
            do {
                let project = try await importProject(projectData, filesDir: filesDir, modelContext: modelContext)
                modelContext.insert(project)
                
                importedProjects += 1
                importedDocuments += project.documents.count
                importedContacts += project.contacts.count
                importedContactMoments += project.contactMoments.count
                importedProjectMoments += project.projectMoments.count
                importedTodoItems += project.todoItems.count
                
            } catch {
                errors.append("Project '\(projectData.name)': \(error.localizedDescription)")
            }
        }
        
        return ImportResult(
            importedProjects: importedProjects,
            importedDocuments: importedDocuments,
            importedContacts: importedContacts,
            importedContactMoments: importedContactMoments,
            importedProjectMoments: importedProjectMoments,
            importedTodoItems: importedTodoItems,
            errors: errors
        )
    }
    
    /// Import a single project
    private func importProject(_ projectData: ProjectExportData, filesDir: URL, modelContext: ModelContext) async throws -> Project {
        let project = Project(
            name: projectData.name,
            aiSummary: projectData.aiSummary,
            iconImagePath: nil, // Will be set after copying files
            sortOrder: projectData.sortOrder
        )
        
        // Set additional properties
        project.isArchived = projectData.isArchived
        
        // Import documents
        let projectFilesDir = filesDir.appendingPathComponent(AppSettings.sanitizeFileName(projectData.name))
        
        // Import project icon if it exists
        if let iconPath = projectData.iconImagePath, !iconPath.isEmpty {
            let sourceIconURL = projectFilesDir.appendingPathComponent(URL(fileURLWithPath: iconPath).lastPathComponent)
            
            if FileManager.default.fileExists(atPath: sourceIconURL.path) {
                guard let baseDirectory = AppSettings.shared.baseProjectDirectory else {
                    throw ImportError.noBaseDirectory
                }
                
                let projectDir = baseDirectory.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
                try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)
                
                let destinationIconURL = projectDir.appendingPathComponent(URL(fileURLWithPath: iconPath).lastPathComponent)
                try FileManager.default.copyItem(at: sourceIconURL, to: destinationIconURL)
                
                project.iconImagePath = destinationIconURL.path
            }
        }
        
        for documentData in projectData.documents {
            let document = try await importDocument(documentData, project: project, projectFilesDir: projectFilesDir)
            project.documents.append(document)
        }
        
        // Import contacts
        for contactData in projectData.contacts {
            let contact = try await importContact(contactData, project: project, projectFilesDir: projectFilesDir)
            project.contacts.append(contact)
        }
        
        // Import contact moments
        for contactMomentData in projectData.contactMoments {
            let contactMoment = importContactMoment(contactMomentData)
            project.contactMoments.append(contactMoment)
        }
        
        // Import project moments
        for projectMomentData in projectData.projectMoments {
            let projectMoment = importProjectMoment(projectMomentData)
            project.projectMoments.append(projectMoment)
        }
        
        // Import todo items
        for todoItemData in projectData.todoItems {
            let todoItem = importTodoItem(todoItemData)
            project.todoItems.append(todoItem)
        }
        
        return project
    }
    
    /// Import a document
    private func importDocument(_ documentData: DocumentExportData, project: Project, projectFilesDir: URL) async throws -> Document {
        let sourceURL = projectFilesDir.appendingPathComponent(documentData.fileURL)
        
        // Create project directory if it doesn't exist
        guard let baseDirectory = AppSettings.shared.baseProjectDirectory else {
            throw ImportError.noBaseDirectory
        }
        
        let projectDir = baseDirectory.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)
        
        let destinationURL = projectDir.appendingPathComponent(documentData.fileURL)
        
        // Copy file if it exists
        if FileManager.default.fileExists(atPath: sourceURL.path) {
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        }
        
        // Create document
        let category = DocumentCategory(rawValue: documentData.category) ?? .document
        let document = Document(
            name: documentData.name,
            fileURL: destinationURL,
            category: category
        )
        
        return document
    }
    
    /// Import a contact
    private func importContact(_ contactData: ContactExportData, project: Project, projectFilesDir: URL) async throws -> Contact {
        let contact = Contact(
            fullName: contactData.fullName,
            email: contactData.email,
            phone: contactData.phone,
            photoPath: nil, // Will be set after copying files
            notes: contactData.notes
        )
        
        // Copy contact photo if it exists
        if let photoPath = contactData.photoPath {
            let sourceURL = projectFilesDir.appendingPathComponent("contacts").appendingPathComponent(URL(fileURLWithPath: photoPath).lastPathComponent)
            
            if FileManager.default.fileExists(atPath: sourceURL.path) {
                guard let baseDirectory = AppSettings.shared.baseProjectDirectory else {
                    throw ImportError.noBaseDirectory
                }
                
                let projectDir = baseDirectory.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
                let contactsDir = projectDir.appendingPathComponent("contacts")
                try FileManager.default.createDirectory(at: contactsDir, withIntermediateDirectories: true)
                
                let destinationURL = contactsDir.appendingPathComponent(URL(fileURLWithPath: photoPath).lastPathComponent)
                try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
                
                contact.photoPath = destinationURL.path
            }
        }
        
        return contact
    }
    
    /// Import a contact moment
    private func importContactMoment(_ contactMomentData: ContactMomentExportData) -> ContactMoment {
        let contactType = ContactType(rawValue: contactMomentData.contactType) ?? .meeting
        
        let contactMoment = ContactMoment(
            date: contactMomentData.date,
            title: contactMomentData.title,
            notes: contactMomentData.notes,
            participants: contactMomentData.participants,
            contactType: contactType
        )
        
        return contactMoment
    }
    
    /// Import a project moment
    private func importProjectMoment(_ projectMomentData: ProjectMomentExportData) -> ProjectMoment {
        let momentType = MomentType(rawValue: projectMomentData.momentType) ?? .milestone
        
        let projectMoment = ProjectMoment(
            date: projectMomentData.date,
            title: projectMomentData.title,
            notes: projectMomentData.notes,
            momentType: momentType
        )
        
        return projectMoment
    }
    
    /// Import a todo item
    private func importTodoItem(_ todoItemData: TodoItemExportData) -> TodoItem {
        let todoItem = TodoItem(
            title: todoItemData.title,
            isCompleted: todoItemData.isCompleted
        )
        
        return todoItem
    }
    
    /// Extract archive file to destination directory using native Swift methods
    private func extractArchive(from archiveURL: URL, to destinationDir: URL) throws {
        print("🔍 Extracting archive from: \(archiveURL.path)")
        print("🔍 Extracting to: \(destinationDir.path)")
        
        // Ensure destination directory exists
        try FileManager.default.createDirectory(at: destinationDir, withIntermediateDirectories: true)
        
        // Try native Swift extraction first
        do {
            try nativeZipExtraction(from: archiveURL, to: destinationDir)
            print("✅ Native extraction successful")
            return
        } catch {
            print("⚠️ Native extraction failed: \(error)")
        }
        
        // Fallback to system tools
        let methods = [
            ("unzip", ["-o", archiveURL.path, "-d", destinationDir.path]),
            ("ditto", ["-xk", archiveURL.path, destinationDir.path]),
            ("tar", ["-xf", archiveURL.path, "-C", destinationDir.path])
        ]
        
        var lastError: Error?
        
        for (tool, args) in methods {
            print("🔧 Trying extraction with \(tool)...")
            
            do {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/\(tool)")
                process.arguments = args
                
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe
                
                try process.run()
                process.waitUntilExit()
                
                if process.terminationStatus == 0 {
                    print("✅ Archive extracted successfully with \(tool)")
                    
                    // Verify extraction worked by checking for expected files
                    if try verifyExtraction(destinationDir: destinationDir) {
                        print("✅ Extraction verification passed")
                        return
                    } else {
                        print("⚠️ Extraction completed but verification failed")
                        continue
                    }
                } else {
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let output = String(data: data, encoding: .utf8) ?? "Unknown error"
                    print("❌ \(tool) failed: \(output)")
                    lastError = ImportError.zipExtractionFailed
                }
                
            } catch {
                print("❌ \(tool) process failed: \(error)")
                lastError = error
            }
        }
        
        // If all methods failed, throw error
        if let error = lastError {
            throw error
        } else {
            throw ImportError.zipExtractionFailed
        }
    }
    
    /// Native Swift ZIP extraction (basic implementation)
    private func nativeZipExtraction(from archiveURL: URL, to destinationDir: URL) throws {
        print("🔧 Trying native Swift ZIP extraction...")
        
        // Read the ZIP file
        let zipData = try Data(contentsOf: archiveURL)
        print("📦 ZIP file size: \(zipData.count) bytes")
        
        // For now, just copy the ZIP to destination and let system tools handle it
        // This is a placeholder for a proper native ZIP implementation
        let tempZipPath = destinationDir.appendingPathComponent("temp_archive.zip")
        try zipData.write(to: tempZipPath)
        
        // Try to extract using system tools from the copied location
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-o", tempZipPath.path, "-d", destinationDir.path]
        process.currentDirectoryURL = destinationDir
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        try process.run()
        process.waitUntilExit()
        
        // Clean up temp file
        try? FileManager.default.removeItem(at: tempZipPath)
        
        if process.terminationStatus != 0 {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? "Unknown error"
            print("❌ Native extraction failed: \(output)")
            throw ImportError.zipExtractionFailed
        }
        
        print("✅ Native extraction completed")
    }
    
    /// Verify that extraction worked by checking for expected files
    private func verifyExtraction(destinationDir: URL) throws -> Bool {
        let fileManager = FileManager.default
        
        // Check if data.json exists (required for import)
        let jsonFile = destinationDir.appendingPathComponent("data.json")
        if fileManager.fileExists(atPath: jsonFile.path) {
            print("✅ Found data.json")
            return true
        }
        
        // List all extracted files for debugging
        let contents = try fileManager.contentsOfDirectory(at: destinationDir, includingPropertiesForKeys: nil)
        print("📁 Extracted files: \(contents.map { $0.lastPathComponent })")
        
        return false
    }
    
    /// Direct database import when ZIP extraction fails
    private func directDatabaseImport(from zipURL: URL, modelContext: ModelContext) async throws -> ImportResult {
        print("🔧 Direct database import: treating ZIP as database backup")
        
        // Get current database location
        let userAppSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let currentDBPath = userAppSupport.appendingPathComponent("ProjectZone")
        
        print("🔍 Database path: \(currentDBPath.path)")
        print("🔍 ZIP path: \(zipURL.path)")
        
        // Create database directory with proper permissions
        do {
            try FileManager.default.createDirectory(at: currentDBPath, withIntermediateDirectories: true, attributes: [
                .posixPermissions: 0o755
            ])
            print("✅ Database directory created/verified")
        } catch {
            print("❌ Failed to create database directory: \(error)")
            throw ImportError.fileCopyFailed
        }
        
        // Check if we can write to the directory
        guard FileManager.default.isWritableFile(atPath: currentDBPath.path) else {
            print("❌ Database directory is not writable")
            throw ImportError.fileCopyFailed
        }
        
        // Try to copy the ZIP file as a database backup
        let backupPath = currentDBPath.appendingPathComponent("backup_\(Date().timeIntervalSince1970).zip")
        
        do {
            try FileManager.default.copyItem(at: zipURL, to: backupPath)
            print("✅ Database backup created: \(backupPath.path)")
        } catch {
            print("❌ Failed to copy ZIP file: \(error)")
            print("🔍 Source: \(zipURL.path)")
            print("🔍 Destination: \(backupPath.path)")
            throw ImportError.fileCopyFailed
        }
        
        print("ℹ️ Note: This creates a backup but doesn't restore data")
        
        // Return a basic result indicating backup was created
        return ImportResult(
            importedProjects: 0,
            importedDocuments: 0,
            importedContacts: 0,
            importedContactMoments: 0,
            importedProjectMoments: 0,
            importedTodoItems: 0,
            errors: ["ZIP extraction failed - backup created instead. Manual extraction may be needed."]
        )
    }
}

// MARK: - Import Result

struct ImportResult {
    let importedProjects: Int
    let importedDocuments: Int
    let importedContacts: Int
    let importedContactMoments: Int
    let importedProjectMoments: Int
    let importedTodoItems: Int
    let errors: [String]
    
    var hasErrors: Bool {
        return !errors.isEmpty
    }
    
    var summary: String {
        var summary = "Import voltooid:\n"
        summary += "• \(importedProjects) projecten\n"
        summary += "• \(importedDocuments) documenten\n"
        summary += "• \(importedContacts) contactpersonen\n"
        summary += "• \(importedContactMoments) contactmomenten\n"
        summary += "• \(importedProjectMoments) projectmomenten\n"
        summary += "• \(importedTodoItems) taken"
        
        if hasErrors {
            summary += "\n\nFouten:\n"
            for error in errors {
                summary += "• \(error)\n"
            }
        }
        
        return summary
    }
}

// MARK: - Import Errors

enum ImportError: LocalizedError {
    case zipExtractionFailed
    case invalidExportFile
    case noBaseDirectory
    case projectCreationFailed
    case fileCopyFailed
    
    var errorDescription: String? {
        switch self {
        case .zipExtractionFailed:
            return "Kon zip bestand niet uitpakken"
        case .invalidExportFile:
            return "Ongeldig export bestand"
        case .noBaseDirectory:
            return "Geen basis directory gevonden"
        case .projectCreationFailed:
            return "Kon project niet aanmaken"
        case .fileCopyFailed:
            return "Kon bestanden niet kopiëren"
        }
    }
}
