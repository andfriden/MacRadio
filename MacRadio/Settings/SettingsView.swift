//  SettingsView.swift
//  MacRadio
//

import SwiftUI

struct SettingsView: View {

    private enum Section: String, CaseIterable, Identifiable {

        case general
        case player
        case notifications
        case stations

        var id: Self {
            self
        }

        var title: String {
            switch self {
            case .general:
                return "General"
            case .player:
                return "Player"
            case .notifications:
                return "Notifications"
            case .stations:
                return "Stations"
            }
        }

        var systemImage: String {
            switch self {
            case .general:
                return "gearshape"
            case .player:
                return "play.circle"
            case .notifications:
                return "bell"
            case .stations:
                return "radio"
            }
        }
    }

    @EnvironmentObject private var appState: AppState

    @State private var selection: Section = .general


    var body: some View {

        NavigationSplitView {

            List(
                Section.allCases,
                selection: $selection
            ) { section in

                Label(
                    section.title,
                    systemImage: section.systemImage
                )
                .tag(section)
            }
            .listStyle(.sidebar)
            .navigationTitle("Settings")
            .frame(
                minWidth: 150
            )

        } detail: {

            detailView

        }
        .frame(
            width: 520,
            height: 360
        )
    }


    @ViewBuilder
    private var detailView: some View {

        switch selection {

        case .general:
            generalView

        case .player:
            playerView

        case .notifications:
            notificationsView

        case .stations:
            StationManagementView()
                .environmentObject(appState)
        }
    }


    // MARK: - General

    private var generalView: some View {

        SettingsSectionView(
            title: "General"
        ) {

            SwiftUI.Section("Startup") {

                Toggle(
                    "Restore last station on launch",
                    isOn:
                        $appState.settings
                            .restoreLastStationOnLaunch
                )
            }
        }
    }


    // MARK: - Player

    private var playerView: some View {

        SettingsSectionView(
            title: "Player"
        ) {

            SwiftUI.Section("MenuBar Appearance") {

                Picker(
                    "Player Layout",
                    selection:
                        $appState.settings.playerLayout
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
        }
    }


    // MARK: - Notifications

    private var notificationsView: some View {

        SettingsSectionView(
            title: "Notifications"
        ) {

            SwiftUI.Section("Track Changes") {

                Toggle(
                    "Enable notifications",
                    isOn:
                        $appState.settings
                            .notificationsEnabled
                )
            }
        }
    }
}


// MARK: - Section Container

private struct SettingsSectionView<Content: View>: View {

    let title: String

    @ViewBuilder
    let content: () -> Content


    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            Text(title)
                .font(
                    .system(
                        .title2,
                        design: .rounded
                    )
                    .weight(.semibold)
                )


            Form {

                content()

            }
            .formStyle(.grouped)

        }
        .padding(16)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }
}
