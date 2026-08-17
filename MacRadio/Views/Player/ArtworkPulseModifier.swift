//
//  ArtworkPulseModifier.swift
//  MacRadio
//

import SwiftUI


struct ArtworkPulseModifier: ViewModifier {

    let isActive: Bool


    @State private var scale: CGFloat = 1.0

    @State private var isAnimating = false


    func body(
        content: Content
    ) -> some View {

        content
            .scaleEffect(scale)
            .onAppear {

                updateAnimation(
                    isActive
                )
            }
            .onChange(
                of: isActive
            ) { _, newValue in

                updateAnimation(
                    newValue
                )
            }
    }


    private func updateAnimation(
        _ active: Bool
    ) {

        if active {

            guard !isAnimating else {
                return
            }


            isAnimating = true

            scale = 1.0


            withAnimation(
                .easeInOut(
                    duration: 1.25
                )
                .repeatForever(
                    autoreverses: true
                )
            ) {

                scale = 1.04
            }

        } else {

            isAnimating = false


            withAnimation(
                .easeOut(
                    duration: 0.2
                )
            ) {

                scale = 1.0
            }
        }
    }
}


extension View {

    func artworkPulse(
        isActive: Bool
    ) -> some View {

        modifier(
            ArtworkPulseModifier(
                isActive: isActive
            )
        )
    }
}
