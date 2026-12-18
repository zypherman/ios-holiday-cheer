import Foundation
import SwiftUI
import UIKit

public extension EnvironmentValues {
    @Entry var reservesRoomsAndRatesChristmasGarland = false
}

enum ChristmasIntroPlayback: Equatable {
    case waiting, flying(Date), celebrating(Date), finished, skipped

    var startedAt: Date? {
        switch self {
        case .flying(let date), .celebrating(let date): date
        default: nil
        }
    }

    var showsTheme: Bool {
        switch self {
        case .waiting, .flying: false
        case .celebrating, .finished, .skipped: true
        }
    }

    var canReplay: Bool { self == .finished }
}

@MainActor
public struct RoomsAndRatesChristmasIntro: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var playback = ChristmasIntroPlayback.waiting
    @State private var sleighImage: UIImage?

    let isReady: Bool

    public init(isReady: Bool) {
        self.isReady = isReady
    }

    private var shouldStartFlight: Bool {
        isVisible && isReady && playback == .waiting
    }

    public func body(content: Content) -> some View {
        content
            .environment(\.christmasThemeOverride, playback.showsTheme)
            .environment(\.reservesRoomsAndRatesChristmasGarland, true)
            .overlay {
                if !reduceMotion, let flightStartedAt = playback.startedAt, let sleighImage {
                    RoomsAndRatesChristmasFlyover(startedAt: flightStartedAt, sleighImage: sleighImage)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if playback.canReplay && isReady && !reduceMotion {
                    Button {
                        guard playback.canReplay else { return }
                        playback = .flying(.now)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    .accessibilityLabel("Replay Christmas intro")
                    .padding(.trailing, 16)
                    .padding(.bottom, 8)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
                }
            }
            .onAppear {
                isVisible = true
            }
            .onDisappear {
                isVisible = false
                playback = .waiting
            }
            .onChange(of: reduceMotion) {
                if reduceMotion, playback.startedAt != nil {
                    playback = .skipped
                }
            }
            .task(id: shouldStartFlight) {
                guard shouldStartFlight else { return }

                guard !reduceMotion else {
                    playback = .skipped
                    return
                }
                if sleighImage == nil {
                    guard let image = UIImage(named: "christmasSleigh", in: .module, compatibleWith: nil) else {
                        playback = .skipped
                        return
                    }
                    let preparedImage = await image.byPreparingForDisplay() ?? image
                    guard !Task.isCancelled, isVisible else { return }
                    sleighImage = preparedImage
                }

                // Give the navigation and availability transitions time to bring the screen into view.
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled, isVisible else { return }

                if reduceMotion {
                    playback = .skipped
                } else {
                    playback = .flying(.now)
                }
            }
            .task(id: playback.startedAt) {
                if let flightStartedAt = playback.startedAt {
                    await finishFlight(startedAt: flightStartedAt)
                }
            }
    }

    private func finishFlight(startedAt: Date) async {
        let revealDelay = max(0, RoomsAndRatesChristmasTimeline.themeRevealTime - Date.now.timeIntervalSince(startedAt))
        try? await Task.sleep(for: .seconds(revealDelay))
        guard !Task.isCancelled, isVisible, playback.startedAt == startedAt else { return }
        withAnimation(.easeOut(duration: 0.38)) { playback = .celebrating(startedAt) }

        let remainingTime = max(0, RoomsAndRatesChristmasTimeline.endTime - Date.now.timeIntervalSince(startedAt))
        try? await Task.sleep(for: .seconds(remainingTime))
        guard !Task.isCancelled, isVisible, playback.startedAt == startedAt else { return }
        withAnimation(.easeOut(duration: 0.22)) { playback = .finished }
    }
}

struct RoomsAndRatesChristmasTimeline {
    enum Phase: Equatable {
        case flying, falling, glitter, finished
    }

    static let sackReleaseTime = 1.32
    static let presentCount = 8
    static let impactTime = 2.22
    static let flightEndTime = 2.30
    static let themeRevealTime = impactTime
    static let sackCompressionDuration = 0.14
    static let endTime = impactTime + 0.94

    let elapsed: Double

    var phase: Phase {
        switch elapsed {
        case ..<Self.sackReleaseTime: .flying
        case ..<Self.impactTime: .falling
        case ..<Self.endTime: .glitter
        default: .finished
        }
    }

    var flightProgress: CGFloat { progress(from: 0, to: Self.flightEndTime) }
    var sackFallProgress: CGFloat { progress(from: Self.sackReleaseTime, to: Self.impactTime) }
    var compressionProgress: CGFloat { progress(from: Self.impactTime, to: Self.impactTime + Self.sackCompressionDuration) }
    var glitterProgress: CGFloat { progress(from: Self.impactTime, to: Self.endTime) }
    var drawsSack: Bool { phase == .falling || (phase == .glitter && compressionProgress < 1) }

    var sackDriftProgress: CGFloat {
        let remaining = 1 - sackFallProgress
        let remainingSquared = remaining * remaining
        return 1 - remainingSquared * remainingSquared
    }

    var sackOpacity: Double {
        guard drawsSack else { return 0 }
        return Double(min(sackFallProgress * 16, 1) * (1 - compressionProgress))
    }

    static func presentReleaseTime(at index: Int) -> Double {
        sackReleaseTime + 0.10 + Double(index) * 0.032
    }

    // Outer pairs arrive first. The last pair touches down with the sack.
    static func landingTime(at index: Int) -> Double {
        impactTime - Double((presentCount - 1 - index) / 2) * 0.048
    }

    func presentFallProgress(at index: Int) -> CGFloat? {
        let release = Self.presentReleaseTime(at: index)
        guard elapsed >= release, compressionProgress < 1 else { return nil }
        return progress(from: release, to: Self.landingTime(at: index))
    }

    private func progress(from start: Double, to end: Double) -> CGFloat {
        CGFloat(min(max((elapsed - start) / (end - start), 0), 1))
    }
}

private struct RoomsAndRatesChristmasFlyover: View {
    let startedAt: Date
    let sleighImage: UIImage

    private let sackBaseOffset: CGFloat = 19
    private let gold = ChristmasTheme.champagne
    private let wrappingColors = [
        ChristmasTheme.cranberry, ChristmasTheme.evergreen, ChristmasTheme.midnight
    ]
    private let glitterColors: [Color] = [
        ChristmasTheme.champagne, ChristmasTheme.cranberryOnDark, .mint, .cyan, .white
    ]

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let sleighWidth = min(size.width * 0.76, 440, size.height * 1.2)
            let sleighHeight = sleighWidth * sleighImage.size.height / max(sleighImage.size.width, 1)
            let releaseFrame = sleighFrame(
                progress: RoomsAndRatesChristmasTimeline(elapsed: RoomsAndRatesChristmasTimeline.sackReleaseTime).flightProgress,
                width: sleighWidth,
                height: sleighHeight,
                in: size
            )
            let releasePoint = CGPoint(
                x: releaseFrame.minX + sleighWidth * 0.13,
                y: releaseFrame.minY + sleighHeight * 0.55
            )
            let impactPoint = CGPoint(x: size.width / 2, y: size.height * 0.89)
            let presentOrigins = (0..<RoomsAndRatesChristmasTimeline.presentCount).map { index in
                let release = RoomsAndRatesChristmasTimeline.presentReleaseTime(at: index)
                let releaseTimeline = RoomsAndRatesChristmasTimeline(elapsed: release)
                let sack = sackPosition(timeline: releaseTimeline, releasePoint: releasePoint, impactPoint: impactPoint)
                let angle = CGFloat(sackAngle(fall: releaseTimeline.sackFallProgress).radians)
                return CGPoint(x: sack.x + 14 * sin(angle), y: sack.y - 14 * cos(angle))
            }

            TimelineView(.animation(minimumInterval: 1.0 / 60)) { frame in
                let timeline = RoomsAndRatesChristmasTimeline(elapsed: frame.date.timeIntervalSince(startedAt))
                let sleigh = sleighFrame(progress: timeline.flightProgress, width: sleighWidth, height: sleighHeight, in: size)
                let sleighIsFlying = timeline.elapsed < RoomsAndRatesChristmasTimeline.flightEndTime

                ZStack {
                    Canvas { context, size in
                        if sleighIsFlying {
                            drawTrail(behind: sleigh, elapsed: timeline.elapsed, in: context)
                        }
                        if timeline.phase == .glitter {
                            drawBurst(at: impactPoint, progress: timeline.glitterProgress, in: context, size: size)
                        }
                        if timeline.drawsSack {
                            drawSack(timeline: timeline, releasePoint: releasePoint, impactPoint: impactPoint, in: context)
                            drawPresents(timeline: timeline, origins: presentOrigins, center: impactPoint, in: context, size: size)
                        }
                    } symbols: {
                        ChristmasFlyoverSack(ribbon: gold)
                            .tag("sack")
                        ForEach(wrappingColors.indices, id: \.self) { index in
                            ChristmasFlyoverGift(wrapping: wrappingColors[index], ribbon: gold)
                                .tag(index)
                        }
                    }

                    sleighSprite(width: sleighWidth, height: sleighHeight)
                        .rotationEffect(.degrees(5 * cos(Double(timeline.flightProgress) * Double.pi) - 1))
                        .position(x: sleigh.midX, y: sleigh.midY)
                        .opacity(sleighIsFlying ? 1 : 0)
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func sleighFrame(progress: CGFloat, width: CGFloat, height: CGFloat, in size: CGSize) -> CGRect {
        // Cruise through the drop, then climb out.
        let travel = progress + 0.036 * sin(2 * .pi * progress)
        let x = -width + (size.width + width) * travel
        let y = size.height * (0.12 + 0.13 * sin(.pi * progress) - 0.06 * progress)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    private func sleighSprite(width: CGFloat, height: CGFloat) -> some View {
        // Anchor the enamel badge to the side panel of the 1320 × 440 sleigh artwork.
        let unit = width / 1320
        return Image(uiImage: sleighImage)
            .resizable()
            .frame(width: width, height: height)
            .overlay(alignment: .topLeading) {
                let badge = RoundedRectangle(cornerRadius: 14 * unit, style: .continuous)
                Image("sleighHyatt", bundle: .module)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 99 * unit, height: 99 * unit)
                    .clipShape(badge)
                    .overlay { badge.strokeBorder(gold.gradient, lineWidth: 4 * unit) }
                    .shadow(color: .black.opacity(0.5), radius: 3 * unit, y: 3 * unit)
                    .rotationEffect(.degrees(4))
                    .position(x: 164 * unit, y: 298 * unit)
            }
    }

    private func drawTrail(behind frame: CGRect, elapsed: Double, in context: GraphicsContext) {
        for index in 0..<24 {
            let age = (elapsed * 1.9 + Double(index) / 24).truncatingRemainder(dividingBy: 1)
            let position = CGPoint(
                x: frame.minX + frame.width * 0.06 - age * frame.width * 0.45,
                y: frame.midY + sin(Double(index) * 2.4) * (4 + age * 18) + age * age * 21
            )
            let color = index.isMultiple(of: 4) ? Color.white : gold
            drawSparkle(at: position, radius: (index.isMultiple(of: 3) ? 5 : 2) * (1 - age),
                        color: color.opacity(min(1, age * 12) * (1 - age)), in: context)
        }
    }

    private func sackPosition(timeline: RoomsAndRatesChristmasTimeline, releasePoint: CGPoint, impactPoint: CGPoint) -> CGPoint {
        let fall = timeline.sackFallProgress
        let landingY = impactPoint.y - sackBaseOffset
        return CGPoint(
            x: releasePoint.x + (impactPoint.x - releasePoint.x) * timeline.sackDriftProgress,
            y: releasePoint.y + (landingY - releasePoint.y) * fall * fall + sackBaseOffset * 0.44 * timeline.compressionProgress
        )
    }

    private func drawSack(
        timeline: RoomsAndRatesChristmasTimeline,
        releasePoint: CGPoint,
        impactPoint: CGPoint,
        in context: GraphicsContext
    ) {
        guard let symbol = context.resolveSymbol(id: "sack") else { return }
        let compression = timeline.compressionProgress
        let position = sackPosition(timeline: timeline, releasePoint: releasePoint, impactPoint: impactPoint)

        var sack = context
        sack.opacity = timeline.sackOpacity
        sack.translateBy(x: position.x, y: position.y)
        sack.rotate(by: sackAngle(fall: timeline.sackFallProgress))
        sack.scaleBy(x: 1 + 0.32 * compression, y: 1 - 0.44 * compression)
        sack.draw(symbol, at: .zero)
    }

    private func sackAngle(fall: CGFloat) -> Angle {
        .degrees(Double((1 - fall) * (-14 + 75 * sin(.pi * fall))))
    }

    private func drawPresents(
        timeline: RoomsAndRatesChristmasTimeline,
        origins: [CGPoint],
        center: CGPoint,
        in context: GraphicsContext,
        size: CGSize
    ) {
        let spacing = min(56, size.width / 9.4)
        for index in origins.indices {
            guard let fall = timeline.presentFallProgress(at: index),
                  let symbol = context.resolveSymbol(id: index % wrappingColors.count) else { continue }
            let origin = origins[index]
            let direction: CGFloat = index.isMultiple(of: 2) ? -1 : 1
            let lane = CGFloat((origins.count - index + 1) / 2)
            let targetX = center.x + direction * lane * spacing
            let scale = min(1, spacing / 36) * (0.82 + CGFloat(index % 3) * 0.08)
            let age = max(0, timeline.elapsed - RoomsAndRatesChristmasTimeline.landingTime(at: index))
            let bounce = min(1, age / 0.14)
            let lift = 8 * sin(.pi * bounce)
            let squash = 0.22 * max(0, 1 - age / 0.05) * (fall == 1 ? 1 : 0)
            let x = origin.x + (targetX - origin.x) * fall * (2 - fall)
            let y = origin.y + (center.y - origin.y) * fall * fall - 22 * sin(.pi * fall) - lift

            if age > 0, age < 0.23 {
                let pulse = age / 0.23
                for side: CGFloat in [-1, 1] {
                    let point = CGPoint(x: targetX + side * spacing * (0.18 + pulse * 0.30),
                                        y: center.y - 3 - 30 * pulse)
                    drawSparkle(at: point, radius: 5 * sin(.pi * pulse), color: gold, in: context)
                }
            }

            var gift = context
            gift.opacity = min(fall * 10, 1) * (1 - timeline.compressionProgress)
            gift.translateBy(x: x, y: y)
            gift.scaleBy(x: scale * (1 + squash), y: scale * (1 - squash))
            gift.translateBy(x: 0, y: -13)
            gift.rotate(by: .degrees(direction * 360 * fall * (2 - fall)))
            gift.draw(symbol, at: .zero)
        }
    }

    private func drawBurst(at center: CGPoint, progress: CGFloat, in context: GraphicsContext, size: CGSize) {
        let radius = min(size.width * 0.79, size.height * 0.58, 440)
        let glow = radius * (0.24 + progress)
        context.fill(Path(ellipseIn: CGRect(x: center.x - glow, y: center.y - glow,
                                            width: glow * 2, height: glow * 2)),
                     with: .radialGradient(
                        Gradient(colors: [gold.opacity(0.52 * max(0, 1 - 2 * progress)), .clear]),
                        center: center, startRadius: 0, endRadius: glow
                     ))
        let remaining = 1 - progress
        let spread = 1 - 0.92 * remaining * remaining * remaining
        let ringWidth = radius * spread * 2
        let ring = CGRect(x: center.x - ringWidth / 2, y: center.y - ringWidth * 0.1, width: ringWidth, height: ringWidth * 0.2)
        context.stroke(Path(ellipseIn: ring), with: .color(gold.opacity(Double(remaining) * 0.65)), lineWidth: 2)

        for index in 0..<72 {
            let angle = -CGFloat.pi * CGFloat((index * 37 + 5) % 97) / 97
            let speed = 0.40 + CGFloat((index * 17) % 59) / 100
            let distance = radius * spread * speed
            let position = CGPoint(
                x: center.x + cos(angle) * distance * 0.78,
                y: center.y + sin(angle) * distance + radius * 0.42 * progress * progress
            )
            let color = glitterColors[index % glitterColors.count].opacity(Double(remaining))
            let particleRadius = (1.5 + CGFloat(index % 5) * 0.6) * (1 - progress * 0.35)
            if index.isMultiple(of: 3) {
                drawSparkle(at: position, radius: particleRadius * 2.1, color: color, in: context)
            } else if index.isMultiple(of: 2) {
                var confetti = context
                confetti.translateBy(x: position.x, y: position.y)
                confetti.rotate(by: .radians(Double(index) + progress * 9))
                confetti.scaleBy(x: cos(Double(index) + progress * 12), y: 1)
                let strip = CGRect(x: -2, y: -5, width: 4, height: 10)
                confetti.fill(Path(roundedRect: strip, cornerRadius: 1), with: .color(color))
            } else {
                let dot = CGRect(
                    x: position.x - particleRadius,
                    y: position.y - particleRadius,
                    width: 2 * particleRadius,
                    height: 2 * particleRadius
                )
                context.fill(Path(ellipseIn: dot), with: .color(color))
            }
        }
    }

    private func drawSparkle(at point: CGPoint, radius: CGFloat, color: Color, in context: GraphicsContext) {
        let sparkle = Path { path in
            path.move(to: CGPoint(x: point.x, y: point.y - radius))
            path.addQuadCurve(to: CGPoint(x: point.x + radius, y: point.y), control: point)
            path.addQuadCurve(to: CGPoint(x: point.x, y: point.y + radius), control: point)
            path.addQuadCurve(to: CGPoint(x: point.x - radius, y: point.y), control: point)
            path.addQuadCurve(to: CGPoint(x: point.x, y: point.y - radius), control: point)
            path.closeSubpath()
        }
        context.fill(sparkle, with: .color(color))
    }
}

private struct ChristmasFlyoverSack: View {
    let ribbon: Color

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 12, y: 12))
                path.addQuadCurve(to: CGPoint(x: 17, y: 19), control: CGPoint(x: 14, y: 17))
                path.addCurve(to: CGPoint(x: 24, y: 44), control1: CGPoint(x: 6, y: 23), control2: CGPoint(x: -3, y: 45))
                path.addCurve(to: CGPoint(x: 31, y: 19), control1: CGPoint(x: 51, y: 45), control2: CGPoint(x: 42, y: 23))
                path.addQuadCurve(to: CGPoint(x: 36, y: 12), control: CGPoint(x: 34, y: 17))
                path.closeSubpath()
            }
            .fill(LinearGradient(
                colors: [ChristmasTheme.cranberryOnDark, ChristmasTheme.cranberry],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))

            Path(ellipseIn: CGRect(x: 12, y: 7, width: 24, height: 10))
                .fill(Color(red: 0.30, green: 0.07, blue: 0.05))
            Path(roundedRect: CGRect(x: 16, y: 17, width: 16, height: 3), cornerRadius: 1.5)
                .fill(ribbon)

            Path { path in
                path.move(to: CGPoint(x: 29, y: 19))
                path.addQuadCurve(to: CGPoint(x: 37, y: 24), control: CGPoint(x: 34, y: 20))
                path.move(to: CGPoint(x: 29, y: 19))
                path.addQuadCurve(to: CGPoint(x: 32, y: 26), control: CGPoint(x: 32, y: 22))
            }
            .stroke(ribbon, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        .frame(width: 48, height: 50)
    }
}

private struct ChristmasFlyoverGift: View {
    let wrapping: Color
    let ribbon: Color

    var body: some View {
        ZStack {
            Path(roundedRect: CGRect(x: 4, y: 11, width: 24, height: 20), cornerRadius: 3)
                .fill(wrapping)
            Path(roundedRect: CGRect(x: 2, y: 8, width: 28, height: 6), cornerRadius: 2)
                .fill(wrapping.mix(with: .white, by: 0.20))
            Path(CGRect(x: 14, y: 8, width: 4, height: 23))
                .fill(ribbon)
            Path { path in
                path.move(to: CGPoint(x: 16, y: 8))
                path.addQuadCurve(to: CGPoint(x: 9, y: 3), control: CGPoint(x: 7, y: 8))
                path.addQuadCurve(to: CGPoint(x: 16, y: 8), control: CGPoint(x: 12, y: 0))
                path.addQuadCurve(to: CGPoint(x: 23, y: 3), control: CGPoint(x: 20, y: 0))
                path.addQuadCurve(to: CGPoint(x: 16, y: 8), control: CGPoint(x: 25, y: 8))
            }
            .stroke(ribbon, lineWidth: 1.5)
        }
        .frame(width: 32, height: 36)
    }
}

#if DEBUG
private struct SampleRates: View {
    @Environment(\.showsChristmasTheme) private var festive
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let accent = scheme == .dark ? ChristmasTheme.cranberryOnDark : ChristmasTheme.cranberry
        VStack(alignment: .leading, spacing: 16) {
            Text("Rooms & Rates")
                .font(.largeTitle.bold())
                .foregroundStyle(festive ? accent : Color.primary)
            ChristmasGarland().opacity(festive ? 1 : 0)
            ForEach(["King Room", "Two Queen Beds", "Lodge Suite"], id: \.self) { name in
                VStack(alignment: .leading, spacing: 14) {
                    Text(name).font(.headline)
                    Text("View rates")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .foregroundStyle(.white)
                        .background(festive ? ChristmasTheme.evergreen : ChristmasTheme.midnight,
                                    in: .rect(cornerRadius: 8))
                }
                .padding()
                .background(.background, in: .rect(cornerRadius: 14))
            }
            Spacer()
        }
        .padding()
        .background(Color(uiColor: .systemGroupedBackground))
    }
}

#Preview("Rooms & Rates") {
    SampleRates()
        .modifier(RoomsAndRatesChristmasIntro(isReady: true))
}
#endif
