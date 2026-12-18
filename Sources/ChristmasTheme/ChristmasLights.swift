import SwiftUI

/// Warm glows at normalized bulb centers. Overlay the scaled image before cropping it.
public struct ChristmasPhotoLights: View {
    private let positions: [UnitPoint]
    @State private var isVisible = true

    public init(positions: [UnitPoint]) {
        self.positions = positions
    }

    public var body: some View {
        TwinklingLights(visible: isVisible) { context, size, elapsed in
            for (index, position) in positions.enumerated() {
                let pulse = TwinklingLights.pulse(index, at: elapsed)
                let center = CGPoint(x: position.x * size.width, y: position.y * size.height)
                let radius = min(10, size.width / 55) * (0.65 + 0.65 * pulse)
                let bounds = CGRect(x: center.x - radius, y: center.y - radius,
                                    width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: bounds), with: .radialGradient(
                    Gradient(stops: [
                        .init(color: .white.opacity(0.14 + 0.76 * pulse), location: 0),
                        .init(color: ChristmasTheme.champagne.opacity(0.08 + 0.50 * pulse), location: 0.23),
                        .init(color: .clear, location: 1)
                    ]), center: center, startRadius: 0, endRadius: radius
                ))
            }
        }
        .blendMode(.screen)
        .onScrollVisibilityChange(threshold: 0.1) { isVisible = $0 }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct TwinklingLights: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    let visible: Bool
    let draw: (GraphicsContext, CGSize, TimeInterval?) -> Void

    var body: some View {
        let animated = visible && !reduceMotion && scenePhase == .active
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: !animated)) { frame in
            Canvas { context, size in
                draw(context, size, animated ? frame.date.timeIntervalSinceReferenceDate : nil)
            }
        }
    }

    // Vary the timing per bulb while keeping the phase stable across redraws.
    static func pulse(_ index: Int, at elapsed: TimeInterval?) -> Double {
        guard let elapsed else { return 0.4 }
        let period = 2.7 + Double(index * 7 % 11) * 0.18
        let wave = 0.5 + 0.5 * sin(elapsed * 2 * .pi / period + Double(index) * 2.4)
        return wave * wave * wave
    }
}
