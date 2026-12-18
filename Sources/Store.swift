import Foundation

/// One clipboard entry. Pinned snippets can also carry an optional label.
struct ClipItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var text: String
    var label: String?
    var date: Date
}

private struct SavedData: Codable {
    var pinned: [ClipItem]
    var recent: [ClipItem]
}

/// Holds pinned snippets and recent history, saved to
/// ~/Library/Application Support/Clippy/clips.json (readable only by you).
final class ClipStore: ObservableObject {
    @Published private(set) var pinned: [ClipItem] = []
    @Published private(set) var recent: [ClipItem] = []

    let maxRecent = 50
    private let fileURL: URL

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("Clippy", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.fileURL = dir.appendingPathComponent("clips.json")
        }
        load()
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let saved = try? JSONDecoder().decode(SavedData.self, from: data) else { return }
        pinned = saved.pinned
        recent = saved.recent
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(SavedData(pinned: pinned, recent: recent)) else { return }
        try? data.write(to: fileURL, options: [.atomic])
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
    }

    // MARK: History

    /// Something new was copied. Pinned text is never duplicated into Recent;
    /// text already in Recent moves back to the top.
    func addCopied(_ text: String) {
        if pinned.contains(where: { $0.text == text }) { return }
        recent.removeAll { $0.text == text }
        recent.insert(ClipItem(text: text, date: Date()), at: 0)
        if recent.count > maxRecent { recent.removeLast(recent.count - maxRecent) }
        save()
    }

    func delete(_ item: ClipItem) {
        pinned.removeAll { $0.id == item.id }
        recent.removeAll { $0.id == item.id }
        save()
    }

    func clearHistory() {
        recent.removeAll()
        save()
    }

    // MARK: Pins

    func pin(_ item: ClipItem) {
        recent.removeAll { $0.id == item.id }
        if !pinned.contains(where: { $0.text == item.text }) { pinned.append(item) }
        save()
    }

    func unpin(_ item: ClipItem) {
        pinned.removeAll { $0.id == item.id }
        recent.removeAll { $0.text == item.text }
        recent.insert(item, at: 0)
        if recent.count > maxRecent { recent.removeLast(recent.count - maxRecent) }
        save()
    }

    func addSnippet(text: String, label: String?) {
        recent.removeAll { $0.text == text }
        pinned.removeAll { $0.text == text }
        pinned.append(ClipItem(text: text, label: label, date: Date()))
        save()
    }

    func updateSnippet(_ item: ClipItem, text: String, label: String?) {
        guard let i = pinned.firstIndex(where: { $0.id == item.id }) else { return }
        pinned[i].text = text
        pinned[i].label = label
        save()
    }
}
