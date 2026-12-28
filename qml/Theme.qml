pragma Singleton
import QtQuick

// Colours, type and metrics for the IINA-inspired interface, following the
// theme preference (Dark / Light / Auto) and macOS-like grouping of settings.
QtObject {
    id: theme

    readonly property string themePref: (Prefs.settings["theme"] || "dark")
    readonly property bool dark: themePref === "auto" ? Prefs.systemDark : themePref !== "light"

    // Accents (IINA blue).
    readonly property color accent: dark ? "#0a84ff" : "#007aff"
    readonly property color accentHover: dark ? "#3d9bff" : "#2a94ff"
    readonly property color accentSoft: dark ? "#1c3d63" : "#d6ebff"
    readonly property color danger: "#ff453a"
    readonly property color warning: "#ffd60a"
    readonly property color success: "#30d158"

    // Window and surfaces.
    readonly property color windowBg: dark ? "#1c1c1e" : "#f4f4f6"
    readonly property color titlebar: dark ? "#3a3a3c" : "#e6e6ea"
    readonly property color sidebarBg: dark ? "#2c2c2e" : "#e9e9ed"
    readonly property color paneBg: dark ? "#1e1e20" : "#ffffff"
    readonly property color cardBg: dark ? "#27272a" : "#ffffff"
    readonly property color cardBorder: dark ? "#3a3a3e" : "#dcdce2"
    readonly property color rowBg: dark ? "#323236" : "#f3f3f6"
    readonly property color rowHover: dark ? "#3b3b40" : "#e8e8ee"
    readonly property color fieldBg: dark ? "#1a1a1c" : "#ffffff"
    readonly property color fieldBorder: dark ? "#3d3d42" : "#cfcfd6"
    readonly property color chipBg: dark ? "#3a3a3f" : "#e2e2e8"
    readonly property color menuBg: dark ? "#2b2b2e" : "#ffffff"
    readonly property color scrim: dark ? "#99000000" : "#66000000"

    // Text.
    readonly property color text: dark ? "#ffffff" : "#1c1c1e"
    readonly property color text2: dark ? Qt.rgba(1, 1, 1, 0.64) : Qt.rgba(0.2353, 0.2353, 0.2627, 0.68)
    readonly property color text3: dark ? Qt.rgba(1, 1, 1, 0.38) : Qt.rgba(0.2353, 0.2353, 0.2627, 0.42)
    readonly property color textOnAccent: "#ffffff"

    // Controls.
    readonly property color toggleOff: dark ? Qt.rgba(0.4706, 0.4706, 0.502, 0.42) : Qt.rgba(0.4706, 0.4706, 0.502, 0.30)
    readonly property color sliderTrack: dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16)
    readonly property color sliderFill: dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(1, 1, 1, 0.96)
    readonly property color sliderKnob: "#ffffff"
    readonly property color segmentedBg: dark ? "#1f1f22" : "#e4e4ea"
    readonly property color segmentedSel: dark ? "#5a5a60" : "#ffffff"
    readonly property color segmentedText: dark ? "#ffffff" : "#1c1c1e"
    readonly property color separator: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color divider: dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.12)

    // Translucent glass over the picture (Liquid Glass sidebars and OSC).
    readonly property color glass: dark ? Qt.rgba(0.1412, 0.1451, 0.1569, 0.80) : Qt.rgba(0.9647, 0.9647, 0.9804, 0.80)
    readonly property color glassStrong: dark ? Qt.rgba(0.1098, 0.1137, 0.1216, 0.88) : Qt.rgba(0.9804, 0.9804, 0.9882, 0.88)
    readonly property color glassBorder: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color glassSheen: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.45)
    readonly property color oscFill: "#94252527"
    readonly property color oscBorder: Qt.rgba(1, 1, 1, 0.18)
    readonly property color oscText: "#ffffff"
    readonly property color oscTextDim: Qt.rgba(1, 1, 1, 0.62)
    readonly property color oscHover: Qt.rgba(1, 1, 1, 0.16)
    readonly property color oscPressed: Qt.rgba(1, 1, 1, 0.28)

    // Type.
    readonly property string fontFamily: "Inter"
    readonly property string monoFamily: "DejaVu Sans Mono"

    // Metrics.
    readonly property int radiusSm: 6
    readonly property int radius: 8
    readonly property int radiusLg: 12
    readonly property int radiusXl: 16
    readonly property int titlebarHeight: 40
    readonly property int sidebarWidth: 344
    readonly property int inspectorWidth: 384
    readonly property int settingsSidebarWidth: 248
    readonly property int motionFast: 110
    readonly property int motion: 180

    // The theme actually in effect (for images and overlays).
    function pick(darkColor, lightColor) {
        return dark ? darkColor : lightColor
    }

    // "1:23" or "1:02:03".
    function time(seconds) {
        if (!isFinite(seconds) || seconds < 0)
            seconds = 0
        const total = Math.floor(seconds + 0.000001)
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        const pad = n => (n < 10 ? "0" + n : "" + n)
        if (h > 0)
            return h + ":" + pad(m) + ":" + pad(s)
        return m + ":" + pad(s)
    }

    // "00:00:02.320", as the inspector's time fields show.
    function timecode(seconds) {
        if (!isFinite(seconds) || seconds < 0)
            seconds = 0
        const ms = Math.floor((seconds % 1) * 1000)
        const whole = Math.floor(seconds)
        const h = Math.floor(whole / 3600)
        const m = Math.floor((whole % 3600) / 60)
        const s = whole % 60
        const pad = (n, w) => ("" + n).padStart(w, "0")
        return pad(h, 2) + ":" + pad(m, 2) + ":" + pad(s, 2) + "." + pad(ms, 3)
    }

    // "1.5×", "2×" for speeds.
    function speed(value) {
        const rounded = Math.round(value * 100) / 100
        return (Number.isInteger(rounded) ? rounded.toString() : rounded.toFixed(2).replace(/0$/, "")) + "×"
    }

    // "1.2 GB", "640 MB" for sizes.
    function bytes(value) {
        if (!isFinite(value) || value <= 0)
            return "—"
        const units = ["B", "KB", "MB", "GB", "TB"]
        let n = value
        let i = 0
        while (n >= 1024 && i < units.length - 1) {
            n /= 1024
            i++
        }
        return (n >= 100 ? Math.round(n) : Math.round(n * 10) / 10) + " " + units[i]
    }

    // "Today, 14:32" for history entries.
    function dayTime(ms) {
        if (!ms)
            return "—"
        const d = new Date(ms)
        const now = new Date()
        const sameDay = d.getFullYear() === now.getFullYear() && d.getMonth() === now.getMonth() && d.getDate() === now.getDate()
        const pad = n => (n < 10 ? "0" + n : "" + n)
        const time = pad(d.getHours()) + ":" + pad(d.getMinutes())
        if (sameDay)
            return "Today, " + time
        const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return d.getDate() + " " + months[d.getMonth()] + " " + d.getFullYear() + ", " + time
    }
}
