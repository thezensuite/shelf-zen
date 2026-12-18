import AppKit

enum Placement {
    static func panel(_ size: CGSize, area: CGRect) -> CGRect {
        let width = min(size.width, area.width)
        return CGRect(x: floor(area.midX - width / 2), y: area.minY + 12,
                      width: width, height: size.height)
    }
}
