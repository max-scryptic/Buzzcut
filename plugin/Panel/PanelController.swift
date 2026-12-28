import AppKit
import SwiftUI

/// The view Final Cut shows in its floating panel.
@objc(PanelController) final class PanelController: NSViewController {
  private let model = Model()

  override func loadView() {
    // Final Cut chooses the window's size and stretches this view to fit it.
    let v = NSView(frame: NSRect(x: 0, y: 0, width: 600, height: 360))
    v.appearance = NSAppearance(named: .darkAqua)
    let content = NSHostingView(rootView: PanelView(model: model, inFinalCut: true))
    content.sizingOptions = []
    content.frame = v.bounds
    content.autoresizingMask = [.width, .height]
    v.addSubview(content)
    view = v
  }
  override func viewWillDisappear() { super.viewWillDisappear(); model.stop() }
}
