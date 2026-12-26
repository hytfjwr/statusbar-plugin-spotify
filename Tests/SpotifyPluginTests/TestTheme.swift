import StatusBarKit
import SwiftUI

/// The host app configures `Theme` before it loads plugins; tests that open the popup do it here.
@MainActor
final class TestTheme: ThemeProvider {
    let barHeight: CGFloat = 40
    let barMargin: CGFloat = 0
    let barYOffset: CGFloat = 5
    let barCornerRadius: CGFloat = 0
    let widgetSpacing: CGFloat = 0
    let widgetPaddingH: CGFloat = 0
    let memoryGraphColor = Color.blue
    let cpuGraphColor = Color.red
    let greenColor = Color.green
    let yellowColor = Color.yellow
    let redColor = Color.red
    let cyanColor = Color.cyan
    let purpleColor = Color.purple
    let accentColor = Color.accentColor
    let primaryColor = Color.primary
    let secondaryColor = Color.secondary
    let tertiaryColor = Color.gray
    let sfIconFont = Font.system(size: 12)
    let labelFont = Font.system(size: 12)
    let smallFont = Font.system(size: 10)
    let monoFont = Font.system(size: 12, design: .monospaced)
    let popupLabelFont = Font.system(size: 12)
    let graphWidth: CGFloat = 100
    let graphHeight: CGFloat = 20
    let graphDataPoints = 10
    let barTintHex: UInt32 = 0
    let barTintOpacity = 0.0
    let shadowEnabled = true
    let popupCornerRadius: CGFloat = 17
    let popupPadding: CGFloat = 12
}
