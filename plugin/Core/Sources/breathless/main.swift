import BreathlessCore
import Foundation

let args = Array(CommandLine.arguments.dropFirst())
guard let input = args.first, !input.hasPrefix("-") else {
  print("usage: breathless <video | audio | .fcpxml> [-o out.fcpxml] [--pace gentle|natural|tight] [--marks] [--words] [--library path.fcpbundle]"); exit(2)
}
func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } }
do {
  let s = try await Session.open(file: URL(fileURLWithPath: input))
  let a = s.analyze(Options(pace: Pace(rawValue: value("--pace") ?? "natural") ?? .natural))
  if args.contains("--words") { for w in s.words { print(String(format: "  word %7.2f %7.2f  %@", w.start, w.end, w.text)) } }
  for d in a.detections { print(String(format: "%7.2f %7.2f  %@", d.start, d.end, d.kind == .filler ? "filler “\(d.label)”" : d.kind.rawValue)) }
  print("listened to: \(s.listenedTo)")
  if let n = s.transcriptNote { print(n) }
  let out = try s.timeline.removing(a.cuts, library: value("--library").map { URL(fileURLWithPath: $0) }, marks: args.contains("--marks"))
  print(String(format: "%@: %.1fs -> %.1fs, %d cuts (%d pauses, %d breaths, %d fillers), %d skipped", s.name, a.duration, out.duration, out.cuts, a.count(.silence), a.count(.breath), a.count(.filler), out.skipped))
  if let o = value("-o") { try out.fcpxml.write(toFile: o, atomically: true, encoding: .utf8); print("wrote \(o)") }
} catch { FileHandle.standardError.write(Data("error: \(error.localizedDescription)\n".utf8)); exit(1) }
