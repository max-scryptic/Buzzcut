import AVFoundation
import BreathlessCore
import SwiftUI

@MainActor @Observable final class Model: NSObject {
  enum Phase { case idle, working(String), done, failed(String) }
  var phase = Phase.idle
  var session: Session?
  var analysis: Analysis?
  var wave: [Float] = []
  var summary = ""
  var status = ""
  var hovering = false
  var pace: Pace = Pace(rawValue: UserDefaults.standard.string(forKey: "pace") ?? "") ?? .natural {
    didSet { UserDefaults.standard.set(pace.rawValue, forKey: "pace"); if session != nil, pace != oldValue { recut(); sent = false; status = "" } }
  }
  var sent = false
  var playing = false
  var playhead: Double?
  @ObservationIgnored private var task: Task<Void, Never>?
  @ObservationIgnored private var player: AVAudioPlayer?
  @ObservationIgnored private var timer: Timer?

  func take(_ d: FinalCut.Dropped) {
    task?.cancel(); stop()
    session = nil; analysis = nil; sent = false; status = ""
    phase = .working("Reading the audio…")
    task = Task {
      do {
        let report: @Sendable (Session.Step) -> Void = { s in Task { @MainActor in
          guard case .working = self.phase else { return }
          let text = switch s { case .reading: "Reading the audio…"; case .transcribing: "Listening for filler words…"; case .finding: "Finding pauses and breaths…" }
          self.phase = .working(text)
        } }
        let s: Session
        switch d { case .xml(let x): s = try await Session.open(fcpxml: x, progress: report); case .file(let u): s = try await Session.open(file: u, progress: report) }
        try Task.checkCancellation()
        session = s; wave = s.waveform(700)
        recut()
        phase = .done
        if analysis?.cuts.isEmpty == true { status = "Nothing to remove. This one’s already tight." } else { await send() }
      } catch is CancellationError {} catch { phase = .failed(error.localizedDescription) }
    }
  }

  func recut() {
    guard let s = session else { return }
    stop()
    let a = s.analyze(Options(pace: pace)); analysis = a
    func n(_ k: Kind, _ one: String) -> String { let c = a.count(k); return "\(c) \(one)\(c == 1 ? "" : "s")" }
    summary = "\(n(.silence, "pause")), \(n(.breath, "breath")), \(n(.filler, "filler"))"
  }

  func send() async {
    guard let s = session, let a = analysis else { return }
    do {
      let out = try s.timeline.removing(a.cuts)
      try await FinalCut.send(out.fcpxml, name: out.projectName)
      sent = true
      status = "Sent to Final Cut as “\(out.projectName)”. Cuts were found using “\(s.listenedTo)”."
      if out.skipped > 0 { status += " \(out.skipped) cut\(out.skipped == 1 ? " was" : "s were") skipped next to transitions or speed changes." }
      if let n = s.transcriptNote { status += " \(n)" }
    } catch { status = "Couldn’t send it: \(error.localizedDescription)" }
  }

  func togglePlay() {
    if playing { stop(); return }
    guard let s = session, let a = analysis, let d = try? Session.wav(s.trimmed(a)), let p = try? AVAudioPlayer(data: d) else { return }
    player = p; p.play(); playing = true
    timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in MainActor.assumeIsolated {
      guard let p = self.player, p.isPlaying else { self.stop(); return }
      var t = p.currentTime
      for c in a.cuts where c.start <= t { t += c.end - c.start }
      self.playhead = t
    } }
  }
  func stop() { timer?.invalidate(); timer = nil; player?.stop(); player = nil; playing = false; playhead = nil }
}

func clock(_ s: Double) -> String { let t = Int(s.rounded()); return String(format: "%d:%02d", t / 60, t % 60) }
