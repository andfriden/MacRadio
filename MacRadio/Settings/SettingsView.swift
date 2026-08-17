//
//  SettingsView.swift
//  MacRadio
//

import SwiftUI


struct SettingsView: View {

    @EnvironmentObject var appState: AppState


    var body: some View {

        Form {

            Section("Player") {

                Picker(
                    "Player Layout",
                    selection:
                        $appState.settings.playerLayout
                ) {

                    ForEach(
                        PlayerLayout.allCases
                    ) { layout in

                        Text(
                            layout.title
                        )
                        .tag(layout)
                    }
                }
                .pickerStyle(
                    .segmented
                )
            }


            Section("Notifications") {

                Toggle(
                    "Enable Notifications",
                    isOn:
                        $appState.settings
                            .notificationsEnabled
                )
            }
        }
        .formStyle(
            .grouped
        )
        .padding()
        .frame(
            width: 320
        )
    }
}
