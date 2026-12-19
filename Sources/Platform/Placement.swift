import AppKit

enum Placement {
    static func panel(_ size: CGSize, area: CGRect, left: Bool = false) -> CGRect {
        let width = min(size.width, area.width)
        let height = min(size.height, area.height)
        let inset = min(12, (area.width - width) / 2)
        return CGRect(x: left ? area.minX + inset : area.maxX - width - inset,
                      y: floor(area.midY - height / 2), width: width, height: height)
    }
}
