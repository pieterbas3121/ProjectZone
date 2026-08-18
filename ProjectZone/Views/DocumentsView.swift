//
//  DocumentsView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore

struct DocumentsView: View {
    @Bindable var project: Project
    @State private var selectedDocument: Document?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if project.documents.isEmpty {
                emptyState
            } else {
                ForEach(project.documents.sorted(by: { $0.addedDate > $1.addedDate }), id: \.id) { document in
                    DocumentRowView(document: document)
                        .contextMenu {
                            Button("Open") {
                                NSWorkspace.shared.open(document.fileURL)
                            }
                            Button("Toon in Finder") {
                                NSWorkspace.shared.selectFile(document.fileURL.path, inFileViewerRootedAtPath: "")
                            }
                            Divider()
                            Button("Verwijder", role: .destructive) {
                                if let index = project.documents.firstIndex(where: { $0.id == document.id }) {
                                    project.documents.remove(at: index)
                                }
                            }
                        }
                }
            }
        }
        .padding(24)
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            
            Text("Geen documenten")
                .font(.headline)
            
            Text("Sleep bestanden naar de dropzone om ze toe te voegen")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

struct DocumentRowView: View {
    let document: Document
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(categoryColor.opacity(0.2))
                
                Image(systemName: document.icon)
                    .foregroundStyle(categoryColor)
            }
            .frame(width: 40, height: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(document.name)
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text(document.category.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(document.addedDate, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Button(action: {
                NSWorkspace.shared.open(document.fileURL)
            }) {
                Image(systemName: "arrow.up.right.circle")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(.ultraThinMaterial)
        )
    }
    
    private var categoryColor: Color {
        switch document.category {
        case .document: return .blue
        case .link: return .purple
        case .email: return .green
        case .other: return .gray
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Project.self, configurations: config)
    let project = Project(name: "Test Project")
    
    return DocumentsView(project: project)
        .modelContainer(container)
}

