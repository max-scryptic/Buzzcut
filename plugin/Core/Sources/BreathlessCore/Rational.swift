import Foundation

/// Exact time in seconds. Final Cut rejects or nudges edits that are not on exact frames, so no floating point.
public struct Rational: Equatable, Comparable, Hashable, Sendable {
  public let num: Int64, den: Int64
  public static let zero = Rational(0, 1)

  public init(_ n: Int64, _ d: Int64 = 1) {
    precondition(d != 0)
    var a = abs(n), b = abs(d)
    while b != 0 { (a, b) = (b, a % b) }
    let g = max(a, 1), s: Int64 = d < 0 ? -1 : 1
    num = s * n / g; den = s * d / g
  }

  /// Parses FCPXML times: "5s", "1001/30000s", "0s", "2.5s".
  public init?(_ text: String?) {
    guard var t = text?.trimmingCharacters(in: .whitespaces), !t.isEmpty else { return nil }
    if t.hasSuffix("s") { t.removeLast() }
    let p = t.split(separator: "/")
    if p.count == 2, let n = Int64(p[0]), let d = Int64(p[1]), d != 0 { self.init(n, d) }
    else if p.count == 1, let n = Int64(p[0]) { self.init(n, 1) }
    else if p.count == 1, let v = Double(p[0]) { self.init(Int64((v * 720000).rounded()), 720000) }
    else { return nil }
  }

  public var seconds: Double { Double(num) / Double(den) }
  public var fcpxml: String { den == 1 ? "\(num)s" : "\(num)/\(den)s" }

  public static func + (a: Self, b: Self) -> Self {
    let l = a.den / gcd(a.den, b.den) * b.den
    return Rational(a.num * (l / a.den) + b.num * (l / b.den), l)
  }
  public static func - (a: Self, b: Self) -> Self { a + Rational(-b.num, b.den) }
  public static func * (a: Self, k: Int64) -> Self { Rational(a.num * k, a.den) }
  public static func < (a: Self, b: Self) -> Bool { (a - b).num < 0 }

  /// Whole frames in this time, rounding down.
  public func frames(of frame: Rational) -> Int64 {
    let n = num.multipliedFullWidth(by: frame.den), d = den * frame.num
    let q = d.dividingFullWidth(n)
    return q.remainder < 0 ? q.quotient - 1 : q.quotient
  }
  private static func gcd(_ a: Int64, _ b: Int64) -> Int64 { var a = a, b = b; while b != 0 { (a, b) = (b, a % b) }; return a }
}
