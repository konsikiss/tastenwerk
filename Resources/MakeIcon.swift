import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])

func paint(size: Int) -> NSBitmapImageRep {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    let graphic = context.cgContext
    graphic.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)

    func rounded(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x: x, y: y, width: width, height: height),
            cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    let tile = rounded(100, 100, 824, 824, 183)
    graphic.saveGState()
    graphic.setShadow(offset: CGSize(width: 0, height: -16), blur: 27,
        color: CGColor(red: 0.16, green: 0.06, blue: 0.04, alpha: 0.31))
    graphic.setFillColor(CGColor(red: 0.63, green: 0.24, blue: 0.14, alpha: 1))
    graphic.addPath(tile)
    graphic.fillPath()
    graphic.restoreGState()

    graphic.saveGState()
    graphic.addPath(tile)
    graphic.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
        CGColor(red: 0.79, green: 0.35, blue: 0.22, alpha: 1),
        CGColor(red: 0.54, green: 0.18, blue: 0.11, alpha: 1)
    ] as CFArray, locations: [0, 1])!
    graphic.drawLinearGradient(gradient, start: CGPoint(x: 260, y: 900), end: CGPoint(x: 760, y: 120), options: [])
    graphic.restoreGState()

    let face = rounded(246, 320, 532, 384, 65)
    graphic.setStrokeColor(CGColor(red: 1, green: 0.91, blue: 0.82, alpha: 1))
    graphic.setLineWidth(37)
    graphic.addPath(face)
    graphic.strokePath()

    graphic.setFillColor(CGColor(red: 1, green: 0.91, blue: 0.82, alpha: 1))
    for y in [550.0, 470.0] {
        for x in [326.0, 430.0, 534.0, 638.0] {
            graphic.addPath(rounded(x, y, 60, 51, 15))
            graphic.fillPath()
        }
    }
    graphic.addPath(rounded(374, 385, 276, 45, 17))
    graphic.fillPath()
    NSGraphicsContext.restoreGraphicsState()
    return bitmap
}

func iconBlock(_ type: String, payload: Data) -> Data {
    var block = Data(type.utf8)
    var length = UInt32(8 + payload.count).bigEndian
    withUnsafeBytes(of: &length) { block.append(contentsOf: $0) }
    block.append(payload)
    return block
}

let iconSizes = [(16, "icp4"), (32, "icp5"), (64, "icp6"), (128, "ic07"),
    (256, "ic08"), (512, "ic09"), (1024, "ic10")]
var images = Data()
for (size, type) in iconSizes {
    let png = paint(size: size).representation(using: .png, properties: [:])!
    images.append(iconBlock(type, payload: png))
}
try iconBlock("icns", payload: images).write(to: output)
