//
//  TodosView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore

struct TodosView: View {
    @Bindable var project: Project
    @State private var newTodoTitle = ""
    @FocusState private var isAddingTodo: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Add todo field
            HStack {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(.blue)
                
                TextField("Nieuwe taak toevoegen...", text: $newTodoTitle)
                    .textFieldStyle(.plain)
                    .focused($isAddingTodo)
                    .onSubmit {
                        addTodo()
                    }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(.ultraThinMaterial)
            )
            
            // Todo list
            if project.todoItems.isEmpty {
                emptyState
            } else {
                ForEach(project.todoItems.sorted(by: { $0.createdDate > $1.createdDate }), id: \.id) { todo in
                    TodoRowView(todo: todo, onDelete: {
                        if let index = project.todoItems.firstIndex(where: { $0.id == todo.id }) {
                            project.todoItems.remove(at: index)
                        }
                    })
                }
            }
        }
        .padding(24)
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "checklist")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            
            Text("Geen taken")
                .font(.headline)
            
            Text("Voeg een taak toe om te beginnen")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
    
    private func addTodo() {
        let trimmedTitle = newTodoTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmedTitle.isEmpty else { return }
        
        let newTodo = TodoItem(title: trimmedTitle)
        project.todoItems.append(newTodo)
        
        newTodoTitle = ""
    }
}

struct TodoRowView: View {
    @Bindable var todo: TodoItem
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: {
                todo.isCompleted.toggle()
            }) {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(todo.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)
            
            Text(todo.title)
                .font(.system(size: 14))
                .strikethrough(todo.isCompleted)
                .foregroundColor(todo.isCompleted ? .secondary : .primary)
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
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
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Project.self, configurations: config)
    let project = Project(name: "Test Project")
    
    return TodosView(project: project)
        .modelContainer(container)
}

