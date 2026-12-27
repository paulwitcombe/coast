import SwiftUI

struct SettingsView: View {
    @Environment(CoastStore.self) private var store
    @State private var keyDraft = ""
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CoastCard(title: "ADMIRALTY KEY") {
                        Text("UK tide times need a free Discovery key from developer.admiralty.co.uk. The key stays in the iOS Keychain. Tide data is fetched live and never written to disk.")
                            .font(.coastMono(.caption))
                            .foregroundStyle(CoastTheme.muted)
                        SecureField(store.apiKeyPresent ? "Key saved in Keychain" : "Paste primary key", text: $keyDraft)
                            .font(.coastMono(.body))
                            .padding(10)
                            .background(CoastTheme.backgroundDeep)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        HStack {
                            Button("Save key") {
                                store.saveAPIKey(keyDraft)
                                keyDraft = ""
                                savedMessage = store.apiKeyPresent ? "Key saved in Keychain" : "Key cleared"
                            }
                            .font(.coastMono(.subheadline, weight: .semibold))
                            .foregroundStyle(CoastTheme.accent)
                            if store.apiKeyPresent {
                                Button("Remove") {
                                    store.saveAPIKey("")
                                    savedMessage = "Key cleared"
                                }
                                .font(.coastMono(.subheadline, weight: .semibold))
                                .foregroundStyle(CoastTheme.urgent)
                            }
                        }
                        if let savedMessage {
                            Text(savedMessage)
                                .font(.coastMono(.caption))
                                .foregroundStyle(CoastTheme.gold)
                        }
                    }

                    CoastCard(title: "UNITS") {
                        Picker("Temperature", selection: unitBinding) {
                            Text("°C").tag(TemperatureUnit.celsius)
                            Text("°F").tag(TemperatureUnit.fahrenheit)
                        }
                        .pickerStyle(.segmented)
                    }

                    CoastCard(title: "WEEKEND MODE") {
                        Toggle(isOn: weekendBinding) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Weekend alerts")
                                    .font(.coastMono(.subheadline, weight: .semibold))
                                    .foregroundStyle(CoastTheme.foreground)
                                Text("From the chosen day, notify when Saturday or Sunday windows line up. Each window is notified once.")
                                    .font(.coastMono(.caption2))
                                    .foregroundStyle(CoastTheme.muted)
                            }
                        }
                        .tint(CoastTheme.gold)
                        if store.preferences.weekendMode {
                            Picker("Start day", selection: weekendStartBinding) {
                                ForEach(WeekendStartDay.allCases) { day in
                                    Text(day.title).tag(day)
                                }
                            }
                            .pickerStyle(.segmented)
                            Text("Uses local notifications. iOS background refresh is best-effort without a server, so opening the app remains the reliable check.")
                                .font(.coastMono(.caption2))
                                .foregroundStyle(CoastTheme.muted)
                        }
                    }

                    CoastCard(title: "PREVIEW") {
                        Toggle(isOn: previewBinding) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Sample tides")
                                    .font(.coastMono(.subheadline, weight: .semibold))
                                    .foregroundStyle(CoastTheme.foreground)
                                Text("Use generated sample tides so the app stays reviewable without a key.")
                                    .font(.coastMono(.caption2))
                                    .foregroundStyle(CoastTheme.muted)
                            }
                        }
                        .tint(CoastTheme.gold)
                    }

                    CoastCard(title: "DATA") {
                        Text("Weather, marine and search come from Open-Meteo. Offshore currents are a coarse ~8 km model, not beach conditions or navigation guidance. Coast/Field shows readings only.")
                            .font(.coastMono(.caption))
                            .foregroundStyle(CoastTheme.muted)
                    }
                }
                .padding(16)
                .padding(.bottom, 28)
            }
            .background(CoastTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(store.monochrome ? "Colour" : "B&W") { store.setMonochrome(!store.monochrome) }
                        .font(.coastMono(.caption, weight: .bold))
                }
                ToolbarItem(placement: .principal) {
                    Text("SETTINGS")
                        .font(.coastMono(.headline, weight: .bold))
                        .foregroundStyle(CoastTheme.sea)
                }
            }
        }
    }

    private var unitBinding: Binding<TemperatureUnit> {
        Binding(
            get: { store.unit },
            set: { store.setUnit($0) }
        )
    }

    private var previewBinding: Binding<Bool> {
        Binding(
            get: { store.preferences.previewMode },
            set: { store.setPreviewMode($0) }
        )
    }

    private var weekendBinding: Binding<Bool> {
        Binding(
            get: { store.preferences.weekendMode },
            set: { store.setWeekendMode($0) }
        )
    }

    private var weekendStartBinding: Binding<WeekendStartDay> {
        Binding(
            get: { store.preferences.weekendStart },
            set: { store.setWeekendStart($0) }
        )
    }
}
