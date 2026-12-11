// 꽉 찬 정사각형 원본 이미지를 macOS 아이콘 규격(둥근 사각형 + 여백)으로 다듬어 .iconset 을 만든다.
// 사용법: swift scripts/make-icon.swift <원본.png> <출력.iconset>
import AppKit
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 3 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <source.png> <out.iconset>\n".utf8))
    exit(2)
}
let sourceURL = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])

guard let imageSource = CGImageSourceCreateWithURL(sourceURL as CFURL, nil),
      let source = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
else {
    FileHandle.standardError.write(Data("원본 이미지를 읽을 수 없음: \(args[1])\n".utf8))
    exit(1)
}

try FileManager.default.createDirectory(at: outURL, withIntermediateDirectories: true)

// Apple 아이콘 템플릿: 1024 캔버스 안에 824 크기 본체, 모서리 반경 약 185.
let bodyRatio: CGFloat = 824.0 / 1024.0
let radiusRatio: CGFloat = 185.0 / 824.0

func render(pixels: Int) -> CGImage {
    let size = CGFloat(pixels)
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.interpolationQuality = .high

    let side = size * bodyRatio
    let rect = CGRect(x: (size - side) / 2, y: (size - side) / 2, width: side, height: side)
    let radius = side * radiusRatio
    context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.clip()
    context.draw(source, in: rect)
    return context.makeImage()!
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        let destination = CGImageDestinationCreateWithURL(
            outURL.appendingPathComponent(name) as CFURL, UTType.png.identifier as CFString, 1, nil
        )!
        CGImageDestinationAddImage(destination, render(pixels: points * scale), nil)
        guard CGImageDestinationFinalize(destination) else {
            FileHandle.standardError.write(Data("쓰기 실패: \(name)\n".utf8))
            exit(1)
        }
    }
}
