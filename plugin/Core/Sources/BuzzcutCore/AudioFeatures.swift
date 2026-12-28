import Accelerate

/// Per-10ms measurements of 16 kHz mono audio.
struct AudioFeatures {
  static let rate = 16000, hop = 160, window = 640, fft = 1024
  static let frameSeconds = Double(hop) / Double(rate)
  static let bands = 24

  var level: [Float] = []      // dB
  var voicing: [Float] = []    // 0...1, how periodic (voiced) the frame is
  var centroid: [Float] = []   // Hz
  var spectrum: [[Float]] = [] // coarse, normalised log spectrum
  var count: Int { level.count }

  init(_ x: [Float]) {
    let n = Self.fft, half = n / 2, log2n = vDSP_Length(10)
    guard let setup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2)) else { return }
    defer { vDSP_destroy_fftsetup(setup) }
    let frames = x.count / Self.hop
    level.reserveCapacity(frames); voicing.reserveCapacity(frames)
    centroid.reserveCapacity(frames); spectrum.reserveCapacity(frames)
    let win = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: Self.window, isHalfWindow: false)
    let binHz = Float(Self.rate) / Float(n)

    var re = [Float](repeating: 0, count: n), im = re
    func transform() {
      re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in
        var s = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
        vDSP_fft_zip(setup, &s, 1, log2n, FFTDirection(FFT_FORWARD))
      } }
    }
    // The window's own autocorrelation, so long lags are not penalised.
    func autocorrelation() -> [Float] {
      for k in 0..<n { re[k] = re[k] * re[k] + im[k] * im[k]; im[k] = 0 }
      transform()
      return Array(re[0..<half])
    }
    for k in 0..<n { re[k] = k < Self.window ? win[k] : 0; im[k] = 0 }
    transform()
    let winAC = autocorrelation()

    // Log-spaced bands from 100 Hz to 7.5 kHz.
    let edges = (0...Self.bands).map { i in Int(100 * pow(75, Float(i) / Float(Self.bands)) / binHz) }

    for f in 0..<frames {
      let start = f * Self.hop + Self.hop / 2 - Self.window / 2
      var mean: Float = 0
      for k in 0..<Self.window { let j = start + k; re[k] = j >= 0 && j < x.count ? x[j] : 0; mean += re[k] }
      mean /= Float(Self.window)
      var energy: Float = 0
      for k in 0..<n {
        if k < Self.window { let v = re[k] - mean; energy += v * v; re[k] = v * win[k] } else { re[k] = 0 }
        im[k] = 0
      }
      level.append(max(-90, 10 * log10(energy / Float(Self.window) + 1e-10)))
      transform()

      var power = [Float](repeating: 0, count: half)
      for k in 0..<half { power[k] = re[k] * re[k] + im[k] * im[k] }
      var sum: Float = 1e-9, weighted: Float = 0
      for k in Int(100 / binHz)..<half { sum += power[k]; weighted += power[k] * Float(k) * binHz }
      centroid.append(weighted / sum)
      var b = [Float](repeating: 0, count: Self.bands)
      for i in 0..<Self.bands {
        var s: Float = 0
        let lo = edges[i], hi = max(edges[i + 1], lo + 1)
        for k in lo..<min(hi, half) { s += power[k] }
        b[i] = log10(s / Float(hi - lo) + 1e-9)
      }
      let bm = vDSP.mean(b); b = b.map { $0 - bm }
      let norm = sqrt(vDSP.sumOfSquares(b)) + 1e-6
      spectrum.append(b.map { $0 / norm })

      let ac = autocorrelation()
      var best: Float = 0
      if ac[0] > 1e-9 {
        for lag in 40...228 where winAC[lag] > 0 { best = max(best, (ac[lag] / winAC[lag]) / (ac[0] / winAC[0])) }
      }
      voicing.append(min(1, best))
    }
  }

  /// How still the sound is over a range: held vowels like "ummm" score near 1, changing speech lower.
  func steadiness(_ r: Range<Int>) -> Float {
    let gap = 5
    guard r.count > gap + 2 else { return 0 }
    var s: Float = 0
    for i in r.lowerBound..<(r.upperBound - gap) { s += vDSP.dot(spectrum[i], spectrum[i + gap]) }
    return s / Float(r.count - gap)
  }
}
