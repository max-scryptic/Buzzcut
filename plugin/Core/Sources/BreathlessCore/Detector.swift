import Foundation

public enum Kind: String, CaseIterable, Sendable, Codable { case silence, breath, filler }

public struct Word: Sendable, Equatable {
  public var text: String, start: Double, end: Double
  public init(_ text: String, _ start: Double, _ end: Double) { self.text = text; self.start = start; self.end = end }
}

/// Something found in the audio, for highlighting.
public struct Detection: Sendable, Equatable, Identifiable {
  public var id: Double { start }
  public var kind: Kind, start: Double, end: Double, label: String
}

/// A stretch that is actually removed. May cover several detections, e.g. pause + breath + "um".
public struct Cut: Sendable, Equatable {
  public var start: Double, end: Double, label: String
  public init(start: Double, end: Double, label: String) { self.start = start; self.end = end; self.label = label }
}

public enum Pace: String, CaseIterable, Sendable, Identifiable {
  case gentle, natural, tight
  public var id: String { rawValue }
  /// Shortest pause worth cutting, and how much quiet stays on each side of a cut.
  var minPause: Double { switch self { case .gentle: 0.7; case .natural: 0.4; case .tight: 0.25 } }
  var pad: Double { switch self { case .gentle: 0.16; case .natural: 0.09; case .tight: 0.05 } }
}

public struct Options: Sendable {
  public var pace: Pace = .natural
  public var silences = true, breaths = true, fillers = true
  public init(pace: Pace = .natural) { self.pace = pace }
}

public struct Analysis: Sendable {
  public var detections: [Detection], cuts: [Cut], duration: Double
  public var removed: Double { cuts.reduce(0) { $0 + $1.end - $1.start } }
  public func count(_ k: Kind) -> Int { detections.filter { $0.kind == k }.count }
}

public enum Detector {
  static let fillerWords: Set<String> = ["um", "umm", "ummm", "uh", "uhh", "uhm", "ah", "ahh", "er", "err", "erm", "hm", "hmm", "hmmm", "hum", "mm", "mmm"]
  /// What the transcriber writes when it mishears a filler. Only trusted with strong evidence from the sound.
  static let mishearings: Set<String> = ["up", "are", "huh", "ohm", "r"]

  static func isFiller(_ s: String) -> Bool {
    fillerWords.contains(s.lowercased().trimmingCharacters(in: CharacterSet.letters.inverted))
  }

  /// How much talking a recording holds (0...1), and how far the voice stands out from the room, in dB.
  struct Voice { var amount: Float, clarity: Float }
  static func voice(in x: [Float]) -> Voice {
    // Six 20-second samples are plenty to compare microphones, however long the recording.
    let span = 20 * AudioFeatures.rate
    var y = x
    if x.count > 6 * span { y = (0..<6).flatMap { i in let s = (x.count - span) / 5 * i; return x[s..<(s + span)] } }
    let f = AudioFeatures(y)
    guard f.count > 20 else { return Voice(amount: 0, clarity: 0) }
    let floor = max(-75, f.level.sorted()[f.count / 20])
    let v = (0..<f.count).filter { f.voicing[$0] > 0.6 && f.level[$0] > max(floor + 8, -60) }.map { f.level[$0] }.sorted()
    return Voice(amount: Float(v.count) / Float(f.count), clarity: v.isEmpty ? 0 : v[v.count / 2] - floor)
  }

  enum Label: UInt8 { case silence, speech, breath, filler }

  public static func analyze(samples: [Float], words: [Word], options o: Options) -> Analysis {
    let f = AudioFeatures(samples), n = f.count, dt = AudioFeatures.frameSeconds
    let duration = Double(samples.count) / Double(AudioFeatures.rate)
    guard n > 20 else { return Analysis(detections: [], cuts: [], duration: duration) }
    func frame(_ t: Double) -> Int { min(n, max(0, Int((t / dt).rounded()))) }

    // Loudness landmarks for this recording.
    let sorted = f.level.sorted()
    let floor = sorted[n / 20]
    let voicedLevels = (0..<n).filter { f.voicing[$0] > 0.6 && f.level[$0] > floor + 6 }.map { f.level[$0] }.sorted()
    guard voicedLevels.count > 10 else {
      // Nobody is talking. Cutting the lot would be wrong, so touch nothing.
      return Analysis(detections: [], cuts: [], duration: duration)
    }
    let speech = voicedLevels[voicedLevels.count * 3 / 4]
    let threshold = min(max(floor + 7, speech - 44), speech - 16)

    var label = (0..<n).map { f.level[$0] < threshold ? Label.silence : .speech }
    func runs(_ test: (Int) -> Bool) -> [Range<Int>] {
      var out: [Range<Int>] = [], i = 0
      while i < n {
        if test(i) { let s = i; while i < n && test(i) { i += 1 }; out.append(s..<i) } else { i += 1 }
      }
      return out
    }
    // Clicks shorter than 30 ms are not speech; gaps shorter than 40 ms are part of a word.
    for r in runs({ label[$0] == .speech }) where r.count < 3 { for i in r { label[i] = .silence } }
    for r in runs({ label[$0] == .silence }) where r.count < 4 && r.lowerBound > 0 && r.upperBound < n { for i in r { label[i] = .speech } }

    // Breaths: airy (unvoiced), quieter than speech, not hissy like "s" or "sh", sitting at the edge of a pause.
    let voiced = (0..<n).map { f.voicing[$0] > 0.5 && f.level[$0] > speech - 32 }
    for r in runs({ label[$0] == .speech && !voiced[$0] }) {
      let touchesBefore = r.lowerBound > 0 && voiced[r.lowerBound - 1]
      let touchesAfter = r.upperBound < n && voiced[r.upperBound]
      if touchesBefore && touchesAfter { continue }  // a consonant inside speech
      // Leave the edge next to a voice alone: it is probably a consonant.
      let core = (r.lowerBound + (touchesBefore ? 7 : 0))..<max(r.lowerBound + (touchesBefore ? 7 : 0), r.upperBound - (touchesAfter ? 5 : 0))
      guard core.count >= (touchesBefore || touchesAfter ? 16 : 10), core.count <= 150 else { continue }
      // A short burst straight after a voice is the end of a word, like the "xt" in "next".
      if core.count < 30, core.lowerBound > 0, (max(0, core.lowerBound - 12)..<core.lowerBound).contains(where: { voiced[$0] }) { continue }
      let level = core.reduce(Float(0)) { $0 + f.level[$1] } / Float(core.count)
      let bright = core.reduce(Float(0)) { $0 + f.centroid[$1] } / Float(core.count)
      if level < speech - 9 && (900..<3600).contains(bright) { for i in core { label[i] = .breath } }
    }

    // Fillers. The transcript says roughly where one is (its timing drifts by up to 0.3 s); the sound says exactly.
    var names: [Int: String] = [:]
    func markFiller(_ r: Range<Int>, _ name: String) {
      for i in r where label[i] == .speech { label[i] = .filler; names[i] = name }
    }
    struct Island { var range: Range<Int>, steady: Float, bright: Float, voiced: Float, isolated: Bool }
    func island(_ r: Range<Int>) -> Island {
      let c = Float(r.count)
      return Island(range: r, steady: f.steadiness(r), bright: r.reduce(Float(0)) { $0 + f.centroid[$1] } / c, voiced: Float(r.filter { voiced[$0] }.count) / c,
                    isolated: (max(0, r.lowerBound - 5)..<r.lowerBound).allSatisfy { label[$0] != .speech } && (r.upperBound..<min(n, r.upperBound + 5)).allSatisfy { label[$0] != .speech })
    }
    /// Splits run-together speech where the level dips clearly, so "and-um" can still be separated.
    func syllables(_ r: Range<Int>) -> [Range<Int>] {
      guard r.count > 20 else { return [r] }
      var out: [Range<Int>] = [], from = r.lowerBound
      for i in (r.lowerBound + 8)..<(r.upperBound - 8) where i - from >= 8 {
        let near = f.level[(i - 3)...(i + 3)].min()!
        if f.level[i] == near, f.level[max(from, i - 15)..<i].max()! - near > 9, f.level[i..<min(r.upperBound, i + 15)].max()! - near > 9 { out.append(from..<i); from = i }
      }
      return out + [from..<r.upperBound]
    }
    let islands = runs { label[$0] == .speech }.map(island)
    var claimed = Set<Int>()
    func gap(_ r: Range<Int>, _ a: Int, _ b: Int) -> Int { max(0, max(a - r.upperBound, r.lowerBound - b)) }

    // Real words claim their sounds first, generously, so a filler can never take them.
    for w in words where !isFiller(w.text) {
      let a = frame(w.start), b = frame(w.end), usual = 15 + 8 * w.text.count
      let over = islands.indices.map { (k: $0, n: min(b, islands[$0].range.upperBound) - max(a, islands[$0].range.lowerBound)) }.filter { $0.n > 0 }
      guard let best = over.max(by: { $0.n < $1.n }) else { continue }
      if mishearings.contains(w.text.lowercased().trimmingCharacters(in: .punctuationCharacters)), w.text.hasSuffix(","),
         islands[best.k].isolated, islands[best.k].steady > 0.88, islands[best.k].bright < 900, (15...90).contains(islands[best.k].range.count) { continue }
      claimed.insert(best.k)
      if b - a <= usual + 30 { for o in over where 5 * o.n > 2 * islands[o.k].range.count { claimed.insert(o.k) } }
      else { // An overlong word has swallowed something. It only owns sounds within its usual length.
        let s = islands[best.k].range
        for o in over where islands[o.k].range.upperBound <= s.lowerBound + usual && islands[o.k].range.lowerBound >= s.upperBound - usual { claimed.insert(o.k) }
      }
    }
    var used = Set<Int>()
    for w in words where isFiller(w.text) {
      let a = frame(w.start), b = frame(w.end), name = w.text.lowercased().trimmingCharacters(in: CharacterSet.letters.inverted)
      func score(_ i: Island) -> Float { i.steady - 0.02 * Float(gap(i.range, a, b)) + 0.4 * Float(max(0, min(b, i.range.upperBound) - max(a, i.range.lowerBound))) / Float(i.range.count) }
      let whole = islands.indices.filter { k in
        let i = islands[k]
        return !used.contains(k) && (12...100).contains(i.range.count) && gap(i.range, a, b) <= 30 && i.steady > 0.55 && i.bright < 1500 && (!claimed.contains(k) || (i.steady > 0.8 && i.isolated))
      }
      if let k = whole.max(by: { score(islands[$0]) - (claimed.contains($0) ? 0.3 : 0) < score(islands[$1]) - (claimed.contains($1) ? 0.3 : 0) }) {
        used.insert(k); markFiller(islands[k].range, name); continue
      }
      // Run into the next word: only cut if it is a clean, held syllable inside the transcript's own timing.
      let parts = islands.filter { $0.range.count > 20 && gap($0.range, a, b) == 0 }.flatMap { syllables($0.range) }.map(island)
      if let p = parts.filter({ (15...80).contains($0.range.count) && $0.steady > 0.88 && $0.bright < 900 && 2 * (min(b, $0.range.upperBound) - max(a, $0.range.lowerBound)) > $0.range.count })
        .max(by: { score($0) < score($1) }) { markFiller(p.range, name) }
    }
    // Fillers the transcript left out: a dull, voiced, standalone sound that no word accounts for.
    if !words.isEmpty {
      for (k, i) in islands.enumerated() where !claimed.contains(k) && !used.contains(k) && i.isolated && (15...100).contains(i.range.count) {
        if i.voiced > 0.45 && i.steady > 0.62 && i.bright < 1100 { markFiller(i.range, "um") }
      }
    }
    // Slivers of sound left between a filler and a pause are the tail of the filler.
    for r in runs({ label[$0] == .speech }) where r.count <= 6 {
      let before = r.lowerBound > 0 ? label[r.lowerBound - 1] : .silence, after = r.upperBound < n ? label[r.upperBound] : .silence
      if (before == .filler && after != .speech) || (after == .filler && before != .speech) { markFiller(r, names[max(0, r.lowerBound - 1)] ?? names[min(n - 1, r.upperBound)] ?? "um") }
    }

    // Things the user switched off count as speech, so they are never removed.
    let removable = label.map { l -> Bool in
      switch l { case .speech: false; case .silence: true; case .breath: o.breaths; case .filler: o.fillers }
    }
    let pad = Int((o.pace.pad / dt).rounded()), minPause = Int((o.pace.minPause / dt).rounded())
    var cuts: [Cut] = [], found: [Detection] = []
    for r in runs({ removable[$0] }) {
      let inside = runs2(label, r)
      let hasFiller = inside.contains { $0.0 == .filler }, hasBreath = inside.contains { $0.0 == .breath }
      if !hasFiller && !hasBreath && (!o.silences || r.count < minPause) { continue }
      // Keep a little quiet either side, but never keep part of a breath or filler as that padding.
      var a = r.lowerBound, b = r.upperBound
      if a > 0 { while a < b, a - r.lowerBound < pad, label[a] == .silence { a += 1 } }
      if b < n { while b > a, r.upperBound - b < pad, label[b - 1] == .silence { b -= 1 } }
      if !o.silences, let first = inside.first(where: { $0.0 != .silence }), let last = inside.last(where: { $0.0 != .silence }) {
        a = first.1.lowerBound; b = last.1.upperBound
      }
      guard b - a >= 5 else { continue }
      var parts: [String] = []
      for (l, s) in inside where s.upperBound > a && s.lowerBound < b {
        let kind: Kind = l == .breath ? .breath : l == .filler ? .filler : .silence
        let lo = max(s.lowerBound, a), hi = min(s.upperBound, b)
        if kind == .silence && hi - lo < 8 { continue }
        let name = kind == .filler ? (names[s.lowerBound] ?? "um") : kind.rawValue
        found.append(Detection(kind: kind, start: Double(lo) * dt, end: Double(hi) * dt, label: name))
        parts.append(kind == .filler ? "“\(name)”" : name)
      }
      cuts.append(Cut(start: Double(a) * dt, end: b == n ? duration : Double(b) * dt, label: parts.isEmpty ? "pause" : parts.joined(separator: " + ")))
    }
    return Analysis(detections: found, cuts: cuts, duration: duration)
  }

  private static func runs2(_ label: [Label], _ r: Range<Int>) -> [(Label, Range<Int>)] {
    var out: [(Label, Range<Int>)] = [], i = r.lowerBound
    while i < r.upperBound { let s = i; while i < r.upperBound && label[i] == label[s] { i += 1 }; out.append((label[s], s..<i)) }
    return out
  }
}
