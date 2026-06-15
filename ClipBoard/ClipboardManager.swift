import Foundation
import AppKit
import Combine

class ClipboardManager: ObservableObject {
    static let shared = ClipboardManager()

    @Published var items: [ClipboardItem] = []
    @Published var searchText: String = ""

    private let storageDir: URL
    private let historyFile: URL
    private var lastChangeCount: Int = NSPasteboard.general.changeCount
    private var timer: Timer?

    private let defaults = UserDefaults.standard
    private let retentionDaysKey = "retentionDays"

    var retentionDays: Int {
        get { defaults.integer(forKey: retentionDaysKey) == 0 ? 3 : defaults.integer(forKey: retentionDaysKey) }
        set { defaults.set(newValue, forKey: retentionDaysKey) }
    }

    var filteredItems: [ClipboardItem] {
        let sorted = items.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned }
            return a.timestamp > b.timestamp
        }
        guard !searchText.isEmpty else { return sorted }
        let query = searchText.lowercased()
        return sorted.filter { item in
            if let text = item.textContent, text.lowercased().contains(query) {
                return true
            }
            return false
        }
    }

    var totalCount: Int { items.count }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        storageDir = appSupport.appendingPathComponent("ClipBoard")
        historyFile = storageDir.appendingPathComponent("history.json")

        try? FileManager.default.createDirectory(at: storageDir, withIntermediateDirectories: true)
        loadHistory()
        cleanExpired()
        startMonitoring()
    }

    // MARK: - Clipboard Monitoring

    private func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    private func checkClipboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        if let text = pb.string(forType: .string), !text.isEmpty {
            addItem(ClipboardItem(text: text))
        } else if let image = pb.readObjects(forClasses: [NSImage.self], options: nil)?.first as? NSImage {
            let item = ClipboardItem(image: image)
            saveImage(image, fileName: item.imageFileName!)
            addItem(item)
        }
    }

    private func addItem(_ item: ClipboardItem) {
        // Deduplicate: skip if same content as the latest item
        if let latest = items.last {
            if latest.type == .text && item.type == .text && latest.textContent == item.textContent { return }
            if latest.type == .image && item.type == .image { return }
        }

        items.append(item)
        saveHistory()
    }

    // MARK: - Actions

    func copyToClipboard(_ item: ClipboardItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.type {
        case .text:
            pb.setString(item.textContent ?? "", forType: .string)
        case .image:
            if let image = item.loadImage(in: storageDir) {
                pb.writeObjects([image])
            }
        }
    }

    func togglePin(_ item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isPinned.toggle()
        saveHistory()
    }

    func deleteItem(_ item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
        if item.type == .image, let fileName = item.imageFileName {
            try? FileManager.default.removeItem(at: storageDir.appendingPathComponent(fileName))
        }
        saveHistory()
    }

    func cleanExpired() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -retentionDays, to: Date()) ?? Date()
        let expired = items.filter { !$0.isPinned && $0.timestamp < cutoff }
        for item in expired {
            if item.type == .image, let fileName = item.imageFileName {
                try? FileManager.default.removeItem(at: storageDir.appendingPathComponent(fileName))
            }
        }
        items.removeAll { !$0.isPinned && $0.timestamp < cutoff }
        saveHistory()
    }

    // MARK: - Persistence

    private func loadHistory() {
        guard let data = try? Data(contentsOf: historyFile),
              let decoded = try? JSONDecoder().decode([ClipboardItem].self, from: data)
        else { return }
        items = decoded
    }

    private func saveHistory() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: historyFile, options: .atomic)
    }

    private func saveImage(_ image: NSImage, fileName: String) {
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:])
        else { return }
        try? png.write(to: storageDir.appendingPathComponent(fileName))
    }
}
