pragma Singleton

import QtQuick
import Quickshell

// Single source of truth for every colour, size and easing in the shell.
// Edit this file and the bar restyles itself immediately - no rebuild.
Singleton {
    id: root

    // ---- palette -----------------------------------------------------
    // Low-key dark neutral with a single soft-blue accent. Nothing
    // saturated enough to pull the eye away from the actual work.
    readonly property color base: "#0d0e13"
    readonly property color panel: "#14161f"
    readonly property color panelHi: "#1b1e2a"
    readonly property color border: "#252939"

    readonly property color text: "#c8ccd8"
    readonly property color textDim: "#7d8296"
    readonly property color textFaint: "#565b6e"

    // Azure rather than a blue with the channel maxed out - pushing blue to
    // 255 against a mid green is what reads as violet.
    readonly property color accent: "#3aa9f2"
    readonly property color good: "#9ece6a"
    readonly property color warn: "#e0af68"
    readonly property color crit: "#f7768e"

    // Bar sits on top of whatever is behind it, so it needs alpha rather
    // than a flat colour.
    readonly property color barBg: Qt.rgba(0.051, 0.055, 0.075, 0.86)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.07)
    readonly property color press: Qt.rgba(1, 1, 1, 0.12)
    readonly property color popupBg: Qt.rgba(0.055, 0.060, 0.082, 0.995)

    // ---- metrics -----------------------------------------------------
    readonly property int barHeight: 36
    readonly property int radius: 9
    readonly property int radiusLg: 14
    readonly property int gap: 4
    readonly property int padding: 9

    readonly property int popupWidth: 340
    readonly property int popupMargin: 8

    // ---- type --------------------------------------------------------
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 14
    readonly property int fontSizeSm: 12
    readonly property int fontSizeLg: 17

    // ---- motion ------------------------------------------------------
    // Short and un-bouncy. Animation should be felt, not watched.
    readonly property int animFast: 110
    readonly property int animNormal: 180
    // Half-cycle of the low-battery pulse.
    readonly property int animPulse: 900
}
