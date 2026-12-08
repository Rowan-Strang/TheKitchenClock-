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

func draw(_ path: String?, in context: CGContext) {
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

func png(_ name: String, width: Int, paint: (CGContext) -> Void) throws {
    let url = URL(fileURLWithPath: name)
    guard let ctx = CGContext(data: nil, width: width, height: 288, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { throw CocoaError(.fileWriteUnknown) }
    ctx.translateBy(x: 0, y: 288)
    ctx.scaleBy(x: 1, y: -1)
    paint(ctx)
    guard let image = ctx.makeImage() else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(output, image, nil)
    guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
}

for digit in paths.indices {
    try png("\(digit).png", width: 192) { draw(paths[digit], in: $0) }
}
try png("colon.png", width: 72) { draw(nil, in: $0) }
try png("dash.png", width: 192) { draw(dash, in: $0) }
