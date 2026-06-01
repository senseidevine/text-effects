//
//  TextEffectsView.swift
//  Text Effects
//
//  Main playground view — composes the text canvas, the live spring-curve
//  visualizer, and the scrollable controls panel.
//

import SwiftUI

struct TextEffectsView: View {

    @StateObject private var vm = TextEffectsViewModel()
    @State private var canvasTextSize: CGSize = .zero
    @FocusState private var textEditorFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                canvas
                    .frame(height: proxy.size.height * 0.45)

                springVisualizer
                    .frame(height: 70)
                    .padding(.horizontal, 16)

                Divider()

                controlsPanel
                    .frame(maxHeight: .infinity)
            }
        }
        .background(Color(.systemBackground).ignoresSafeArea())
    }

    // MARK: - Canvas

    private var canvas: some View {
        ZStack {
            // Background
            Color(.systemBackground)
            DotPatternBackground()
                .opacity(0.6)

            // Bounding-box outline of the untransformed text rect
            if canvasTextSize.width > 0 {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(
                        Color.primary.opacity(0.2),
                        style: StrokeStyle(lineWidth: 1, dash: [4, 3])
                    )
                    .frame(
                        width: canvasTextSize.width + 16,
                        height: canvasTextSize.height + 12
                    )
            }

            // Staggered, per-segment animated text.
            AnimatedTextCanvas(vm: vm, measuredSize: $canvasTextSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    // MARK: - Spring Visualizer

    private var springVisualizer: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Spring Preview")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(String(format: "r %.2f · d %.2f", vm.springResponse, vm.springDamping))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
            .frame(width: 90, alignment: .leading)

            SpringCurveChart(
                response: vm.springResponse,
                damping: vm.springDamping
            )
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.primary.opacity(0.05))
            )
        }
        .padding(.vertical, 6)
    }

    // MARK: - Controls Panel

    private var controlsPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                actionButtons
                    .padding(.top, 12)

                textEditor

                entranceSection
                transformSection
                springSection
                threeDSection

                Color.clear.frame(height: 24)
            }
            .padding(.horizontal, 16)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(vm.currentSpring) { vm.reset() }
                vm.retrigger()
            } label: {
                Label("Reset All", systemImage: "arrow.counterclockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)

            Button {
                withAnimation(vm.currentSpring) { vm.randomize() }
                vm.retrigger()
            } label: {
                Label("Randomize", systemImage: "shuffle")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    /// Closures passed to every slider — drag-begin freezes the canvas at
    /// the slider state, drag-end re-plays the entrance toward defaults.
    private var beginEdit: () -> Void { { vm.beginEditing() } }
    private var commit:    () -> Void { { vm.endEditing() } }

    private var textEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            EffectSectionHeader(title: "Sample Text", systemImage: "text.cursor")
            TextField("Line 1", text: $vm.line1)
                .textFieldStyle(.roundedBorder)
                .focused($textEditorFocused)
            TextField("Line 2", text: $vm.line2)
                .textFieldStyle(.roundedBorder)
                .focused($textEditorFocused)
        }
    }

    // MARK: - Sections

    private var entranceSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            EffectSectionHeader(title: "Entrance", systemImage: "sparkles")

            Picker("Mode", selection: $vm.segmentation) {
                ForEach(SegmentationMode.allCases) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.bottom, 2)

            EffectSliderRow(icon: "circle.dotted", label: "Fade", value: $vm.fadeIn,
                            range: TextEffectsViewModel.Range.fadeIn,
                            onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "stopwatch", label: "Timing", value: $vm.animationDuration,
                            range: TextEffectsViewModel.Range.animationDuration,
                            onEditStart: beginEdit, onCommit: commit)
            Button {
                vm.retrigger()
            } label: {
                Label("Replay", systemImage: "play.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.borderless)
            .padding(.leading, 32)
            .padding(.top, 2)
        }
    }

    private var transformSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            EffectSectionHeader(title: "Transform", systemImage: "move.3d")
            EffectSliderRow(icon: "drop.fill", label: "Blur", value: $vm.blurRadius,
                            range: TextEffectsViewModel.Range.blurRadius, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "arrow.left.and.right", label: "Skew X", value: $vm.skewX,
                            range: TextEffectsViewModel.Range.skew, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "arrow.up.and.down", label: "Skew Y", value: $vm.skewY,
                            range: TextEffectsViewModel.Range.skew, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "rotate.right", label: "Rotation", value: $vm.rotationDegrees,
                            range: TextEffectsViewModel.Range.rotation, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", label: "Scale X", value: $vm.scaleX,
                            range: TextEffectsViewModel.Range.scale, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "arrow.up.and.down.righttriangle.up.righttriangle.down", label: "Scale Y", value: $vm.scaleY,
                            range: TextEffectsViewModel.Range.scale, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "arrow.right", label: "Offset X", value: $vm.offsetX,
                            range: TextEffectsViewModel.Range.offset, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "arrow.down", label: "Offset Y", value: $vm.offsetY,
                            range: TextEffectsViewModel.Range.offset, onEditStart: beginEdit, onCommit: commit)
        }
    }

    private var springSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            EffectSectionHeader(title: "Spring", systemImage: "waveform.path")
            EffectSliderRow(icon: "timer", label: "Response", value: $vm.springResponse,
                            range: TextEffectsViewModel.Range.springResponse, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "tortoise", label: "Damping", value: $vm.springDamping,
                            range: TextEffectsViewModel.Range.springDamping, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "rectangle.on.rectangle", label: "Blend", value: $vm.springBlend,
                            range: TextEffectsViewModel.Range.springBlend, onEditStart: beginEdit, onCommit: commit)
        }
    }

    private var threeDSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            EffectSectionHeader(title: "3D", systemImage: "cube.transparent")
            EffectSliderRow(icon: "rotate.3d", label: "Rotate X", value: $vm.rotation3DX,
                            range: TextEffectsViewModel.Range.rotation3D, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "rotate.3d", label: "Rotate Y", value: $vm.rotation3DY,
                            range: TextEffectsViewModel.Range.rotation3D, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "rotate.3d", label: "Rotate Z", value: $vm.rotation3DZ,
                            range: TextEffectsViewModel.Range.rotation3D, onEditStart: beginEdit, onCommit: commit)
            EffectSliderRow(icon: "perspective", label: "Perspective", value: $vm.perspective,
                            range: TextEffectsViewModel.Range.perspective, onEditStart: beginEdit, onCommit: commit)
        }
    }
}

// MARK: - Spring Curve Chart

struct SpringCurveChart: View {
    let response: Double
    let damping: Double

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let midY = h * 0.5

            // Baseline
            var baseline = Path()
            baseline.move(to: CGPoint(x: 0, y: midY))
            baseline.addLine(to: CGPoint(x: w, y: midY))
            context.stroke(
                baseline,
                with: .color(.primary.opacity(0.15)),
                style: StrokeStyle(lineWidth: 1, dash: [2, 3])
            )

            // Damped sinusoid approximation of a SwiftUI spring.
            // omega: angular freq derived from response; zeta: damping ratio.
            let omega = (2 * Double.pi) / max(response, 0.05)
            let zeta = max(min(damping, 1.5), 0.05)
            let duration: Double = 2.4
            let samples = 120

            var path = Path()
            for i in 0...samples {
                let t = duration * Double(i) / Double(samples)
                let envelope = exp(-zeta * omega * t)
                let oscillation = cos(omega * sqrt(max(1 - zeta * zeta, 0.0001)) * t)
                let y = 1 - envelope * oscillation // 0 → 1
                let px = w * CGFloat(t / duration)
                let py = h - CGFloat(y) * (h * 0.85) - h * 0.075
                if i == 0 {
                    path.move(to: CGPoint(x: px, y: py))
                } else {
                    path.addLine(to: CGPoint(x: px, y: py))
                }
            }

            context.stroke(
                path,
                with: .color(.accentColor),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            )
        }
        .padding(6)
    }
}

#Preview {
    TextEffectsView()
}
