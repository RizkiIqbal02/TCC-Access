import AppKit
// usage: swift make_icon.swift out.iconset
let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
func render(_ px: Int) -> Data {
    let s = CGFloat(px)
    let img = NSImage(size: NSSize(width: s, height: s))
    img.lockFocus()
    let rect = NSRect(x: s*0.06, y: s*0.06, width: s*0.88, height: s*0.88)
    let path = NSBezierPath(roundedRect: rect, xRadius: s*0.2, yRadius: s*0.2)
    NSGradient(colors: [NSColor(red: 0.40, green: 0.30, blue: 0.95, alpha: 1), NSColor(red: 0.05, green: 0.75, blue: 0.80, alpha: 1)])!
        .draw(in: path, angle: -50)
    let cfg = NSImage.SymbolConfiguration(pointSize: s*0.5, weight: .semibold)
    if let sym = NSImage(systemSymbolName: "checkmark.shield.fill", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
        let w = sym.size.width, h = sym.size.height
        let tinted = NSImage(size: sym.size)
        tinted.lockFocus()
        sym.draw(at: .zero, from: .zero, operation: .sourceOver, fraction: 1)
        NSColor.white.set()
        NSRect(origin: .zero, size: sym.size).fill(using: .sourceAtop)
        tinted.unlockFocus()
        tinted.draw(in: NSRect(x: (s-w)/2, y: (s-h)/2, width: w, height: h))
    }
    img.unlockFocus()
    let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
    return rep.representation(using: .png, properties: [:])!
}
for (n, px) in [("16",16),("16@2x",32),("32",32),("32@2x",64),("128",128),("128@2x",256),("256",256),("256@2x",512),("512",512),("512@2x",1024)] {
    let name = n.contains("@") ? "icon_\(n.replacingOccurrences(of: "@2x", with: ""))x\(n.replacingOccurrences(of: "@2x", with: ""))@2x.png" : "icon_\(n)x\(n).png"
    try! render(px).write(to: URL(fileURLWithPath: "\(out)/\(name)"))
}
