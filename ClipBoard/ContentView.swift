import SwiftUI

struct ContentView: View {
    @ObservedObject private var manager = ClipboardManager.shared
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            Divider()
            if manager.filteredItems.isEmpty {
                emptyView
            } else {
                List {
                    ForEach(manager.filteredItems) { item in
                        ClipboardCard(item: item)
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
            }
            Divider()
            bottomBar
        }
        .frame(width: 360)
        .frame(minHeight: 200, maxHeight: 520)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear { manager.cleanExpired() }
        .onChange(of: showSettings) { _, newValue in
            if newValue {
                openSettings()
                showSettings = false
            }
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("搜索历史记录...", text: $manager.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
            if !manager.searchText.isEmpty {
                Button {
                    manager.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.secondary.opacity(0.08))
    }

    // MARK: - Empty State

    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 36))
                .foregroundColor(.secondary.opacity(0.4))
            if manager.searchText.isEmpty {
                Text("暂无剪贴板历史")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                Text("试着复制一些文字或图片吧")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary.opacity(0.6))
            } else {
                Text("没有匹配的结果")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 260)
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            Text("共 \(manager.totalCount) 条记录")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Settings Window

    private func openSettings() {
        let settingsVC = NSHostingController(rootView: SettingsView())
        let window = NSWindow(contentViewController: settingsVC)
        window.title = "ClipBoard 设置"
        window.styleMask = [.titled, .closable]
        window.setContentSize(NSSize(width: 320, height: 260))
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - Clipboard Card

struct ClipboardCard: View {
    let item: ClipboardItem
    @ObservedObject private var manager = ClipboardManager.shared

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                manager.copyToClipboard(item)
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    thumbnailIcon
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.contentPreview)
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                        Text(formatTime(item.timestamp))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Button {
                    manager.togglePin(item)
                } label: {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 11))
                        .foregroundColor(item.isPinned ? accentColor : .secondary.opacity(0.4))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation {
                        manager.deleteItem(item)
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
        .overlay(
            Group {
                if item.isPinned {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(accentColor)
                        .frame(width: 4)
                        .padding(.leading, -1)
                }
            },
            alignment: .leading
        )
    }

    private var thumbnailIcon: some View {
        Group {
            if item.type == .image {
                if let image = item.loadImage(in: storageDir) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .frame(width: 36, height: 36)
                }
            } else {
                Image(systemName: "doc.text")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .frame(width: 36, height: 36)
                    .background(Color.secondary.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
    }

    private let accentColor = Color(red: 0.77, green: 0.71, blue: 0.99)

    private func formatTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private var storageDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("ClipBoard")
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @ObservedObject private var manager = ClipboardManager.shared

    var body: some View {
        VStack(spacing: 24) {
            Text("设置")
                .font(.system(size: 16, weight: .semibold))
                .padding(.top, 20)

            VStack(alignment: .leading, spacing: 12) {
                Text("历史记录保留时长")
                    .font(.system(size: 13, weight: .medium))

                Picker("", selection: Binding(
                    get: { manager.retentionDays },
                    set: {
                        manager.retentionDays = $0
                        manager.cleanExpired()
                    }
                )) {
                    Text("1 天").tag(1)
                    Text("3 天").tag(3)
                    Text("5 天").tag(5)
                }
                .pickerStyle(.segmented)
                .frame(width: 220)

                Text("超过保留时长的非置顶记录将被自动清理")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("当前历史记录总数：\(manager.totalCount)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }

            Button("完成") {
                NSApp.keyWindow?.close()
            }
            .keyboardShortcut(.defaultAction)
            .padding(.bottom, 20)
        }
        .frame(width: 300, height: 240)
    }
}
