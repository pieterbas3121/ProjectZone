//
//  ProjectZoneView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore
import UniformTypeIdentifiers

struct ProjectZoneView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    @Binding var isPresented: Bool
    
    @State private var selectedSection: ZoneSection = .documents
    @State private var isDropTargeted = false
    @State private var showingSuccess = false
    @State private var pulseAnimation = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [.blue.opacity(0.1), .purple.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    headerView
                    
                    HStack(spacing: 0) {
                        // Sidebar
                        sidebarView
                            .frame(width: 250)
                        
                        Divider()
                        
                        // Main content area
                        VStack(spacing: 0) {
                            // Content
                            contentView
                            
                            // Dropzone
                            dropZoneView
                                .frame(height: 120)
                        }
                    }
                }
            }
        }
        .onDrop(of: [.fileURL, .url, .text], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    isPresented = false
                }
            }) {
                Image(systemName: "arrow.left.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.escape, modifiers: [])
            
            Spacer()
            
            VStack(alignment: .center, spacing: 4) {
                Text(project.name)
                    .font(.system(size: 24, weight: .bold))
                
                Text("De Zone")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Spacer for symmetry
            Color.clear
                .frame(width: 24, height: 24)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(.ultraThinMaterial)
    }
    
    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Secties")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 16)
                .padding(.top, 16)
            
            ForEach(ZoneSection.allCases, id: \.self) { section in
                Button(action: { selectedSection = section }) {
                    HStack {
                        Image(systemName: section.icon)
                            .frame(width: 20)
                        Text(section.title)
                        Spacer()
                        Text("\(section.count(for: project))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(.secondary.opacity(0.2)))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        selectedSection == section ?
                        RoundedRectangle(cornerRadius: 8).fill(.blue.opacity(0.2)) :
                        RoundedRectangle(cornerRadius: 8).fill(.clear)
                    )
                }
                .buttonStyle(.plain)
            }
            
            Spacer()
            
            // AI Summary
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("AI Samenvatting", systemImage: "sparkles")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button(action: {
                        project.aiSummary = project.generateIntelligentSummary()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(.plain)
                    .help("Vernieuw AI Samenvatting")
                }
                
                Text(project.aiSummary)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(.ultraThinMaterial)
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 16)
        }
        .background(.ultraThinMaterial)
    }
    
    @ViewBuilder
    private var contentView: some View {
        ScrollView {
            switch selectedSection {
            case .documents:
                DocumentsView(project: project)
            case .todos:
                TodosView(project: project)
            case .projectMoments:
                ProjectMomentenView(project: project)
            case .contactPersons:
                ContactsView(project: project)
            case .contactMoments:
                ContactMomentenView(project: project)
            }
        }
    }
    
    private var dropZoneView: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: isDropTargeted ? "arrow.down.circle.fill" : "square.and.arrow.down")
                    .font(.system(size: 28))
                    .foregroundStyle(isDropTargeted ? .blue : .secondary)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dropzone")
                        .font(.headline)
                        .foregroundColor(isDropTargeted ? .blue : .primary)
                    
                    Text("Sleep documenten, links of emails hierheen")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isDropTargeted ? Color.blue : Color.secondary.opacity(0.3),
                        style: StrokeStyle(lineWidth: 2, dash: [10, 5])
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(isDropTargeted ? Color.blue.opacity(0.1) : Color.clear)
                    )
            )
            .padding(.horizontal, 24)
            .scaleEffect(isDropTargeted ? 1.02 : 1.0)
            .animation(.spring(response: 0.3), value: isDropTargeted)
            .opacity(isDropTargeted && pulseAnimation ? 0.8 : 1.0)
            .onChange(of: isDropTargeted) { oldValue, newValue in
                if newValue {
                    withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                        pulseAnimation = true
                    }
                } else {
                    pulseAnimation = false
                }
            }
            
            if showingSuccess {
                Text("✓ Toegevoegd!")
                    .font(.caption)
                    .foregroundColor(.green)
                    .transition(.opacity)
            }
        }
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                _ = provider.loadObject(ofClass: URL.self) { url, error in
                    guard let url = url else { return }
                    
                    DispatchQueue.main.async {
                        // Copy file to project directory
                        guard let projectDir = AppSettings.shared.getProjectDirectory(for: project.name) else {
                            print("No project directory found")
                            return
                        }
                        
                        let destinationURL = projectDir.appendingPathComponent(url.lastPathComponent)
                        
                        do {
                            // Copy the file if it doesn't exist
                            if !FileManager.default.fileExists(atPath: destinationURL.path) {
                                try FileManager.default.copyItem(at: url, to: destinationURL)
                            }
                            
                            let category = categorizeFile(url: destinationURL)
                            let document = Document(
                                name: destinationURL.lastPathComponent,
                                fileURL: destinationURL,
                                category: category
                            )
                            project.documents.append(document)
                            
                            withAnimation {
                                showingSuccess = true
                            }
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                withAnimation {
                                    showingSuccess = false
                                }
                            }
                        } catch {
                            print("Error copying file: \(error)")
                        }
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                _ = provider.loadObject(ofClass: URL.self) { url, error in
                    guard let url = url else { return }
                    
                    DispatchQueue.main.async {
                        // For web links, save as text file
                        guard let projectDir = AppSettings.shared.getProjectDirectory(for: project.name) else {
                            print("No project directory found")
                            return
                        }
                        
                        // Create a unique filename for the link
                        let linkFileName = "link_\(Date().timeIntervalSince1970).webloc"
                        let linkURL = projectDir.appendingPathComponent(linkFileName)
                        
                        // Save link as .webloc file (macOS web link format)
                        let weblocContent = """
                        <?xml version="1.0" encoding="UTF-8"?>
                        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
                        <plist version="1.0">
                        <dict>
                            <key>URL</key>
                            <string>\(url.absoluteString)</string>
                        </dict>
                        </plist>
                        """
                        
                        do {
                            try weblocContent.write(to: linkURL, atomically: true, encoding: .utf8)
                            
                            let document = Document(
                                name: url.absoluteString,
                                fileURL: linkURL,
                                category: .link
                            )
                            project.documents.append(document)
                            
                            withAnimation {
                                showingSuccess = true
                            }
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                withAnimation {
                                    showingSuccess = false
                                }
                            }
                        } catch {
                            print("Error saving link: \(error)")
                        }
                    }
                }
            }
        }
        return true
    }
    
    private func categorizeFile(url: URL) -> DocumentCategory {
        let ext = url.pathExtension.lowercased()
        
        if url.absoluteString.contains("mailto:") || ext == "eml" {
            return .email
        } else if url.scheme == "http" || url.scheme == "https" {
            return .link
        } else if ["pdf", "doc", "docx", "txt", "md", "pages"].contains(ext) {
            return .document
        }
        
        return .other
    }
}

enum ZoneSection: CaseIterable {
    case documents
    case todos
    case projectMoments
    case contactPersons
    case contactMoments
    
    var title: String {
        switch self {
        case .documents: return "Documenten"
        case .todos: return "Taken"
        case .projectMoments: return "Projectmomenten"
        case .contactPersons: return "Contactpersonen"
        case .contactMoments: return "Contactmomenten"
        }
    }
    
    var icon: String {
        switch self {
        case .documents: return "doc.fill"
        case .todos: return "checklist"
        case .projectMoments: return "flag.fill"
        case .contactPersons: return "person.3.fill"
        case .contactMoments: return "envelope.fill"
        }
    }
    
    func count(for project: Project) -> Int {
        switch self {
        case .documents: return project.documents.count
        case .todos: return project.todoItems.count
        case .projectMoments: return project.projectMoments.count
        case .contactPersons: return project.contacts.count
        case .contactMoments: return project.contactMoments.count
        }
    }
}

#Preview {
    @Previewable @State var isPresented = true
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Project.self, configurations: config)
    let project = Project(name: "Test Project", aiSummary: "Dit is een test project")
    
    return ProjectZoneView(project: project, isPresented: $isPresented)
        .modelContainer(container)
}

