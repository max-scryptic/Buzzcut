import Foundation

/// One dropped clip or project: listen once, then cut at any pace without listening again.
public final class Session: @unchecked Sendable {
  public let timeline: Timeline, samples: [Float], words: [Word]
  public let transcriptNote: String?
  /// Which recording was used to find the cuts.
  public let listenedTo: String
  public var name: String { timeline.name }
  public static let sampleRate = Double(AudioFeatures.rate)

  public enum Step: Sendable { case reading, transcribing, finding }

  public static func open(file: URL, progress: @Sendable (Step) -> Void = { _ in }) async throws -> Session {
    var url = file
    if url.pathExtension.lowercased() == "fcpxmld" { url.appendPathComponent("Info.fcpxml") }
    let xml = url.pathExtension.lowercased() == "fcpxml" ? try String(contentsOf: url, encoding: .utf8) : try await Media.fcpxml(for: url)
    return try await open(fcpxml: xml, progress: progress)
  }

  public static func open(fcpxml: String, progress: @Sendable (Step) -> Void = { _ in }) async throws -> Session {
    progress(.reading)
    let t = try Timeline(fcpxml: fcpxml)
    let sources = t.audioSources()
    guard !sources.isEmpty else { throw BreathlessError("There’s no audio in this clip to listen to.") }
    var tracks: [(name: String, samples: [Float], voice: Detector.Voice)] = [], failure: Error?
    for s in sources {
      do { let x = try await Media.render(s.segments, duration: t.duration.seconds); tracks.append((s.name, x, Detector.voice(in: x))) }
      catch { failure = error }
    }
    guard !tracks.isEmpty else { throw failure! }
    // A track has to hold about as much talking as any other to be considered. Then the clearest one wins.
    let most = tracks.map(\.voice.amount).max()!
    let best = tracks.filter { $0.voice.amount >= most * 0.6 }.max { $0.voice.clarity < $1.voice.clarity }!
    let x = best.samples
    progress(.transcribing)
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("breathless-\(UUID().uuidString).wav")
    defer { try? FileManager.default.removeItem(at: tmp) }
    var words: [Word] = [], note: String?
    do { try Media.writeWAV(x, to: tmp); words = try await Transcriber.words(in: tmp) }
    catch { note = "Filler words weren’t checked: \(error.localizedDescription)" }
    progress(.finding)
    return Session(t, x, words, note, best.name)
  }

  private init(_ t: Timeline, _ x: [Float], _ w: [Word], _ n: String?, _ l: String) { timeline = t; samples = x; words = w; transcriptNote = n; listenedTo = l }

  public func analyze(_ o: Options) -> Analysis { Detector.analyze(samples: samples, words: words, options: o) }

  /// The audio with the cuts made, for listening back.
  public func trimmed(_ a: Analysis) -> [Float] {
    var out: [Float] = [], i = 0
    for c in a.cuts { let s = min(samples.count, Int(c.start * Self.sampleRate)); if s > i { out += samples[i..<s] }; i = max(i, min(samples.count, Int(c.end * Self.sampleRate))) }
    return out + samples[i...]
  }

  public static func wav(_ x: [Float]) throws -> Data {
    let u = FileManager.default.temporaryDirectory.appendingPathComponent("breathless-\(UUID().uuidString).wav")
    defer { try? FileManager.default.removeItem(at: u) }
    try Media.writeWAV(x, to: u)
    return try Data(contentsOf: u)
  }

  /// Loudest value in each of `n` slices, 0...1, for drawing.
  public func waveform(_ n: Int) -> [Float] {
    guard n > 0, !samples.isEmpty else { return [] }
    let step = max(1, samples.count / n)
    let peaks = stride(from: 0, to: samples.count, by: step).map { i in samples[i..<min(i + step, samples.count)].reduce(Float(0)) { max($0, abs($1)) } }
    let top = max(peaks.max() ?? 1, 0.001)
    return peaks.map { $0 / top }
  }
}
