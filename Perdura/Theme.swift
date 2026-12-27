import SwiftUI

/// The sizes, timings, formats and limits the app's views share. The colours are in the asset
/// catalogue, and `design/brief.md` gives the reason for both.
enum Theme {
    // Gaps, in points: small inside a group, large between groups.
    static let smallSpacing = 4.0
    static let compactSpacing = 8.0
    static let spacing = 12.0
    static let cardPadding = 16.0
    static let largeSpacing = 24.0
    /// The margin at both sides of every screen: the one the system leaves beside a form's sections.
    static let screenMargin = 16.0
    /// How far inside a form's section the system starts its texts, headings and footers.
    static let formInset = 20.0

    /// The smallest side of anything that can be pressed.
    static let touchSide = 44.0
    static let rowPhotoSide = 60.0
    static let formPhotoSide = 96.0
    static let detailPhotoHeight = 260.0
    static let buttonHeight = 52.0
    /// The widest a button or a message gets: about the width of an iPhone held upright.
    static let messageWidth = 400.0
    static let captureHeight = 128.0

    static let cardRadius = 20.0
    static let innerRadius = 12.0

    /// How deep the teeth of a slip's torn edge are.
    static let tearDepth = 8.0
    /// The strips that show the time left, on a slip and in a row.
    static let slipStripHeight = 14.0
    static let rowStripHeight = 6.0

    /// The size of the slip's number before Dynamic Type scales it.
    static let numberSize = 76.0
    static let numberMinimumScale = 0.4
    static let markHeight = 160.0
    /// The logo's receipt when the text is very large or the screen short: the words come first.
    static let smallMarkHeight = 80.0
    /// A symbol over a message: smaller than the logo's receipt, because the words are what counts.
    static let symbolHeight = 44.0

    static let disabledOpacity = 0.4
    static let pressedOpacity = 0.7
    /// How much of the slip's white is left where time has been torn off its strip.
    static let slipTrackOpacity = 0.22
    /// The thin line around the photo of a receipt.
    static let paperEdgeOpacity = 0.4

    static let pressAnimation = Animation.easeOut(duration: 0.2)
    static let changeAnimation = Animation.smooth(duration: 0.35)

    /// The fill of the main buttons, light or dark: iOS writes on them in white, which could not be
    /// read on the lighter accent colour of dark mode.
    static let buttonFill = Color(red: 15 / 255, green: 118 / 255, blue: 110 / 255)

    /// How large photos are decoded for the lists and for the full screen, in pixels.
    static let thumbnailPixels = 360
    static let detailPixels = 900
    static let fullPixels = 2_400

    /// How every date is written.
    static let dateFormat = ShortDate()
    static let currency = "EUR"
}
