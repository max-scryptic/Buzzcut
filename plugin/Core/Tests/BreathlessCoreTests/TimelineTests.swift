import Foundation
import Testing
@testable import BreathlessCore

let head = """
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE fcpxml><fcpxml version="1.13"><resources>
<format id="r1" frameDuration="1/25s" width="1920" height="1080"/>
<asset id="a1" name="Talk" start="3600s" duration="100s" hasVideo="1" format="r1" hasAudio="1" audioSources="1" audioChannels="2" audioRate="48000"><media-rep kind="original-media" src="file:///talk.mov"/></asset>
<asset id="a2" name="Music" start="0s" duration="200s" hasAudio="1" audioSources="1" audioChannels="2" audioRate="48000"><media-rep kind="original-media" src="file:///music.wav"/></asset>
<asset id="a3" name="Mic" start="0s" duration="120s" hasAudio="1" audioSources="1" audioChannels="1" audioRate="48000"><media-rep kind="original-media" src="file:///mic.wav"/></asset>
<effect id="e1" name="Cross Dissolve" uid="FxPlug:4731E73A-8DAC-4113-9A30-AE85B1761265"/>
<effect id="e2" name="Basic Title" uid=".../Titles.localized/Basic.moti"/>
<media id="m1" name="MC"><multicam format="r1" tcStart="0s"><mc-angle name="A" angleID="AA"><asset-clip ref="a1" offset="0s" start="3600s" duration="100s"/></mc-angle><mc-angle name="B" angleID="BB"><gap offset="0s" duration="5s"/><asset-clip ref="a3" offset="5s" duration="90s"/></mc-angle></multicam></media>
</resources>
"""
func project(_ spine: String, duration: String) -> String {
  head + "<library><event name=\"E\"><project name=\"P\"><sequence format=\"r1\" duration=\"\(duration)\" tcStart=\"0s\" tcFormat=\"NDF\"><spine>\(spine)</spine></sequence></project></event></library></fcpxml>"
}
func spine(_ o: Timeline.Output) throws -> [XMLElement] {
  try validate(o.fcpxml)
  return try XMLDocument(xmlString: o.fcpxml).rootElement()!.first { $0.name == "spine" }!.kids
}
/// Checks against the definition inside the installed copy of Final Cut, when there is one.
func validate(_ xml: String) throws {
  let v = xml.components(separatedBy: "fcpxml version=\"")[1].prefix { $0 != "\"" }.replacingOccurrences(of: ".", with: "_")
  let url = URL(fileURLWithPath: "/Applications/Final Cut Pro.app/Contents/Frameworks/Interchange.framework/Versions/A/Resources/FCPXMLv\(v).dtd")
  guard FileManager.default.fileExists(atPath: url.path) else { return }
  let doc = try XMLDocument(xmlString: xml), dtd = try XMLDTD(contentsOf: url); dtd.name = "fcpxml"; doc.dtd = dtd
  do { try doc.validate() } catch { Issue.record("Final Cut would reject this: \(error)\n\(xml)") }
}
func cut(_ a: Double, _ b: Double) -> Cut { Cut(start: a, end: b, label: "x") }

@Test func rationalMaths() {
  #expect(Rational("1001/30000s")! * 30000 == Rational(1001))
  #expect(Rational("10s")!.frames(of: Rational(1001, 30000)) == 299)
  #expect(Rational(-1, 25).frames(of: Rational(1, 25)) == -1)
  #expect(Rational("3603600/1000s")!.fcpxml == "18018/5s")
}

@Test func cutsKeepEverythingConnected() throws {
  let t = try Timeline(fcpxml: project("""
    <asset-clip ref="a1" name="Talk" offset="0s" start="3610s" duration="20s" audioRole="dialogue">
      <adjust-volume amount="-3dB"><param name="amount"><fadeIn type="easeIn" duration="1s"/><fadeOut type="easeIn" duration="1s"/></param></adjust-volume>
      <asset-clip ref="a2" lane="-1" offset="3610s" duration="60s" audioRole="music"/>
      <title ref="e2" lane="1" offset="3615s" duration="3s"><text><text-style ref="ts1">Hi</text-style></text><text-style-def id="ts1"><text-style font="Helvetica" fontSize="60"/></text-style-def></title>
      <asset-clip ref="a1" lane="2" offset="3622s" start="3650s" duration="2s"/>
      <marker start="3612s" duration="1/25s" value="note"/><marker start="3626s" duration="1/25s" value="late"/>
    </asset-clip>
    """, duration: "20s"))
  let s = try spine(try t.removing([cut(4, 6), cut(10, 11)], marks: true))
  #expect(s.map { $0["offset"] } == ["0s", "4s", "8s"])
  #expect(s.map { $0["start"] } == ["3610s", "3616s", "3621s"])
  #expect(s.map { $0["duration"] } == ["4s", "4s", "9s"])
  #expect(s[0].kids.contains { $0["audioRole"] == "music" && $0["duration"] == "60s" })
  let title = s[1].elements(forName: "title").first                        // began inside a cut: starts at the next words, ends on the same one
  #expect(title?["offset"] == "3616s" && title?["duration"] == "2s")
  #expect(s[2].kids.contains { $0.name == "asset-clip" && $0["offset"] == "3622s" && $0["start"] == "3650s" })
  #expect(s[0].elements(forName: "marker").count == 1 && s[2].elements(forName: "marker").count == 2)
  #expect(s[0].xmlString.contains("fadeIn") && !s[0].xmlString.contains("fadeOut"))
  #expect(!s[1].xmlString.contains("fadeIn") && s[2].xmlString.contains("fadeOut"))
}

@Test func transitionsAndSpeedChangesAreLeftAlone() throws {
  let t = try Timeline(fcpxml: project("""
    <asset-clip ref="a1" offset="0s" start="3600s" duration="10s"/>
    <transition name="Cross Dissolve" offset="19/2s" duration="1s"><filter-video ref="e1" name="Cross Dissolve"/></transition>
    <asset-clip ref="a1" offset="10s" start="3650s" duration="10s"/>
    <asset-clip ref="a1" offset="20s" start="0s" duration="10s"><timeMap><timept time="0s" value="3600s" interp="smooth2"/><timept time="10s" value="3605s" interp="smooth2"/></timeMap></asset-clip>
    """, duration: "30s"))
  let o = try t.removing([cut(2, 4), cut(9, 11), cut(24, 25)])
  #expect(o.skipped == 2 && o.cuts == 1 && o.duration == 28)
  let s = try spine(o)
  #expect(s.map { $0.name! } == ["asset-clip", "asset-clip", "transition", "asset-clip", "asset-clip"])
  #expect(s.map { $0["offset"] } == ["0s", "2s", "15/2s", "8s", "18s"])
}

@Test func wholeClipRemovedHandsOnItsTitle() throws {
  let t = try Timeline(fcpxml: project("""
    <asset-clip ref="a1" offset="0s" start="3600s" duration="5s"/>
    <asset-clip ref="a1" offset="5s" start="3620s" duration="2s"><asset-clip ref="a2" lane="-1" offset="3620s" duration="9s" audioRole="music"/></asset-clip>
    <asset-clip ref="a1" offset="7s" start="3640s" duration="5s"/>
    """, duration: "12s"))
  let s = try spine(try t.removing([cut(4.5, 7.5)]))
  #expect(s.count == 2 && s[1]["start"] == "91012/25s" && s[1].kids.first?["offset"] == "91012/25s")
}

@Test func cutsNeverRoundIntoSpeech() throws {
  let t = try Timeline(fcpxml: project("<asset-clip ref=\"a1\" offset=\"0s\" start=\"3600s\" duration=\"10s\"/>", duration: "10s"))
  let s = try spine(try t.removing([cut(2.01, 3.03)]))
  #expect(Rational(s[0]["duration"])!.seconds >= 2.01 && Rational(s[1]["start"])!.seconds - 3600 <= 3.03)
  #expect(throws: (any Error).self) { try t.removing([cut(0, 10)]) }
}

@Test func splitEditsSurviveAtTheEnds() throws {
  let t = try Timeline(fcpxml: project("<asset-clip ref=\"a1\" offset=\"0s\" start=\"3610s\" duration=\"10s\" audioStart=\"3609s\" audioDuration=\"12s\"/>", duration: "10s"))
  let s = try spine(try t.removing([cut(4, 5)]))
  #expect(s[0]["audioStart"] == "3609s" && s[0]["audioDuration"] == "5s")
  #expect(s[1]["audioStart"] == "3615s" && s[1]["audioDuration"] == "6s")
}

@Test func findsAudioInsideSyncedAndMulticamClips() throws {
  let sync = try Timeline(fcpxml: project("""
    <sync-clip offset="0s" start="2s" duration="10s" format="r1"><spine><asset-clip ref="a1" offset="0s" start="3600s" duration="100s"><asset-clip ref="a3" lane="-1" offset="3601s" duration="90s" audioRole="dialogue"/></asset-clip></spine>
    <sync-source sourceID="storyline"><audio-role-source role="dialogue.dialogue-1" active="0"/></sync-source></sync-clip>
    """, duration: "10s"))
  let a = sync.audio()
  #expect(a.count == 1 && a[0].url.lastPathComponent == "mic.wav" && a[0].mediaStart == 1 && a[0].timelineStart == 0 && a[0].duration == 10)
  _ = try spine(try sync.removing([cut(3, 4)]))

  let mc = try Timeline(fcpxml: project("<mc-clip ref=\"m1\" offset=\"0s\" start=\"3s\" duration=\"10s\"><mc-source angleID=\"BB\" srcEnable=\"audio\"/><mc-source angleID=\"AA\" srcEnable=\"video\"/></mc-clip>", duration: "10s"))
  let b = mc.audio()
  #expect(b.count == 1 && b[0].url.lastPathComponent == "mic.wav" && b[0].mediaStart == 0 && b[0].timelineStart == 2 && b[0].duration == 8)
  #expect(try spine(try mc.removing([cut(3, 4)])).allSatisfy { $0.elements(forName: "mc-source").count == 2 })
}

@Test func browserClipBecomesAProject() throws {
  let t = try Timeline(fcpxml: head + "<asset-clip ref=\"a1\" name=\"Talk\" duration=\"100s\" audioRole=\"dialogue\"><keyword start=\"3600s\" duration=\"5s\" value=\"k\"/></asset-clip></fcpxml>")
  #expect(t.audio().first?.mediaStart == 0)
  let s = try spine(try t.removing([cut(1, 2)], library: URL(fileURLWithPath: "/L.fcpbundle")))
  #expect(s.count == 2 && s[1]["start"] == "3602s" && s[0].kids.isEmpty)
}

/// Every layer, at every moment of the new timeline, must show the same original moment as the main clip.
func expectInSync(_ xml: String, layers: Int) throws {
  try validate(xml)
  let sp = try XMLDocument(xmlString: xml).rootElement()!.first { $0.name == "spine" }!.kids
  func r(_ e: XMLElement, _ k: String) -> Rational { Rational(e[k]) ?? .zero }
  var tracks: [String: [(from: Rational, to: Rational, shift: Rational)]] = [:]
  func add(_ lane: String, _ t: Rational, _ e: XMLElement) { tracks[lane, default: []].append((t, t + r(e, "duration"), r(e, "start") - t)) }
  for m in sp {
    add("main", r(m, "offset"), m)
    for c in m.kids where c["lane"] != nil {
      let t = r(m, "offset") + r(c, "offset") - r(m, "start")
      if c.name == "spine" { for k in c.kids { add(c["lane"]!, t + r(k, "offset"), k) } } else { add(c["lane"]!, t, c) }
    }
  }
  #expect(tracks.count == layers + 1)
  for (lane, parts) in tracks where lane != "main" {
    let start = parts[0].shift - tracks["main"]!.first { $0.to > parts[0].from }!.shift
    for p in parts { for m in tracks["main"]! where m.from < p.to && p.from < m.to {
      #expect(p.shift - m.shift == start, "lane \(lane) is out of sync at \(max(p.from, m.from).seconds)s")
    } }
    for (a, b) in zip(parts, parts.dropFirst()) { #expect(a.to == b.from, "lane \(lane) has a hole or overlap at \(a.to.seconds)s") }
  }
}

@Test func stackedFaceScreenAndMicAreCutTogether() throws {
  // Mic sits off the frame grid, as it does after syncing by sound. The screen recording is in its own connected storyline.
  let t = try Timeline(fcpxml: project("""
    <asset-clip ref="a1" name="Face" offset="0s" start="3610s" duration="60s" audioRole="dialogue">
      <asset-clip ref="a3" name="Mic" lane="-1" offset="173281001/48000s" start="1s" duration="59s" audioRole="dialogue"/>
      <spine lane="1" offset="3612s"><asset-clip ref="a1" name="Screen" offset="0s" start="3630s" duration="20s"/><asset-clip ref="a1" name="Screen" offset="20s" start="3650s" duration="30s"/></spine>
    </asset-clip>
    """, duration: "60s"))
  #expect(t.audioSources().map(\.name) == ["talk", "mic", "talk"])  // the test reuses one file for face and screen
  let o = try t.removing([cut(0, 1), cut(5.02, 6.37), cut(21, 23), cut(40.5, 41.7), cut(58, 60)])
  #expect(o.cuts == 5)
  try expectInSync(o.fcpxml, layers: 2)
}

@Test func layersStaySyncedAcrossSeveralMainClips() throws {
  let t = try Timeline(fcpxml: project("""
    <asset-clip ref="a1" offset="0s" start="3600s" duration="10s"><asset-clip ref="a3" lane="-1" offset="3600s" start="0s" duration="30s"/><asset-clip ref="a1" lane="1" offset="3604s" start="3604s" duration="20s"/></asset-clip>
    <asset-clip ref="a1" offset="10s" start="3610s" duration="20s"/>
    """, duration: "30s"))
  try expectInSync(try t.removing([cut(2, 5), cut(9, 12), cut(20, 26)]).fcpxml, layers: 2)
}

@Test func aSpeedChangeOnAnyLayerBlocksTheCutForAll() throws {
  let t = try Timeline(fcpxml: project("""
    <asset-clip ref="a1" offset="0s" start="3600s" duration="20s"><asset-clip ref="a1" lane="1" offset="3605s" start="0s" duration="5s"><timeMap><timept time="0s" value="3600s" interp="smooth2"/><timept time="5s" value="3610s" interp="smooth2"/></timeMap></asset-clip></asset-clip>
    """, duration: "20s"))
  let o = try t.removing([cut(6, 7), cut(15, 16)])
  #expect(o.skipped == 1 && o.cuts == 1)
}

@Test func mutedCameraSoundIsIgnored() throws {
  let t = try Timeline(fcpxml: project("<asset-clip ref=\"a1\" offset=\"0s\" start=\"3600s\" duration=\"20s\"><adjust-volume amount=\"-96dB\"/><asset-clip ref=\"a3\" lane=\"-1\" offset=\"3600s\" duration=\"20s\" audioRole=\"dialogue\"/><asset-clip ref=\"a2\" lane=\"-2\" offset=\"3600s\" duration=\"20s\" audioRole=\"music\"/></asset-clip>", duration: "20s"))
  #expect(t.audioSources().map(\.name) == ["mic"])
}

@Test func resultGoesBackToTheLibraryItCameFrom() throws {
  let x = project("<asset-clip ref=\"a1\" offset=\"0s\" start=\"3600s\" duration=\"20s\"/>", duration: "20s")
  let from = x.replacingOccurrences(of: "<library>", with: "<library location=\"file:///Movies/My%20Films.fcpbundle/\">")
  try #require(from != x)
  let o = try Timeline(fcpxml: from).removing([cut(5, 6)]).fcpxml
  try validate(o)
  #expect(o.contains("key=\"library location\" value=\"file:///Movies/My%20Films.fcpbundle/\""))
}
