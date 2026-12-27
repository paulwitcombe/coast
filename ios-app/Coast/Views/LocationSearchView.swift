import SwiftUI

struct LocationSearchView: View {
    @Environment(CoastStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [CoastLocation] = []
    @State private var error: String?
    @State private var searching = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Town or coast", text: $query)
                    .textInputAutocapitalization(.words)
                    .font(.coastMono(.body))
                    .padding(10)
                    .background(CoastTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .onSubmit { Task { await search() } }
                Button("Search") { Task { await search() } }
                    .font(.coastMono(.subheadline, weight: .semibold))
                    .foregroundStyle(CoastTheme.accent)
                if searching { ProgressView().tint(CoastTheme.sea) }
                if let error {
                    Text(error)
                        .font(.coastMono(.caption))
                        .foregroundStyle(CoastTheme.urgent)
                }
                List(results) { location in
                    Button {
                        store.selectLocation(location)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(location.label)
                                .font(.coastMono(.subheadline, weight: .semibold))
                                .foregroundStyle(CoastTheme.foreground)
                            Text("\(location.timezone) · \(String(format: "%.3f, %.3f", location.latitude, location.longitude))")
                                .font(.coastMono(.caption2))
                                .foregroundStyle(CoastTheme.muted)
                        }
                    }
                    .listRowBackground(CoastTheme.card)
                }
                .scrollContentBackground(.hidden)
            }
            .padding(16)
            .background(CoastTheme.background.ignoresSafeArea())
            .navigationTitle("Change location")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func search() async {
        searching = true
        error = nil
        defer { searching = false }
        do {
            results = try await GeocodingClient.search(query)
        } catch {
            self.error = "Search unavailable"
        }
    }
}
