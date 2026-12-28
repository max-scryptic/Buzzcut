import SwiftUI

@main struct BuzzcutApp: App {
  @State private var model = Model()
  var body: some Scene {
    Window("Buzzcut", id: "main") {
      PanelView(model: model, inFinalCut: false).frame(minWidth: 480, minHeight: 320)
        .onOpenURL { model.take(.file($0)) }
    }
    .defaultSize(width: 620, height: 380)
  }
}
