import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Canvas { // High-performance silky-smooth radial wave visualizer
    id: root
    property list<var> points: []
    property list<var> renderedPoints: []
    property list<var> smoothPoints: []
    property real maxVisualizerValue: 800
    property int smoothing: 2
    property bool live: true
    property color color: Appearance.m3colors.m3primary
    property real waveOpacity: 0.20
    property real waveBlur: 0
    property real barThickness: 10
    property bool squircle: false
    property bool squircleInward: false
    property real squirclePower: 4.0
    property real innerRadiusRatio: 0.72
    property real outwardScale: 0.26

    // Frame animation loop for organic LERP interpolation
    FrameAnimation {
        // A hidden canvas still repaints on the CPU: never animate one nobody sees.
        running: root.live && root.visible && root.points.length > 0
        onTriggered: {
            var n = root.points.length;
            if (n === 0) return;
            if (root.renderedPoints.length !== n) {
                root.renderedPoints = root.points.slice();
            } else {
                var lerpSpeed = 0.20;
                var arr = root.renderedPoints.slice();
                for (var i = 0; i < n; i++) {
                    var target = root.live ? (root.points[i] || 0) : 0;
                    arr[i] += (target - arr[i]) * lerpSpeed;
                }
                root.renderedPoints = arr;
            }
            root.requestPaint();
        }
    }

    anchors.fill: parent
    renderTarget: Canvas.Image

    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        var points = root.renderedPoints;
        var maxVal = root.maxVisualizerValue || 1;
        var w = width;
        var h = height;
        var n = points.length;
        if (n < 3) return;

        var cx = w / 2;
        var cy = h / 2;
        var maxRadius = Math.min(w, h) / 2;
        var inwardOffset = maxRadius * 0.8;

        var smoothWindow = root.smoothing; 
        root.smoothPoints = [];
        for (var i = 0; i < n; ++i) {
            var sum = 0, count = 0;
            for (var j = -smoothWindow; j <= smoothWindow; ++j) {
                var idx = Math.max(0, Math.min(n - 1, i + j));
                sum += points[idx];
                count++;
            }
            root.smoothPoints.push(sum / count);
        }
        if (!root.live) root.smoothPoints.fill(0); 
        
        var plotPoints = root.smoothPoints.slice();
        plotPoints.push(root.smoothPoints[0]);
        var visualN = plotPoints.length;

        if (root.squircle) {
            // Superellipse (rounded-square / squircle) wrapping tightly around album art
            var p = root.squirclePower || 4.0;
            var baseR = maxRadius * root.innerRadiusRatio;
            var maxOut = maxRadius * root.outwardScale;
            var samples = Math.max(96, visualN * 3);

            function squirclePoint(theta, r) {
                var ct = Math.cos(theta);
                var st = Math.sin(theta);
                var denom = Math.pow(Math.pow(Math.abs(ct), p) + Math.pow(Math.abs(st), p), 1.0 / p);
                var scale = denom > 0.0001 ? r / denom : r;
                return { x: cx + ct * scale, y: cy + st * scale };
            }

            // Mirror spectrum around the loop so start and end meet seamlessly (zero step/seam)
            function sampleAmplitude(t) {
                var mirroredT = t <= 0.5 ? (t * 2.0) : ((1.0 - t) * 2.0);
                var pos = mirroredT * (n - 1);
                var i0 = Math.max(0, Math.min(n - 1, Math.floor(pos)));
                var i1 = Math.max(0, Math.min(n - 1, i0 + 1));
                var frac = pos - Math.floor(pos);
                return (root.smoothPoints[i0] * (1 - frac) + root.smoothPoints[i1] * frac) / maxVal;
            }

            if (root.squircleInward) {
                var outerR = maxRadius * 0.995;
                var maxIn = maxRadius * root.outwardScale;

                // Outer edge (exact album-art squircle border)
                ctx.beginPath();
                for (var s = 0; s <= samples; s++) {
                    var t = s / samples;
                    var angle = t * Math.PI * 2 - Math.PI / 2;
                    var pt = squirclePoint(angle, outerR);
                    if (s === 0) ctx.moveTo(pt.x, pt.y);
                    else ctx.lineTo(pt.x, pt.y);
                }
                ctx.closePath();

                // Inner pulsing wave edge (wound backward to carve the center hollow)
                for (var s2 = samples; s2 >= 0; s2--) {
                    var t2 = s2 / samples;
                    var angle2 = t2 * Math.PI * 2 - Math.PI / 2;
                    var norm2 = Math.max(0.03, Math.min(1.0, sampleAmplitude(t2)));
                    var pt2 = squirclePoint(angle2, outerR - norm2 * maxIn);
                    if (s2 === samples) ctx.moveTo(pt2.x, pt2.y);
                    else ctx.lineTo(pt2.x, pt2.y);
                }
                ctx.closePath();

                ctx.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, Math.max(0.35, root.waveOpacity));
                ctx.fill("evenodd");

                // Crisp inner wave stroke
                ctx.beginPath();
                for (var s3 = 0; s3 <= samples; s3++) {
                    var t3 = s3 / samples;
                    var angle3 = t3 * Math.PI * 2 - Math.PI / 2;
                    var norm3 = Math.max(0.03, Math.min(1.0, sampleAmplitude(t3)));
                    var pt3 = squirclePoint(angle3, outerR - norm3 * maxIn);
                    if (s3 === 0) ctx.moveTo(pt3.x, pt3.y);
                    else ctx.lineTo(pt3.x, pt3.y);
                }
                ctx.closePath();
                ctx.lineWidth = 2.5;
                ctx.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, 0.90);
                ctx.stroke();
                return;
            }

            ctx.beginPath();
            for (var s = 0; s <= samples; s++) {
                var t = s / samples;
                var angle = t * Math.PI * 2 - Math.PI / 2;
                var norm = Math.max(0.03, Math.min(1.0, sampleAmplitude(t)));
                var pt = squirclePoint(angle, baseR + norm * maxOut);
                if (s === 0) ctx.moveTo(pt.x, pt.y);
                else ctx.lineTo(pt.x, pt.y);
            }
            ctx.closePath();

            // Soft glowing fill radiating outward from the squircle silhouette
            ctx.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, Math.max(0.32, root.waveOpacity));
            ctx.fill();

            ctx.lineWidth = 2.5;
            ctx.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, 0.85);
            ctx.stroke();
            return;
        }

        ctx.beginPath();

        for (var i = visualN - 1; i >= 0; --i) {
            var normalized = plotPoints[i] / maxVal;
            var angle = (i / (visualN - 1)) * Math.PI * 2 - Math.PI / 2; 

            var currentRadius = maxRadius - (normalized * inwardOffset);
            if (currentRadius < (maxRadius - inwardOffset)) {
                currentRadius = (maxRadius - inwardOffset);
            }
            
            var x = cx + Math.cos(angle) * currentRadius;
            var y = cy + Math.sin(angle) * currentRadius;
            
            if (i === visualN - 1)
                ctx.moveTo(x, y);
            else
                ctx.lineTo(x, y);
        }
        
        ctx.lineTo(cx + maxRadius * Math.cos(Math.PI * 2 * (visualN-1) / (visualN-1) - Math.PI / 2), 
                   cy + maxRadius * Math.sin(Math.PI * 2 * (visualN-1) / (visualN-1) - Math.PI / 2)); 

        for (var i = 0; i < visualN; ++i) {
             var angle = (i / (visualN - 1)) * Math.PI * 2 - Math.PI / 2;
             var x = cx + Math.cos(angle) * maxRadius;
             var y = cy + Math.sin(angle) * maxRadius;
             ctx.lineTo(x, y);
        }

        ctx.closePath(); 
        ctx.fillStyle = Qt.rgba(
            root.color.r,
            root.color.g,
            root.color.b,
            root.waveOpacity
        );
        ctx.fill();
    }

    layer.enabled: false
}