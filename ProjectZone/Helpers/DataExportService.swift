//
//  DataExportService.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import Foundation
import SwiftData
import ProjectZoneCore
import Compression

class DataExportService {
    static let shared = DataExportService()
    
    private init() {}
    
    /// Export all app data to a zip file
    func exportAllData(modelContext: ModelContext) async throws -> URL {
        // Get all projects
        let projects = try modelContext.fetch(FetchDescriptor<Project>())
        
        // Check if there's data to export
        guard !projects.isEmpty else {
            throw ExportError.noDataToExport
        }
        
        print("📤 Starting export of \(projects.count) projects...")
        
        // Create export data
        let exportData = ProjectZoneExportData(
            projects: projects.map { ProjectExportData(from: $0) }
        )
        
        // Create temporary directory for export
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("ProjectZoneExport_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        // Save JSON data
        let jsonURL = tempDir.appendingPathComponent("data.json")
        let jsonData = try JSONEncoder().encode(exportData)
        try jsonData.write(to: jsonURL)
        
        // Copy all project files
        let filesDir = tempDir.appendingPathComponent("files")
        try FileManager.default.createDirectory(at: filesDir, withIntermediateDirectories: true)
        
        for project in projects {
            try await copyProjectFiles(project: project, to: filesDir)
        }
        
        // Create zip file
        let zipURL = FileManager.default.temporaryDirectory.appendingPathComponent("ProjectZone_Export_\(DateFormatter.fileNameSafe.string(from: Date())).zip")
        
        // Create zip using native compression
        try createZipArchive(from: tempDir, to: zipURL)
        
        // Clean up temp directory
        try? FileManager.default.removeItem(at: tempDir)
        
        return zipURL
    }
    
    /// Copy all files for a project to the export directory
    private func copyProjectFiles(project: Project, to filesDir: URL) async throws {
        let projectDir = filesDir.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)
        
        // Copy project documents
        for document in project.documents {
            let sourceURL = document.fileURL
            let destinationURL = projectDir.appendingPathComponent(sourceURL.lastPathComponent)
            
            if FileManager.default.fileExists(atPath: sourceURL.path) {
                try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            }
        }
        
        // Copy project icon if exists
        if let iconPath = project.iconImagePath,
           FileManager.default.fileExists(atPath: iconPath) {
            let iconURL = URL(fileURLWithPath: iconPath)
            let destinationURL = projectDir.appendingPathComponent(iconURL.lastPathComponent)
            try FileManager.default.copyItem(at: iconURL, to: destinationURL)
        }
        
        // Copy contact photos
        for contact in project.contacts {
            if let photoPath = contact.photoPath,
               FileManager.default.fileExists(atPath: photoPath) {
                let photoURL = URL(fileURLWithPath: photoPath)
                let destinationURL = projectDir.appendingPathComponent("contacts").appendingPathComponent(photoURL.lastPathComponent)
                
                // Create contacts subdirectory
                try FileManager.default.createDirectory(at: projectDir.appendingPathComponent("contacts"), withIntermediateDirectories: true)
                try FileManager.default.copyItem(at: photoURL, to: destinationURL)
            }
        }
    }
    
    /// Create a zip archive from a directory using multiple methods
    private func createZipArchive(from sourceDir: URL, to zipURL: URL) throws {
        print("🔧 Creating ZIP archive from: \(sourceDir.path)")
        print("🔧 Creating ZIP at: \(zipURL.path)")
        
        // Try multiple ZIP creation methods
        let methods = [
            ("zip", ["-r", zipURL.path, "."]),
            ("ditto", ["-ck", sourceDir.path, zipURL.path]),
            ("tar", ["-czf", zipURL.path, "-C", sourceDir.path, "."])
        ]
        
        var lastError: Error?
        
        for (tool, args) in methods {
            print("🔧 Trying ZIP creation with \(tool)...")
            
            do {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/\(tool)")
                process.arguments = args
                
                if tool == "zip" {
                    process.currentDirectoryURL = sourceDir
                }
                
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe
                
                try process.run()
                process.waitUntilExit()
                
                if process.terminationStatus == 0 {
                    // Verify the ZIP was created and is valid
                    if try verifyZipFile(zipURL) {
                        print("✅ ZIP archive created successfully with \(tool)")
                        return
                    } else {
                        print("⚠️ ZIP created but verification failed")
                        continue
                    }
                } else {
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let output = String(data: data, encoding: .utf8) ?? "Unknown error"
                    print("❌ \(tool) failed: \(output)")
                    lastError = ExportError.zipCreationFailed
                }
                
            } catch {
                print("❌ \(tool) process failed: \(error)")
                lastError = error
            }
        }
        
        // If all methods failed, throw the last error
        if let error = lastError {
            throw error
        } else {
            throw ExportError.zipCreationFailed
        }
    }
    
    /// Verify that the ZIP file was created and is valid
    private func verifyZipFile(_ zipURL: URL) throws -> Bool {
        let fileManager = FileManager.default
        
        // Check if file exists and has reasonable size
        guard fileManager.fileExists(atPath: zipURL.path) else {
            print("❌ ZIP file was not created")
            return false
        }
        
        let attributes = try fileManager.attributesOfItem(atPath: zipURL.path)
        let fileSize = attributes[.size] as? Int64 ?? 0
        
        if fileSize < 100 {
            print("❌ ZIP file too small: \(fileSize) bytes")
            return false
        }
        
        print("✅ ZIP file created successfully: \(fileSize) bytes")
        return true
    }
}

// MARK: - Export Errors

enum ExportError: LocalizedError {
    case zipCreationFailed
    case fileCopyFailed
    case dataEncodingFailed
    case noDataToExport
    case fileSystemError(Error)
    case userCancelled
    
    var errorDescription: String? {
        switch self {
        case .zipCreationFailed:
            return "Kon geen zip bestand maken"
        case .fileCopyFailed:
            return "Kon bestanden niet kopiëren"
        case .dataEncodingFailed:
            return "Kon data niet encoderen"
        case .noDataToExport:
            return "Geen data om te exporteren"
        case .fileSystemError(let error):
            return "Bestandssysteem fout: \(error.localizedDescription)"
        case .userCancelled:
            return "Export geannuleerd door gebruiker"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .zipCreationFailed:
            return "Controleer of je schrijfrechten hebt op de gekozen locatie"
        case .fileCopyFailed:
            return "Controleer of er voldoende schijfruimte beschikbaar is"
        case .dataEncodingFailed:
            return "Probeer de export opnieuw"
        case .noDataToExport:
            return "Maak eerst enkele projecten aan voordat je exporteert"
        case .fileSystemError:
            return "Controleer de bestandspermissies en probeer opnieuw"
        case .userCancelled:
            return nil
        }
    }
}

// MARK: - DateFormatter Extension

extension DateFormatter {
    static let fileNameSafe: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter
    }()
}
