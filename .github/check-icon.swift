import AppKit

// Check the pixels decoded by macOS, including legacy 1x sizes used by Settings.
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let file = "icon_\(size)x\(size)" + (scale == 2 ? "@2x.png" : ".png")
        let data = try Data(contentsOf: folder.appendingPathComponent(file))
        let n = size * scale
        guard let bitmap = NSBitmapImageRep(data: data), bitmap.pixelsWide == n,
              bitmap.pixelsHigh == n, let corner = bitmap.colorAt(x: 0, y: 0),
              corner.alphaComponent < 0.1,
              let bg = bitmap.colorAt(x: n / 2, y: n / 5)?.usingColorSpace(.sRGB),
              bg.alphaComponent > 0.95, bg.blueComponent > bg.redComponent + 0.2
        else { print("Invalid V108 icon rendition: " + file); exit(1) }
    }
}
print("PASS • all 10 app icon sizes decoded by macOS")
