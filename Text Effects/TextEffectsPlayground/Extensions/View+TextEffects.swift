//
//  View+TextEffects.swift
//  Text Effects
//
//  Custom ViewModifiers — skew + the per-segment entrance modifier — plus
//  the AnimatedTextCanvas that drives the staggered chaos-to-default
//  entrance animation.
//

import SwiftUI

// MARK: - Skew

struct SkewModifier: ViewModifier {
    var skewX: Double
    var skewY: Double

    func body(content: Content) -> some View {
        content.transformEffect(
            CGAffineTransform(
                a: 1, b: CGFloat(skewY),
                c: CGFloat(skewX), d: 1,
                tx: 0, ty: 0
            )
        )
    }
}

extension View {
    func skew(x: Double, y: Double) -> some View {
        modifier(SkewModifier(skewX: x, skewY: y))
    }
}

// MARK: - Lerp helper

@inline(__always)
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
    a + (b - a) * t
}

// MARK: - Per-Segment Effects

/// Applies every visual effect from the view model, interpolated between
/// the slider value (at progress = 0) and the property's default
/// (at progress = 1). The end of every animation lands at the defaults.
struct SegmentEffectsModifier: ViewModifier {
    @ObservedObject var vm: TextEffectsViewModel
    /// 0 = full slider effects (chaos). 1 = identity / defaults (clean).
    /// Spring overshoot can briefly push progress past 1.
    let progress: Double

    func body(content: Content) -> some View {
        let inv = 1 - progress

        // Transform
        let blur     = max(0, vm.blurRadius * inv)
        let skewX    = vm.skewX * inv
        let skewY    = vm.skewY * inv
        let rotation = vm.rotationDegrees * inv
        let scaleX   = lerp(vm.scaleX, 1, progress)
        let scaleY   = lerp(vm.scaleY, 1, progress)
        let offsetX  = vm.offsetX * inv
        let offsetY  = vm.offsetY * inv

        // Opacity — fades from (1 - fadeIn) up to 1.
        let opacity = max(0, min(1, lerp(1 - vm.fadeIn, 1, progress)))

        // 3D
        let rot3DX      = vm.rotation3DX * inv
        let rot3DY      = vm.rotation3DY * inv
        let rot3DZ      = vm.rotation3DZ * inv
        let perspective = lerp(vm.perspective, TextEffectsViewModel.Defaults.perspective, progress)

        return content
            .scaleEffect(x: CGFloat(scaleX), y: CGFloat(scaleY))
            .skew(x: skewX, y: skewY)
            .rotationEffect(.degrees(rotation))
            .rotation3DEffect(.degrees(rot3DX), axis: (x: 1, y: 0, z: 0),
                              perspective: CGFloat(perspective))
            .rotation3DEffect(.degrees(rot3DY), axis: (x: 0, y: 1, z: 0),
                              perspective: CGFloat(perspective))
            .rotation3DEffect(.degrees(rot3DZ), axis: (x: 0, y: 0, z: 1),
                              perspective: CGFloat(perspective))
            .offset(x: CGFloat(offsetX), y: CGFloat(offsetY))
            .blur(radius: CGFloat(blur))
            .opacity(opacity)
    }
}

// MARK: - Spring Step Response

/// Closed-form spring step response from 0 → 1 (initial velocity 0) using
/// the same `(response, dampingFraction)` parameterization SwiftUI uses.
/// Handles underdamped (ζ < 1) and critically/near-critically damped cases.
/// May overshoot 1 for ζ < 1.
func springStepResponse(t: Double, response: Double, damping: Double) -> Double {
    if t <= 0 { return 0 }
    let r = max(0.05, response)
    let zeta = max(0.01, min(1, damping))
    let omega0 = 2 * .pi / r

    if zeta >= 0.999 {
        // Critically damped
        return 1 - (1 + omega0 * t) * exp(-omega0 * t)
    } else {
        let omegaD = omega0 * sqrt(1 - zeta * zeta)
        let envelope = exp(-zeta * omega0 * t)
        let c = cos(omegaD * t)
        let s = sin(omegaD * t)
        return 1 - envelope * (c + (zeta * omega0 / omegaD) * s)
    }
}

// MARK: - Segmented Text Layout

struct TextSegment: Identifiable {
    let id: Int
    let string: String
}

/// Splits the text into segments per the current mode, drives a per-segment
/// staggered entrance using TimelineView, and renders each piece through
/// `SegmentEffectsModifier`. A final `scaleEffect` keeps the text within
/// the canvas bounds (with horizontal padding) regardless of slider values.
struct AnimatedTextCanvas: View {
    @ObservedObject var vm: TextEffectsViewModel
    @Binding var measuredSize: CGSize

    @State private var startDate: Date = .distantPast
    @State private var naturalSize: CGSize = .zero

    private let horizontalPadding: CGFloat = 24
    private let verticalPadding: CGFloat = 16

    var body: some View {
        GeometryReader { container in
            let scale = fitScale(container: container.size)

            animatedContent
                .scaleEffect(scale, anchor: .center)
                .frame(width: container.size.width, height: container.size.height)
                .onChange(of: naturalSize) { _, _ in
                    publishMeasured(scale: scale)
                }
                .onAppear { publishMeasured(scale: scale) }
        }
        .onChange(of: vm.animationKey, initial: true) { _, _ in
            startDate = Date()
        }
        .onChange(of: vm.segmentation) { _, _ in
            vm.retrigger()
        }
    }

    private var animatedContent: some View {
        let grouped = makeSegments()
        let total = grouped.reduce(0) { $0 + $1.count }

        return TimelineView(.animation) { context in
            let elapsed = max(0, context.date.timeIntervalSince(startDate))

            VStack(spacing: 4) {
                ForEach(grouped.indices, id: \.self) { lineIdx in
                    line(
                        segments: grouped[lineIdx],
                        total: total,
                        elapsed: elapsed
                    )
                }
            }
            .font(.system(size: 48, weight: .semibold, design: .rounded))
            .multilineTextAlignment(.center)
            .background(naturalMeasurer)
        }
    }

    private func fitScale(container: CGSize) -> CGFloat {
        let availW = max(1, container.width  - horizontalPadding * 2)
        let availH = max(1, container.height - verticalPadding   * 2)
        guard naturalSize.width > 0, naturalSize.height > 0 else { return 1 }
        let sw = availW / naturalSize.width
        let sh = availH / naturalSize.height
        // Shrink-only — never enlarge text past its natural layout.
        return min(1, min(sw, sh))
    }

    private func publishMeasured(scale: CGFloat) {
        measuredSize = CGSize(
            width:  naturalSize.width  * scale,
            height: naturalSize.height * scale
        )
    }

    // MARK: Layout

    @ViewBuilder
    private func line(segments: [TextSegment],
                      total: Int,
                      elapsed: Double) -> some View {
        HStack(spacing: interSegmentSpacing) {
            ForEach(segments) { seg in
                let p = computeProgress(for: seg.id, total: total, elapsed: elapsed)
                Text(seg.string)
                    .modifier(SegmentEffectsModifier(vm: vm, progress: p))
                    .fixedSize()
            }
        }
    }

    private var naturalMeasurer: some View {
        GeometryReader { g in
            Color.clear
                .onAppear { naturalSize = g.size }
                .onChange(of: g.size) { _, new in naturalSize = new }
        }
    }

    private var interSegmentSpacing: CGFloat {
        switch vm.segmentation {
        case .character: return 0
        case .word:      return CGFloat(48 * 0.28)
        case .line:      return 0
        }
    }

    // MARK: Progress

    private func computeProgress(for id: Int, total: Int, elapsed: Double) -> Double {
        if vm.isEditing { return 0 }
        let n = max(total, 1)
        // `animationDuration` (the Timing slider) controls how long the
        // *stagger window* is — i.e. how long it takes the LAST segment
        // to start. Per-segment landing is shaped by the Spring sliders.
        let staggerSpread = vm.animationDuration
        let delay = n > 1 ? (Double(id) / Double(n - 1)) * staggerSpread : 0
        let local = elapsed - delay
        return springStepResponse(
            t: local,
            response: vm.springResponse,
            damping: vm.springDamping
        )
    }

    // MARK: Segmentation

    private func makeSegments() -> [[TextSegment]] {
        var counter = 0
        func next() -> Int { defer { counter += 1 }; return counter }

        let lines = [vm.line1, vm.line2]
        switch vm.segmentation {
        case .character:
            return lines.map { line in
                line.map { ch in TextSegment(id: next(), string: String(ch)) }
            }
        case .word:
            return lines.map { line in
                let words = line.split(separator: " ", omittingEmptySubsequences: true)
                return words.map { w in TextSegment(id: next(), string: String(w)) }
            }
        case .line:
            return lines.map { line in
                [TextSegment(id: next(), string: line)]
            }
        }
    }
}

// MARK: - Dot Pattern Background

struct DotPatternBackground: View {
    var spacing: CGFloat = 18
    var dotSize: CGFloat = 1.5

    var body: some View {
        Canvas { context, size in
            let cols = Int(size.width / spacing) + 1
            let rows = Int(size.height / spacing) + 1
            let color = Color.primary.opacity(0.18)
            for r in 0...rows {
                for c in 0...cols {
                    let rect = CGRect(
                        x: CGFloat(c) * spacing - dotSize / 2,
                        y: CGFloat(r) * spacing - dotSize / 2,
                        width: dotSize,
                        height: dotSize
                    )
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                }
            }
        }
        .opacity(0.5)
        .allowsHitTesting(false)
    }
}
