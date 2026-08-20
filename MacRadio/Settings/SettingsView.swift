//
//  SettingsView.swift
//  MacRadio
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    @State private var showingStations = false

    var body: some View {
        Group {
            if showingStations {
                stationsView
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
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private var stationsView: some View {
        VStack(
            alignment: .leading,
            spacing: 0
        ) {
            HStack {
                Button {
                    showingStations = false
                } label: {
                    Label(
                        "Settings",
                        systemImage: "chevron.left"
                    )
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider()

            StationManagementView()
                .environmentObject(appState)
        }
    }
}
