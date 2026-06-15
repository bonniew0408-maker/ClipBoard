import Foundation
import AppKit

struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let type: ItemType
    let textContent: String?
    let imageFileName: String?
    let timestamp: Date
    var isPinned: Bool

    enum ItemType: String, Codable {
        case text
        case image
    }

    init(text: String) {
        self.id = UUID()
        self.type = .text
        self.textContent = text
        self.imageFileName = nil
        self.timestamp = Date()
        self.isPinned = false
    }

    init(image: NSImage) {
        self.id = UUID()
        self.type = .image
        self.textContent = nil
        self.imageFileName = "\(id.uuidString).png"
        self.timestamp = Date()
        self.isPinned = false
    }

    var contentPreview: String {
        switch type {
        case .text:
            let text = textContent ?? ""
            return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "(空白内容)"
                : String(text.prefix(200))
        case .image:
            return "[图片]"
        }
    }

    func loadImage(in directory: URL) -> NSImage? {
        guard type == .image, let fileName = imageFileName else { return nil }
        let fileURL = directory.appendingPathComponent(fileName)
        return NSImage(contentsOf: fileURL)
    }
}
