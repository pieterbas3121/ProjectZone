//
//  ArchiveView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore

struct ArchiveView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<Project> { $0.isArchived }, sort: \Project.createdDate, order: .reverse) private var archivedProjects: [Project]
    
    @State private var editingProject: Project?
    
    var body: some View {
        VStack(spacing: 0) {
            // Header - Fixed at top
            HStack {
                Text("Archief")
                    .font(.system(size: 28, weight: .bold))
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Sluiten")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .background(.ultraThinMaterial)
            
            // Content area - takes remaining space
            if archivedProjects.isEmpty {
                // Empty state - centered in remaining space
                VStack {
                    Spacer()
                    emptyState
                    Spacer()
                }
            } else {
                // Archive List - scrollable
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(archivedProjects, id: \.id) { project in
                            ArchivedProjectRowView(project: project)
                                .contextMenu {
                                    Button(action: {
                                        editingProject = project
                                    }) {
                                        Label("Bewerken", systemImage: "pencil.circle")
                                    }
                                    
                                    Divider()
                                    
                                    Button(action: {
                                        restoreProject(project)
                                    }) {
                                        Label("Herstellen", systemImage: "arrow.uturn.backward")
                                    }
                                    
                                    Divider()
                                    
                                    Button(role: .destructive, action: {
                                        modelContext.delete(project)
                                    }) {
                                        Label("Definitief verwijderen", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .padding(24)
                }
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .sheet(item: $editingProject) { project in
            EditProjectSheet(project: project)
        }
    }
    
    private var emptyState: some View {
        ContentUnavailableView(
            "Geen gearchiveerde projecten",
            systemImage: "archivebox",
            description: Text("Gearchiveerde projecten verschijnen hier")
        )
    }
    
    private func restoreProject(_ project: Project) {
        // Mark project as not archived
        project.isArchived = false
        
        // Move documents back from archive
        moveDocumentsFromArchive(for: project)
    }
    
    private func moveDocumentsFromArchive(for project: Project) {
        guard let baseDirectory = AppSettings.shared.baseProjectDirectory else { return }
        
        // Get archive directory
        let archiveDirectory = baseDirectory.appendingPathComponent("ARCHIEF")
        let projectArchiveDirectory = archiveDirectory.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
        
        // Get project directory
        let projectDirectory = baseDirectory.appendingPathComponent(AppSettings.sanitizeFileName(project.name))
        
        do {
            // Create project directory if it doesn't exist
            try FileManager.default.createDirectory(at: projectDirectory, withIntermediateDirectories: true)
            
            // Move each document back
            for document in project.documents {
                let sourceURL = document.fileURL
                let destinationURL = projectDirectory.appendingPathComponent(sourceURL.lastPathComponent)
                
                // Only move if file exists and destination doesn't exist
                if FileManager.default.fileExists(atPath: sourceURL.path) && !FileManager.default.fileExists(atPath: destinationURL.path) {
                    try FileManager.default.moveItem(at: sourceURL, to: destinationURL)
                    document.fileURL = destinationURL
                }
            }
            
            // Remove empty archive directory
            try? FileManager.default.removeItem(at: projectArchiveDirectory)
        } catch {
            print("Error moving documents from archive: \(error)")
        }
    }
}

struct ArchivedProjectRowView: View {
    let project: Project
    @State private var isHovered = false
    @State private var isExpanded = false
    @State private var hoverTimer: Timer?
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Icon
            Group {
                if let iconPath = project.iconImagePath,
                   let image = NSImage(contentsOfFile: iconPath) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: isExpanded ? 60 : 40, height: isExpanded ? 60 : 40)
                        .clipShape(RoundedRectangle(cornerRadius: isExpanded ? 12 : 8))
                        .opacity(0.7)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: isExpanded ? 12 : 8)
                            .fill(LinearGradient(
                                colors: [.gray.opacity(0.6), .secondary.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        
                        Image(systemName: "archivebox.fill")
                            .font(.system(size: isExpanded ? 24 : 16))
                            .foregroundStyle(.white)
                    }
                    .frame(width: isExpanded ? 60 : 40, height: isExpanded ? 60 : 40)
                }
            }
            
            // Content
            VStack(alignment: .leading, spacing: isExpanded ? 8 : 4) {
                HStack {
                    Text(project.name)
                        .font(.system(size: isExpanded ? 18 : 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("Gearchiveerd")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.2))
                        .cornerRadius(4)
                }
                
                if isExpanded {
                    Text(project.aiSummary)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topLeading)))
                    
                    HStack(spacing: 16) {
                        Label("\(project.documents.count)", systemImage: "doc.fill")
                        Label("\(project.todoItems.count)", systemImage: "checklist")
                        Label("\(project.contactMoments.count)", systemImage: "person.2.fill")
                        
                        Spacer()
                        
                        Text(project.createdDate, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            
            Spacer()
        }
        .padding(isExpanded ? 16 : 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isHovered ? Color.orange.opacity(0.3) : Color.primary.opacity(0.1), lineWidth: isHovered ? 2 : 1)
        )
        .scaleEffect(isHovered && isExpanded ? 1.01 : 1.0)
        .shadow(color: isHovered && isExpanded ? .orange.opacity(0.15) : .clear, radius: 12, x: 0, y: 4)
        .animation(.easeInOut(duration: 0.25), value: isExpanded)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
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
}

#Preview {
    ArchiveView()
        .modelContainer(for: Project.self, inMemory: true)
}
