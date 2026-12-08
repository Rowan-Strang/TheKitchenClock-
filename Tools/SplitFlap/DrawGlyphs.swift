// Run from Tools/SplitFlap with 'swift DrawGlyphs.swift' to regenerate the PNG sources.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Original monoline numerals drawn on a 192 × 288 grid, with the split at y = 144.
let dash = "M49 144 L143 144"
let paths = [
    "M96 47 C60 47 51 71 51 107 L51 181 C51 217 60 241 96 241 C132 241 141 217 141 181 L141 107 C141 71 132 47 96 47",
    "M53 84 L98 49 L106 49 L106 238 M58 238 L151 238",
    "M50 99 C50 67 64 47 96 47 C126 47 141 64 141 93 C141 116 131 129 107 153 L53 210 L53 238 L145 238",
    "M52 87 C55 61 71 47 96 47 C125 47 140 64 140 94 C140 124 124 141 96 141 L82 141 M96 141 C127 141 143 158 143 190 C143 221 126 241 96 241 C69 241 52 226 49 197",
    "M124 239 L124 50 L108 50 L41 172 L41 181 L156 181",
    "M140 50 L58 50 L54 139 C64 127 79 122 96 122 C126 122 142 140 142 174 L142 190 C142 221 126 241 96 241 C68 241 53 226 50 200",
    "M137 84 C134 60 119 47 97 47 C63 47 51 73 51 114 L51 185 C51 223 67 241 96 241 C125 241 142 222 142 190 L142 177 C142 146 127 128 98 128 C73 128 51 144 51 174",
    "M44 80 L44 50 L146 50 L146 64 L79 239",
    "M96 141 C69 141 54 124 54 94 C54 64 69 47 96 47 C123 47 138 64 138 94 C138 124 123 141 96 141 C67 141 49 159 49 191 C49 224 67 241 96 241 C125 241 143 224 143 191 C143 159 125 141 96 141",
    "M55 204 C58 228 73 241 95 241 C129 241 141 215 141 174 L141 103 C141 65 125 47 96 47 C67 47 50 66 50 98 L50 111 C50 142 65 160 94 160 C119 160 141 144 141 114"
]

func numeral(_ data: String) -> CGPath {
    var tokens = data.split(separator: " ").makeIterator()
    let path = CGMutablePath()
    func number(_ token: Substring?) -> CGFloat {
        guard let token, let n = Int(token) else { fatalError("Invalid numeral coordinate") }
        return CGFloat(n)
    }
    func point() -> CGPoint { CGPoint(x: number(tokens.next()), y: number(tokens.next())) }
    while let token = tokens.next() {
        let p = CGPoint(x: number(token.dropFirst()), y: number(tokens.next()))
        switch token.first {
        case "M": path.move(to: p)
        case "L": path.addLine(to: p)
        case "C":
            let second = point()
            path.addCurve(to: point(), control1: p, control2: second)
        default: fatalError("Unknown numeral command")
        }
    }
    return path.copy(strokingWithWidth: 33, lineCap: .butt, lineJoin: .round, miterLimit: 2)
}

func color(_ rgb: Int) -> CGColor {
    let components = [16, 8, 0].map { CGFloat((rgb >> $0) & 255) / 255 }
    return CGColor(srgbRed: components[0], green: components[1], blue: components[2], alpha: 1)
}

// Indexed by the outgoing minute digit. The countdown visits 0, 9, 8, ... 1.
let palettes: [(Int, Int)] = [
    (0x1642BD, 0x38BFFF), // blue
    (0x8F1349, 0xFF529E), // rose
    (0x087F92, 0x28F6F2), // cyan
    (0xA47203, 0xFFEA47), // gold
    (0xAD1533, 0xFF5241), // red
    (0x085D52, 0x2FDFAB), // mint
    (0x841991, 0xFD40DE), // magenta
    (0xAA3906, 0xFF9C2C), // orange
    (0x4D1EA4, 0xB36AFE), // violet
    (0x14762B, 0x79EF42), // green
    (0xB65F0A, 0xFFDF92)  // amber for the minute tens rolling from 0 to 5
]

func draw(_ path: String?, in context: CGContext, frame: Int? = nil, outgoing: Int? = nil, frameCount: Int = 15) {
    func shade(_ path: CGPath, _ colors: [Int]) {
        let bounds = path.boundingBoxOfPath
        context.saveGState()
        context.addPath(path)
        context.clip()
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors.map(color) as CFArray, locations: nil) {
            context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: bounds.minY),
                                       end: CGPoint(x: 0, y: bounds.maxY), options: [])
        }
        context.restoreGState()
    }
    func plate(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ colors: [Int]) {
        let rect = CGRect(x: x, y: y, width: w, height: h)
        shade(CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil), colors)
    }
    if let frame {
        // Transparent gaps preserve the existing hinges, seam and rolled edges.
        let t = CGFloat(frame - 1) / CGFloat(frameCount - 1)
        func enamel(_ amount: CGFloat) -> Int {
            let (start, end) = outgoing.map { palettes[$0] } ?? (0x1EACE8, 0xE23C90)
            func channel(_ shift: Int) -> Int {
                let a = CGFloat((start >> shift) & 255)
                let b = CGFloat((end >> shift) & 255)
                return Int((a + (b - a) * t) * amount)
            }
            return (channel(16) << 16) | (channel(8) << 8) | channel(0)
        }
        plate(6, 7, 180, 134, 13, [enamel(0.97), enamel(0.78), enamel(0.52)])
        plate(6, 149, 180, 132, 13, [enamel(1), enamel(0.7), enamel(0.48)])
        for x: CGFloat in [4, 170] {
            context.clear(CGRect(x: x, y: 126, width: 18, height: 36))
        }
        for (index, digit) in [frame / 10, frame % 10].enumerated() {
            context.saveGState()
            context.translateBy(x: 8 + CGFloat(index) * 23, y: 6)
            context.scaleBy(x: 0.125, y: 0.125)
            context.setFillColor(color(0xfff9e7))
            context.addPath(numeral(paths[digit]))
            context.fillPath()
            context.restoreGState()
        }
        return
    }
    guard let path else {
        for y: CGFloat in [97, 191] {
            plate(15, y - 21, 42, 42, 21, [0x050608, 0x555860])
            plate(19, y - 17, 34, 34, 17, [0x8a4007, 0xffb32c])
            plate(22, y - 14, 28, 28, 14, [0xffedab, 0xffa61c, 0xff7900])
        }
        return
    }
    plate(3, 2, 186, 284, 17, [0x080a0c, 0x000000])
    plate(6, 5, 180, 138, 13, [0x777b7e, 0x383a3b])
    plate(6, 7, 180, 136, 13, [0x44494d, 0x313539, 0x202326])
    plate(6, 145, 180, 136, 13, [0x5c6166, 0x393d41, 0x282b30, 0x1d2024])
    let ink = numeral(path)
    shade(ink, [0xfff9e7, 0xf7eed7, 0xe1d8c6])
    // Shade the lip of the upper blade across both ink and enamel.
    for row in 0..<10 {
        context.setFillColor(gray: 0, alpha: CGFloat(row) * 0.032)
        context.fill(CGRect(x: 6, y: 131 + row, width: 180, height: 1))
    }
    plate(4, 141, 184, 6, 1, [0x070808, 0x010202])
    context.setFillColor(gray: 1, alpha: 0.3)
    context.fill(CGRect(x: 13, y: 147, width: 166, height: 2))
    for x: CGFloat in [6, 172] {
        plate(x - 2, 126, 18, 36, 5, [0x101114, 0x07080a])
        plate(x, 129, 14, 30, 3, [0x6e4926, 0xdba152, 0xffe0a1, 0x976027, 0x392715])
    }
}

// Bake the reflected light into the glyphs so the dim clock needs just one Text.
func drawNight(_ path: String?, in context: CGContext) {
    func surface(_ shape: CGPath, _ colors: [Int]) {
        let bounds = shape.boundingBoxOfPath
        context.saveGState()
        defer { context.restoreGState() }
        context.addPath(shape)
        context.clip()
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: colors.map(color) as CFArray, locations: nil) else { return }
        context.drawLinearGradient(gradient, start: CGPoint(x: bounds.midX, y: bounds.minY),
                                   end: CGPoint(x: bounds.midX, y: bounds.maxY), options: [])
    }
    func plate(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h),
               cornerWidth: radius, cornerHeight: radius, transform: nil)
    }
    // Draw only the blurred print, keeping the solid source outside the tile.
    func glow(_ shape: CGPath, tint: Int, blur: CGFloat, strength: CGFloat) {
        context.saveGState()
        context.translateBy(x: -256, y: 0)
        context.setShadow(offset: CGSize(width: 256, height: 0), blur: blur,
                          color: color(tint).copy(alpha: strength))
        context.setFillColor(gray: 1, alpha: 1)
        context.addPath(shape)
        context.fillPath()
        context.restoreGState()
    }
    // Only the edge of the metal facing the luminous print catches the light.
    func reflection(_ shape: CGPath, fromLeft: Bool, strength: CGFloat) {
        let rect = shape.boundingBoxOfPath
        let edge = fromLeft ? rect.minX : rect.maxX
        let tint = color(0xb9d9ba)
        let colors = [1.0, 0.44, 0.14, 0.0].compactMap { tint.copy(alpha: strength * $0) }
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: colors as CFArray, locations: [0, 0.16, 0.52, 1]) else { return }
        context.saveGState()
        context.addPath(shape)
        context.clip()
        context.drawLinearGradient(gradient, start: CGPoint(x: edge, y: rect.midY),
                                   end: CGPoint(x: rect.midX, y: rect.midY), options: [])
        context.restoreGState()
    }

    guard let path else {
        for y: CGFloat in [97, 191] {
            let lens = plate(22, y - 14, 28, 28, 14)
            let rim = plate(15, y - 21, 42, 42, 21)
            surface(rim, [0x050505, 0x101110, 0x070808])
            for left in [true, false] {
                reflection(rim, fromLeft: left, strength: 0.32)
            }
            surface(plate(18, y - 18, 36, 36, 18), [0x010202, 0x070707])
            surface(lens, [0x171511, 0x332c20, 0x20190f, 0x0f0d09])
            for left in [true, false] {
                reflection(lens, fromLeft: left, strength: 0.48)
            }
        }
        return
    }

    let top = plate(6, 7, 180, 136, 13)
    let bottom = plate(6, 145, 180, 136, 13)
    surface(plate(3, 2, 186, 284, 17), [0x020303, 0x000000])
    surface(plate(6, 5, 180, 138, 13), [0x15171a, 0x090a0b])
    surface(top, [0x0b0c0e, 0x090a0b, 0x040506])
    surface(bottom, [0x141516, 0x0a0b0c, 0x060708])

    // Keep the soft print separate from the much fainter spill on the enamel.
    let ink = numeral(path)
    context.saveGState()
    context.addPath(top)
    context.addPath(bottom)
    context.clip()
    glow(ink, tint: 0xa2ccaa, blur: 34, strength: 0.12)
    glow(ink, tint: 0x90b899, blur: 10, strength: 0.55)
    glow(ink, tint: 0x90b896, blur: 4, strength: 0.78)
    context.restoreGState()

    // Keep the hinge dark, with a little reflected light on its lower lip.
    for row in 0..<9 {
        context.setFillColor(gray: 0, alpha: CGFloat(row) * 0.025)
        context.fill(CGRect(x: 6, y: 132 + row, width: 180, height: 1))
    }
    surface(plate(4, 141, 184, 6, 1), [0x010302, 0x000000])
    context.setFillColor(gray: 0.65, alpha: 0.06)
    context.fill(CGRect(x: 16, y: 147, width: 160, height: 1))
    for x: CGFloat in [6, 172] {
        surface(plate(x - 2, 126, 18, 36, 5), [0x040404, 0x010101])
        let pin = plate(x, 129, 14, 30, 3)
        surface(pin, [0x090807, 0x191712, 0x373126, 0x17140e, 0x060505])
        reflection(pin, fromLeft: x > 96, strength: 0.55)
    }
}

// The camera looks at a horizontal pivot. Both sides are drawn from the
// original vector outlines so the printing follows the blade in perspective.
// Keep the original fall curve and render a new pose halfway through
// each 30 fps interval. The blade changes sides between frames 30 and 31.
let bladeKeyframes: [CGFloat] = [
    0, 4, 11.125, 17.667, 23.333, 29, 34.667, 40.333, 46.125, 52, 58,
    64, 70, 76, 82.375, 89, 96, 103.25, 110.667, 118.333, 125.875,
    133.333, 140.667, 147.5, 154, 160, 165.125, 169.667, 173.333, 177.125, 180
]

let bladeAngles: [CGFloat] = zip(bladeKeyframes, bladeKeyframes.dropFirst()).flatMap { start, end in
    [(start + end) / 2, end]
}

func drawBlade(_ digit: Int, degrees: CGFloat, in ctx: CGContext) {
    let angle = degrees * .pi / 180
    let top = degrees < 90
    let depth = sin(angle)
    let tilt = abs(cos(angle))
    let pivot: CGFloat = 144
    let source = CGRect(x: 6, y: top ? 7 : 145, width: 180, height: top ? 134 : 136)
    let half = CGRect(x: 0, y: top ? 0 : 144, width: 192, height: 144)

    func projected(_ path: CGPath) -> CGPath {
        let result = CGMutablePath()
        path.applyWithBlock { element in
            func point(_ index: Int) -> CGPoint {
                let p = element.pointee.points[index]
                let distance = p.y - pivot
                let scale = 1 / (1 - abs(distance) * depth / 2500)
                return CGPoint(x: 96 + (p.x - 96) * scale, y: pivot + distance * tilt * scale)
            }
            switch element.pointee.type {
            case .moveToPoint: result.move(to: point(0))
            case .addLineToPoint: result.addLine(to: point(0))
            case .addQuadCurveToPoint: result.addQuadCurve(to: point(1), control: point(0))
            case .addCurveToPoint: result.addCurve(to: point(2), control1: point(0), control2: point(1))
            case .closeSubpath: result.closeSubpath()
            @unknown default: break
            }
        }
        return result
    }

    ctx.saveGState()
    defer { ctx.restoreGState() }
    ctx.clip(to: half)
    // Keep the fixed brass hinge pins visible throughout the turn.
    ctx.addRect(half)
    for x: CGFloat in [4, 170] {
        ctx.addRect(CGRect(x: x, y: 126, width: 18, height: 36))
    }
    ctx.clip(using: .evenOdd)
    let blade = projected(CGPath(roundedRect: source, cornerWidth: 13, cornerHeight: 13, transform: nil))
    let bounds = blade.boundingBoxOfPath
    let edge = top ? bounds.minY : bounds.maxY
    let hinge = top ? bounds.maxY : bounds.minY
    // A soft contact shadow falls across the exposed stationary leaf.
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: source, cornerWidth: 13, cornerHeight: 13, transform: nil))
    ctx.clip()
    if let shadow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                               colors: [CGColor(gray: 0, alpha: 0.68 * depth),
                                        CGColor(gray: 0, alpha: 0)] as CFArray, locations: nil) {
        ctx.drawLinearGradient(shadow, start: CGPoint(x: 96, y: edge),
                               end: CGPoint(x: 96, y: edge + (top ? -1 : 1) * (6 + 38 * depth)), options: [])
    }
    ctx.restoreGState()

    ctx.addPath(blade)
    ctx.clip()
    let enamel = top ? [0x44494d, 0x313539, 0x202326] : [0x1d2024, 0x282b30, 0x393d41, 0x5c6166]
    if let paint = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: enamel.map(color) as CFArray, locations: nil) {
        ctx.drawLinearGradient(paint, start: CGPoint(x: 96, y: edge),
                               end: CGPoint(x: 96, y: hinge), options: [])
    }
    let ink = numeral(paths[digit])
    ctx.addPath(projected(ink))
    if !top, let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: [0xfff9e7, 0xf7eed7, 0xe1d8c6].map(color) as CFArray,
                                      locations: nil) {
        ctx.saveGState()
        ctx.clip()
        let box = ink.boundingBoxOfPath
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 96, y: box.minY),
                               end: CGPoint(x: 96, y: box.maxY), options: [])
        ctx.restoreGState()
    } else {
        ctx.setFillColor(color(top ? 0xfff5dd : 0xeee4d1))
        ctx.fillPath()
    }
    ctx.setFillColor(gray: top ? 0 : 1, alpha: depth * (top ? 0.59 : 0.22))
    ctx.fill(bounds)
    ctx.setFillColor(gray: 0, alpha: 0.85)
    ctx.fill(CGRect(x: 0, y: top ? 141 : 144, width: 192, height: 3))
    if !top {
        ctx.setFillColor(gray: 1, alpha: 0.3 * (1 - depth))
        ctx.fill(CGRect(x: 13, y: 147, width: 166, height: 2))
    }
    ctx.setFillColor(gray: 1, alpha: top ? 0.2 + 0.4 * depth : 0.6 * depth)
    ctx.fill(CGRect(x: 0, y: top ? edge : edge - 1.6, width: 192, height: 1.6))
}

func mechanicalHalf(_ digit: Int, frame: Int, in context: CGContext) {
    if frame == 0 || frame == bladeAngles.count {
        // Use the clock face itself for the fixed upper leaf and the final
        // lower leaf, so the final frame matches the next minute's artwork.
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: frame == 0 ? 0 : 144, width: 192, height: 144))
        draw(paths[digit], in: context)
        context.restoreGState()
    } else {
        drawBlade(digit, degrees: bladeAngles[frame - 1], in: context)
    }
}

func png(_ name: String, width: Int, height: Int = 288, paint: (CGContext) -> Void) throws {
    let url = URL(fileURLWithPath: name)
    guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { throw CocoaError(.fileWriteUnknown) }
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    paint(ctx)
    guard let image = ctx.makeImage() else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(output, image, nil)
    guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
}

if CommandLine.arguments.contains("--night") {
    for digit in paths.indices {
        try png("\(digit).png", width: 192) { drawNight(paths[digit], in: $0) }
    }
    try png("colon.png", width: 72) { drawNight(nil, in: $0) }
    try png("dash.png", width: 192) { drawNight(dash, in: $0) }
    try png("NightPreview.png", width: 960, height: 360) { context in
        context.setFillColor(color(0x000000))
        context.fill(CGRect(x: 0, y: 0, width: 960, height: 360))
        context.translateBy(x: 60, y: 36)
        for digit: Int? in [0, 2, nil, 5, 8] {
            drawNight(digit.map { paths[$0] }, in: context)
            context.translateBy(x: digit == nil ? 72 : 192, y: 0)
        }
    }
} else if CommandLine.arguments.contains("--mechanical") {
    for frame in 0...bladeAngles.count {
        for digit in paths.indices {
            try png("\(digit)-\(frame).png", width: 192, height: 144) { context in
                if frame > bladeAngles.count / 2 {
                    context.translateBy(x: 0, y: -144)
                }
                mechanicalHalf(digit, frame: frame, in: context)
            }
        }
    }
} else if CommandLine.arguments.contains("--mechanical-preview") {
    try png("MechanicalPreview.png", width: 5 * 192, height: ((bladeAngles.count + 4) / 5) * 288) { context in
        for i in bladeAngles.indices {
            context.saveGState()
            context.translateBy(x: CGFloat(i % 5) * 192, y: CGFloat(i / 5) * 288)
            draw(paths[0], in: context)
            mechanicalHalf(9, frame: 0, in: context)
            mechanicalHalf(i < bladeAngles.count / 2 ? 0 : 9, frame: i + 1, in: context)
            context.restoreGState()
        }
    }
} else if CommandLine.arguments.contains("--palettes") {
    guard let argument = CommandLine.arguments.last, let count = Int(argument), (2...99).contains(count)
    else { fatalError("Pass --palettes followed by the frame count (2...99)") }
    for digit in palettes.indices {
        for frame in 1...count {
            try png("\(digit)-\(frame).png", width: 192) {
                draw(nil, in: $0, frame: frame, outgoing: digit, frameCount: count)
            }
        }
    }
} else if CommandLine.arguments.contains("--frames") {
    try FileManager.default.createDirectory(atPath: "Frames", withIntermediateDirectories: true)
    for frame in 1...15 {
        try png("Frames/\(frame).png", width: 192) { draw(nil, in: $0, frame: frame) }
    }
} else {
    for digit in paths.indices {
        try png("\(digit).png", width: 192) { draw(paths[digit], in: $0) }
    }
    try png("colon.png", width: 72) { draw(nil, in: $0) }
    try png("dash.png", width: 192) { draw(dash, in: $0) }
}
