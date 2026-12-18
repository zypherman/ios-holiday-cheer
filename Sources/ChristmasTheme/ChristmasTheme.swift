import Foundation
import SwiftUI

public enum ChristmasTheme {
    public static let evergreen = Color(red: 0x06 / 255, green: 0x59 / 255, blue: 0x40 / 255)
    public static let cranberry = Color(red: 0xB5 / 255, green: 0x12 / 255, blue: 0x38 / 255)
    public static let cranberryOnDark = Color(red: 1, green: 0x76 / 255, blue: 0x85 / 255)
    public static let midnight = Color(red: 0x12 / 255, green: 0x2B / 255, blue: 0x50 / 255)
    public static let champagne = Color(red: 1, green: 0xD5 / 255, blue: 0x81 / 255)

    public static var ribbon: LinearGradient {
        LinearGradient(colors: [evergreen, midnight, cranberry], startPoint: .leading, endPoint: .trailing)
    }

    static func isInSeason(on date: Date, timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.component(.month, from: date) == 12
    }
}

public extension EnvironmentValues {
    @Entry var christmasThemeOverride: Bool? = nil

    var showsChristmasTheme: Bool {
        if let christmasThemeOverride {
            return christmasThemeOverride
        }

        return ChristmasTheme.isInSeason(on: .now, timeZone: timeZone)
    }
}

public struct ChristmasGarland: View {
    public static let height: CGFloat = 46

    @State private var isVisible = true

    private static let bulbColors: [Color] = [
        ChristmasTheme.champagne, ChristmasTheme.cranberryOnDark,
        Color.mint, ChristmasTheme.champagne,
        Color.cyan, ChristmasTheme.cranberryOnDark,
        ChristmasTheme.champagne, Color.mint
    ]

    public init() {}

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12)

        TwinklingLights(visible: isVisible) { context, size, elapsed in
            let spanCount = max(1, Int((size.width / 185).rounded()))
            let spanWidth = size.width / CGFloat(spanCount)
            let wireHeight: CGFloat = 7
            let wireDrop: CGFloat = 14
            let bulbsPerSpan = Self.bulbColors.count

            for span in 0..<spanCount {
                let startX = CGFloat(span) * spanWidth
                let wire = Path { path in
                    path.move(to: CGPoint(x: startX, y: wireHeight))
                    path.addQuadCurve(
                        to: CGPoint(x: startX + spanWidth, y: wireHeight),
                        control: CGPoint(x: startX + spanWidth / 2, y: wireHeight + 2 * wireDrop)
                    )
                }
                context.stroke(wire, with: .color(Color(red: 0.40, green: 0.65, blue: 0.49)), lineWidth: 1.3)

                for bulb in 0..<bulbsPerSpan {
                    let position = (CGFloat(bulb) + 0.5) / CGFloat(bulbsPerSpan)
                    let x = startX + spanWidth * position
                    let wireY = wireHeight + 4 * wireDrop * position * (1 - position)
                    let index = span * bulbsPerSpan + bulb
                    let pulse = TwinklingLights.pulse(index, at: elapsed)
                    drawBulb(in: context, x: x, wireY: wireY, color: Self.bulbColors[bulb], pulse: pulse)
                }
            }
        }
        .background {
            LinearGradient(
                colors: [ChristmasTheme.evergreen, ChristmasTheme.midnight],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay {
                RadialGradient(
                    colors: [ChristmasTheme.cranberry.opacity(0.55), .clear],
                    center: .bottomTrailing,
                    startRadius: 0,
                    endRadius: 170
                )
            }
        }
        .overlay {
            ChristmasSnow(animated: isVisible)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ChristmasTheme.ribbon)
                .frame(height: 2)
        }
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(Color.white.opacity(0.20))
        }
        .frame(height: Self.height)
        .onScrollVisibilityChange(threshold: 0.1) { isVisible = $0 }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func drawBulb(in context: GraphicsContext, x: CGFloat, wireY: CGFloat, color: Color, pulse: Double) {
        let center = CGPoint(x: x, y: wireY + 8)
        let litColor = color.mix(with: .white, by: 0.22 + 0.32 * pulse)
        let radius = 10 + 6 * pulse
        let glow = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                         width: 2 * radius, height: 2 * radius))
        context.fill(glow, with: .radialGradient(
            Gradient(colors: [litColor.opacity(0.43 + 0.45 * pulse), litColor.opacity(0)]),
            center: center,
            startRadius: 2,
            endRadius: radius
        ))

        let socket = Path(roundedRect: CGRect(x: x - 2, y: wireY, width: 4, height: 4), cornerRadius: 1)
        context.fill(socket, with: .color(Color(red: 0.14, green: 0.25, blue: 0.20)))

        let bulb = Path(ellipseIn: CGRect(x: x - 3.2, y: wireY + 3, width: 6.4, height: 9))
        context.fill(bulb, with: .color(litColor.opacity(0.79 + 0.21 * pulse)))

        let highlight = Path(ellipseIn: CGRect(x: x - 1.6, y: wireY + 4.5, width: 1.8, height: 3.7))
        context.fill(highlight, with: .color(.white.opacity(0.65 + 0.35 * pulse)))
    }
}

public struct ChristmasSnow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private let animated: Bool

    public init(animated: Bool = false) {
        self.animated = animated
    }

    public var body: some View {
        Group {
            if animated && !reduceMotion && scenePhase == .active {
                TimelineView(.animation(minimumInterval: 1.0 / 24)) { timeline in
                    snow(elapsed: timeline.date.timeIntervalSinceReferenceDate)
                }
            } else {
                snow(elapsed: 0)
            }
        }
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func snow(elapsed: TimeInterval) -> some View {
        Canvas { context, size in
            let flakeCount = min(36, max(14, Int(size.width / 18)))
            for index in 0..<flakeCount {
                let xSeed = Double((index * 47 + 13) % 97) / 97
                let ySeed = Double((index * 29 + 7) % 71) / 71
                let phase = Double(index) * 1.7
                let fallRate = 0.08 + Double(index % 5) * 0.015
                let progress = (ySeed + elapsed * fallRate).truncatingRemainder(dividingBy: 1)
                let x = size.width * CGFloat(xSeed) + CGFloat(5 * sin(elapsed * 0.8 + phase))
                let y = size.height * CGFloat(progress)
                let edgeFade = min(1, min(progress, 1 - progress) * 8)
                let opacity = edgeFade * (0.50 + 0.25 * sin(elapsed * 1.3 + phase))
                let diameter = CGFloat(1.5 + Double(index % 4) * 0.65)

                let flake = Path(ellipseIn: CGRect(
                    x: x - diameter / 2,
                    y: y - diameter / 2,
                    width: diameter,
                    height: diameter
                ))
                context.fill(flake, with: .color(.white.opacity(opacity)))

                if index.isMultiple(of: 6) {
                    let sparkle = Path { path in
                        path.move(to: CGPoint(x: x - 3, y: y))
                        path.addLine(to: CGPoint(x: x + 3, y: y))
                        path.move(to: CGPoint(x: x, y: y - 4))
                        path.addLine(to: CGPoint(x: x, y: y + 4))
                    }
                    context.stroke(sparkle, with: .color(.white.opacity(opacity)), lineWidth: 0.8)
                }
            }
        }
    }
}

#Preview("Christmas garland") {
    ChristmasGarland()
        .padding(16)
}
