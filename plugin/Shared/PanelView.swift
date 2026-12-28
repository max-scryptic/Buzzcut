import BuzzcutCore
import SwiftUI

extension Kind {
  var colour: Color { switch self { case .silence: Color(white: 0.55); case .breath: Color(red: 0.35, green: 0.75, blue: 1); case .filler: Color(red: 1, green: 0.62, blue: 0.2) } }
  var title: String { switch self { case .silence: "Empty space"; case .breath: "Breaths"; case .filler: "Filler words" } }
}

struct PanelView: View {
  @Bindable var model: Model
  var inFinalCut: Bool

  var body: some View {
    Group {
      switch model.phase {
      case .idle: drop
      case .working(let s): VStack(spacing: 14) { ProgressView().controlSize(.large); Text(s).foregroundStyle(.secondary) }
      case .failed(let m): VStack(spacing: 10) {
        Image(systemName: "exclamationmark.triangle").font(.title).foregroundStyle(.orange)
        Text(m).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        Text("Drop a clip to try again.").foregroundStyle(.secondary)
      }
      case .done: result
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity).padding(20)
    .background(Color(white: 0.12))
    .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.bee, lineWidth: model.hovering ? 3 : 0).padding(6) }
    .overlay { DropTarget(model: model) }
    .preferredColorScheme(.dark)
  }

  private var drop: some View {
    VStack(spacing: 12) {
      Mascot().frame(height: 132)
      Text("Drop a clip or project here").font(.title2.weight(.semibold))
      Text("Empty space, breaths and filler words come out of every synced layer at once, and a new project appears in Final Cut. Your original isn’t changed.")
        .multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 360)
      if !inFinalCut {
        Text("To use this inside Final Cut, choose Window > Extensions > Buzzcut.").font(.callout).foregroundStyle(.secondary).padding(.top, 10)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [7, 6])).foregroundStyle(.tertiary) }
  }

  @ViewBuilder private var result: some View {
    if let a = model.analysis, let s = model.session {
      VStack(alignment: .leading, spacing: 14) {
        HStack(alignment: .firstTextBaseline) {
          Text(s.name).font(.headline).lineLimit(1).truncationMode(.middle)
          Spacer()
          Text("\(clock(a.duration)) → \(clock(a.duration - a.removed))").font(.headline.monospacedDigit())
        }
        Waveform(wave: model.wave, analysis: a, playhead: model.playhead).frame(minHeight: 90, maxHeight: 180)
        HStack(spacing: 16) {
          ForEach(Kind.allCases, id: \.self) { k in
            HStack(spacing: 6) {
              RoundedRectangle(cornerRadius: 2).fill(k.colour).frame(width: 10, height: 10)
              Text("\(k.title) \(a.count(k))").monospacedDigit()
            }
          }
        }.font(.callout).accessibilityElement(children: .ignore).accessibilityLabel("Removed \(model.summary)")
        HStack {
          Picker("Pace", selection: $model.pace) { ForEach(Pace.allCases) { Text($0.rawValue.capitalized).tag($0) } }
            .pickerStyle(.segmented).fixedSize()
          Spacer()
          Button(model.playing ? "Stop" : "Listen", systemImage: model.playing ? "stop.fill" : "play.fill") { model.togglePlay() }
          if !model.sent && !a.cuts.isEmpty { Button { Task { await model.send() } } label: { Text("Send to Final Cut").foregroundStyle(Color.beeInk) }.buttonStyle(.borderedProminent).tint(.bee) }
        }
        Text(model.status.isEmpty ? "Drop another clip any time." : model.status).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

struct Waveform: View {
  var wave: [Float], analysis: Analysis, playhead: Double?
  var body: some View {
    Canvas { g, size in
      let d = max(analysis.duration, 0.01)
      func x(_ t: Double) -> Double { t / d * size.width }
      for i in analysis.detections {
        g.fill(Path(CGRect(x: x(i.start), y: 0, width: max(1.5, x(i.end) - x(i.start)), height: size.height)), with: .color(i.kind.colour.opacity(0.35)))
      }
      let w = size.width / Double(max(wave.count, 1))
      var kept = Path(), gone: [Kind: Path] = [:], k = 0
      let found = analysis.detections
      for (i, v) in wave.enumerated() {
        let t = (Double(i) + 0.5) / Double(wave.count) * d, h = max(1, Double(v) * size.height * 0.92)
        let bar = CGRect(x: Double(i) * w, y: (size.height - h) / 2, width: max(0.6, w * 0.7), height: h)
        while k < found.count && found[k].end < t { k += 1 }
        if k < found.count && found[k].start <= t { gone[found[k].kind, default: Path()].addRect(bar) } else { kept.addRect(bar) }
      }
      g.fill(kept, with: .color(.white.opacity(0.85)))
      for (kind, p) in gone { g.fill(p, with: .color(kind.colour)) }
      if let p = playhead { g.fill(Path(CGRect(x: x(p), y: 0, width: 1.5, height: size.height)), with: .color(.red)) }
    }
    .background(Color.black.opacity(0.35)).clipShape(RoundedRectangle(cornerRadius: 6))
    .accessibilityLabel("Waveform with the removed parts highlighted")
  }
}

/// The bee, drawn from the same file as the website's.
struct Mascot: View {
  private static let image = Bundle.main.url(forResource: "mascot", withExtension: "svg").flatMap { NSImage(contentsOf: $0) }
  var body: some View {
    if let i = Self.image { Image(nsImage: i).resizable().scaledToFit().accessibilityHidden(true) }
  }
}

extension Color {
  static let bee = Color(red: 1, green: 0.784, blue: 0)
  static let beeInk = Color(red: 0.078, green: 0.071, blue: 0.063)
}

private struct DropTarget: NSViewRepresentable {
  let model: Model
  func makeNSView(context: Context) -> DropView {
    let v = DropView()
    v.onDrop = { [model] d in model.take(d) }; v.onHover = { [model] h in model.hovering = h }
    return v
  }
  func updateNSView(_ v: DropView, context: Context) {}
}
