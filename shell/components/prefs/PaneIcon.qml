import QtQuick

// The icon of a pane: the icon theme's picture (KDE Breeze) when `iconUrl` has one, else a
// rounded square in the pane's colour with a white drawing, painted with Canvas so it exists
// whatever the icon theme. The drawings are the project's own, in a 64 x 64 space.
Canvas {
    id: root

    property string glyph: "general"
    property color tint: "#8c97a8"
    // Image URL of the theme's icon ("" when the theme has none): it replaces the drawing.
    property string iconUrl: ""
    readonly property bool themed: themeImage.status === Image.Ready

    implicitWidth: 52
    implicitHeight: 52
    width: implicitWidth
    height: implicitHeight

    onGlyphChanged: requestPaint()
    onTintChanged: requestPaint()
    onThemedChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    Image {
        id: themeImage

        anchors.fill: parent
        visible: root.themed
        source: root.iconUrl
        sourceSize: Qt.size(128, 128)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
    }

    function roundRect(ctx, x, y, w, h, r) {
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.lineTo(x + w - r, y);
        ctx.arcTo(x + w, y, x + w, y + r, r);
        ctx.lineTo(x + w, y + h - r);
        ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
        ctx.lineTo(x + r, y + h);
        ctx.arcTo(x, y + h, x, y + h - r, r);
        ctx.lineTo(x, y + r);
        ctx.arcTo(x, y, x + r, y, r);
        ctx.closePath();
    }

    // The pictures. `ctx` is already scaled to 64 x 64, with white strokes and fills set.
    function draw(ctx, name) {
        const W = "#ffffff";
        ctx.lineWidth = 4;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        ctx.strokeStyle = W;
        ctx.fillStyle = W;
        switch (name) {
        case "general":
            roundRect(ctx, 14, 14, 36, 36, 5);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(22, 26); ctx.lineTo(42, 26);
            ctx.moveTo(22, 34); ctx.lineTo(42, 34);
            ctx.moveTo(22, 42); ctx.lineTo(34, 42);
            ctx.stroke();
            break;
        case "appearance":
            ctx.beginPath();
            ctx.arc(32, 32, 17, 0, Math.PI * 2, false);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(32, 32, 17, Math.PI / 2, Math.PI * 1.5, false);
            ctx.closePath();
            ctx.fill();
            break;
        case "desktop":
            roundRect(ctx, 11, 14, 42, 30, 4);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(15, 40); ctx.lineTo(26, 26); ctx.lineTo(33, 34); ctx.lineTo(38, 29); ctx.lineTo(49, 40);
            ctx.closePath();
            ctx.fill();
            ctx.beginPath();
            ctx.moveTo(24, 51); ctx.lineTo(40, 51);
            ctx.stroke();
            break;
        case "dock":
            roundRect(ctx, 10, 36, 44, 14, 5);
            ctx.stroke();
            for (let i = 0; i < 3; ++i) {
                roundRect(ctx, 16 + i * 13, 40, 8, 6, 2);
                ctx.fill();
            }
            ctx.beginPath();
            ctx.moveTo(18, 22); ctx.lineTo(46, 22);
            ctx.stroke();
            break;
        case "notifications":
            ctx.beginPath();
            ctx.moveTo(18, 40); ctx.lineTo(18, 30);
            ctx.arc(32, 30, 14, Math.PI, 0, false);
            ctx.lineTo(46, 40); ctx.lineTo(50, 44); ctx.lineTo(14, 44); ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(32, 50, 4, 0, Math.PI * 2, false);
            ctx.fill();
            break;
        case "displays":
            roundRect(ctx, 10, 13, 44, 29, 4);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(32, 42); ctx.lineTo(32, 50);
            ctx.moveTo(22, 51); ctx.lineTo(42, 51);
            ctx.stroke();
            break;
        case "keyboard":
            roundRect(ctx, 8, 18, 48, 28, 5);
            ctx.stroke();
            for (let r = 0; r < 2; ++r)
                for (let c = 0; c < 5; ++c) {
                    ctx.beginPath();
                    ctx.arc(17 + c * 7.5, 27 + r * 8, 1.6, 0, Math.PI * 2, false);
                    ctx.fill();
                }
            ctx.beginPath();
            ctx.moveTo(22, 40); ctx.lineTo(42, 40);
            ctx.stroke();
            break;
        case "mouse":
            roundRect(ctx, 20, 10, 24, 44, 12);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(32, 10); ctx.lineTo(32, 28);
            ctx.moveTo(20, 28); ctx.lineTo(44, 28);
            ctx.stroke();
            break;
        case "sound":
            ctx.beginPath();
            ctx.moveTo(12, 26); ctx.lineTo(22, 26); ctx.lineTo(34, 16); ctx.lineTo(34, 48); ctx.lineTo(22, 38); ctx.lineTo(12, 38);
            ctx.closePath();
            ctx.fill();
            ctx.lineWidth = 3.5;
            for (let i = 0; i < 2; ++i) {
                ctx.beginPath();
                ctx.arc(34, 32, 8 + i * 8, -Math.PI / 3.2, Math.PI / 3.2, false);
                ctx.stroke();
            }
            break;
        case "power":
            roundRect(ctx, 9, 21, 42, 22, 5);
            ctx.stroke();
            ctx.fillRect(53, 28, 4, 8);
            roundRect(ctx, 14, 26, 22, 12, 2);
            ctx.fill();
            break;
        case "network":
            ctx.beginPath();
            ctx.arc(32, 32, 19, 0, Math.PI * 2, false);
            ctx.stroke();
            ctx.lineWidth = 3;
            ctx.beginPath();
            ctx.ellipse(21, 13, 22, 38);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(13, 32); ctx.lineTo(51, 32);
            ctx.moveTo(16, 22); ctx.lineTo(48, 22);
            ctx.moveTo(16, 42); ctx.lineTo(48, 42);
            ctx.stroke();
            break;
        case "datetime":
            ctx.beginPath();
            ctx.arc(32, 32, 20, 0, Math.PI * 2, false);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(32, 18); ctx.lineTo(32, 32); ctx.lineTo(42, 38);
            ctx.stroke();
            break;
        default:
            ctx.beginPath();
            ctx.arc(32, 32, 14, 0, Math.PI * 2, false);
            ctx.stroke();
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (themed)
            return;
        ctx.save();
        ctx.scale(width / 64, height / 64);
        const gradient = ctx.createLinearGradient(0, 0, 0, 64);
        gradient.addColorStop(0, Qt.lighter(tint, 1.18));
        gradient.addColorStop(1, Qt.darker(tint, 1.12));
        ctx.fillStyle = gradient;
        roundRect(ctx, 1, 1, 62, 62, 14);
        ctx.fill();
        ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.25);
        ctx.lineWidth = 1;
        ctx.stroke();
        draw(ctx, glyph);
        ctx.restore();
    }
}
