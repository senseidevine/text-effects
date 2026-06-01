//
//  TextEffectsPreview.swift
//  Text Effects
//
//  Dedicated #Preview wiring for the playground — useful when iterating
//  on the canvas without rebuilding the host app.
//

import SwiftUI

#Preview("Playground") {
    TextEffectsView()
}

#Preview("Slider Row") {
    SliderRowPreviewHost()
        .padding()
}

private struct SliderRowPreviewHost: View {
    @State private var value: Double = 0.4

    var body: some View {
        VStack(spacing: 0) {
            EffectSectionHeader(title: "Demo", systemImage: "slider.horizontal.3")
            EffectSliderRow(
                icon: "drop.fill",
                label: "Blur",
                value: $value,
                range: 0...20
            )
        }
    }
}
