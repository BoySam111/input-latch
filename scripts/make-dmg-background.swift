// DMG 창 배경(설치 안내 문구와 화살표)을 그린다.
// 사용법: swift scripts/make-dmg-background.swift <출력 폴더>
// 결과: background.png (640x400), background@2x.png (1280x800)
import AppKit
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-dmg-background.swift <out-dir>\n".utf8))
    exit(2)
}
let outDir = URL(fileURLWithPath: args[1])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

// scripts/dmg.sh 의 창 크기, 아이콘 위치와 맞춰야 한다.
let width: CGFloat = 640
let height: CGFloat = 400
let appIconX: CGFloat = 170
let applicationsX: CGFloat = 470
let iconCenterY: CGFloat = 215   // 위에서부터

// Finder는 아이콘 이름을 라이트 모드에서 검정, 다크 모드에서 흰색으로 그린다.
// 두 경우 모두 읽히도록 배경은 중간 밝기로 둔다.
let top = NSColor(srgbRed: 0.62, green: 0.66, blue: 0.90, alpha: 1)
let bottom = NSColor(srgbRed: 0.50, green: 0.54, blue: 0.82, alpha: 1)
let ink = NSColor(srgbRed: 0.12, green: 0.11, blue: 0.32, alpha: 1)

func render(scale: CGFloat, to name: String) {
    let context = CGContext(
        data: nil, width: Int(width * scale), height: Int(height * scale),
        bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.scaleBy(x: scale, y: scale)

    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
        colors: [top.cgColor, bottom.cgColor] as CFArray, locations: [0, 1]
    )!
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: height), end: CGPoint(x: 0, y: 0), options: [])

    // 화살표: 앱 아이콘에서 Applications 폴더 쪽으로.
    let y = height - iconCenterY
    let startX = appIconX + 85
    let endX = applicationsX - 85
    context.setStrokeColor(ink.cgColor)
    context.setLineWidth(5)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.move(to: CGPoint(x: startX, y: y))
    context.addLine(to: CGPoint(x: endX, y: y))
    context.move(to: CGPoint(x: endX - 16, y: y + 14))
    context.addLine(to: CGPoint(x: endX, y: y))
    context.addLine(to: CGPoint(x: endX - 16, y: y - 14))
    context.strokePath()

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)

    func draw(_ text: String, size: CGFloat, weight: NSFont.Weight, alpha: CGFloat, fromTop: CGFloat) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let string = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: ink.withAlphaComponent(alpha),
            .paragraphStyle: style,
        ])
        let textHeight = string.size().height
        string.draw(in: CGRect(x: 0, y: height - fromTop - textHeight, width: width, height: textHeight))
    }
    draw("Applications 폴더로 끌어다 놓으면 설치됩니다", size: 20, weight: .semibold, alpha: 1, fromTop: 44)
    draw("Drag Input Latch into the Applications folder", size: 13, weight: .regular, alpha: 0.8, fromTop: 76)

    NSGraphicsContext.restoreGraphicsState()

    let destination = CGImageDestinationCreateWithURL(
        outDir.appendingPathComponent(name) as CFURL, UTType.png.identifier as CFString, 1, nil
    )!
    // Finder가 크기를 올바르게 잡도록 해상도(DPI)를 기록한다.
    let dpi = 72 * scale
    CGImageDestinationAddImage(destination, context.makeImage()!, [
        kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi,
    ] as CFDictionary)
    guard CGImageDestinationFinalize(destination) else {
        FileHandle.standardError.write(Data("쓰기 실패: \(name)\n".utf8))
        exit(1)
    }
}

render(scale: 1, to: "background.png")
render(scale: 2, to: "background@2x.png")
