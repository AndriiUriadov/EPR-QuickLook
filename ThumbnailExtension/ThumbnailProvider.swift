import AppKit
import EPRKit
import QuickLookThumbnailing

/// Finder thumbnails: the line shape on a white card, without axes or text.
final class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(
        for request: QLFileThumbnailRequest,
        _ handler: @escaping (QLThumbnailReply?, Error?) -> Void
    ) {
        let values: [Double]
        do {
            switch try PreviewLoader.load(fileAt: request.fileURL) {
            case .full(let spectrum):
                values = spectrum.intensity
            case .shapeOnly(let intensity):
                values = intensity
            case .parametersOnly:
                // No readable data next to the descriptor: Finder keeps the standard icon.
                handler(nil, EPRError.unreadableFile)
                return
            }
        } catch {
            handler(nil, error)
            return
        }

        let size = ThumbnailDrawing.contextSize(fitting: request.maximumSize)
        let columns = max(Int(size.width * request.scale), 1)
        let points = LineShape.normalized(values, columns: columns)
        let reply = QLThumbnailReply(contextSize: size) { () -> Bool in
            ThumbnailDrawing.draw(points, in: CGRect(origin: .zero, size: size))
        }
        handler(reply, nil)
    }
}

enum ThumbnailDrawing {
    private static let card = CGColor(gray: 1, alpha: 1)
    private static let border = CGColor(gray: 0.78, alpha: 1)
    private static let line = CGColor(srgbRed: 0.0, green: 0.42, blue: 0.86, alpha: 1)

    /// A landscape 4:3 card that fits into the requested size.
    static func contextSize(fitting maximum: CGSize) -> CGSize {
        let width = min(maximum.width, maximum.height * 4 / 3)
        return CGSize(width: width, height: width * 3 / 4)
    }

    /// Draws into the current graphics context, whose origin is the bottom-left corner.
    static func draw(_ points: [ShapePoint], in rect: CGRect) -> Bool {
        guard let context = NSGraphicsContext.current?.cgContext, !points.isEmpty else { return false }

        let borderWidth = max(rect.width / 256, 0.5)
        let cardRect = rect.insetBy(dx: borderWidth, dy: borderWidth)
        let radius = rect.width * 0.05
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        context.addPath(cardPath)
        context.setFillColor(card)
        context.fillPath()
        context.addPath(cardPath)
        context.setStrokeColor(border)
        context.setLineWidth(borderWidth)
        context.strokePath()

        let plot = cardRect.insetBy(dx: cardRect.width * 0.08, dy: cardRect.height * 0.12)
        let path = CGMutablePath()
        for (index, point) in points.enumerated() {
            let location = CGPoint(x: plot.minX + point.x * plot.width, y: plot.minY + point.y * plot.height)
            if index == 0 {
                path.move(to: location)
            } else {
                path.addLine(to: location)
            }
        }
        context.addPath(path)
        context.setStrokeColor(line)
        context.setLineWidth(min(max(rect.width / 128, 1), 4))
        context.setLineJoin(.round)
        context.strokePath()
        return true
    }
}
