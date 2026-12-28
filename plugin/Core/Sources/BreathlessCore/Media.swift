import AVFoundation

enum Media {
  /// Mixes the timeline's speech down to 16 kHz mono.
  static func render(_ segments: [AudioSegment], duration: Double) async throws -> [Float] {
    let rate = Double(AudioFeatures.rate)
    var out = [Float](repeating: 0, count: Int((duration * rate).rounded()))
    var failure: Error?, used = 0
    for s in segments {
      do {
        let x = try await read(s.url, from: s.mediaStart, for: s.duration * s.speed)
        let at = Int((s.timelineStart * rate).rounded()), n = Int(s.duration * rate)
        for i in 0..<n {
          let j = s.speed == 1 ? i : Int(Double(i) * s.speed)
          if j < x.count, at + i < out.count, at + i >= 0 { out[at + i] += x[j] }
        }
        used += 1
      } catch { failure = error }
    }
    if used == 0 { throw failure ?? BreathlessError("There’s no audio in this clip to listen to.") }
    return out
  }

  static func read(_ url: URL, from: Double, for span: Double) async throws -> [Float] {
    guard FileManager.default.isReadableFile(atPath: url.path) else {
      throw BreathlessError("Can’t open “\(url.lastPathComponent)”. If it’s on an external drive, check that it’s connected.")
    }
    let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    let tracks = try await asset.loadTracks(withMediaType: .audio)
    guard !tracks.isEmpty else { throw BreathlessError("“\(url.lastPathComponent)” has no audio.") }
    let rate = Double(AudioFeatures.rate), n = Int((span * rate).rounded(.up))
    var out = [Float](repeating: 0, count: n), used: Float = 0
    for t in tracks {
      let reader = try AVAssetReader(asset: asset)
      let o = AVAssetReaderTrackOutput(track: t, outputSettings: [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
      o.alwaysCopiesSampleData = false
      guard reader.canAdd(o) else { continue }
      reader.add(o)
      reader.timeRange = CMTimeRange(start: CMTime(seconds: from, preferredTimescale: 48000), duration: CMTime(seconds: span + 0.1, preferredTimescale: 48000))
      guard reader.startReading() else { continue }
      while let b = o.copyNextSampleBuffer() {
        guard let block = CMSampleBufferGetDataBuffer(b) else { continue }
        let count = CMBlockBufferGetDataLength(block) / 4
        var tmp = [Float](repeating: 0, count: count)
        CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count * 4, destination: &tmp)
        let at = Int(((CMSampleBufferGetPresentationTimeStamp(b).seconds - from) * rate).rounded())
        for i in 0..<count where at + i >= 0 && at + i < n { out[at + i] += tmp[i] }
      }
      if reader.status == .completed { used += 1 }
    }
    guard used > 0 else { throw BreathlessError("Couldn’t read the audio in “\(url.lastPathComponent)”.") }
    return used > 1 ? out.map { $0 / used } : out
  }

  static func writeWAV(_ x: [Float], to url: URL) throws {
    let fmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: Double(AudioFeatures.rate), channels: 1, interleaved: false)!
    let file = try AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: Double(AudioFeatures.rate),
      AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false], commonFormat: .pcmFormatFloat32, interleaved: false)
    var i = 0
    while i < x.count {
      let n = min(65536, x.count - i)
      let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(n))!
      b.frameLength = AVAudioFrameCount(n)
      x.withUnsafeBufferPointer { b.floatChannelData![0].update(from: $0.baseAddress! + i, count: n) }
      try file.write(from: b); i += n
    }
  }

  /// Describes a plain video or audio file the way Final Cut would.
  static func fcpxml(for url: URL) async throws -> String {
    let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    let seconds = try await asset.load(.duration).seconds
    let audio = try await asset.loadTracks(withMediaType: .audio)
    guard let a = audio.first else { throw BreathlessError("“\(url.lastPathComponent)” has no audio to listen to.") }
    let desc = try await a.load(.formatDescriptions).first
    let asbd = desc.flatMap { CMAudioFormatDescriptionGetStreamBasicDescription($0)?.pointee }
    var frame = Rational(1, 30), start = Rational.zero
    let format = XMLElement(name: "format"); format["id"] = "r1"
    let video = try await asset.loadTracks(withMediaType: .video).first
    if let v = video {
      let (size, transform, fps, descs) = try await v.load(.naturalSize, .preferredTransform, .nominalFrameRate, .formatDescriptions)
      let rates: [(Double, Rational)] = [(24000 / 1001.0, Rational(1001, 24000)), (24, Rational(1, 24)), (25, Rational(1, 25)), (30000 / 1001.0, Rational(1001, 30000)),
        (30, Rational(1, 30)), (50, Rational(1, 50)), (60000 / 1001.0, Rational(1001, 60000)), (60, Rational(1, 60)), (120000 / 1001.0, Rational(1001, 120000)), (120, Rational(1, 120))]
      frame = rates.min { abs($0.0 - Double(fps)) < abs($1.0 - Double(fps)) }!.1
      let r = CGRect(origin: .zero, size: size).applying(transform)
      format["width"] = "\(Int(abs(r.width).rounded()))"; format["height"] = "\(Int(abs(r.height).rounded()))"
      let transfer = descs.first.flatMap { CMFormatDescriptionGetExtension($0, extensionKey: kCMFormatDescriptionExtension_TransferFunction) } as? String
      format["colorSpace"] = transfer == (kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG as String) ? "9-18-9 (Rec. 2020 HLG)"
        : transfer == (kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ as String) ? "9-16-9 (Rec. 2020 PQ)" : "1-1-1 (Rec. 709)"
      start = await timecode(asset, frame: frame)
    } else { format["name"] = "FFVideoFormat1080p30"; format["width"] = "1920"; format["height"] = "1080" }
    format["frameDuration"] = frame.fcpxml

    let length = frame * Int64((seconds / frame.seconds + 0.001).rounded(.down))
    let e = XMLElement(name: "asset"); e["id"] = "r2"; e["name"] = url.deletingPathExtension().lastPathComponent
    e["start"] = start.fcpxml; e["duration"] = length.fcpxml
    if video != nil { e["hasVideo"] = "1"; e["format"] = "r1"; e["videoSources"] = "1" }
    e["hasAudio"] = "1"; e["audioSources"] = "\(audio.count)"; e["audioChannels"] = "\(asbd?.mChannelsPerFrame ?? 2)"; e["audioRate"] = "\(Int(asbd?.mSampleRate ?? 48000))"
    let rep = XMLElement(name: "media-rep"); rep["kind"] = "original-media"; rep["src"] = url.absoluteString; e.addChild(rep)
    let res = XMLElement(name: "resources"); res.addChild(format); res.addChild(e)
    let clip = XMLElement(name: "asset-clip"); clip["ref"] = "r2"; clip["name"] = e["name"]; clip["start"] = start.fcpxml; clip["duration"] = length.fcpxml
    clip["format"] = "r1"; clip["audioRole"] = "dialogue"
    let event = XMLElement(name: "event"); event["name"] = "Breathless"; event.addChild(clip)
    let root = XMLElement(name: "fcpxml"); root["version"] = "1.11"; root.addChild(res); root.addChild(event)
    return XMLDocument(rootElement: root).xmlString
  }

  /// Cameras often stamp a start timecode. Final Cut measures the clip from there, so the cuts must too.
  private static func timecode(_ asset: AVAsset, frame: Rational) async -> Rational {
    guard let t = try? await asset.loadTracks(withMediaType: .timecode).first, let reader = try? AVAssetReader(asset: asset) else { return .zero }
    let o = AVAssetReaderTrackOutput(track: t, outputSettings: nil)
    guard reader.canAdd(o) else { return .zero }
    reader.add(o); reader.startReading()
    while let b = o.copyNextSampleBuffer() {
      guard let block = CMSampleBufferGetDataBuffer(b), CMBlockBufferGetDataLength(block) >= 4 else { continue }
      var v: Int32 = 0
      CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: 4, destination: &v)
      return frame * Int64(Int32(bigEndian: v))
    }
    return .zero
  }
}
