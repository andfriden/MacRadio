//
//  SettingsView.swift
//  MacRadio
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    @State private var showingStations = false

    var body: some View {
        NavigationStack {
            if showingStations {
                StationManagementView()
                    .environmentObject(appState)
                    .toolbar {
                        ToolbarItem(placement: .navigation) {
                            Button {
                                showingStations = false
                            } label: {
                                Label(
                                    "Back",
                                    systemImage: "chevron.left"
                                )
                            }
                        }
                    }
            } else {
                settingsContent
            }
        }
        .frame(
            width: 480,
            height: 500
        )
    }

    private var settingsContent: some View {
        Form {
            Section("Player") {
                Picker(
                    "Player Layout",
                    selection: $appState.settings.playerLayout
                ) {
                    ForEach(
                        PlayerLayout.allCases
                    ) { layout in
                        Text(layout.title)
                            .tag(layout)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Notifications") {
                Toggle(
                    "Enable Notifications",
                    isOn: $appState.settings.notificationsEnabled
                )
            }

            Section("Stations") {
                Button {
                    showingStations = true
                } label: {
                    HStack {
                        Label(
                            "Manage Stations",
                            systemImage: "radio"
                        )

                        Spacer()

                        Image(
                            systemName: "chevron.right"
                        )
                        .font(
                            .system(
                                size: 11,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
