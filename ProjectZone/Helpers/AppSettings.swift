//
//  AppSettings.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import Foundation
import SwiftUI
import AppKit

@Observable
class AppSettings {
    static let shared = AppSettings()
    
    private let bookmarkKey = "baseDirectoryBookmark"
    private let hasCompletedOnboardingKey = "hasCompletedOnboarding"
    
    private var resolvedURL: URL?
    
    var baseProjectDirectory: URL? {
        get {
            // Try to get access to Documents folder via file picker if needed
            if let documentsAccess = getDocumentsAccess() {
                let projectZoneURL = documentsAccess.appendingPathComponent("ProjectZone")
                do {
                    try FileManager.default.createDirectory(at: projectZoneURL, withIntermediateDirectories: true)
                    print("✅ Using Documents directory with access: \(projectZoneURL.path)")
                    return projectZoneURL
                } catch {
                    print("⚠️ Documents directory not accessible: \(error)")
                }
            }
            
            // Fallback: Sandboxed Documents folder
            if let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                let projectZoneURL = documentsURL.appendingPathComponent("ProjectZone")
                do {
                    try FileManager.default.createDirectory(at: projectZoneURL, withIntermediateDirectories: true)
                    print("✅ Using sandboxed Documents directory: \(projectZoneURL.path)")
                    return projectZoneURL
                } catch {
                    print("⚠️ Sandboxed Documents directory not accessible: \(error)")
                }
            }
            
            // Fallback: Desktop folder (highly visible)
            if let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first {
                let projectZoneURL = desktopURL.appendingPathComponent("ProjectZone")
                do {
                    try FileManager.default.createDirectory(at: projectZoneURL, withIntermediateDirectories: true)
                    print("✅ Using Desktop directory: \(projectZoneURL.path)")
                    return projectZoneURL
                } catch {
                    print("⚠️ Desktop directory not accessible: \(error)")
                }
            }
            
            // Final fallback: Application Support
            if let appSupportPath = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
                let fallbackURL = appSupportPath.appendingPathComponent("ProjectZone")
                try? FileManager.default.createDirectory(at: fallbackURL, withIntermediateDirectories: true)
                print("⚠️ Using Application Support fallback: \(fallbackURL.path)")
                return fallbackURL
            }
            
            return nil
        }
        set {
            if let url = newValue {
                print("ℹ️ Directory set to: \(url.path)")
            }
        }
    }
    
    private func getDocumentsAccess() -> URL? {
        // Try direct access first
        let documentsURL = URL(fileURLWithPath: "/Users/\(NSUserName())/Documents")
        
        // Test if we can access the directory
        do {
            let contents = try FileManager.default.contentsOfDirectory(atPath: documentsURL.path)
            print("✅ Direct access to Documents folder successful")
            return documentsURL
        } catch {
            print("⚠️ Direct access to Documents folder failed: \(error)")
            // Don't open NSOpenPanel automatically - let the fallback locations be used instead
            // The panel should only be opened explicitly by the user via Settings or Onboarding
            return nil
        }
    }
    
    var hasCompletedOnboarding: Bool {
        get {
            UserDefaults.standard.bool(forKey: hasCompletedOnboardingKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: hasCompletedOnboardingKey)
        }
    }
    
    /// Sanitizes a project name for use as a directory name
    /// Replaces invalid filesystem characters with safe alternatives
    static func sanitizeFileName(_ name: String) -> String {
        let invalidCharacters = CharacterSet(charactersIn: ":/\\|?*<>\"")
        let components = name.components(separatedBy: invalidCharacters)
        let sanitized = components.joined(separator: "-")
        
        // Trim leading/trailing whitespace and dots
        let trimmed = sanitized.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "."))
        
        // Ensure the name is not empty
        return trimmed.isEmpty ? "Untitled" : trimmed
    }
    
    func createProjectDirectory(for projectName: String) -> URL? {
        guard let baseDirectory = baseProjectDirectory else { return nil }
        
        let safeName = AppSettings.sanitizeFileName(projectName)
        let projectDirectory = baseDirectory.appendingPathComponent(safeName)
        
        do {
            try FileManager.default.createDirectory(at: projectDirectory, withIntermediateDirectories: true)
            return projectDirectory
        } catch {
            print("Error creating project directory: \(error)")
            return nil
        }
    }
    
    func getProjectDirectory(for projectName: String) -> URL? {
        guard let baseDirectory = baseProjectDirectory else { return nil }
        let safeName = AppSettings.sanitizeFileName(projectName)
        let projectDir = baseDirectory.appendingPathComponent(safeName)
        
        // Debug: Check if project directory exists
        print("🔍 Checking project directory: \(projectDir.path)")
        print("📁 Directory exists: \(FileManager.default.fileExists(atPath: projectDir.path))")
        
        return projectDir
    }
    
    /// Safely load a project icon with proper security-scoped access
    func loadProjectIcon(iconPath: String, projectName: String? = nil) -> NSImage? {
        print("🔍 Loading icon for path: \(iconPath), project: \(projectName ?? "unknown")")
        
        // First try to access the base directory to ensure we have access
        guard let baseDirectory = baseProjectDirectory else { 
            print("❌ No base directory available")
            return nil 
        }
        
        print("📁 Base directory: \(baseDirectory.path)")
        
        // No need for security-scoped access for Documents folder
        
        // Try multiple approaches to find the icon
        var possiblePaths: [URL] = []
        
        // 1. If we have a project name, try to find the icon in the project directory first
        if let projectName = projectName {
            let projectDir = baseDirectory.appendingPathComponent(AppSettings.sanitizeFileName(projectName))
            possiblePaths.append(projectDir.appendingPathComponent(iconPath))
            possiblePaths.append(projectDir.appendingPathComponent("icon.png"))
            print("📂 Project directory: \(projectDir.path)")
            
            // Debug: Check if project directory exists
            let dirExists = FileManager.default.fileExists(atPath: projectDir.path)
            print("📁 Project directory exists: \(dirExists)")
            
            if dirExists {
                do {
                    let contents = try FileManager.default.contentsOfDirectory(atPath: projectDir.path)
                    print("📋 Project directory contents: \(contents)")
                } catch {
                    print("❌ Error reading project directory: \(error)")
                }
            }
        }
        
        // 2. Try the path as-is (absolute or relative)
        if iconPath.hasPrefix("/") {
            possiblePaths.append(URL(fileURLWithPath: iconPath))
        } else {
            possiblePaths.append(baseDirectory.appendingPathComponent(iconPath))
        }
        
        print("🔍 Trying \(possiblePaths.count) possible paths:")
        for (index, path) in possiblePaths.enumerated() {
            print("  \(index + 1). \(path.path)")
            let exists = FileManager.default.fileExists(atPath: path.path)
            print("     Exists: \(exists)")
        }
        
        // Try each possible path
        for iconURL in possiblePaths {
            print("📍 Trying path: \(iconURL.path)")
            
            // Check if file exists
            guard FileManager.default.fileExists(atPath: iconURL.path) else {
                print("❌ File not found: \(iconURL.path)")
                continue
            }
            
            print("✅ File exists, attempting to load...")
            
            // Try to load the image
            if let image = NSImage(contentsOfFile: iconURL.path) {
                print("✅ Successfully loaded icon: \(iconURL.lastPathComponent)")
                return image
            } else {
                print("❌ Failed to load image from: \(iconURL.path)")
                
                // Try alternative approach - load from data
                do {
                    let data = try Data(contentsOf: iconURL)
                    if let image = NSImage(data: data) {
                        print("✅ Successfully loaded icon from data: \(iconURL.lastPathComponent)")
                        return image
                    } else {
                        print("❌ Failed to create image from data")
                    }
                } catch {
                    print("❌ Failed to read file data: \(error)")
                }
            }
        }
        
        print("❌ Could not load icon from any path")
        return nil
    }
    
    /// Migrates existing data to shared location for multi-user access
    /// Migrates existing data to shared location
    /// This function is DEPRECATED - use export/import via Settings instead
    func migrateToSharedLocation() {
        print("⚠️ DEPRECATED: Use export/import via Settings instead of automatic migration")
    }
    
    /// Syncs database between users by copying the SQLite database to shared location
    /// Syncs database to shared location for multi-user access
    /// This function is DEPRECATED - use export/import via Settings instead
    func syncDatabaseToSharedLocation() {
        print("⚠️ DEPRECATED: Use export/import via Settings instead of automatic sync")
    }
    
    /// Debug function to check available locations and permissions
    func debugSharedLocations() {
        print("🔍 === DEBUG: Shared Locations ===")
        print("🔍 Current user: \(NSUserName())")
        print("🔍 App bundle: \(Bundle.main.bundlePath)")
        
        let locations = [
            "/Users/Shared",
            "/Users/Shared/ProjectZone",
            "/Users/Shared/Documents",
            "/tmp/ProjectZone"
        ]
        
        for location in locations {
            let exists = FileManager.default.fileExists(atPath: location)
            
            var isDirectory = false
            do {
                let attributes = try FileManager.default.attributesOfItem(atPath: location)
                if let type = attributes[.type] as? FileAttributeType {
                    isDirectory = (type == .typeDirectory)
                }
            } catch {
                isDirectory = false
            }
            
            let canWrite = FileManager.default.isWritableFile(atPath: location)
            
            print("🔍 \(location):")
            print("  - Exists: \(exists)")
            print("  - Is Directory: \(isDirectory)")
            print("  - Can Write: \(canWrite)")
        }
        
        print("🔍 === END DEBUG ===")
    }
    
    /// Manual sync function that can be called from UI
    func manualSyncDatabase() {
        print("🔄 Manual database sync initiated...")
        syncDatabaseToSharedLocation()
    }
    
    /// Get the current sync location for display in UI
    func getCurrentSyncLocation() -> String? {
        var possibleLocations: [String] = []
        
        // Use Documents folder within sandbox
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            possibleLocations.append(documentsPath.appendingPathComponent("ProjectZone/Database").path)
        }
        
        // Use Application Support within sandbox
        if let appSupportPath = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            possibleLocations.append(appSupportPath.appendingPathComponent("ProjectZone/Shared/Database").path)
        }
        
        // Use Caches directory
        if let cachesPath = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first {
            possibleLocations.append(cachesPath.appendingPathComponent("ProjectZone/Database").path)
        }
        
        // Try shared container
        if let sharedContainer = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.darkalley.projectzone") {
            possibleLocations.append(sharedContainer.appendingPathComponent("Database").path)
        }
        
        for location in possibleLocations {
            let testFile = "\(location)/ProjectZone.sqlite"
            if FileManager.default.fileExists(atPath: testFile) {
                return location
            }
        }
        
        return nil
    }
    
    /// Simple export function that creates a single backup file
    /// This function is DEPRECATED - use DataExportService.shared.exportAllData() instead
    func exportAllData() -> URL? {
        print("⚠️ DEPRECATED: Use DataExportService.shared.exportAllData() instead")
        return nil
    }
    
    /// Import database from a user-accessible location
    /// This function is DEPRECATED - use DataImportService.shared.importAllData() instead
    func importDatabaseFromSharing() -> Bool {
        print("⚠️ DEPRECATED: Use DataImportService.shared.importAllData() instead")
        return false
    }
    
    /// Imports shared database if it exists and is newer than local database
    func importSharedDatabaseIfNeeded() {
        print("🔍 Checking for shared database...")
        print("🔍 Current user: \(NSUserName())")
        print("🔍 App bundle path: \(Bundle.main.bundlePath)")
        
        // Get current database location
        let userAppSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let currentDBPath = userAppSupport.appendingPathComponent("ProjectZone")
        print("🔍 Local database path: \(currentDBPath.path)")
        
        // Try multiple shared locations - use sandbox-compatible locations
        var possibleSharedLocations: [String] = []
        
        // Use Documents folder within sandbox (accessible to all users of the app)
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            possibleSharedLocations.append(documentsPath.appendingPathComponent("ProjectZone/Database").path)
        }
        
        // Use Application Support within sandbox
        if let appSupportPath = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            possibleSharedLocations.append(appSupportPath.appendingPathComponent("ProjectZone/Shared/Database").path)
        }
        
        // Use Caches directory (often more accessible)
        if let cachesPath = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first {
            possibleSharedLocations.append(cachesPath.appendingPathComponent("ProjectZone/Database").path)
        }
        
        // Try to use a shared container if available
        if let sharedContainer = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.darkalley.projectzone") {
            possibleSharedLocations.append(sharedContainer.appendingPathComponent("Database").path)
        }
        
        var sharedDBPath: String?
        var sharedDBFile: String?
        
        for location in possibleSharedLocations {
            let testPath = "\(location)/ProjectZone.sqlite"
            print("🔍 Checking location: \(location)")
            print("🔍 Test file: \(testPath)")
            print("🔍 File exists: \(FileManager.default.fileExists(atPath: testPath))")
            
            if FileManager.default.fileExists(atPath: testPath) {
                sharedDBPath = location
                sharedDBFile = testPath
                print("✅ Found shared database at: \(location)")
                break
            }
        }
        
        guard let dbPath = sharedDBPath, let dbFile = sharedDBFile else {
            print("❌ No shared database found in any location")
            print("🔍 Tried locations:")
            for location in possibleSharedLocations {
                print("  - \(location)")
            }
            return
        }
        
        let localDBFile = currentDBPath.appendingPathComponent("ProjectZone.sqlite")
        
        // Check if local database exists
        if FileManager.default.fileExists(atPath: localDBFile.path) {
            // Compare modification dates
            do {
                let sharedAttributes = try FileManager.default.attributesOfItem(atPath: dbFile)
                let localAttributes = try FileManager.default.attributesOfItem(atPath: localDBFile.path)
                
                let sharedDate = sharedAttributes[.modificationDate] as? Date ?? Date.distantPast
                let localDate = localAttributes[.modificationDate] as? Date ?? Date.distantPast
                
                print("🔍 Shared database date: \(sharedDate)")
                print("🔍 Local database date: \(localDate)")
                
                if sharedDate <= localDate {
                    print("ℹ️ Local database is up to date")
                    return
                }
            } catch {
                print("⚠️ Could not compare database dates: \(error)")
            }
        }
        
        // Import shared database
        do {
            // Create local database directory if it doesn't exist
            try FileManager.default.createDirectory(at: currentDBPath, withIntermediateDirectories: true)
            
            // Copy shared database files to local location
            let dbFiles = ["ProjectZone.sqlite", "ProjectZone.sqlite-wal", "ProjectZone.sqlite-shm"]
            
            for dbFile in dbFiles {
                let sourceFile = "\(dbPath)/\(dbFile)"
                let destFile = currentDBPath.appendingPathComponent(dbFile)
                
                if FileManager.default.fileExists(atPath: sourceFile) {
                    // Remove existing file if it exists
                    if FileManager.default.fileExists(atPath: destFile.path) {
                        try FileManager.default.removeItem(at: destFile)
                    }
                    
                    try FileManager.default.copyItem(at: URL(fileURLWithPath: sourceFile), to: destFile)
                    print("✅ Imported \(dbFile) from shared location")
                }
            }
            
            print("✅ Database import completed")
            print("📁 Local database updated from shared location")
            
        } catch {
            print("❌ Database import failed: \(error)")
        }
    }
}

