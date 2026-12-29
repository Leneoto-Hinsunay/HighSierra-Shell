import QtQuick
import "../../styles"

// Small monochrome status glyphs (Wi-Fi, speaker, battery) drawn with Canvas, so they
// need no icon theme and follow the text colour.
Canvas {
    id: root

    property string kind: "wifi"        // "wifi", "volume", "battery", "notifications" or "mark"
    property color color: MenuTheme.barTextColor
    property int bars: 3                // wifi and volume: lit segments, 0-3
    property bool muted: false          // volume
    property real charge: 1             // battery: 0-1
    property bool charging: false       // battery
    property bool low: false            // battery: show the level in red

    implicitWidth: kind === "battery" ? 25 : 16
    implicitHeight: 12
    width: implicitWidth
    height: implicitHeight

    onKindChanged: requestPaint()
    onColorChanged: requestPaint()
    onBarsChanged: requestPaint()
    onMutedChanged: requestPaint()
    onChargeChanged: requestPaint()
    onChargingChanged: requestPaint()
    onLowChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function dim(c) {
        return Qt.rgba(c.r, c.g, c.b, c.a * 0.28);
    }

    function paintWifi(ctx) {
        const cx = width / 2;
        const cy = height - 1.5;
        ctx.lineWidth = 1.7;
        ctx.lineCap = "round";
        for (let i = 0; i < 3; ++i) {
            ctx.beginPath();
            ctx.arc(cx, cy, 3.6 + i * 3.1, Math.PI * 1.25, Math.PI * 1.75, false);
            ctx.strokeStyle = i < bars ? color : dim(color);
            ctx.stroke();
        }
        ctx.beginPath();
        ctx.arc(cx, cy, 1.3, 0, Math.PI * 2, false);
        ctx.fillStyle = bars >= 1 ? color : dim(color);
        ctx.fill();
    }

    function paintVolume(ctx) {
        ctx.beginPath();
        ctx.moveTo(1, 4);
        ctx.lineTo(4, 4);
        ctx.lineTo(8, 1);
        ctx.lineTo(8, 11);
        ctx.lineTo(4, 8);
        ctx.lineTo(1, 8);
        ctx.closePath();
        ctx.fillStyle = color;
        ctx.fill();

        ctx.lineWidth = 1.5;
        ctx.lineCap = "round";
        if (muted) {
            ctx.strokeStyle = color;
            ctx.beginPath();
            ctx.moveTo(10.5, 3.5);
            ctx.lineTo(15, 8.5);
            ctx.moveTo(15, 3.5);
            ctx.lineTo(10.5, 8.5);
            ctx.stroke();
            return;
        }
        for (let i = 0; i < 3; ++i) {
            ctx.beginPath();
            ctx.arc(8, 6, 3 + i * 2.5, -Math.PI / 4, Math.PI / 4, false);
            ctx.strokeStyle = i < bars ? color : dim(color);
            ctx.stroke();
        }
    }

    // The project's own mark: two overlapping mountain peaks. The system menu now shows the
    // Hyprland logo instead (HyprlandMark.qml); this one is kept for anyone who wants it back.
    function paintMark(ctx) {
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.moveTo(1, 11);
        ctx.lineTo(6, 1.5);
        ctx.lineTo(11, 11);
        ctx.closePath();
        ctx.fill();
        ctx.fillStyle = Qt.rgba(color.r, color.g, color.b, color.a * 0.6);
        ctx.beginPath();
        ctx.moveTo(7, 11);
        ctx.lineTo(11, 4.5);
        ctx.lineTo(15, 11);
        ctx.closePath();
        ctx.fill();
    }

    // Notification Center: a list (three rows, each with a bullet), dimmed under Do Not Disturb.
    function paintNotifications(ctx) {
        ctx.fillStyle = muted ? dim(color) : color;
        ctx.strokeStyle = muted ? dim(color) : color;
        ctx.lineWidth = 1.6;
        ctx.lineCap = "round";
        for (let i = 0; i < 3; ++i) {
            const y = 2.5 + i * 3.5;
            ctx.beginPath();
            ctx.arc(2, y, 1, 0, Math.PI * 2, false);
            ctx.fill();
            ctx.beginPath();
            ctx.moveTo(5.5, y);
            ctx.lineTo(14, y);
            ctx.stroke();
        }
    }

    function paintBattery(ctx) {
        const bodyW = width - 3;
        ctx.lineWidth = 1;
        ctx.strokeStyle = Qt.rgba(color.r, color.g, color.b, color.a * 0.75);
        ctx.beginPath();
        ctx.roundedRect(0.5, 0.5, bodyW - 1, height - 1, 2.5, 2.5);
        ctx.stroke();

        // Terminal
        ctx.fillStyle = Qt.rgba(color.r, color.g, color.b, color.a * 0.75);
        ctx.fillRect(bodyW, 4, 2, height - 8);

        // Level
        const inner = bodyW - 4;
        const level = Math.max(0, Math.min(1, charge));
        const w = level > 0 ? Math.max(1.5, inner * level) : 0;
        ctx.fillStyle = low ? "#e5412d" : color;
        ctx.fillRect(2, 2, w, height - 4);

        if (charging) {
            ctx.beginPath();
            ctx.moveTo(bodyW / 2 + 1.5, 1);
            ctx.lineTo(bodyW / 2 - 3, 6.5);
            ctx.lineTo(bodyW / 2 - 0.2, 6.5);
            ctx.lineTo(bodyW / 2 - 1.5, 11);
            ctx.lineTo(bodyW / 2 + 3, 5.5);
            ctx.lineTo(bodyW / 2 + 0.2, 5.5);
            ctx.closePath();
            ctx.lineWidth = 1.2;
            ctx.strokeStyle = MenuTheme.barColor;
            ctx.stroke();
            ctx.fillStyle = color;
            ctx.fill();
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (kind === "wifi")
            paintWifi(ctx);
        else if (kind === "volume")
            paintVolume(ctx);
        else if (kind === "battery")
            paintBattery(ctx);
        else if (kind === "notifications")
            paintNotifications(ctx);
        else if (kind === "mark")
            paintMark(ctx);
    }
}
