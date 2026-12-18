//
//  ArtworkPulseModifier.swift
//  MacRadio
//

import SwiftUI


struct ArtworkPulseModifier: ViewModifier {

    let isActive: Bool

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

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
            .onChange(
                of: reduceMotion
            ) { _, _ in

                updateAnimation(
                    isActive
                )
            }
    }


    private func updateAnimation(
        _ active: Bool
    ) {

        if reduceMotion {
            isAnimating = false
            scale = 1.0
            return
        }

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
