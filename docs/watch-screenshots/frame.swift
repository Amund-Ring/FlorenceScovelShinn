import AppKit
import CoreText

// Frames the raw Apple Watch screenshots for the App Store, in the style of the iPhone/iPad sets.
// Output keeps the raw size, 416x496 (Apple Watch Series 10 and later, 46mm),
// which App Store Connect accepts for Apple Watch.
// Usage: swift frame.swift <dir with Roboto-Regular.ttf + Roboto-Medium.ttf> raw .
let args = CommandLine.arguments
let fontsDir = args[1], inDir = args[2], outDir = args[3]
for name in ["Roboto-Regular.ttf", "Roboto-Medium.ttf"] {
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(fontsDir)/\(name)") as CFURL, .process, nil)
}

let shots: [(file: String, title: String, subtitle: String)] = [
    ("1-today.png", "Affirm Daily", "Today's quotes on your wrist"),
    ("2-saved.png", "Save Favorites", "Synced with your iPhone"),
    ("3-love.png", "Always With You", "Reads without your iPhone"),
    ("4-smart-stack.png", "Daily Quote", "Right in your Smart Stack"),
]

func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: a)
}

for shot in shots {
    let shotImg = NSImage(contentsOfFile: "\(inDir)/\(shot.file)")!
    let px = shotImg.representations[0]
    let W = CGFloat(px.pixelsWide), H = CGFloat(px.pixelsHigh)
    let aspect = W / H

    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    let cg = ctx.cgContext
    cg.translateBy(x: 0, y: H); cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)

    // Background: flat gold band, then linear gradient to bronze (matches the other sets).
    hex(0xD3B36C).setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
    let grad = NSGradient(colors: [hex(0xD3B36C), hex(0x8D6E37)])!
    let g0 = H * 0.209, g1 = H * 0.743
    hex(0x8D6E37).setFill(); NSRect(x: 0, y: g1 - 2, width: W, height: H - g1 + 2).fill()
    grad.draw(in: NSRect(x: 0, y: g0, width: W, height: g1 - g0), angle: 90) // flipped: 90 goes down

    // Captions
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 1, height: 1.4)
    shadow.shadowBlurRadius = 2.5
    let para = NSMutableParagraphStyle(); para.alignment = .center
    func drawLine(_ text: String, font: String, size: CGFloat, baseline: CGFloat) {
        let f = NSFont(name: font, size: size)!
        let attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: NSColor.white,
                                                    .paragraphStyle: para, .shadow: shadow]
        let str = NSAttributedString(string: text, attributes: attrs)
        let top = baseline - f.ascender
        str.draw(in: NSRect(x: 0, y: top, width: W, height: f.ascender - f.descender + 4))
    }
    drawLine(shot.title, font: "Roboto-Regular", size: 36, baseline: 46)
    drawLine(shot.subtitle, font: "Roboto-Medium", size: 21, baseline: 76)

    // Watch case, sized to keep the screenshot's aspect ratio
    let deviceTop: CGFloat = 98, deviceBottom = H - 26
    let DH = deviceBottom - deviceTop
    let b: CGFloat = 13                              // black glass border around the display
    let sh = DH - 2 * b, sw = sh * aspect
    let DW = sw + 2 * b
    let deviceRect = NSRect(x: (W - DW) / 2 - 6, y: deviceTop, width: DW, height: DH)
    let screenRect = deviceRect.insetBy(dx: b, dy: b)
    let screenR = sw * 0.22, outerR = screenR + b

    // Digital Crown and side button, drawn first so the case overlaps them
    let crown = NSRect(x: deviceRect.maxX - 4, y: deviceRect.minY + DH * 0.2, width: 13, height: DH * 0.15)
    let crownGrad = NSGradient(colors: [hex(0x3A3A3C), hex(0x6E6E73), hex(0x2C2C2E)])!
    crownGrad.draw(in: NSBezierPath(roundedRect: crown, xRadius: 4, yRadius: 4), angle: 90)
    hex(0x2C2C2E).setFill()
    NSBezierPath(roundedRect: NSRect(x: deviceRect.maxX - 3, y: deviceRect.minY + DH * 0.46,
                                     width: 7, height: DH * 0.2), xRadius: 3, yRadius: 3).fill()

    // Drop shadow
    NSGraphicsContext.saveGraphicsState()
    let ds = NSShadow()
    ds.shadowColor = NSColor.black.withAlphaComponent(0.38)
    ds.shadowOffset = NSSize(width: 0, height: 6)
    ds.shadowBlurRadius = 16
    ds.set()
    hex(0x1C1C1E).setFill()
    NSBezierPath(roundedRect: deviceRect, xRadius: outerR, yRadius: outerR).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Aluminum rim with a soft highlight
    let rimGrad = NSGradient(colors: [hex(0x5A5A5E), hex(0x2C2C2E), hex(0x3A3A3C), hex(0x5A5A5E)],
                             atLocations: [0, 0.3, 0.7, 1], colorSpace: .sRGB)!
    rimGrad.draw(in: NSBezierPath(roundedRect: deviceRect, xRadius: outerR, yRadius: outerR), angle: 0)
    // Black glass
    let rim: CGFloat = 3
    let glass = deviceRect.insetBy(dx: rim, dy: rim)
    hex(0x000000).setFill()
    NSBezierPath(roundedRect: glass, xRadius: outerR - rim, yRadius: outerR - rim).fill()

    // Screen
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: screenRect, xRadius: screenR, yRadius: screenR).addClip()
    shotImg.draw(in: screenRect, from: .zero, operation: .sourceOver, fraction: 1,
                 respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.current = nil
    // Flatten to opaque RGB PNG (App Store rejects alpha channels)
    let cgImage = rep.cgImage!
    let rgb = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    rgb.draw(cgImage, in: CGRect(x: 0, y: 0, width: W, height: H))
    let out = NSBitmapImageRep(cgImage: rgb.makeImage()!)
    try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(outDir)/\(shot.file)"))
    print("wrote \(shot.file) \(Int(W))x\(Int(H))")
}
