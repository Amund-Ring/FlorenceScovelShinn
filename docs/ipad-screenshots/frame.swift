import AppKit
import CoreText

// Frames the raw iPad screenshots for the App Store, matching the iPhone set.
// Usage: swift frame.swift <dir with Roboto-Regular.ttf + Roboto-Medium.ttf> raw .
let args = CommandLine.arguments
let fontsDir = args[1], inDir = args[2], outDir = args[3]
for name in ["Roboto-Regular.ttf", "Roboto-Medium.ttf"] {
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(fontsDir)/\(name)") as CFURL, .process, nil)
}

let shots: [(file: String, title: String, subtitle: String)] = [
    ("1-today.png", "Affirm Daily", "Three quotes each day"),
    ("2-focus.png", "Stay Focused", "Full-screen quote reading"),
    ("3-library.png", "Browse Easily", "Search and filter 300+ quotes"),
    ("4-saved.png", "Save Favorites", "Grow your quote collection"),
    ("5-today-dark.png", "Switch Themes", "Light and dark modes"),
]

let W: CGFloat = 2064, H: CGFloat = 2752
let s: CGFloat = 1.35 // scale relative to the 1320-wide iPhone layout

func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: a)
}

for shot in shots {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    let cg = ctx.cgContext
    cg.translateBy(x: 0, y: H); cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)

    // Background: flat gold band, then linear gradient to bronze (matches iPhone set).
    hex(0xD3B36C).setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
    let grad = NSGradient(colors: [hex(0xD3B36C), hex(0x8D6E37)])!
    let g0 = H * 0.209, g1 = H * 0.743
    grad.draw(in: NSRect(x: 0, y: g0, width: W, height: g1 - g0), angle: 90) // flipped: 90 goes down
    hex(0x8D6E37).setFill(); NSRect(x: 0, y: g1, width: W, height: H - g1).fill()

    // Captions
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 3 * s, height: 4 * s) // flipped context: +y is down
    shadow.shadowBlurRadius = 7 * s
    let para = NSMutableParagraphStyle(); para.alignment = .center
    func drawLine(_ text: String, font: String, size: CGFloat, baseline: CGFloat) {
        let f = NSFont(name: font, size: size)!
        let attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: NSColor.white,
                                                    .paragraphStyle: para, .shadow: shadow]
        let str = NSAttributedString(string: text, attributes: attrs)
        let top = baseline - f.ascender
        str.draw(in: NSRect(x: 0, y: top, width: W, height: f.ascender - f.descender + 10))
    }
    drawLine(shot.title, font: "Roboto-Regular", size: 108 * s, baseline: 224 * s)
    drawLine(shot.subtitle, font: "Roboto-Medium", size: 74 * s, baseline: 334 * s)

    // iPad device
    let deviceTop: CGFloat = 640, deviceBottom: CGFloat = H - 150
    let DH = deviceBottom - deviceTop
    let bezelRatio: CGFloat = 0.046
    // Solve: DW = sw + 2b, sh = DH - 2b, sw = 0.75 * sh, b = bezelRatio * DW
    let DW = 0.75 * DH / (1 + 2 * bezelRatio * (1 - 0.75))
    let b = bezelRatio * DW
    let deviceRect = NSRect(x: (W - DW) / 2, y: deviceTop, width: DW, height: DH)
    let screenRect = deviceRect.insetBy(dx: b, dy: b)
    let screenR: CGFloat = 40, outerR = screenR + b

    // Drop shadow
    NSGraphicsContext.saveGraphicsState()
    let ds = NSShadow()
    ds.shadowColor = NSColor.black.withAlphaComponent(0.38)
    ds.shadowOffset = NSSize(width: 0, height: 24)
    ds.shadowBlurRadius = 70
    ds.set()
    hex(0x1C1C1E).setFill()
    NSBezierPath(roundedRect: deviceRect, xRadius: outerR, yRadius: outerR).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Aluminum rim with a soft highlight
    let rimGrad = NSGradient(colors: [hex(0x5A5A5E), hex(0x2C2C2E), hex(0x3A3A3C), hex(0x5A5A5E)],
                             atLocations: [0, 0.3, 0.7, 1], colorSpace: .sRGB)!
    rimGrad.draw(in: NSBezierPath(roundedRect: deviceRect, xRadius: outerR, yRadius: outerR), angle: 0)
    // Black glass bezel
    let rim: CGFloat = 7
    let glass = deviceRect.insetBy(dx: rim, dy: rim)
    hex(0x050505).setFill()
    NSBezierPath(roundedRect: glass, xRadius: outerR - rim, yRadius: outerR - rim).fill()
    // Front camera (top bezel, centered)
    hex(0x1A1F2A).setFill()
    let cam: CGFloat = 14
    NSBezierPath(ovalIn: NSRect(x: deviceRect.midX - cam / 2, y: deviceRect.minY + b / 2 - cam / 2,
                                width: cam, height: cam)).fill()

    // Screen
    let shotImg = NSImage(contentsOfFile: "\(inDir)/\(shot.file)")!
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
    print("wrote \(shot.file)")
}
