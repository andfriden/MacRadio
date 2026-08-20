//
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
                minWidth: 170
            )
        } detail: {
            detailView
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .topLeading
                )
        }
        .frame(
            width: 760,
            height: 520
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
            title: "General",
            description: "General MacRadio settings."
        ) {
            Toggle(
                "Restore Last Station on Launch",
                isOn:
                    $appState.settings
                        .restoreLastStationOnLaunch
            )
        }
    }

    // MARK: - Player

    private var playerView: some View {
        SettingsSectionView(
            title: "Player",
            description: "Choose how the MenuBar player is displayed."
        ) {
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

    // MARK: - Notifications

    private var notificationsView: some View {
        SettingsSectionView(
            title: "Notifications",
            description: "Control notifications for track changes."
        ) {
            Toggle(
                "Enable Notifications",
                isOn:
                    $appState.settings
                        .notificationsEnabled
            )
        }
    }
}

// MARK: - Section Container

private struct SettingsSectionView<Content: View>: View {

    let title: String
    let description: String

    @ViewBuilder
    let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(
                alignment: .leading,
                spacing: 24
            ) {
                VStack(
                    alignment: .leading,
                    spacing: 6
                ) {
                    Text(title)
                        .font(
                            .system(
                                .title,
                                design: .rounded
                            )
                            .weight(.semibold)
                        )

                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Form {
                    Section {
                        content()
                    }
                }
                .formStyle(.grouped)
            }
            .padding(28)
        }
    }
}
