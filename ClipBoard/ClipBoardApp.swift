import SwiftUI
import AppKit
import Carbon
import ServiceManagement

@main
struct ClipBoardApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var hotkeyRef: EventHotKeyRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        buildMenu()
        setupStatusItem()
        setupPopover()
        registerGlobalHotkey()
        registerLoginItem()

        // Initialize clipboard manager so monitoring starts immediately
        _ = ClipboardManager.shared
    }

    // MARK: - App Menu

    private func buildMenu() {
        let mainMenu = NSMenu()
        let appMenu = NSMenu()
        appMenu.addItem(
            NSMenuItem(
                title: "退出 ClipBoard",
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: ""
            )
        )
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)
        NSApp.mainMenu = mainMenu
    }

    // MARK: - Status Bar Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = menuBarIcon
            button.image?.isTemplate = false
            button.action = #selector(togglePopover)
            button.target = self
        }
    }

    // MARK: - Popover

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 360, height: 500)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: ContentView()
        )
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    // MARK: - Global Hotkey (Cmd+Shift+V)

    private func registerGlobalHotkey() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )

        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, event, userData) -> OSStatus in
                guard let userData = userData else { return -1 }
                let appDelegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    appDelegate.togglePopover()
                }
                return noErr
            },
            1, &eventType, selfPtr, nil
        )

        // Cmd+Shift+V
        let hotkeyID = EventHotKeyID(signature: 0x434C5042, id: 1) // "CLPB"
        RegisterEventHotKey(
            UInt32(kVK_ANSI_V),
            UInt32(cmdKey | shiftKey),
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let ref = hotkeyRef {
            UnregisterEventHotKey(ref)
        }
    }

    // MARK: - Login Item

    private func registerLoginItem() {
        do {
            try SMAppService.mainApp.unregister()
        } catch {
            // Not registered yet, that's fine
        }
        do {
            try SMAppService.mainApp.register()
        } catch {
            print("Login item registration skipped: \(error)")
        }
    }

    // MARK: - Menu Bar Icon

    private var menuBarIcon: NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.isTemplate = false

        image.lockFocus()

        let purple = NSColor(red: 0.77, green: 0.69, blue: 0.96, alpha: 1.0)
        let darkPurple = NSColor(red: 0.55, green: 0.42, blue: 0.88, alpha: 1.0)
        let white = NSColor.white

        let bodyRect = NSRect(x: 1.5, y: 4, width: 15, height: 13.5)
        let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 2.5, yRadius: 2.5)
        purple.setFill()
        bodyPath.fill()

        let clipRect = NSRect(x: 6, y: 15.5, width: 6, height: 2.5)
        let clipPath = NSBezierPath(roundedRect: clipRect, xRadius: 1.25, yRadius: 1.25)
        darkPurple.setFill()
        clipPath.fill()

        let lineRects: [(CGFloat, CGFloat)] = [(3.5, 14.0), (3.5, 11.0), (3.5, 8.0)]
        for (x, y) in lineRects {
            let linePath = NSBezierPath(
                roundedRect: NSRect(x: x, y: y, width: 11, height: 1.5),
                xRadius: 0.75, yRadius: 0.75
            )
            white.setFill()
            linePath.fill()
        }

        let shortLinePath = NSBezierPath(
            roundedRect: NSRect(x: 3.5, y: 5.2, width: 7, height: 1.5),
            xRadius: 0.75, yRadius: 0.75
        )
        white.setFill()
        shortLinePath.fill()

        image.unlockFocus()
        return image
    }
}
