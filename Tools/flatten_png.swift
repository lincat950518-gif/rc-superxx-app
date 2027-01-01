// 把 PNG 壓平為無 alpha 的 sRGB PNG：
//   swift Tools/flatten_png.swift <input.png> <output.png> <white|black>
// App 圖示不能有 alpha 通道，actool 會警告甚至判定圖示不完整。
import AppKit
import Foundation

let args = CommandLine.arguments
guard args.count == 4, let image = NSImage(contentsOfFile: args[1]) else {
    fputs("usage: flatten_png.swift <input> <output> <white|black>\n", stderr)
    exit(1)
}
let bg: NSColor = args[3] == "black" ? .black : .white
let width = 1024
let height = 1024
guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: width,
    pixelsHigh: height,
    bitsPerSample: 8,
    samplesPerPixel: 3,
    hasAlpha: false,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0) else {
    fputs("flatten: cannot create bitmap rep\n", stderr)
    exit(1)
}
rep.size = NSSize(width: width, height: height)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
bg.setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()
image.draw(in: NSRect(x: 0, y: 0, width: width, height: height),
           from: NSRect(origin: .zero, size: image.size),
           operation: .sourceOver,
           fraction: 1.0)
NSGraphicsContext.restoreGraphicsState()
guard let png = rep.representation(using: .png, properties: [:]) else {
    fputs("flatten: png encode failed\n", stderr)
    exit(1)
}
do {
    try FileManager.default.createDirectory(
        at: URL(fileURLWithPath: args[2]).deletingLastPathComponent(),
        withIntermediateDirectories: true)
    try png.write(to: URL(fileURLWithPath: args[2]))
    print("flattened \(args[1]) -> \(args[2])")
} catch {
    fputs("flatten write failed: \(error)\n", stderr)
    exit(1)
}
