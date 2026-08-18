//
//  ProjectListView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore
import UniformTypeIdentifiers

struct ProjectListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Project> { !$0.isArchived }, sort: \Project.sortOrder, order: .forward) private var projects: [Project]
    @State private var selectedProject: Project?
    @State private var showingZone = false
    @State private var showingNewProjectSheet = false
    @State private var showingOnboarding = !AppSettings.shared.hasCompletedOnboarding
    @State private var editingProject: Project?
    @State private var showingSettings = false
    @State private var showingArchive = false
    
    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Projecten")
                        .font(.system(size: 28, weight: .bold))
                    
                    Spacer()
                    
                    HStack(spacing: 12) {
                        Button(action: { showingArchive = true }) {
                            Image(systemName: "archivebox")
                                .font(.system(size: 18))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Archief")
                        
                        Button(action: { showingSettings = true }) {
                            Image(systemName: "gear")
                                .font(.system(size: 18))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Instellingen")
                        
                        Button(action: { showingNewProjectSheet = true }) {
                            HStack(spacing: 6) {
                                Image(systemName: "plus.circle.fill")
                                Text("Nieuw Project")
                            }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue)
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .background(.ultraThinMaterial)
                
                // Content area - takes remaining space
                if projects.isEmpty {
                    // Empty state - centered in remaining space
                    VStack {
                        Spacer()
                        emptyState
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(projects.enumerated()), id: \.offset) { index, project in
                                ProjectRowView(project: project)
                                    .onDrag {
                                        NSItemProvider(object: project.id.uuidString as NSString)
                                    } preview: {
                                        ProjectRowView(project: project)
                                            .frame(width: 500)
                                            .opacity(0.8)
                                    }
                                    .onDrop(of: [.text], delegate: DropViewDelegate(
                                        destinationItem: project,
                                        projects: projects,
                                        moveAction: moveProjects
                                    ))
                                    .onTapGesture {
                                        selectedProject = project
                                        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                                            showingZone = true
                                        }
                                    }
                                    .contextMenu {
                                        Button(action: {
                                            selectedProject = project
                                            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                                                showingZone = true
                                            }
                                        }) {
                                            Label("Open Project", systemImage: "arrow.right.circle")
                                        }
                                        
                                        Button(action: {
                                            editingProject = project
                                        }) {
                                            Label("Edit Project", systemImage: "pencil.circle")
                                        }
                                        
                                        Divider()
                                        
                                        Button(action: {
                                            project.aiSummary = project.generateIntelligentSummary()
                                        }) {
                                            Label("Vernieuw AI Samenvatting", systemImage: "sparkles")
                                        }
                                        
                                        Divider()
                                        
                                        Button(action: {
                                            archiveProject(project)
                                        }) {
                                            Label("Archiveren", systemImage: "archivebox")
                                        }
                                        
                                        Divider()
                                        
                                        Button(role: .destructive, action: {
                                            modelContext.delete(project)
                                        }) {
                                            Label("Verwijder", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .padding(24)
                    }
                }
            }
            .frame(minWidth: 600, minHeight: 400)
        } detail: {
            if showingZone, let project = selectedProject {
                ProjectZoneView(project: project, isPresented: $showingZone)
                    .transition(AnyTransition.asymmetric(
                        insertion: AnyTransition.scale(scale: 0.9).combined(with: .opacity),
                        removal: AnyTransition.scale(scale: 1.1).combined(with: .opacity)
                    ))
            } else {
                ContentUnavailableView(
                    "Selecteer een project",
                    systemImage: "folder.fill",
                    description: Text("Kies een project om naar de Zone te gaan")
                )
            }
        }
        .sheet(isPresented: $showingNewProjectSheet) {
            NewProjectSheet(isPresented: $showingNewProjectSheet, onCreate: { project in
                // Set sortOrder to be at the top
                project.sortOrder = (projects.map(\.sortOrder).max() ?? -1) + 1
                modelContext.insert(project)
            })
        }
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView(isPresented: $showingOnboarding)
                .interactiveDismissDisabled()
        }
        .sheet(item: $editingProject) { project in
            EditProjectSheet(project: project)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showingArchive) {
            ArchiveView()
        }
        .task {
            // Load sample data on first launch
            SampleData.createSampleProjects(modelContext: modelContext)
            
            // Remove duplicates on app launch
            removeDuplicateProjects()
            
            // Migrate project directories to new location
            migrateProjectDirectories()
            
            // Fix icon paths for existing projects
            fixProjectIconPaths()
            
            // Test icon loading
            testIconLoading()
        }
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button(action: { showingNewProjectSheet = true }) {
                    Label("Nieuw Project", systemImage: "plus")
                }
                .keyboardShortcut("n", modifiers: .command)
            }
        }
    }
    
    private var emptyState: some View {
        ContentUnavailableView(
            "Geen projecten",
            systemImage: "folder.badge.plus",
            description: Text("Maak je eerste project aan om te beginnen")
        )
    }
    
    private func removeDuplicateProjects() {
        let descriptor = FetchDescriptor<Project>()
        let allProjects = (try? modelContext.fetch(descriptor)) ?? []
        
        // First, remove exact UUID duplicates
        var seenUUIDs = Set<UUID>()
        var projectsToDelete: [Project] = []
        
        for project in allProjects {
            if seenUUIDs.contains(project.id) {
                print("🗑️ Found duplicate UUID: \(project.id) for project: \(project.name)")
                projectsToDelete.append(project)
            } else {
                seenUUIDs.insert(project.id)
            }
        }
        
        // Delete UUID duplicates
        for project in projectsToDelete {
            modelContext.delete(project)
        }
        
        // Then, remove name duplicates
        let remainingProjects = allProjects.filter { !projectsToDelete.contains($0) }
        let groupedProjects = Dictionary(grouping: remainingProjects) { $0.name }
        
        for (projectName, projects) in groupedProjects {
            if projects.count > 1 {
                print("🔧 Found \(projects.count) name duplicates for project: \(projectName)")
                
                // Keep the first project (oldest by creation date)
                let sortedProjects = projects.sorted { $0.createdDate < $1.createdDate }
                let projectToKeep = sortedProjects.first!
                
                // Delete the duplicates
                for duplicateProject in sortedProjects.dropFirst() {
                    print("🗑️ Deleting name duplicate: \(duplicateProject.name) (ID: \(duplicateProject.id))")
                    modelContext.delete(duplicateProject)
                }
                
                print("✅ Kept project: \(projectToKeep.name) (ID: \(projectToKeep.id))")
            }
        }
        
        try? modelContext.save()
    }
    
    private func migrateProjectDirectories() {
        print("🔄 Migrating project directories to new location...")
        
        // Old location (where projects currently are)
        let oldBaseDir = URL(fileURLWithPath: "/Users/\(NSUserName())/Documents/ProjectZone")
        
        // New location (where projects should be)
        guard let newBaseDir = AppSettings.shared.baseProjectDirectory else {
            print("❌ Could not get new base directory")
            return
        }
        
        print("📁 Old base directory: \(oldBaseDir.path)")
        print("📁 New base directory: \(newBaseDir.path)")
        
        // Check if old directory exists
        guard FileManager.default.fileExists(atPath: oldBaseDir.path) else {
            print("ℹ️ Old directory doesn't exist, no migration needed")
            return
        }
        
        do {
            let oldContents = try FileManager.default.contentsOfDirectory(atPath: oldBaseDir.path)
            print("📋 Found \(oldContents.count) items in old directory: \(oldContents)")
            
            for item in oldContents {
                let oldPath = oldBaseDir.appendingPathComponent(item)
                let newPath = newBaseDir.appendingPathComponent(item)
                
                // Skip if it's not a directory
                var isDirectory: ObjCBool = false
                guard FileManager.default.fileExists(atPath: oldPath.path, isDirectory: &isDirectory),
                      isDirectory.boolValue else {
                    print("⏭️ Skipping non-directory: \(item)")
                    continue
                }
                
                // Skip if already exists in new location
                if FileManager.default.fileExists(atPath: newPath.path) {
                    print("⏭️ Already exists in new location: \(item)")
                    continue
                }
                
                print("🔄 Migrating: \(item)")
                try FileManager.default.moveItem(at: oldPath, to: newPath)
                print("✅ Migrated: \(item)")
            }
            
            print("✅ Project directory migration completed")
        } catch {
            print("❌ Error during migration: \(error)")
        }
    }
    
    private func testIconLoading() {
        print("🧪 Testing icon loading...")
        
        // Test with a known project
        let testProjectName = "Agile Portfolio | Hogeschool Utrecht"
        let testIconPath = "icon.png"
        
        print("🧪 Testing with project: \(testProjectName)")
        print("🧪 Testing with icon path: \(testIconPath)")
        
        if let baseDir = AppSettings.shared.baseProjectDirectory {
            print("🧪 Base directory: \(baseDir.path)")
            
            let projectDir = baseDir.appendingPathComponent(AppSettings.sanitizeFileName(testProjectName))
            print("🧪 Project directory: \(projectDir.path)")
            
            let iconURL = projectDir.appendingPathComponent(testIconPath)
            print("🧪 Icon URL: \(iconURL.path)")
            
            let exists = FileManager.default.fileExists(atPath: iconURL.path)
            print("🧪 Icon exists: \(exists)")
            
            if exists {
                if let image = NSImage(contentsOfFile: iconURL.path) {
                    print("🧪 ✅ Successfully loaded test icon!")
                } else {
                    print("🧪 ❌ Failed to load test icon")
                }
            }
        }
        
        // Test the actual loadProjectIcon function
        let result = AppSettings.shared.loadProjectIcon(iconPath: testIconPath, projectName: testProjectName)
        print("🧪 LoadProjectIcon result: \(result != nil ? "SUCCESS" : "FAILED")")
    }
    
    private func fixProjectIconPaths() {
        let descriptor = FetchDescriptor<Project>()
        let allProjects = (try? modelContext.fetch(descriptor)) ?? []
        
        print("🔧 Fixing icon paths for \(allProjects.count) projects...")
        
        for project in allProjects {
            // Check if project has an icon path
            if let iconPath = project.iconImagePath {
                print("🔍 Checking project: \(project.name) with icon path: \(iconPath)")
                
                // If the path is not "icon.png", try to fix it
                if iconPath != "icon.png" {
                    print("⚠️ Project \(project.name) has non-standard icon path: \(iconPath)")
                    
                    // Try to find the icon file in the project directory
                    if let projectDir = AppSettings.shared.getProjectDirectory(for: project.name) {
                        let iconURL = projectDir.appendingPathComponent("icon.png")
                        
                        // Check if icon.png exists in the project directory
                        if FileManager.default.fileExists(atPath: iconURL.path) {
                            print("✅ Found icon.png in project directory, updating path")
                            project.iconImagePath = "icon.png"
                        } else {
                            // Try to find any icon file with the old path
                            let oldIconURL = projectDir.appendingPathComponent(iconPath)
                            if FileManager.default.fileExists(atPath: oldIconURL.path) {
                                // Copy the old icon to icon.png
                                do {
                                    try FileManager.default.copyItem(at: oldIconURL, to: iconURL)
                                    project.iconImagePath = "icon.png"
                                    print("✅ Copied old icon to icon.png and updated path")
                                } catch {
                                    print("❌ Failed to copy old icon: \(error)")
                                }
                            } else {
                                // Try to find the icon at the absolute path
                                if FileManager.default.fileExists(atPath: iconPath) {
                                    print("🔍 Found icon at absolute path, copying to project directory...")
                                    do {
                                        try FileManager.default.copyItem(atPath: iconPath, toPath: iconURL.path)
                                        project.iconImagePath = "icon.png"
                                        print("✅ Copied absolute path icon to project directory and updated path")
                                    } catch {
                                        print("❌ Failed to copy absolute path icon: \(error)")
                                    }
                                } else {
                                    print("❌ No icon file found for project: \(project.name)")
                                    project.iconImagePath = nil
                                }
                            }
                        }
                    }
                } else {
                    print("✅ Project \(project.name) already has correct icon path")
                }
            } else {
                print("ℹ️ Project \(project.name) has no icon path")
            }
        }
        
        try? modelContext.save()
        print("✅ Icon path fixing completed")
    }
    
    private func moveProjects(from source: Project, to destination: Project) {
        guard source.id != destination.id else { return }
        
        var updatedProjects = projects.map { $0 }
        
        guard let sourceIndex = updatedProjects.firstIndex(where: { $0.id == source.id }),
              let destinationIndex = updatedProjects.firstIndex(where: { $0.id == destination.id }) else {
            return
        }
        
        updatedProjects.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: destinationIndex > sourceIndex ? destinationIndex + 1 : destinationIndex)
        
        // Update sortOrder for all projects
        for (index, project) in updatedProjects.enumerated() {
            project.sortOrder = index
        }
    }
    
    private func archiveProject(_ project: Project) {
        // Mark project as archived
        project.isArchived = true
        
        // Move documents to archive folder
        moveDocumentsToArchive(for: project)
    }
    
    private func moveDocumentsToArchive(for project: Project) {
        guard let baseDirectory = AppSettings.shared.baseProjectDirectory else { return }
        
        // Create archive directory
        let archiveDirectory = baseDirectory.appendingPathComponent("ARCHIEF")
        let projectArchiveDirectory = archiveDirectory.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
        
        do {
            try FileManager.default.createDirectory(at: projectArchiveDirectory, withIntermediateDirectories: true)
            
            // Move each document
            for document in project.documents {
                let sourceURL = document.fileURL
                let destinationURL = projectArchiveDirectory.appendingPathComponent(sourceURL.lastPathComponent)
                
                // Only move if file exists and destination doesn't exist
                if FileManager.default.fileExists(atPath: sourceURL.path) && !FileManager.default.fileExists(atPath: destinationURL.path) {
                    try FileManager.default.moveItem(at: sourceURL, to: destinationURL)
                    document.fileURL = destinationURL
                }
            }
        } catch {
            print("Error moving documents to archive: \(error)")
        }
    }
}

struct DropViewDelegate: DropDelegate {
    let destinationItem: Project
    let projects: [Project]
    let moveAction: (Project, Project) -> Void
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
    
    func performDrop(info: DropInfo) -> Bool {
        return true
    }
    
    func dropEntered(info: DropInfo) {
        guard let items = info.itemProviders(for: [.text]).first else { return }
        
        items.loadItem(forTypeIdentifier: "public.text", options: nil) { (data, error) in
            guard let data = data as? Data,
                  let uuidString = String(data: data, encoding: .utf8),
                  let sourceId = UUID(uuidString: uuidString),
                  let sourceProject = projects.first(where: { $0.id == sourceId }) else {
                return
            }
            
            DispatchQueue.main.async {
                moveAction(sourceProject, destinationItem)
            }
        }
    }
}

struct ProjectRowView: View {
    let project: Project
    @State private var isHovered = false
    @State private var isExpanded = false
    @State private var hoverTimer: Timer?
    @State private var isDragging = false
    @State private var projectIcon: NSImage?
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Icon
            Group {
                if let image = projectIcon {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: isExpanded ? 60 : 40, height: isExpanded ? 60 : 40)
                        .clipShape(RoundedRectangle(cornerRadius: isExpanded ? 12 : 8))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: isExpanded ? 12 : 8)
                            .fill(LinearGradient(
                                colors: [.blue.opacity(0.6), .purple.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        
                        Image(systemName: "folder.fill")
                            .font(.system(size: isExpanded ? 24 : 16))
                            .foregroundStyle(.white)
                    }
                    .frame(width: isExpanded ? 60 : 40, height: isExpanded ? 60 : 40)
                }
            }
            
            // Content
            VStack(alignment: .leading, spacing: isExpanded ? 8 : 4) {
                Text(project.name)
                    .font(.system(size: isExpanded ? 18 : 16, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                if isExpanded {
                    Text(project.aiSummary)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .transition(.opacity)
                    
                    HStack(spacing: 16) {
                        Label("\(project.documents.count)", systemImage: "doc.fill")
                        Label("\(project.todoItems.count)", systemImage: "checklist")
                        Label("\(project.contactMoments.count)", systemImage: "person.2.fill")
                        
                        // Laatste contact indicator
                        if let days = project.daysSinceLastContact {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.fill")
                                    .foregroundColor(project.lastContactColor)
                                Text("\(days)d")
                                    .foregroundColor(project.lastContactColor)
                                    .fontWeight(.medium)
                            }
                        } else {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.fill")
                                    .foregroundColor(.secondary)
                                Text("Geen contact")
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        Text(project.createdDate, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .transition(.opacity)
                }
            }
            
            Spacer()
            
            // Subtle drag indicator - alleen bij hover
            if isHovered {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 4)
                    .transition(.opacity)
            }
        }
        .padding(isExpanded ? 16 : 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isHovered ? Color.blue.opacity(0.3) : Color.primary.opacity(0.1), lineWidth: isHovered ? 2 : 1)
        )
        .scaleEffect(1.0)
        .opacity(isDragging ? 0.5 : 1.0)
        .animation(.easeInOut(duration: 0.25), value: isExpanded)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .animation(.easeInOut(duration: 0.15), value: isDragging)
        .onAppear {
            loadProjectIcon()
        }
        .onChange(of: project.iconImagePath) { oldValue, newValue in
            print("🔄 Icon path changed from '\(oldValue ?? "nil")' to '\(newValue ?? "nil")'")
            loadProjectIcon()
        }
        .onChange(of: project.name) { _, _ in
            // Also reload icon when project name changes (in case directory structure changed)
            loadProjectIcon()
        }
        .onHover { hovering in
            isHovered = hovering
            
            if hovering {
                // Expand with smooth animation
                withAnimation(.easeOut(duration: 0.3)) {
                    isExpanded = true
                }
                
                // Start timer to collapse after 5 seconds
                hoverTimer?.invalidate()
                hoverTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { _ in
                    withAnimation(.easeIn(duration: 0.3)) {
                        isExpanded = false
                    }
                }
            } else {
                // Cancel timer and collapse when mouse leaves
                hoverTimer?.invalidate()
                withAnimation(.easeIn(duration: 0.25)) {
                    isExpanded = false
                }
            }
        }
    }
    
    private func loadProjectIcon() {
        print("🔄 Loading icon for project: \(project.name)")
        if let iconPath = project.iconImagePath {
            print("📂 Project has icon path: \(iconPath)")
            let loadedIcon = AppSettings.shared.loadProjectIcon(iconPath: iconPath, projectName: project.name)
            if let loadedIcon = loadedIcon {
                print("✅ Icon loaded successfully for project: \(project.name)")
                DispatchQueue.main.async {
                    self.projectIcon = loadedIcon
                }
            } else {
                print("❌ Failed to load icon for project: \(project.name)")
                DispatchQueue.main.async {
                    self.projectIcon = nil
                }
            }
        } else {
            print("📂 Project has no icon path: \(project.name)")
            DispatchQueue.main.async {
                self.projectIcon = nil
            }
        }
    }
}

#Preview {
    ProjectListView()
        .modelContainer(for: Project.self, inMemory: true)
}

