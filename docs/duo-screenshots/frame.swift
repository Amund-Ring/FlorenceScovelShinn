import AppKit
import CoreText

// Frames the raw iPhone Duo screenshots for the App Store, in the style of the iPad set.
// Each output keeps its raw size: 2853x2007 for the open screen, 1398x2034 for the closed one,
// which are both sizes App Store Connect accepts for iPhone Duo.
// Usage: swift frame.swift <dir with Roboto-Regular.ttf + Roboto-Medium.ttf> raw .
let args = CommandLine.arguments
let fontsDir = args[1], inDir = args[2], outDir = args[3]
for name in ["Roboto-Regular.ttf", "Roboto-Medium.ttf"] {
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(fontsDir)/\(name)") as CFURL, .process, nil)
}

let shots: [(file: String, title: String, subtitle: String)] = [
    ("1-today-open.png", "Affirm Daily", "Three quotes each day"),
    ("2-focus-open.png", "Stay Focused", "Full-screen quote reading"),
    ("3-library-open.png", "Browse Easily", "Two columns, one on each screen"),
    ("4-saved-open.png", "Save Favorites", "Grow your quote collection"),
    ("5-today-dark-open.png", "Switch Themes", "Light and dark modes"),
    ("6-today-closed.png", "Open or Closed", "Made for both screens"),
]

func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: a)
}

for shot in shots {
    let shotImg = NSImage(contentsOfFile: "\(inDir)/\(shot.file)")!
    let px = shotImg.representations[0]
    let W = CGFloat(px.pixelsWide), H = CGFloat(px.pixelsHigh)
    let landscape = W > H
    let aspect = W / H
    // Type scale relative to the iPad set (146pt title on a 2064-wide canvas).
    let k: CGFloat = landscape ? 0.8 : W / 2064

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
    shadow.shadowOffset = NSSize(width: 4 * k, height: 5.4 * k)
    shadow.shadowBlurRadius = 9.5 * k
    let para = NSMutableParagraphStyle(); para.alignment = .center
    func drawLine(_ text: String, font: String, size: CGFloat, baseline: CGFloat) {
        let f = NSFont(name: font, size: size)!
        let attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: NSColor.white,
                                                    .paragraphStyle: para, .shadow: shadow]
        let str = NSAttributedString(string: text, attributes: attrs)
        let top = baseline - f.ascender
        str.draw(in: NSRect(x: 0, y: top, width: W, height: f.ascender - f.descender + 10))
    }
    drawLine(shot.title, font: "Roboto-Regular", size: 146 * k, baseline: 302 * k)
    drawLine(shot.subtitle, font: "Roboto-Medium", size: 100 * k, baseline: 451 * k)

    // Duo device, sized to keep the screenshot's aspect ratio
    let deviceTop = 590 * k, deviceBottom = H - (landscape ? 110 : 100)
    let DH = deviceBottom - deviceTop
    let b: CGFloat = landscape ? 48 : 44            // bezel
    let sh = DH - 2 * b, sw = sh * aspect
    let DW = sw + 2 * b
    let deviceRect = NSRect(x: (W - DW) / 2, y: deviceTop, width: DW, height: DH)
    let screenRect = deviceRect.insetBy(dx: b, dy: b)
    let screenR: CGFloat = landscape ? 70 : 90, outerR = screenR + b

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

    if landscape {
        // Hinge: a seam through the rim at the top and bottom, centred.
        hex(0x8E8E93).setFill()
        let seam: CGFloat = 4
        NSRect(x: deviceRect.midX - seam / 2, y: deviceRect.minY, width: seam, height: rim + 2).fill()
        NSRect(x: deviceRect.midX - seam / 2, y: deviceRect.maxY - rim - 2, width: seam, height: rim + 2).fill()
    }
    // No camera drawn: the closed screenshot already shows the camera cutout.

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
