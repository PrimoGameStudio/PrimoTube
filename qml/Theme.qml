import QtQuick
import QtQuick.Controls

Item {
    id: theme

    // Define colors as properties for easy access
    property color backgroundColor: isDark ? "#121212" : "#ffffff"
    property color surfaceColor: isDark ? "#1e1e1e" : "#f5f5f5"
    property color textColor: isDark ? "#ffffff" : "#000000"
    property color primaryColor: omarchyTheme && omarchyTheme.accentColorValid ? Qt.color(omarchyTheme.accentColor) : "#ff0000"

    // Accent usable as a *foreground* on the dark surfaces. Material's
    // TabButton/Slider styles color selected text, slider grooves and handles
    // with Material.accentColor; an arbitrary Omarchy accent can be too dark
    // to read on #121212/#1e1e1e, so lighten it while keeping its hue.
    property color readableAccent: isDark ? brightenForDark(primaryColor) : primaryColor

    function brightenForDark(c) {
        var lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
        if (lum >= 0.45)
            return c
        var t = (0.45 - lum) / (1.0 - lum)
        return Qt.rgba(c.r + (1 - c.r) * t,
                       c.g + (1 - c.g) * t,
                       c.b + (1 - c.b) * t,
                       c.a)
    }

    // Qt Quick Controls palette colors for themed widgets
    property color qccButton: isDark ? "#1e1e1e" : "#f5f5f5"
    property color qccButtonText: isDark ? "#ffffff" : "#000000"
    property color qccHighlight: primaryColor
    property color qccHighlightedText: "#ffffff"
    property color qccMid: isDark ? "#333333" : "#cccccc"
    property color qccShadow: isDark ? "#000000" : "#999999"

    // Default to dark mode for a modern media client feel
    property bool isDark: true
}
