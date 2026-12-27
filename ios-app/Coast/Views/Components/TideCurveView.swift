import SwiftUI

struct TideCurveView: View {
    var curve: TideCurve

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let height = geo.size.height
                let width = geo.size.width
                let span = max(curve.high - curve.low, 0.2)
                ZStack(alignment: .bottomLeading) {
                    Path { path in
                        guard let first = curve.points.first else { return }
                        path.move(to: point(first, width: width, height: height, span: span))
                        for item in curve.points.dropFirst() {
                            path.addLine(to: point(item, width: width, height: height, span: span))
                        }
                    }
                    .stroke(CoastTheme.sea, style: StrokeStyle(lineWidth: 2, lineJoin: .round))

                    Path { path in
                        guard let first = curve.points.first else { return }
                        path.move(to: CGPoint(x: first.x * width, y: height))
                        path.addLine(to: point(first, width: width, height: height, span: span))
                        for item in curve.points.dropFirst() {
                            path.addLine(to: point(item, width: width, height: height, span: span))
                        }
                        if let last = curve.points.last {
                            path.addLine(to: CGPoint(x: last.x * width, y: height))
                        }
                        path.closeSubpath()
                    }
                    .fill(CoastTheme.sea.opacity(0.18))

                    let nowX = curve.now * width
                    Path { path in
                        path.move(to: CGPoint(x: nowX, y: 0))
                        path.addLine(to: CGPoint(x: nowX, y: height))
                    }
                    .stroke(CoastTheme.muted, lineWidth: 1)

                    if let nowPoint = curve.points.min(by: { abs($0.x - curve.now) < abs($1.x - curve.now) }) {
                        Circle()
                            .fill(CoastTheme.foreground)
                            .frame(width: 8, height: 8)
                            .position(point(nowPoint, width: width, height: height, span: span))
                    }
                }
            }
            .frame(height: 92)

            HStack {
                Text("-6h")
                Spacer()
                Text("now")
                Spacer()
                Text("+18h")
            }
            .font(.coastMono(.caption2))
            .foregroundStyle(CoastTheme.muted)
        }
    }

    private func point(_ item: TideCurve.Point, width: CGFloat, height: CGFloat, span: Double) -> CGPoint {
        let y = height - CGFloat((item.height - curve.low) / span) * (height - 8) - 4
        return CGPoint(x: item.x * width, y: y)
    }
}
