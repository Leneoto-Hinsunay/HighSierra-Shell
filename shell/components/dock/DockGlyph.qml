import QtQuick

// The Trash can, drawn with Canvas (the Dock needs it whatever the icon theme).
Item {
    id: root

    property bool full: false

    // For tests: the Canvas becomes available a moment after creation.
    readonly property bool available: canvas.available

    function requestPaint() {
        canvas.requestPaint();
    }

    onFullChanged: canvas.requestPaint()

    // The Canvas paints once into a fixed 160x160 bitmap and is scaled to this item's size
    // (a Canvas does not scale itself), so magnifying the Dock never repaints it.
    Canvas {
        id: canvas

        width: 160
        height: 160
        scale: root.width / 160
        transformOrigin: Item.TopLeft
        smooth: true

        function bin(ctx) {
            // Body: a slightly tapered wire bin.
            const grad = ctx.createLinearGradient(0, 40, 160, 40);
            grad.addColorStop(0, "#b9bec5");
            grad.addColorStop(0.5, "#e4e7ea");
            grad.addColorStop(1, "#a9aeb6");
            ctx.beginPath();
            ctx.moveTo(30, 46);
            ctx.lineTo(130, 46);
            ctx.lineTo(120, 146);
            ctx.quadraticCurveTo(80, 156, 40, 146);
            ctx.closePath();
            ctx.fillStyle = grad;
            ctx.fill();
            ctx.lineWidth = 3;
            ctx.strokeStyle = "rgba(0,0,0,0.38)";
            ctx.stroke();

            // Mesh.
            ctx.lineWidth = 2;
            ctx.strokeStyle = "rgba(0,0,0,0.20)";
            for (let i = 1; i <= 4; ++i) {
                ctx.beginPath();
                ctx.moveTo(30 + i * 20, 52);
                ctx.lineTo(40 + i * 16, 148);
                ctx.stroke();
            }
            for (let j = 0; j < 4; ++j) {
                const y = 72 + j * 22;
                ctx.beginPath();
                ctx.moveTo(34 + j * 2, y);
                ctx.lineTo(126 - j * 2, y);
                ctx.stroke();
            }

            // Rim.
            ctx.beginPath();
            ctx.ellipse(24, 36, 112, 22);
            ctx.fillStyle = "#d4d8dd";
            ctx.fill();
            ctx.lineWidth = 3;
            ctx.strokeStyle = "rgba(0,0,0,0.38)";
            ctx.stroke();
            ctx.beginPath();
            ctx.ellipse(34, 40, 92, 12);
            ctx.fillStyle = root.full ? "#8c9096" : "#6f747b";
            ctx.fill();
        }

        function paper(ctx) {
            // Crumpled paper sticking out of a full bin.
            ctx.fillStyle = "#ffffff";
            ctx.strokeStyle = "rgba(0,0,0,0.3)";
            ctx.lineWidth = 2;
            const sheets = [[[44, 40], [58, 8], [78, 34]], [[70, 40], [92, 4], [112, 38]], [[92, 40], [118, 18], [124, 42]]];
            sheets.forEach(points => {
                ctx.beginPath();
                ctx.moveTo(points[0][0], points[0][1]);
                ctx.lineTo(points[1][0], points[1][1]);
                ctx.lineTo(points[2][0], points[2][1]);
                ctx.closePath();
                ctx.fill();
                ctx.stroke();
            });
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (root.full)
                paper(ctx);
            bin(ctx);
        }
    }
}
