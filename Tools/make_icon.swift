// 在 macOS 上產生 1024x1024 App 圖示（黑底粉紅 RC）。
// 用法：swift Tools/make_icon.swift <輸出 PNG 路徑>
// 因為 GitHub snapshot 推送只支援 UTF-8 文字檔，圖示在 CI 裡即時產生。
import AppKit
import Foundation

let outPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "RCSuperXX/Assets.xcassets/AppIcon.appiconset/icon-1024.png"

let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

// 黑底
NSColor.black.setFill()
NSRect(x: 0, y: 0, width: size, height: size).fill()

// 粉紅圓角方塊
let pink = NSColor(red: 1.0, green: 0.18, blue: 0.55, alpha: 1.0)
pink.setFill()
let box = NSRect(x: 212, y: 212, width: 600, height: 600)
NSBezierPath(roundedRect: box, xRadius: 150, yRadius: 150).fill()

// 白字 RC
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 330, weight: .heavy),
    .foregroundColor: NSColor.white,
]
let text = NSAttributedString(string: "RC", attributes: attrs)
let textSize = text.size()
text.draw(at: NSPoint(x: (CGFloat(size) - textSize.width) / 2,
                      y: (CGFloat(size) - textSize.height) / 2))

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    fputs("icon generation failed\n", stderr)
    exit(1)
}
try png.write(to: URL(fileURLWithPath: outPath))
print("icon written to \(outPath)")
