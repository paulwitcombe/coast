import SwiftUI

struct CoastCard<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title)
                    .font(.coastMono(.caption, weight: .semibold))
                    .foregroundStyle(CoastTheme.sea)
                    .tracking(1.2)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CoastTheme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(CoastTheme.line, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct CoastLabel: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.coastMono(.caption, weight: .semibold))
            .foregroundStyle(CoastTheme.sea)
            .tracking(1.1)
    }
}
