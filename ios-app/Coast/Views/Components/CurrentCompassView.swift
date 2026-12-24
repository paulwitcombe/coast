import SwiftUI

struct CurrentCompassView: View {
    var direction: Double?
    var speed: Double?

    var body: some View {
        let slack = (speed ?? 0) < 0.3
        ZStack {
            Circle()
                .stroke(CoastTheme.sea.opacity(0.7), lineWidth: 1.5)
            ForEach(["N", "E", "S", "W"], id: \.self) { label in
                Text(label)
                    .font(.coastMono(size: 10, weight: .semibold))
                    .foregroundStyle(CoastTheme.muted)
                    .offset(offset(for: label))
            }
            if let direction, !slack {
                CompassArrow()
                    .fill(CoastTheme.sea)
                    .frame(width: 18, height: 28)
                    .rotationEffect(.degrees(direction))
            } else {
                Text("·")
                    .font(.coastMono(size: 22, weight: .bold))
                    .foregroundStyle(CoastTheme.muted)
            }
        }
        .frame(width: 92, height: 92)
        .opacity(slack ? 0.55 : 1)
    }

    private func offset(for label: String) -> CGSize {
        switch label {
        case "N": return CGSize(width: 0, height: -34)
        case "S": return CGSize(width: 0, height: 34)
        case "E": return CGSize(width: 34, height: 0)
        default: return CGSize(width: -34, height: 0)
        }
    }
}

private struct CompassArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.28))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
