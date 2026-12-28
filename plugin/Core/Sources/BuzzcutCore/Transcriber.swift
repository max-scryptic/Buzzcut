import AVFoundation
import Speech

/// Word timings from Apple's on-device speech model. Nothing is uploaded.
public enum Transcriber {
  public static func words(in audio: URL, locale wanted: Locale = .current) async throws -> [Word] {
    var locale = await SpeechTranscriber.supportedLocale(equivalentTo: wanted)
    if locale == nil { locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en_US")) }
    guard let locale else { return [] }
    let t = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
    if await AssetInventory.status(forModules: [t]) != .installed {
      let reserved = await AssetInventory.reservedLocales
      if reserved.count >= AssetInventory.maximumReservedLocales, let old = reserved.first { await AssetInventory.release(reservedLocale: old) }
      try await AssetInventory.reserve(locale: locale)
      if await AssetInventory.status(forModules: [t]) != .installed,
         let request = try await AssetInventory.assetInstallationRequest(supporting: [t]) {
        try await request.downloadAndInstall()
      }
    }
    let analyzer = SpeechAnalyzer(modules: [t])
    let collect = Task { () throws -> [Word] in
      var out: [Word] = []
      for try await r in t.results {
        for run in r.text.runs {
          let s = String(r.text[run.range].characters).trimmingCharacters(in: .whitespaces)
          if !s.isEmpty, let tr = run.audioTimeRange { out.append(Word(s, tr.start.seconds, tr.end.seconds)) }
        }
      }
      return out
    }
    let file = try AVAudioFile(forReading: audio)
    if let last = try await analyzer.analyzeSequence(from: file) { try await analyzer.finalizeAndFinish(through: last) }
    else { await analyzer.cancelAndFinishNow() }
    return try await collect.value
  }
}
