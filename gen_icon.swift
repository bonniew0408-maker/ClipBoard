import AppKit

func drawIcon(pixels: Int) -> NSImage {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    let context = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context

    let w = CGFloat(pixels)
    let margin = w * 0.08
    let corner = w * 0.18

    let bgRect = NSRect(x: margin, y: margin * 1.2, width: w - margin * 2, height: w - margin * 1.6 - margin * 1.2)
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: corner, yRadius: corner)

    let gradient = NSGradient(colors: [
        NSColor(red: 0.72, green: 0.62, blue: 0.96, alpha: 1.0),
        NSColor(red: 0.52, green: 0.36, blue: 0.88, alpha: 1.0)
    ])
    gradient?.draw(in: bgPath, angle: -135)

    // Clip top
    let clipW = w * 0.34
    let clipH = w * 0.13
    let clipX = (w - clipW) / 2
    let clipY = bgRect.maxY - clipH + w * 0.02
    let clipPath = NSBezierPath(
        roundedRect: NSRect(x: clipX, y: clipY, width: clipW, height: clipH),
        xRadius: clipH * 0.55, yRadius: clipH * 0.55
    )
    NSColor.white.setFill()
    clipPath.fill()

    // Lines
    let lineCount = pixels >= 64 ? 4 : (pixels >= 32 ? 3 : 2)
    let lineW = w * 0.58
    let lineH = max(w * 0.055, 1)
    let lineX = w * 0.22
    let lineRadius = max(lineH * 0.45, 0.5)
    let topY = clipY - w * 0.12
    let spacing = w * 0.12

    for i in 0..<lineCount {
        let y = topY - CGFloat(i) * spacing
        let effectiveW = i == lineCount - 1 ? lineW * 0.6 : lineW
        let lineRect = NSRect(x: lineX, y: y, width: effectiveW, height: lineH)
        let linePath = NSBezierPath(roundedRect: lineRect, xRadius: lineRadius, yRadius: lineRadius)
        NSColor.white.withAlphaComponent(0.85).setFill()
        linePath.fill()
    }

    NSGraphicsContext.restoreGraphicsState()

    let image = NSImage(size: NSSize(width: pixels, height: pixels))
    image.addRepresentation(rep)
    return image
}

func savePNG(_ image: NSImage, path: String) {
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:])
    else { return }
    try! png.write(to: URL(fileURLWithPath: path))
}

let outputDir = "/Users/bonnie/Documents/AI_Project/clip_board/AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

let iconsetSpecs: [(Int, String)] = [
    (16, "icon_16x16"),
    (32, "icon_16x16@2x"),
    (32, "icon_32x32"),
    (64, "icon_32x32@2x"),
    (128, "icon_128x128"),
    (256, "icon_128x128@2x"),
    (256, "icon_256x256"),
    (512, "icon_256x256@2x"),
    (512, "icon_512x512"),
    (1024, "icon_512x512@2x"),
]

for (pixels, name) in iconsetSpecs {
    let icon = drawIcon(pixels: pixels)
    let path = "\(outputDir)/\(name).png"
    savePNG(icon, path: path)
    print("Created \(name).png (\(pixels)x\(pixels) pixels)")
}

print("\nAll icons generated successfully.")
