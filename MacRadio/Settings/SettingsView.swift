//  SettingsView.swift
//  MacRadio
//

import SwiftUI
import AppKit
import UserNotifications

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

    let onClose: () -> Void

    @State private var selection: Section = .general
    @State private var isEditingStation = false

    var body: some View {
        VStack(spacing: 0) {
            if !isEditingStation {
                header

                sectionPicker

                Divider()
                    .opacity(0.3)
            }

            ScrollView {
                detailView
                    .padding(isEditingStation ? 0 : 14)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .topLeading
                    )
            }
        }
        .frame(width: 320)
        .frame(
            maxHeight: .infinity,
            alignment: .top
        )
        .background(.ultraThinMaterial)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 9) {
            Button {
                onClose()
            } label: {
                Image(systemName: "chevron.left")
                    .font(
                        .system(
                            size: 11,
                            weight: .bold
                        )
                    )
                    .frame(
                        width: 26,
                        height: 26
                    )
                    .background(
                        Circle()
                            .fill(
                                Color.white.opacity(0.07)
                            )
                    )
                    .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")
            .help("Back")

            Text("Settings")
                .font(
                    .system(
                        .headline,
                        design: .rounded
                    )
                    .weight(.semibold)
                )

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    // MARK: - Section Picker

    private var sectionPicker: some View {
        HStack(spacing: 4) {
            ForEach(Section.allCases) { section in
                sectionButton(section)
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
    }

    private func sectionButton(
        _ section: Section
    ) -> some View {
        let isSelected = selection == section

        return Button {
            selection = section
        } label: {
            VStack(spacing: 3) {
                Image(
                    systemName: section.systemImage
                )
                .font(
                    .system(
                        size: 12,
                        weight: .semibold
                    )
                )
                .accessibilityHidden(true)

                Text(section.title)
                    .font(
                        .system(
                            size: 9,
                            weight: .semibold,
                            design: .rounded
                        )
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .foregroundStyle(
                isSelected
                    ? Color.primary
                    : Color.secondary
            )
            .background {
                RoundedRectangle(
                    cornerRadius: 9,
                    style: .continuous
                )
                .fill(
                    isSelected
                        ? Color.white.opacity(0.11)
                        : Color.clear
                )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(
            isSelected
                ? .isSelected
                : []
        )
        .accessibilityHint(
            "Show \(section.title) settings"
        )
        .help(section.title)
    }

    // MARK: - Detail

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
            StationManagementView(
                isEditing: $isEditingStation
            )
        }
    }

    // MARK: - General

    private var generalView: some View {
        SettingsGroup(title: "Startup") {
            Toggle(
                "Restore last station on launch",
                isOn: $appState.settings
                    .restoreLastStationOnLaunch
            )
            .toggleStyle(.switch)
            .controlSize(.small)
            .font(
                .system(
                    .subheadline,
                    design: .rounded
                )
            )
        }
    }

    // MARK: - Player

    private var playerView: some View {
        SettingsGroup(title: "MenuBar Appearance") {
            Picker(
                "Player Layout",
                selection: $appState.settings.playerLayout
            ) {
                ForEach(PlayerLayout.allCases) { layout in
                    Text(layout.title)
                        .tag(layout)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Player Layout")
        }
    }

    // MARK: - Notifications

    private var notificationsView: some View {
        SettingsGroup(title: "Track Changes") {
            Toggle(
                "Enable notifications",
                isOn: $appState.settings.notificationsEnabled
            )
            .toggleStyle(.switch)
            .controlSize(.small)
            .font(
                .system(
                    .subheadline,
                    design: .rounded
                )
            )

            if appState.settings.notificationsEnabled,
               appState.notificationService.authorizationStatus
                == .denied {
                VStack(
                    alignment: .leading,
                    spacing: 6
                ) {
                    Text(
                        "Notifications are blocked in System Settings."
                    )
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )

                    Button("Open System Settings") {
                        openNotificationSettings()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
    }

    private func openNotificationSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.Notifications-Settings.extension",
            "x-apple.systempreferences:com.apple.preference.notifications"
        ]

        for candidate in candidates {
            guard let url = URL(
                string: candidate
            ) else {
                continue
            }

            if NSWorkspace.shared.open(url) {
                break
            }
        }
    }
}

// MARK: - Group Container

private struct SettingsGroup<Content: View>: View {

    let title: String

    @ViewBuilder
    let content: () -> Content

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: 8
        ) {
            Text(title.uppercased())
                .font(
                    .system(
                        size: 11,
                        weight: .bold,
                        design: .rounded
                    )
                )
                .tracking(0.8)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 3)
                .accessibilityAddTraits(.isHeader)

            VStack(
                alignment: .leading,
                spacing: 10
            ) {
                content()
            }
            .padding(12)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background(
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.055)
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(0.045),
                    lineWidth: 1
                )
            }
        }
    }
}
