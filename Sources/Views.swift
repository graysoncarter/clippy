import SwiftUI

enum Theme {
    static let bg = Color(red: 0.10, green: 0.10, blue: 0.11)
    static let field = Color.white.opacity(0.07)
    static let row = Color.white.opacity(0.045)
    static let rowHover = Color.white.opacity(0.10)
    static let text = Color.white.opacity(0.92)
    static let dim = Color.white.opacity(0.50)
    static let accent = Color(red: 0.45, green: 0.72, blue: 1.0)
    static let pin = Color(red: 1.0, green: 0.78, blue: 0.35)
    static let danger = Color(red: 1.0, green: 0.42, blue: 0.40)
    static let success = Color(red: 0.42, green: 0.86, blue: 0.55)
}

// Small state holders. (Used instead of @State, which needs full Xcode to compile.)
final class ContentUIState: ObservableObject {
    @Published var query = ""
    @Published var editing: EditTarget?
    @Published var copiedID: UUID?
    @Published var confirmingClear = false
}

final class HoverState: ObservableObject {
    @Published var on = false
}

final class EditorForm: ObservableObject {
    @Published var label: String
    @Published var text: String
    init(label: String, text: String) { self.label = label; self.text = text }
}

/// What the snippet editor is working on.
enum EditTarget: Identifiable {
    case new
    case existing(ClipItem)
    var id: String {
        switch self {
        case .new: return "new"
        case .existing(let item): return item.id.uuidString
        }
    }
}

struct ContentView: View {
    @ObservedObject var store: ClipStore
    @ObservedObject var watcher: ClipboardWatcher
    @ObservedObject var loginItem: LoginItem
    /// Copy the text, then close the dropdown.
    let onCopy: (ClipItem) -> Void
    let onQuit: () -> Void

    @StateObject private var ui = ContentUIState()

    var body: some View {
        Group {
            if let editing = ui.editing {
                SnippetEditor(target: editing, onSave: { text, label in
                    switch editing {
                    case .new: store.addSnippet(text: text, label: label)
                    case .existing(let item): store.updateSnippet(item, text: text, label: label)
                    }
                    ui.editing = nil
                }, onCancel: { ui.editing = nil })
            } else {
                main
            }
        }
        .frame(width: 380, height: 520)
        .background(Theme.bg)
        .preferredColorScheme(.dark)
    }

    // MARK: Main list

    private var main: some View {
        VStack(spacing: 0) {
            header
            searchField
            if watcher.accessDenied { accessBanner }
            list
            footer
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "paperclip")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Theme.accent)
            Text("Clippy")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Theme.text)
            Spacer()
            IconButton(symbol: "plus", help: "New pinned snippet") { ui.editing = .new }
            Menu {
                Toggle("Open at Login", isOn: Binding(get: { loginItem.enabled }, set: { loginItem.set($0) }))
                Button("Clear History…") { ui.confirmingClear = true }
                    .disabled(store.recent.isEmpty)
                Divider()
                Button("Quit Clippy", action: onQuit)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 14))
                    .foregroundColor(Theme.dim)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("More")
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .alert("Clear all history?", isPresented: $ui.confirmingClear) {
            Button("Clear", role: .destructive) { store.clearHistory() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Everything in Recent will be removed. Pinned snippets stay.")
        }
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundColor(Theme.dim)
            TextField("Search", text: $ui.query)
                .textFieldStyle(.plain)
                .foregroundColor(Theme.text)
            if !ui.query.isEmpty {
                Button { ui.query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(Theme.dim)
                }
                .buttonStyle(.plain)
            }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.field))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var accessBanner: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Clippy isn't allowed to read the clipboard.")
                .font(.system(size: 12, weight: .semibold))
            Text("Allow it in System Settings → Privacy & Security, then reopen Clippy.")
                .font(.system(size: 11))
                .foregroundColor(Theme.dim)
            Button("Open System Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                    NSWorkspace.shared.open(url)
                }
            }
            .font(.system(size: 11))
        }
        .foregroundColor(Theme.text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.danger.opacity(0.18)))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func matches(_ item: ClipItem) -> Bool {
        let q = ui.query.trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return true }
        return item.text.localizedCaseInsensitiveContains(q)
            || (item.label ?? "").localizedCaseInsensitiveContains(q)
    }

    private var list: some View {
        let pinned = store.pinned.filter(matches)
        let recent = store.recent.filter(matches)
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 4) {
                if !pinned.isEmpty {
                    SectionHeader(title: "Pinned", count: pinned.count)
                    ForEach(pinned) { item in row(item, isPinned: true) }
                }
                SectionHeader(title: "Recent", count: recent.count)
                    .padding(.top, pinned.isEmpty ? 0 : 8)
                if recent.isEmpty {
                    Text(ui.query.isEmpty ? "Copy some text and it will show up here." : "No matches.")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.dim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else {
                    ForEach(recent) { item in row(item, isPinned: false) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .scrollIndicators(.never)
    }

    private func row(_ item: ClipItem, isPinned: Bool) -> some View {
        ClipRow(
            item: item,
            isPinned: isPinned,
            copied: ui.copiedID == item.id,
            onCopy: { copy(item) },
            onPin: { isPinned ? store.unpin(item) : store.pin(item) },
            onEdit: isPinned ? { ui.editing = .existing(item) } : nil,
            onDelete: {
                watcher.clearIfCurrent(item.text)
                store.delete(item)
            }
        )
    }

    private func copy(_ item: ClipItem) {
        ui.copiedID = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [ui] in
            onCopy(item)
            ui.copiedID = nil
            ui.query = ""
        }
    }

    private var footer: some View {
        HStack {
            Text("⌃⌥V to open  ·  click an item to copy")
            Spacer()
        }
        .font(.system(size: 10.5))
        .foregroundColor(Theme.dim)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .overlay(Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1), alignment: .top)
    }
}

struct SectionHeader: View {
    let title: String
    let count: Int
    var body: some View {
        HStack(spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.6)
            Text("\(count)")
                .font(.system(size: 10))
                .opacity(0.7)
        }
        .foregroundColor(Theme.dim)
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
    }
}

struct ClipRow: View {
    let item: ClipItem
    let isPinned: Bool
    let copied: Bool
    let onCopy: () -> Void
    let onPin: () -> Void
    let onEdit: (() -> Void)?
    let onDelete: () -> Void

    @StateObject private var hover = HoverState()

    private var preview: String {
        let flat = item.text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ↵ ")
        return String(flat.prefix(300))
    }

    private static func age(of date: Date) -> String {
        let seconds = Date().timeIntervalSince(date)
        if seconds < 60 { return "just now" }
        return relative.localizedString(for: date, relativeTo: Date())
    }

    private static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f
    }()

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                if let label = item.label, !label.isEmpty {
                    Text(label)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                }
                Text(preview)
                    .font(.system(size: 12))
                    .foregroundColor(item.label?.isEmpty == false ? Theme.dim : Theme.text)
                    .lineLimit(2)
                    .truncationMode(.tail)
                if !isPinned {
                    Text(Self.age(of: item.date))
                        .font(.system(size: 10))
                        .foregroundColor(Theme.dim.opacity(0.8))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            IconButton(symbol: copied ? "checkmark" : "doc.on.doc",
                       help: "Copy",
                       tint: copied ? Theme.success : Theme.accent,
                       action: onCopy)
            if let onEdit {
                IconButton(symbol: "pencil", help: "Edit snippet", action: onEdit)
            }
            IconButton(symbol: isPinned ? "pin.slash" : "pin",
                       help: isPinned ? "Unpin" : "Pin",
                       tint: isPinned ? Theme.pin : Theme.dim,
                       action: onPin)
            IconButton(symbol: "trash", help: "Delete", hoverTint: Theme.danger, action: onDelete)
        }
        .padding(.leading, 10)
        .padding(.trailing, 6)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(copied ? Theme.success.opacity(0.15) : (hover.on ? Theme.rowHover : Theme.row))
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onCopy)
        .onHover { hover.on = $0 }
        .help(item.text.count > 300 ? String(item.text.prefix(600)) : "")
    }
}

struct IconButton: View {
    let symbol: String
    let help: String
    var tint: Color = Theme.dim
    var hoverTint: Color? = nil
    let action: () -> Void

    @StateObject private var hover = HoverState()

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(hover.on ? (hoverTint ?? Theme.text) : tint)
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 6).fill(hover.on ? Color.white.opacity(0.10) : .clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover.on = $0 }
        .help(help)
    }
}

struct SnippetEditor: View {
    let target: EditTarget
    let onSave: (String, String?) -> Void
    let onCancel: () -> Void

    @StateObject private var form: EditorForm

    init(target: EditTarget, onSave: @escaping (String, String?) -> Void, onCancel: @escaping () -> Void) {
        self.target = target
        self.onSave = onSave
        self.onCancel = onCancel
        switch target {
        case .new:
            _form = StateObject(wrappedValue: EditorForm(label: "", text: ""))
        case .existing(let item):
            _form = StateObject(wrappedValue: EditorForm(label: item.label ?? "", text: item.text))
        }
    }

    private var canSave: Bool { !form.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text({ if case .new = target { return "New pinned snippet" } else { return "Edit snippet" } }())
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text)
                Spacer()
            }
            Text("LABEL (OPTIONAL)").font(.system(size: 10, weight: .semibold)).foregroundColor(Theme.dim)
            TextField("e.g. Calendly link", text: $form.label)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundColor(Theme.text)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.field))
            Text("TEXT").font(.system(size: 10, weight: .semibold)).foregroundColor(Theme.dim)
            TextEditor(text: $form.text)
                .font(.system(size: 13))
                .foregroundColor(Theme.text)
                .scrollContentBackground(.hidden)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.field))
            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    let trimmedLabel = form.label.trimmingCharacters(in: .whitespaces)
                    onSave(form.text, trimmedLabel.isEmpty ? nil : trimmedLabel)
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!canSave)
            }
        }
        .padding(14)
    }
}
