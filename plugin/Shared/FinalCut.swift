import AppKit
import BreathlessCore

/// Getting clips out of Final Cut and projects back in.
enum FinalCut {
  static let xmlTypes = (["com.apple.finalcutpro.xml"] + (8...15).map { "com.apple.finalcutpro.xml.v1-\($0)" }).reversed().map { NSPasteboard.PasteboardType($0) }
  static let dropTypes = xmlTypes + [.fileURL]

  static var appURL: URL? {
    NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.FinalCut").first?.bundleURL
      ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.FinalCut")
  }

  enum Dropped { case xml(String), file(URL) }
  static func read(_ pb: NSPasteboard) -> Dropped? {
    if let t = pb.availableType(from: xmlTypes) {
      if let s = pb.string(forType: t), s.contains("<fcpxml") { return .xml(s) }
      if let d = pb.data(forType: t), let s = String(data: d, encoding: .utf8), s.contains("<fcpxml") { return .xml(s) }
    }
    return (pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL])?.first.map { .file($0) }
  }

  @MainActor static func send(_ xml: String, name: String) async throws {
    guard let app = appURL else { throw BreathlessError("Final Cut Pro isn’t installed on this Mac.") }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Breathless", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let safe = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
    let url = dir.appendingPathComponent("\(safe).fcpxml")
    try xml.write(to: url, atomically: true, encoding: .utf8)
    let c = NSWorkspace.OpenConfiguration(); c.activates = true
    _ = try await NSWorkspace.shared.open([url], withApplicationAt: app, configuration: c)
  }
}

/// AppKit drop target: Final Cut hands over its clips as a promise that SwiftUI's own drop handling doesn't collect.
final class DropView: NSView {
  var onDrop: (FinalCut.Dropped) -> Void = { _ in }, onHover: (Bool) -> Void = { _ in }
  override init(frame: NSRect) { super.init(frame: frame); registerForDraggedTypes(FinalCut.dropTypes) }
  required init?(coder: NSCoder) { fatalError() }
  override func hitTest(_ p: NSPoint) -> NSView? { nil }  // clicks pass through to the controls underneath
  override func draggingEntered(_ i: NSDraggingInfo) -> NSDragOperation { onHover(true); return .copy }
  override func draggingExited(_ i: NSDraggingInfo?) { onHover(false) }
  override func draggingEnded(_ i: NSDraggingInfo) { onHover(false) }
  override func performDragOperation(_ i: NSDraggingInfo) -> Bool {
    guard let d = FinalCut.read(i.draggingPasteboard) else { return false }
    onDrop(d); return true
  }
}
