import QtQuick

// The Launchpad's Dock icon, drawn with Canvas so it exists whatever the icon theme:
// a silver rounded square with a rocket.
Item {
    id: root

    // For tests: the Canvas becomes available a moment after creation.
    readonly property bool available: canvas.available

    function requestPaint() {
        canvas.requestPaint();
    }

    // Painted once into a fixed 160x160 bitmap and scaled (see DockGlyph).
    Canvas {
        id: canvas

        width: 160
        height: 160
        scale: root.width / 160
        transformOrigin: Item.TopLeft
        smooth: true

        function roundedSquare(ctx) {
            const r = 36;
            ctx.beginPath();
            ctx.moveTo(r, 4);
            ctx.lineTo(160 - r, 4);
            ctx.quadraticCurveTo(156, 4, 156, r);
            ctx.lineTo(156, 160 - r);
            ctx.quadraticCurveTo(156, 156, 160 - r, 156);
            ctx.lineTo(r, 156);
            ctx.quadraticCurveTo(4, 156, 4, 160 - r);
            ctx.lineTo(4, r);
            ctx.quadraticCurveTo(4, 4, r, 4);
            ctx.closePath();
        }

        function rocket(ctx) {
            ctx.save();
            ctx.translate(80, 80);
            ctx.rotate(Math.PI / 4);

            // Flame.
            ctx.beginPath();
            ctx.moveTo(-9, 38);
            ctx.quadraticCurveTo(0, 74, 9, 38);
            ctx.closePath();
            ctx.fillStyle = "#f5a53a";
            ctx.fill();

            // Fins.
            ctx.fillStyle = "#6f7f94";
            ctx.beginPath();
            ctx.moveTo(-15, 8);
            ctx.lineTo(-36, 40);
            ctx.lineTo(-14, 36);
            ctx.closePath();
            ctx.fill();
            ctx.beginPath();
            ctx.moveTo(15, 8);
            ctx.lineTo(36, 40);
            ctx.lineTo(14, 36);
            ctx.closePath();
            ctx.fill();

            // Body.
            const body = ctx.createLinearGradient(-16, 0, 16, 0);
            body.addColorStop(0, "#c9d2de");
            body.addColorStop(0.5, "#f4f6f9");
            body.addColorStop(1, "#aab5c4");
            ctx.beginPath();
            ctx.moveTo(0, -52);
            ctx.quadraticCurveTo(22, -24, 16, 38);
            ctx.lineTo(-16, 38);
            ctx.quadraticCurveTo(-22, -24, 0, -52);
            ctx.closePath();
            ctx.fillStyle = body;
            ctx.fill();
            ctx.lineWidth = 2.5;
            ctx.strokeStyle = "rgba(40,52,70,0.55)";
            ctx.stroke();

            // Window.
            ctx.beginPath();
            ctx.arc(0, -14, 9, 0, 2 * Math.PI);
            ctx.fillStyle = "#4a8fd6";
            ctx.fill();
            ctx.stroke();
            ctx.restore();
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            roundedSquare(ctx);
            const face = ctx.createLinearGradient(0, 4, 0, 156);
            face.addColorStop(0, "#e9edf2");
            face.addColorStop(1, "#aeb6c2");
            ctx.fillStyle = face;
            ctx.fill();
            ctx.lineWidth = 3;
            ctx.strokeStyle = "rgba(0,0,0,0.35)";
            ctx.stroke();
            rocket(ctx);
        }
    }
}
