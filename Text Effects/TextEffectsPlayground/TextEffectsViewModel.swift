//
//  TextEffectsViewModel.swift
//  Text Effects
//
//  ObservableObject holding every tunable parameter for the playground.
//  Exposes reset() and randomize() helpers used by the controls panel.
//

import SwiftUI
import Combine

/// How the text is broken up for the staggered entrance animation.
enum SegmentationMode: String, CaseIterable, Identifiable {
    case character, word, line
    var id: String { rawValue }
    var label: String {
        switch self {
        case .character: "Character"
        case .word:      "Word"
        case .line:      "Line"
        }
    }
}

@MainActor
final class TextEffectsViewModel: ObservableObject {

    // MARK: - Sample Text

    @Published var line1: String = "The quick brown fox"
    @Published var line2: String = "jumps over the lazy dog"

    // MARK: - Transform

    @Published var blurRadius: Double = Defaults.blurRadius
    @Published var skewX: Double = Defaults.skewX
    @Published var skewY: Double = Defaults.skewY
    @Published var rotationDegrees: Double = Defaults.rotationDegrees
    @Published var scaleX: Double = Defaults.scaleX
    @Published var scaleY: Double = Defaults.scaleY
    @Published var offsetX: Double = Defaults.offsetX
    @Published var offsetY: Double = Defaults.offsetY

    // MARK: - Spring

    @Published var springResponse: Double = Defaults.springResponse
    @Published var springDamping: Double = Defaults.springDamping
    @Published var springBlend: Double = Defaults.springBlend

    // MARK: - 3D

    @Published var rotation3DX: Double = Defaults.rotation3DX
    @Published var rotation3DY: Double = Defaults.rotation3DY
    @Published var rotation3DZ: Double = Defaults.rotation3DZ
    @Published var perspective: Double = Defaults.perspective

    // MARK: - Entrance

    @Published var fadeIn: Double = Defaults.fadeIn
    @Published var animationDuration: Double = Defaults.animationDuration
    @Published var segmentation: SegmentationMode = .word

    /// True while the user is actively dragging any slider. During this
    /// window the canvas freezes at progress 0 so the slider state is
    /// directly visible. Releasing the slider triggers the animation.
    @Published var isEditing: Bool = false

    /// Bumped to re-trigger the entrance animation on the canvas.
    @Published var animationKey: Int = 0

    // MARK: - Ranges

    enum Range {
        static let blurRadius: ClosedRange<Double> = 0...20
        static let skew: ClosedRange<Double> = -1...1
        static let rotation: ClosedRange<Double> = -180...180
        static let scale: ClosedRange<Double> = 0.1...3
        static let offset: ClosedRange<Double> = -200...200

        static let springResponse: ClosedRange<Double> = 0.1...2.0
        static let springDamping: ClosedRange<Double> = 0.1...1.0
        static let springBlend: ClosedRange<Double> = 0...1

        static let rotation3D: ClosedRange<Double> = -180...180
        static let perspective: ClosedRange<Double> = 0.1...2.0

        static let fadeIn: ClosedRange<Double> = 0...1
        static let animationDuration: ClosedRange<Double> = 0.1...3.0
    }

    // MARK: - Defaults

    enum Defaults {
        static let blurRadius: Double = 0
        static let skewX: Double = 0
        static let skewY: Double = 0
        static let rotationDegrees: Double = 0
        static let scaleX: Double = 1
        static let scaleY: Double = 1
        static let offsetX: Double = 0
        static let offsetY: Double = 0

        static let springResponse: Double = 0.55
        static let springDamping: Double = 0.7
        static let springBlend: Double = 0

        static let rotation3DX: Double = 0
        static let rotation3DY: Double = 0
        static let rotation3DZ: Double = 0
        static let perspective: Double = 0.5

        static let fadeIn: Double = 1
        static let animationDuration: Double = 0.6
    }

    // MARK: - Animation

    var currentSpring: Animation {
        .spring(
            response: springResponse,
            dampingFraction: springDamping,
            blendDuration: springBlend
        )
    }

    // MARK: - Actions

    /// Replays the entrance animation by bumping the key the view observes.
    func retrigger() {
        animationKey &+= 1
    }

    func beginEditing() {
        isEditing = true
    }

    func endEditing() {
        isEditing = false
        retrigger()
    }

    func reset() {
        blurRadius = Defaults.blurRadius
        skewX = Defaults.skewX
        skewY = Defaults.skewY
        rotationDegrees = Defaults.rotationDegrees
        scaleX = Defaults.scaleX
        scaleY = Defaults.scaleY
        offsetX = Defaults.offsetX
        offsetY = Defaults.offsetY

        rotation3DX = Defaults.rotation3DX
        rotation3DY = Defaults.rotation3DY
        rotation3DZ = Defaults.rotation3DZ
        perspective = Defaults.perspective

        fadeIn = Defaults.fadeIn
        animationDuration = Defaults.animationDuration
        segmentation = .word
    }

    func randomize() {
        blurRadius = .random(in: Range.blurRadius)
        skewX = .random(in: Range.skew)
        skewY = .random(in: Range.skew)
        rotationDegrees = .random(in: -45...45)
        scaleX = .random(in: 0.5...1.8)
        scaleY = .random(in: 0.5...1.8)
        offsetX = .random(in: -60...60)
        offsetY = .random(in: -40...40)

        rotation3DX = .random(in: -45...45)
        rotation3DY = .random(in: -45...45)
        rotation3DZ = .random(in: -25...25)
        perspective = .random(in: Range.perspective)
    }
}
