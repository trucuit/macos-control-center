import AppKit

let outputPath: String
if CommandLine.arguments.count > 1 {
    outputPath = CommandLine.arguments[1]
} else {
    outputPath = "/tmp/AppIcon-1024.png"
}

let canvasSize: CGFloat = 1024
let rect = NSRect(x: 0, y: 0, width: canvasSize, height: canvasSize)

let image = NSImage(size: rect.size)
image.lockFocus()

let gradient = NSGradient(
    colors: [
        NSColor(calibratedRed: 0.06, green: 0.43, blue: 0.54, alpha: 1.0),
        NSColor(calibratedRed: 0.09, green: 0.63, blue: 0.44, alpha: 1.0)
    ]
)!
gradient.draw(in: rect, angle: 45)

let insetRect = rect.insetBy(dx: 92, dy: 92)
let shape = NSBezierPath(roundedRect: insetRect, xRadius: 180, yRadius: 180)
NSColor.white.withAlphaComponent(0.18).setFill()
shape.fill()

let overlayRect = rect.insetBy(dx: 150, dy: 150)
let overlay = NSBezierPath(roundedRect: overlayRect, xRadius: 140, yRadius: 140)
NSColor.black.withAlphaComponent(0.14).setStroke()
overlay.lineWidth = 14
overlay.stroke()

let paragraphStyle = NSMutableParagraphStyle()
paragraphStyle.alignment = .center

let text = "MC"
let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 330, weight: .black),
    .foregroundColor: NSColor.white,
    .paragraphStyle: paragraphStyle
]

let textRect = NSRect(x: 0, y: 330, width: canvasSize, height: 360)
text.draw(in: textRect, withAttributes: attributes)

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let pngData = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Unable to render icon image.\n", stderr)
    exit(1)
}

do {
    try pngData.write(to: URL(fileURLWithPath: outputPath))
    print("Icon base generated at \(outputPath)")
} catch {
    fputs("Failed to write icon image: \(error.localizedDescription)\n", stderr)
    exit(1)
}
