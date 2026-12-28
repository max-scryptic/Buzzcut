import Foundation

public struct BreathlessError: LocalizedError {
  public let errorDescription: String?
  public init(_ m: String) { errorDescription = m }
}

/// Where a stretch of timeline audio comes from.
struct AudioSegment { var url: URL, mediaStart: Double, timelineStart: Double, duration: Double, speed: Double }

/// A Final Cut project (or a single clip turned into one) that can have stretches removed from it.
public final class Timeline {
  public let name: String
  public let frame: Rational
  public private(set) var duration: Rational
  let root: XMLElement, sequence: XMLElement, spine: XMLElement
  private let resources: [String: XMLElement]
  private let base: Rational

  static let items: Set<String> = ["audio", "video", "clip", "title", "mc-clip", "ref-clip", "sync-clip", "asset-clip", "audition", "gap", "live-drawing"]
  static let clips: Set<String> = ["clip", "mc-clip", "ref-clip", "sync-clip", "asset-clip"]
  static let markers: Set<String> = ["marker", "chapter-marker", "rating", "keyword", "analysis-marker", "hidden-clip-marker"]

  public init(fcpxml: String) throws {
    let doc = try XMLDocument(xmlString: fcpxml, options: [.nodePreserveWhitespace, .nodeLoadExternalEntitiesNever])
    guard let root = doc.rootElement(), root.name == "fcpxml" else { throw BreathlessError("That isn’t a Final Cut clip or project.") }
    self.root = root
    var res: [String: XMLElement] = [:]
    for e in root.elements(forName: "resources").first?.kids ?? [] { if let id = e["id"] { res[id] = e } }
    resources = res

    if let project = root.first(where: { $0.name == "project" }), let seq = project.elements(forName: "sequence").first,
       let sp = seq.elements(forName: "spine").first {
      name = project["name"] ?? "Project"; sequence = seq; spine = sp
    } else if let clip = root.first(where: { Self.clips.contains($0.name ?? "") }) {
      // A clip from the browser: give it a timeline of its own.
      name = clip["name"] ?? "Clip"
      let c = clip.copy() as! XMLElement
      for k in c.kids where ["rating", "keyword", "analysis-marker", "hidden-clip-marker"].contains(k.name ?? "") { k.detach() }
      let source = res[c["ref"] ?? ""]
      let inner = source?.kids.first { ["sequence", "multicam"].contains($0.name ?? "") }
      var format = c["format"] ?? source?["format"] ?? inner?["format"]
      if format == nil || Rational(res[format!]?["frameDuration"]) == nil {
        // Audio-only or variable-rate media has no usable frame size, so use a standard one.
        let f = XMLElement(name: "format")
        f["id"] = "breathlessFormat"; f["name"] = "FFVideoFormat1080p30"; f["frameDuration"] = "100/3000s"; f["width"] = "1920"; f["height"] = "1080"
        root.elements(forName: "resources").first?.insertChild(f, at: 0)
        format = "breathlessFormat"; res["breathlessFormat"] = f
      }
      let seq = XMLElement(name: "sequence"); seq["format"] = format; seq["tcStart"] = "0s"; seq["tcFormat"] = c["tcFormat"] ?? "NDF"
      let sp = XMLElement(name: "spine")
      c["offset"] = "0s"; c["lane"] = nil
      sp.addChild(c); seq.addChild(sp)
      sequence = seq; spine = sp
      resourcesOverride = res
    } else { throw BreathlessError("Drop a clip or a project from Final Cut’s browser.") }

    guard let fd = Rational((resourcesOverride ?? res)[sequence["format"] ?? ""]?["frameDuration"]), fd > .zero else {
      throw BreathlessError("Couldn’t read this project’s frame rate.")
    }
    frame = fd
    let kids = spine.kids.filter { Self.items.contains($0.name ?? "") }
    guard !kids.isEmpty else { throw BreathlessError("This project is empty.") }
    base = Rational(kids[0]["offset"]) ?? Rational(sequence["tcStart"]) ?? .zero
    duration = .zero
    duration = kids.reduce(.zero) { $0 + length($1) }
    guard duration > .zero else { throw BreathlessError("Couldn’t read this clip’s length.") }
  }
  private var resourcesOverride: [String: XMLElement]?
  private func resource(_ id: String?) -> XMLElement? { id.flatMap { (resourcesOverride ?? resources)[$0] } }

  // MARK: Times

  private func container(_ e: XMLElement) -> XMLElement? { resource(e["ref"])?.kids.first { ["sequence", "multicam"].contains($0.name ?? "") } }

  private func length(_ e: XMLElement) -> Rational {
    if let d = Rational(e["duration"]) { return d }
    if e.name == "audition", let k = e.kids.first { return length(k) }
    return Rational(resource(e["ref"])?["duration"]) ?? Rational(container(e)?["duration"]) ?? .zero
  }
  private func localStart(_ e: XMLElement) -> Rational {
    if let s = Rational(e["start"]) { return s }
    if e.name == "asset-clip" { return Rational(resource(e["ref"])?["start"]) ?? .zero }
    return Rational(e["tcStart"]) ?? Rational(container(e)?["tcStart"]) ?? .zero
  }

  // MARK: Finding the audio

  struct Source { var name: String, segments: [AudioSegment] }

  /// Every recording that might hold the voice: the main storyline, then each connected recording (a separate mic, a screen recording).
  func audioSources() -> [Source] {
    var main: [AudioSegment] = [], connected: [Source] = [], pos = 0.0
    for e in spine.kids where Self.items.contains(e.name ?? "") {
      let d = length(e).seconds, s = localStart(e).seconds
      collect(e, at: pos, from: s, for: d, into: &main)
      for a in e.kids where isAnchor(a) && !isMusic(a) {
        let o = pos + (Rational(a["offset"])?.seconds ?? s) - s
        var found: [AudioSegment] = []
        if a.name == "spine" {
          var next = 0.0
          for k in a.kids where Self.items.contains(k.name ?? "") { let l = length(k).seconds; collect(k, at: o + next, from: localStart(k).seconds, for: l, into: &found); next += l }
        } else { collect(a, at: o, from: localStart(a).seconds, for: length(a).seconds, into: &found) }
        for f in found {
          if let i = connected.firstIndex(where: { $0.segments[0].url == f.url }) { connected[i].segments.append(f) }
          else { connected.append(Source(name: f.url.deletingPathExtension().lastPathComponent, segments: [f])) }
        }
      }
      pos += d
    }
    return (main.isEmpty ? [] : [Source(name: main[0].url.deletingPathExtension().lastPathComponent, segments: main)]) + connected
  }
  func audio() -> [AudioSegment] { audioSources().first?.segments ?? [] }

  private func isMusic(_ e: XMLElement) -> Bool {
    let role = (e["audioRole"] ?? e["role"] ?? "").lowercased()
    return role.hasPrefix("music") || role.hasPrefix("effects")
  }
  private func isMuted(_ e: XMLElement) -> Bool {
    guard let v = e.elements(forName: "adjust-volume").first?["amount"]?.replacingOccurrences(of: "dB", with: "") else { return false }
    return (Double(v) ?? 0) <= -60
  }

  /// Walks into compound, synced and multicam clips. `from` and `span` are in the element's own time.
  private func collect(_ e: XMLElement, at t: Double, from: Double, for span: Double, into out: inout [AudioSegment], depth: Int = 0) {
    guard span > 0, depth < 8, e["enabled"] != "0", e["srcEnable"] != "video", !isMuted(e) else { return }
    func inside(_ kids: [XMLElement], origin: Double) {
      var next = origin
      for k in kids where Self.items.contains(k.name ?? "") {
        let o = Rational(k["offset"])?.seconds ?? next, d = length(k).seconds
        next = o + d
        let lo = max(o, from), hi = min(o + d, from + span)
        if hi > lo { collect(k, at: t + lo - from, from: localStart(k).seconds + lo - o, for: hi - lo, into: &out, depth: depth + 1) }
        // Sound recorded separately and synced sits on a lane inside the clip.
        for a in k.kids where a["lane"] != nil && Self.items.contains(a.name ?? "") {
          let ao = o + (Rational(a["offset"])?.seconds ?? 0) - localStart(k).seconds, ad = length(a).seconds
          let l = max(ao, from), h = min(ao + ad, from + span)
          if h > l { collect(a, at: t + l - from, from: localStart(a).seconds + l - ao, for: h - l, into: &out, depth: depth + 1) }
        }
      }
    }
    switch e.name {
    case "asset-clip", "audio":
      guard let asset = resource(e["ref"]), asset["hasAudio"] == "1", let url = Self.mediaURL(asset) else { return }
      let speed = conformSpeed(e)
      let start = (from - (Rational(asset["start"])?.seconds ?? 0)) * speed
      out.append(AudioSegment(url: url, mediaStart: max(0, start), timelineStart: t, duration: span, speed: speed))
    case "sync-clip", "clip":
      let off = Set(e.kids.filter { $0.name == "sync-source" && $0.kids.contains { $0["active"] == "0" } && !$0.kids.contains { $0["active"] != "0" } }.compactMap { $0["sourceID"] })
      let main = e.elements(forName: "spine").first?.kids ?? e.kids.filter { $0["lane"] == nil }
      if off.contains("storyline") {
        for k in main { for a in k.kids where a["lane"] != nil && Self.items.contains(a.name ?? "") {
          let ao = (Rational(k["offset"])?.seconds ?? 0) + (Rational(a["offset"])?.seconds ?? 0) - localStart(k).seconds
          let l = max(ao, from), h = min(ao + length(a).seconds, from + span)
          if h > l { collect(a, at: t + l - from, from: localStart(a).seconds + l - ao, for: h - l, into: &out, depth: depth + 1) }
        } }
      } else { inside(main, origin: Rational(e["tcStart"])?.seconds ?? 0) }
    case "ref-clip":
      guard let seq = container(e), let sp = seq.elements(forName: "spine").first else { return }
      inside(sp.kids, origin: Rational(seq["tcStart"])?.seconds ?? 0)
    case "mc-clip":
      guard let mc = container(e) else { return }
      let on = Set(e.kids.filter { $0.name == "mc-source" && ["all", "audio", nil].contains($0["srcEnable"]) }.compactMap { $0["angleID"] })
      let angles = mc.kids.filter { $0.name == "mc-angle" }
      for a in (on.isEmpty ? Array(angles.prefix(1)) : angles.filter { on.contains($0["angleID"] ?? "") }) {
        inside(a.kids, origin: Rational(mc["tcStart"])?.seconds ?? 0)
      }
    case "video": inside([], origin: 0)
    case "audition": if let k = e.kids.first { collect(k, at: t, from: from, for: span, into: &out, depth: depth + 1) }
    default: break
    }
    if e.name == "video" || e.name == "audio" {
      for a in e.kids where a.name == "audio" {
        let ao = (Rational(a["offset"])?.seconds ?? 0), l = max(ao, from), h = min(ao + length(a).seconds, from + span)
        if h > l { collect(a, at: t + l - from, from: localStart(a).seconds + l - ao, for: h - l, into: &out, depth: depth + 1) }
      }
    }
  }

  /// Final Cut plays 23.98 as 24 (and similar) frame for frame, which changes the audio speed very slightly.
  private func conformSpeed(_ e: XMLElement) -> Double {
    guard let c = e.elements(forName: "conform-rate").first, c["scaleEnabled"] != "0", let src = c["srcFrameRate"].flatMap(Double.init) else { return 1 }
    let exact = ["23.98": 24000 / 1001.0, "29.97": 30000 / 1001.0, "47.95": 48000 / 1001.0, "59.94": 60000 / 1001.0][c["srcFrameRate"]!] ?? src
    let ratio = 1 / frame.seconds / exact
    return abs(ratio - 1) < 0.05 ? ratio : 1
  }

  static func mediaURL(_ asset: XMLElement) -> URL? {
    let reps = asset.elements(forName: "media-rep")
    guard let rep = reps.first(where: { $0["kind"] != "proxy-media" }) ?? reps.first, let src = rep["src"], let url = URL(string: src) else { return nil }
    if FileManager.default.isReadableFile(atPath: url.path) { return url }
    if let b = rep.elements(forName: "bookmark").first?.stringValue, let data = Data(base64Encoded: b, options: .ignoreUnknownCharacters) {
      var stale = false
      for options: URL.BookmarkResolutionOptions in [.withSecurityScope, []] {
        if let u = try? URL(resolvingBookmarkData: data, options: options, bookmarkDataIsStale: &stale) { _ = u.startAccessingSecurityScopedResource(); return u }
      }
    }
    return url
  }

  // MARK: Cutting

  public struct Output { public var fcpxml: String, projectName: String, duration: Double, cuts: Int, skipped: Int }

  /// Returns a new project with the cuts made. Every synced layer is cut at the same moments, so they stay in sync.
  /// Titles and stills are shortened rather than split. Music carries on uncut.
  public func removing(_ cuts: [Cut], library: URL? = nil, marks: Bool = false) throws -> Output {
    let total = duration.frames(of: frame)
    var locked: [Range<Int64>] = []
    // Transitions and speed changes can't be split by changing times alone. If any layer has one there, no layer is cut there.
    func lock(_ kids: [XMLElement], at origin: Rational, base: Rational) {
      var pos = Rational.zero
      for e in kids {
        if e.name == "transition" {
          let o = (Rational(e["offset"]).map { $0 - base } ?? pos) + origin, d = Rational(e["duration"]) ?? .zero
          locked.append((o.frames(of: frame) - 1)..<((o + d).frames(of: frame) + 2))
        } else if Self.items.contains(e.name ?? "") { lockSpeed(e, at: origin + pos); pos = pos + length(e) }
      }
    }
    func lockSpeed(_ e: XMLElement, at t: Rational) {
      if e.elements(forName: "timeMap").first != nil || e.name == "audition" { locked.append(t.frames(of: frame)..<((t + length(e)).frames(of: frame) + 1)) }
    }
    lock(spine.kids, at: .zero, base: base)

    // Everything connected to the storyline, with its place on the timeline.
    var layers: [(e: XMLElement, at: Rational)] = [], pos = Rational.zero
    for e in spine.kids where Self.items.contains(e.name ?? "") {
      for a in e.kids where isAnchor(a) {
        let at = pos + (Rational(a["offset"]) ?? localStart(e)) - localStart(e)
        layers.append((a, at))
        if isMusic(a) { continue }
        if a.name == "spine" { lock(a.kids, at: at, base: storyBase(a)) } else { lockSpeed(a, at: at) }
      }
      pos = pos + length(e)
    }

    // Round inwards to whole frames, so rounding never eats into speech.
    var gone: [(a: Int64, b: Int64, label: String)] = [], skipped = 0
    for c in cuts.sorted(by: { $0.start < $1.start }) {
      let a = max(0, Int64((c.start / frame.seconds - 0.01).rounded(.up))), b = min(total, Int64((c.end / frame.seconds + 0.01).rounded(.down)))
      if b - a < 2 { continue }
      if locked.contains(where: { $0.lowerBound < b && a < $0.upperBound }) { skipped += 1; continue }
      if let last = gone.last, a - last.b < 2 { gone[gone.count - 1].b = max(b, last.b); gone[gone.count - 1].label += " + " + c.label }
      else { gone.append((a, b, c.label)) }
    }
    guard total - gone.reduce(0, { $0 + $1.b - $1.a }) > 0 else { throw BreathlessError("That would remove everything, so nothing was changed.") }
    let holes = gone.map { (a: frame * $0.a, b: frame * $0.b, label: $0.label) }

    /// Where a moment on the old timeline lands on the new one.
    func moved(_ t: Rational) -> Rational {
      var out = t
      for h in holes where h.a < t { out = out - (min(h.b, t) - h.a) }
      return out
    }
    /// The parts of a stretch that survive.
    func kept(_ from: Rational, _ to: Rational) -> [(a: Rational, b: Rational, label: String?)] {
      var out: [(a: Rational, b: Rational, label: String?)] = [], cursor = from, label: String?
      for h in holes where h.b > from && h.a < to {
        if h.a > cursor { out.append((cursor, h.a, label)) }
        label = h.label; cursor = max(cursor, h.b)
      }
      if cursor < to { out.append((cursor, to, label)) }
      return out
    }
    /// One surviving part of a clip that started at `at`.
    func part(_ e: XMLElement, at: Rational, _ p: (a: Rational, b: Rational, label: String?)) -> XMLElement {
      let c = e.copy() as! XMLElement, start = localStart(e), end = at + length(e)
      let s = start + (p.a - at), f = start + (p.b - at)
      for k in c.kids where isAnchor(k) { k.detach() }
      guard p.a != at || p.b != end else { return c }
      for k in c.kids where Self.markers.contains(k.name ?? "") { k.detach() }
      c["start"] = s.fcpxml; c["duration"] = (p.b - p.a).fcpxml
      // Keep J and L cuts, and fades, only at the clip's original ends.
      if let aS = Rational(e["audioStart"]), let aD = Rational(e["audioDuration"]) {
        let from = p.a == at ? aS : s, to = p.b == end ? aS + aD : f
        c["audioStart"] = from.fcpxml; c["audioDuration"] = (to - from).fcpxml
      }
      for v in c.elements(forName: "adjust-volume") { for q in v.elements(forName: "param") {
        if p.a != at { q.elements(forName: "fadeIn").forEach { $0.detach() } }
        if p.b != end { q.elements(forName: "fadeOut").forEach { $0.detach() } }
      } }
      let all = kept(at, end), me = all.firstIndex { $0.a == p.a } ?? 0
      for m in e.kids where ["marker", "chapter-marker"].contains(m.name ?? "") {
        let t = at + (Rational(m["start"]) ?? start) - start
        guard (all.firstIndex { $0.b > t } ?? all.count - 1) == me else { continue }
        let k = m.copy() as! XMLElement
        if t < p.a { k["start"] = s.fcpxml }
        insert(k, into: c, marker: true)
      }
      return c
    }
    /// Titles and stills: one piece, ending on the same word as before.
    func shortens(_ e: XMLElement) -> Bool { ["title", "caption", "video", "live-drawing"].contains(e.name ?? "") }
    func shortened(_ e: XMLElement, at: Rational) -> XMLElement? {
      let d = moved(at + length(e)) - moved(at)
      guard d > .zero else { return nil }
      let c = e.copy() as! XMLElement; c["duration"] = d.fcpxml
      return c
    }

    let newSpine = XMLElement(name: "spine")
    for a in spine.attributes ?? [] { newSpine.addAttribute(a.copy() as! XMLNode) }
    var hosts: [(e: XMLElement, from: Rational, to: Rational, local: Rational)] = []
    pos = .zero
    for e in spine.kids {
      if e.name == "transition" {
        let t = e.copy() as! XMLElement
        if let o = Rational(e["offset"]) { t["offset"] = (base + moved(o - base)).fcpxml }
        newSpine.addChild(t); continue
      }
      guard Self.items.contains(e.name ?? "") else { continue }
      for p in kept(pos, pos + length(e)) {
        let c = part(e, at: pos, p), from = moved(p.a), s = localStart(e) + (p.a - pos)
        c["offset"] = (base + from).fcpxml
        if marks, let l = p.label {
          let m = XMLElement(name: "marker"); m["start"] = s.fcpxml; m["duration"] = frame.fcpxml; m["value"] = "Removed: \(l)"
          insert(m, into: c, marker: true)
        }
        newSpine.addChild(c)
        hosts.append((c, from, from + (p.b - p.a), s))
      }
      pos = pos + length(e)
    }
    let out = moved(duration)

    // Hang each layer's surviving parts on whichever storyline clip is now at that moment.
    func hang(_ c: XMLElement, at t: Rational) {
      let h = hosts.first { $0.to > t } ?? hosts[hosts.count - 1]
      c["offset"] = (h.local + (t - h.from)).fcpxml
      insert(c, into: h.e, marker: false)
    }
    for (e, at) in layers {
      if isMusic(e) { hang(e.copy() as! XMLElement, at: moved(at)) }
      else if e.name == "spine" {
        let story = XMLElement(name: "spine"), origin = storyBase(e)
        for a in e.attributes ?? [] { story.addAttribute(a.copy() as! XMLNode) }
        var p = at
        let first = moved(at)
        for k in e.kids {
          if k.name == "transition" {
            let t = k.copy() as! XMLElement
            if let o = Rational(k["offset"]) { t["offset"] = (origin + moved(at + (o - origin)) - first).fcpxml }
            story.addChild(t); continue
          }
          guard Self.items.contains(k.name ?? "") else { continue }
          let pieces = shortens(k) ? [(shortened(k, at: p), p)] : kept(p, p + length(k)).map { (part(k, at: p, $0) as XMLElement?, $0.a) }
          for (c, t) in pieces { if let c { c["offset"] = (origin + moved(t) - first).fcpxml; story.addChild(c) } }
          p = p + length(k)
        }
        if story.kids.contains(where: { $0.name != "transition" }) { hang(story, at: first) }
      } else if shortens(e) { if let c = shortened(e, at: at) { hang(c, at: moved(at)) } }
      else { for p in kept(at, at + length(e)) { hang(part(e, at: at, p), at: moved(p.a)) } }
    }

    let seq = XMLElement(name: "sequence")
    for a in sequence.attributes ?? [] { seq.addAttribute(a.copy() as! XMLNode) }
    seq["duration"] = out.fcpxml
    for k in sequence.kids { seq.addChild(k.name == "spine" ? newSpine : k.copy() as! XMLElement) }
    let title = "\(name) – Tightened"
    let project = XMLElement(name: "project"); project["name"] = title; project.addChild(seq)
    let event = XMLElement(name: "event"); event["name"] = "Breathless"; event.addChild(project)
    let doc = XMLElement(name: "fcpxml"); doc["version"] = root["version"] ?? "1.11"
    let opts = XMLElement(name: "import-options")
    func option(_ k: String, _ v: String) { let o = XMLElement(name: "option"); o["key"] = k; o["value"] = v; opts.addChild(o) }
    // The library this came from, if Final Cut said, otherwise the one that's open.
    let from = root.first(where: { $0.name == "library" })?["location"].flatMap { $0.hasPrefix("file:") ? $0 : nil }
    if let l = from ?? library?.absoluteString { option("library location", l) }
    option("copy assets", "0")
    doc.addChild(opts)
    if let r = root.elements(forName: "resources").first { doc.addChild(r.copy() as! XMLElement) }
    doc.addChild(event)
    let x = XMLDocument(rootElement: doc); x.version = "1.0"; x.characterEncoding = "UTF-8"
    let dtd = XMLDTD(); dtd.name = "fcpxml"; x.dtd = dtd
    return Output(fcpxml: x.xmlString(options: [.nodePrettyPrint]), projectName: title, duration: out.seconds, cuts: gone.count, skipped: skipped)
  }

  private func storyBase(_ e: XMLElement) -> Rational { Rational(e.kids.first { Self.items.contains($0.name ?? "") }?["offset"]) ?? .zero }
  private func isAnchor(_ k: XMLElement) -> Bool { k["lane"] != nil && k["lane"] != "0" }

  /// Final Cut checks element order strictly: settings, then connected clips, then markers, then effects.
  private func insert(_ k: XMLElement, into c: XMLElement, marker: Bool) {
    let after: Set<String> = ["audio-channel-source", "audio-role-source", "sync-source", "filter-video", "filter-video-mask", "filter-audio", "metadata"]
    let kids = c.children ?? []
    let i = kids.firstIndex { n in
      guard let name = n.name else { return false }
      return after.contains(name) || (!marker && Self.markers.contains(name))
    } ?? kids.count
    c.insertChild(k, at: i)
  }
}

extension XMLElement {
  subscript(_ key: String) -> String? {
    get { attribute(forName: key)?.stringValue }
    set {
      removeAttribute(forName: key)
      if let newValue { addAttribute(XMLNode.attribute(withName: key, stringValue: newValue) as! XMLNode) }
    }
  }
  var kids: [XMLElement] { (children ?? []).compactMap { $0 as? XMLElement } }
  func first(where test: (XMLElement) -> Bool) -> XMLElement? {
    for k in kids where k.name != "resources" { if test(k) { return k }; if let f = k.first(where: test) { return f } }
    return nil
  }
}
