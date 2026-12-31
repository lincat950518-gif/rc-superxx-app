// 在 macOS 上產生兩張 1024x1024 替代 App 圖示：
//   AppIconPink  黑底、粉紅 RC 字
//   AppIconBlack 黑底、白色 RC 字（粉紅邊框與底線）
// 由 Xcode build 前的 script phase 執行（見 project.yml preBuildScripts），
// 因為 GitHub snapshot 推送只支援 UTF-8 文字檔，PNG 在 CI 裡即時產生。
// 主圖示（使用者照片 icon-1024.png）不在這裡產生，也不會被覆蓋。
import AppKit
import Foundation

let root = ProcessInfo.processInfo.environment["SRCROOT"]
    ?? FileManager.default.currentDirectoryPath
let size = 1024
let pink = NSColor(red: 1.0, green: 0.18, blue: 0.55, alpha: 1.0)

func makeIcon(textColor: NSColor, accent: NSColor, to relativePath: String) {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    // 黑底
    NSColor.black.setFill()
    NSRect(x: 0, y: 0, width: size, height: size).fill()

    // 圓角邊框
    accent.setStroke()
    let border = NSBezierPath(
        roundedRect: NSRect(x: 56, y: 56, width: size - 112, height: size - 112),
        xRadius: 190, yRadius: 190)
    border.lineWidth = 26
    border.stroke()

    // RC 字
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 430, weight: .heavy),
        .foregroundColor: textColor,
    ]
    let text = NSAttributedString(string: "RC", attributes: attrs)
    let textSize = text.size()
    text.draw(at: NSPoint(x: (CGFloat(size) - textSize.width) / 2,
                          y: (CGFloat(size) - textSize.height) / 2 + 40))

    // 底線
    accent.setFill()
    NSBezierPath(
        roundedRect: NSRect(x: CGFloat(size) / 2 - 190, y: 212, width: 380, height: 35),
        xRadius: 17, yRadius: 17).fill()

    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else {
        fputs("alternate icon generation failed: \(relativePath)\n", stderr)
        exit(1)
    }
    let outURL = URL(fileURLWithPath: root).appendingPathComponent(relativePath)
    do {
        try FileManager.default.createDirectory(
            at: outURL.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try png.write(to: outURL)
        print("alternate icon written to \(outURL.path)")
    } catch {
        fputs("alternate icon write failed: \(error)\n", stderr)
        exit(1)
    }
}

makeIcon(textColor: pink, accent: pink,
         to: "RCSuperXX/Assets.xcassets/AppIconPink.appiconset/icon-1024.png")
makeIcon(textColor: .white, accent: pink,
         to: "RCSuperXX/Assets.xcassets/AppIconBlack.appiconset/icon-1024.png")
