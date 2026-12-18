import SwiftUI

public struct ChristmasMistletoe: View {
    public init() {}

    public var body: some View {
        Canvas { context, _ in
            let leaves = Path { path in
                path.move(to: CGPoint(x: 16, y: 8))
                path.addQuadCurve(to: CGPoint(x: 2, y: 5), control: CGPoint(x: 8, y: 1))
                path.addQuadCurve(to: CGPoint(x: 16, y: 8), control: CGPoint(x: 4, y: 13))
                path.closeSubpath()

                path.move(to: CGPoint(x: 16, y: 8))
                path.addQuadCurve(to: CGPoint(x: 5, y: 16), control: CGPoint(x: 7, y: 9))
                path.addQuadCurve(to: CGPoint(x: 16, y: 8), control: CGPoint(x: 12, y: 21))
                path.closeSubpath()
            }
            let reflection = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 32, ty: 0)
            context.fill(leaves, with: .color(ChristmasTheme.evergreen))
            context.fill(leaves.applying(reflection), with: .color(Color(red: 0.22, green: 0.50, blue: 0.34)))

            let ribbonLoop = Path { path in
                path.move(to: CGPoint(x: 16, y: 8))
                path.addQuadCurve(to: CGPoint(x: 12, y: 2), control: CGPoint(x: 9, y: 6))
                path.addQuadCurve(to: CGPoint(x: 16, y: 8), control: CGPoint(x: 15, y: 0))
            }
            context.fill(ribbonLoop, with: .color(ChristmasTheme.cranberry))
            context.fill(ribbonLoop.applying(reflection), with: .color(ChristmasTheme.cranberry))

            for center in [CGPoint(x: 13, y: 12), CGPoint(x: 19, y: 12), CGPoint(x: 16, y: 16)] {
                let berry = Path(ellipseIn: CGRect(x: center.x - 2.4, y: center.y - 2.4, width: 4.8, height: 4.8))
                context.fill(berry, with: .color(Color(red: 1, green: 0.97, blue: 0.85)))
                context.stroke(berry, with: .color(ChristmasTheme.evergreen.opacity(0.7)), lineWidth: 0.6)
            }
        }
        .frame(width: 32, height: 20)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
