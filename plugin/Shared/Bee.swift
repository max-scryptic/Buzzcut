import SwiftUI

extension Color {
  static let bee = Color(red: 1, green: 0.784, blue: 0)
  static let beeInk = Color(red: 0.078, green: 0.071, blue: 0.063)
}

/// The Buzzcut mark: a bee whose striped body is a waveform. Same shapes as src/lib/bee.ts on the website.
struct Bee: View {
  static let bars: [(x: Double, height: Double)] = [(66, 64), (120, 136), (174, 190), (228, 206), (282, 190), (336, 136)]
  var body: some View {
    Canvas { g, size in
      let k = min(size.width / 420, size.height / 350)
      g.translateBy(x: (size.width - 420 * k) / 2, y: (size.height - 350 * k) / 2)
      g.scaleBy(x: k, y: k); g.translateBy(x: -60, y: -58)
      for (x, y, rx, ry, a) in [(190.0, 150.0, 42.0, 76.0, -32.0), (272, 140, 42, 80, 12)] {
        var w = g; w.translateBy(x: x, y: y); w.rotate(by: .degrees(a))
        w.fill(Path(ellipseIn: CGRect(x: -rx, y: -ry, width: 2 * rx, height: 2 * ry)), with: .color(.white))
      }
      for b in Self.bars { g.fill(Path(roundedRect: CGRect(x: b.x, y: 304 - b.height / 2, width: 40, height: b.height), cornerRadius: 20), with: .color(.bee)) }
      g.fill(Path(ellipseIn: CGRect(x: 387, y: 249, width: 86, height: 86)), with: .color(.bee))
      g.fill(Path(ellipseIn: CGRect(x: 435.5, y: 272.5, width: 17, height: 17)), with: .color(.beeInk))
      var a = Path()
      a.move(to: CGPoint(x: 412, y: 250)); a.addQuadCurve(to: CGPoint(x: 432, y: 184), control: CGPoint(x: 408, y: 206))
      a.move(to: CGPoint(x: 438, y: 248)); a.addQuadCurve(to: CGPoint(x: 474, y: 200), control: CGPoint(x: 444, y: 210))
      g.stroke(a, with: .color(.bee), style: StrokeStyle(lineWidth: 13, lineCap: .round))
    }
    .accessibilityHidden(true)
  }
}
