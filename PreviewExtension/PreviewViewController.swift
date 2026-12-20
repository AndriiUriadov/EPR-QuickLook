import AppKit
import EPRKit
import Quartz
import SwiftUI

/// Quick Look entry point: reads the file with EPRKit and hosts the SwiftUI preview.
///
/// Quick Look calls the controller on the main thread; the protocol predates
/// Swift concurrency annotations, hence `@preconcurrency`.
final class PreviewViewController: NSViewController, @preconcurrency QLPreviewingController {
    /// The same size for every file, so the panel does not jump between files.
    static let contentSize = NSSize(width: 800, height: 600)

    override var nibName: NSNib.Name? { nil }

    override func loadView() {
        view = NSView(frame: NSRect(origin: .zero, size: Self.contentSize))
        preferredContentSize = Self.contentSize
    }

    func preparePreviewOfFile(at url: URL, completionHandler handler: @escaping (Error?) -> Void) {
        let language = Language.preferred
        let host = NSHostingView(rootView: PreviewView(state: PreviewState(url: url, language: language), language: language))
        host.frame = view.bounds
        host.autoresizingMask = [.width, .height]
        view.subviews.forEach { $0.removeFromSuperview() }
        view.addSubview(host)
        preferredContentSize = Self.contentSize
        // Errors are shown inside the preview, so Quick Look never gets one.
        handler(nil)
    }
}

/// What the preview shows: the content chosen by EPRKit, or an error message.
enum PreviewState {
    case content(PreviewContent)
    case failure(String)

    init(url: URL, language: Language) {
        do {
            self = .content(try PreviewLoader.load(fileAt: url, language: language))
        } catch let error as EPRError {
            self = .failure(error.message(in: language))
        } catch {
            self = .failure(EPRError.unreadableFile.message(in: language))
        }
    }
}
