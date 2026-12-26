import SwiftUI

/// The sizes, formats and limits the app's views share.
enum Theme {
    static let smallSpacing = 4.0
    static let spacing = 12.0
    static let largeSpacing = 20.0
    /// The space the system leaves beside a list's sections.
    static let screenMargin = 16.0

    /// The smallest side of anything that can be pressed.
    static let touchSide = 44.0
    static let rowPhotoSide = 52.0
    static let formPhotoSide = 96.0
    static let detailPhotoHeight = 220.0
    static let cornerRadius = 10.0
    static let disabledOpacity = 0.4

    /// The fill of the main buttons, light or dark: iOS writes on them in white, which could not be
    /// read on the lighter accent colour of dark mode.
    static let buttonFill = Color(red: 15 / 255, green: 118 / 255, blue: 110 / 255)

    /// How large photos are decoded for the lists and for the full screen, in pixels.
    static let thumbnailPixels = 360
    static let detailPixels = 900
    static let fullPixels = 2_400

    /// How every date is written. Two digits for the day: Portuguese writes 06/10/2028, not 6/10/2028.
    static let dateFormat = Date.FormatStyle.dateTime.day(.twoDigits).month(.abbreviated).year()
    static let currency = "EUR"
}
