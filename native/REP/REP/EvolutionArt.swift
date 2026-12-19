import SwiftUI
import UIKit

extension Flame: Identifiable {
  var id: Int { rawValue }
  var light: Color {
    switch self {
    case .ember: return .orange
    case .ignited: return Color(red: 1, green: 0.53, blue: 0.19)
    case .blaze: return Color(red: 1, green: 0.23, blue: 0.36)
    case .inferno: return Color(red: 1, green: 0.82, blue: 0.28)
    case .spiritfire: return Color(red: 0.24, green: 0.92, blue: 1)
    case .eternal: return Color(red: 0.84, green: 0.57, blue: 1)
    }
  }
}

// Sample the same 64 × 64 cel displayed on either side of the transition.
// Precompute a deterministic trajectory per opaque pixel, grouped by ink so
// each animation tick only needs a handful of Canvas fills.
struct EvolutionArt {
  struct Grain {
    let x, y, delay, radius, angle: Double
  }
  struct Ink {
    let color: Color
    let grains: [Grain]
  }

  let source, destination: [Ink]

  init(stage: Flame) {
    source = Self.sample(stage.predecessor ?? .ember)
    destination = Self.sample(stage)
  }

  private static func sample(_ flame: Flame) -> [Ink] {
    guard let url = Bundle.main.url(forResource: "fire\(flame.rawValue)_0", withExtension: "png"),
      let image = UIImage(contentsOfFile: url.path)?.cgImage,
      let context = CGContext(
        data: nil, width: 64, height: 64, bitsPerComponent: 8,
        bytesPerRow: 256, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          | CGBitmapInfo.byteOrder32Big.rawValue),
      let bytes = context.data?.assumingMemoryBound(to: UInt8.self)
    else { return [] }
    context.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 64))
    var groups: [Int: [Grain]] = [:]
    for i in 0..<4096 where bytes[i * 4 + 3] > 0 {
      let rgb = Int(bytes[i * 4]) * 65536 + Int(bytes[i * 4 + 1]) * 256 + Int(bytes[i * 4 + 2])
      let x = i % 64
      let y = i / 64
      let spread = Double(i * 7919 % 997) / 997
      let grain = Grain(
        x: Double(x - 32), y: Double(y - 32),
        delay: Double(y) / 120 + spread * 0.4,
        radius: 16 + Double(i * 43 % 31),
        angle: Double(i * 137 % 360) * .pi / 180)
      groups[rgb, default: []].append(grain)
    }
    return groups.keys.sorted().map { key in
      Ink(
        color: Color(
          red: Double(key >> 16) / 255, green: Double(key >> 8 & 255) / 255,
          blue: Double(key & 255) / 255), grains: groups[key]!)
    }
  }

  // Drawing coordinates are sprite pixels, with the origin at the flame's center.
  func draw(_ ctx: inout GraphicsContext, time: Double, stage: Flame) {
    let outgoing = time < 1.84
    let scatter = outgoing ? (time - 0.88) / 0.96 : (2.8 - time) / 0.96
    let twist = [0.0, 0.9, -1.4, 0.55, 1.8, -2.2][stage.rawValue]
    for ink in outgoing ? source : destination {
      var path = Path()
      for p in ink.grains {
        let u = min(1, max(0, (scatter - p.delay * 0.38) / 0.62))
        let k = u * u * (3 - 2 * u)
        let angle = p.angle + twist * k
        let radius = p.radius * (1 - 0.94 * pow(k, 6))
        let x = p.x + k * (cos(angle) * radius - p.x)
        let y = p.y + k * (sin(angle) * radius - p.y - 5) - sin(.pi * k) * 10
        path.addRect(CGRect(x: x.rounded(), y: y.rounded(), width: 1.01, height: 1.01))
      }
      ctx.fill(path, with: .color(ink.color), style: FillStyle(antialiased: false))
    }
  }
}
