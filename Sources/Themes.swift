import Cocoa

// Name, paper colour, ink colour and default body font, in menu order.
// The saved theme preference is an index into this list.
let themes = [
    ("Green Terminal", 0x000000, 0x82F598, "Menlo"),
    ("Amber Terminal", 0x000000, 0xFFBC54, "Monaco"),
    ("Moonlight", 0x0D1520, 0xCEE7FD, "Menlo"),
    ("Ivory Paper", 0xFFF9EB, 0x302C26, "Georgia"),
    ("Vintage Ribbon", 0xE8D5AF, 0x432E21, "AmericanTypewriter"),
    ("Blue Carbon", 0xE6EEF1, 0x18385C, "Courier"),
    ("Rose Letter", 0xF7E6E0, 0x502F38, "Baskerville"),
    ("Midnight Press", 0x211B18, 0xF5DDB7, "AmericanTypewriter"),
]

func color(_ rgb: Int) -> NSColor {
    NSColor(
        srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
        blue: CGFloat(rgb & 255) / 255, alpha: 1)
}
