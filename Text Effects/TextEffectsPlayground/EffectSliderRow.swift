//
//  EffectSliderRow.swift
//  Text Effects
//
//  Reusable labeled slider row used throughout the controls panel.
//  Layout: [icon] [label] [——slider——] [monospaced value]
//

import SwiftUI

struct EffectSliderRow: View {

    let icon: String
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 0
    /// Fired when the user first touches the slider (drag begin).
    var onEditStart: (() -> Void)? = nil
    /// Fired once on slider release (drag-end) — used to retrigger the
    /// entrance animation after the user commits a new value.
    var onCommit: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 20)

            Text(label)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 110, alignment: .leading)
                .lineLimit(1)

            slider

            Text(formatted)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .trailing)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var slider: some View {
        if step > 0 {
            Slider(
                value: $value,
                in: range,
                step: step,
                onEditingChanged: handleEditing
            )
        } else {
            Slider(
                value: $value,
                in: range,
                onEditingChanged: handleEditing
            )
        }
    }

    private func handleEditing(_ editing: Bool) {
        if editing { onEditStart?() } else { onCommit?() }
    }

    private var formatted: String {
        String(format: "%.2f", value)
    }
}

// MARK: - Section Header

struct EffectSectionHeader: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
            Text(title.uppercased())
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(1.2)
            Spacer()
        }
        .foregroundStyle(.secondary)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

#Preview {
    @Previewable @State var v: Double = 0.5
    return EffectSliderRow(
        icon: "slider.horizontal.3",
        label: "Example",
        value: $v,
        range: 0...1
    )
    .padding()
}
