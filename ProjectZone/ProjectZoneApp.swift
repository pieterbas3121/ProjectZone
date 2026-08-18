//
//  ProjectZoneApp.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore

@main
struct ProjectZoneApp: App {
    var sharedModelContainer: ModelContainer = {
        let appGroupID = "group.DarkAlley.ProjectZone"
        let storeURL = ProjectZoneCoreStore.sharedStoreURL(appGroupID: appGroupID)

        do {
            return try ProjectZoneCoreStore.makeSharedModelContainer(appGroupID: appGroupID)
        } catch {
            // If there's a schema mismatch, try to delete the old database and create a new one
            print("ModelContainer creation failed: \(error)")
            
            try? FileManager.default.removeItem(at: storeURL)
            print("Deleted old database at: \(storeURL)")
            
            // Try again
            do {
                return try ProjectZoneCoreStore.makeSharedModelContainer(appGroupID: appGroupID)
            } catch {
                fatalError("Could not create ModelContainer even after cleanup: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ProjectListView()
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1200, height: 800)
    }
}
