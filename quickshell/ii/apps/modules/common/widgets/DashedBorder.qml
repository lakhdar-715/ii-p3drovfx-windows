import QtQuick
import qs.modules.common
import qs.modules.common.functions

Canvas {
    id: root
    property color color: "#ffffff"
    property int dashLength: 6
    property int gapLength: 4
    property real borderWidth: 1
    property real radius: 0

    onDashLengthChanged: requestPaint()
    onGapLengthChanged: requestPaint()
    onRadiusChanged: requestPaint()
    onColorChanged: requestPaint()
    onBorderWidthChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        ctx.save();
        ctx.strokeStyle = root.color;
        ctx.lineWidth = root.borderWidth;
        if (root.gapLength > 0) {
            ctx.setLineDash([root.dashLength, root.gapLength]);
        }
        var half = root.borderWidth / 2;
        var w = Math.max(0, width - root.borderWidth);
        var h = Math.max(0, height - root.borderWidth);
        var r = Math.max(0, Math.min(root.radius, w / 2, h / 2));
        if (r > 0) {
            ctx.beginPath();
            ctx.moveTo(half + r, half);
            ctx.lineTo(half + w - r, half);
            ctx.arcTo(half + w, half, half + w, half + r, r);
            ctx.lineTo(half + w, half + h - r);
            ctx.arcTo(half + w, half + h, half + w - r, half + h, r);
            ctx.lineTo(half + r, half + h);
            ctx.arcTo(half, half + h, half, half + h - r, r);
            ctx.lineTo(half, half + r);
            ctx.arcTo(half, half, half + r, half, r);
            ctx.closePath();
            ctx.stroke();
        } else {
            ctx.strokeRect(half, half, w, h);
        }
        ctx.restore();
    }
}
