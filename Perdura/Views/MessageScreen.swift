import SwiftUI

/// A screen that says one thing: a drawing and a few words in the middle, the buttons at the bottom
/// where the thumb is. With large text it scrolls, and the drawing gives way first. On an iPhone held
/// sideways the drawing stands beside the words.
struct MessageScreen<Drawing: View, Words: View, Actions: View>: View {
    /// How high the drawing is while there is room for it.
    var drawingHeight = Theme.markHeight
    @ViewBuilder let drawing: Drawing
    @ViewBuilder let words: Words
    @ViewBuilder let actions: Actions

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        GeometryReader { space in
            ScrollView {
                layout {
                    drawing
                        .frame(
                            // Beside the words, a shape would take half of the width.
                            width: isBeside ? Theme.smallMarkHeight : nil,
                            height: isLarge || isShort ? min(drawingHeight, Theme.smallMarkHeight) : drawingHeight
                        )
                        .accessibilityHidden(true)
                    VStack(alignment: isBeside ? .leading : .center, spacing: Theme.compactSpacing) {
                        words
                    }
                    .multilineTextAlignment(isBeside ? .leading : .center)
                    // Beside the drawing the words are as wide as they need, so that the two stay together.
                    .frame(maxWidth: isBeside ? nil : Theme.messageWidth)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: Theme.messageWidth + (isBeside ? Theme.smallMarkHeight + Theme.largeSpacing : 0))
                .padding(Theme.screenMargin)
                // In the middle while it fits, and taller than the screen when it does not.
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: Theme.compactSpacing) {
                actions
            }
            .frame(maxWidth: Theme.messageWidth)
            .padding(Theme.screenMargin)
            .frame(maxWidth: .infinity)
            .background(Color.canvas)
            .overlay(alignment: .top) {
                // Words that go on under the buttons fade out instead of being cut.
                LinearGradient(colors: [.canvas.opacity(0), .canvas], startPoint: .top, endPoint: .bottom)
                    .frame(height: Theme.cardPadding)
                    .offset(y: -Theme.cardPadding)
                    .allowsHitTesting(false)
            }
        }
        .background(Color.canvas)
    }

    private var isLarge: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    private var isShort: Bool {
        verticalSizeClass == .compact
    }

    private var isBeside: Bool {
        isShort && !isLarge
    }

    private var layout: AnyLayout {
        isBeside
            ? AnyLayout(HStackLayout(spacing: Theme.largeSpacing))
            : AnyLayout(VStackLayout(spacing: Theme.largeSpacing))
    }
}
