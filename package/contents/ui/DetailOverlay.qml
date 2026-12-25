import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Rectangle {
    id: overlay

    required property var detail
    required property rect detailFrom
    required property real detailFromRadius
    required property real u
    required property bool ownBg
    required property color panelColor
    required property bool panelShadow
    required property real cornerRadius
    required property bool animations
    required property color loColor
    required property color hiColor
    required property real fullWidth
    required property real fullHeight
    required property bool wide
    required property var pxFn
    required property var lumFn
    required property var cssFn

    signal closeRequested()

    z: 50
    readonly property bool open: detail !== null
    readonly property color bg: ownBg ? panelColor : Kirigami.Theme.backgroundColor
    readonly property color ofg: lumFn(bg) > 0.5 ? "#1a1b26" : "#f4f6fb"
    function ofgA(a) { return Qt.rgba(ofg.r, ofg.g, ofg.b, a) }

    // Morph: grows out of the tapped tile into the full panel, and shrinks back into it on close.
    readonly property real m: ownBg && panelShadow ? Kirigami.Units.smallSpacing * 2 : 0
    readonly property rect tgt: Qt.rect(m, m, fullWidth - 2 * m, fullHeight - 2 * m)
    readonly property rect src: detailFrom.width > 0 ? detailFrom
                                : Qt.rect(fullWidth * 0.3, fullHeight * 0.3, fullWidth * 0.4, fullHeight * 0.4)
    readonly property real endRadius: ownBg ? cornerRadius : u * 0.6
    property real t: open ? 1 : 0
    Behavior on t {
        enabled: overlay.animations
        NumberAnimation { duration: 420; easing.type: Easing.OutQuint }
    }
    function mix(a, b) { return a + (b - a) * t }

    x: mix(src.x, tgt.x)
    y: mix(src.y, tgt.y)
    width: mix(src.width, tgt.width)
    height: mix(src.height, tgt.height)
    radius: mix(detailFromRadius, endRadius)
    clip: true
    visible: t > 0.001
    color: Qt.rgba(bg.r, bg.g, bg.b, mix(0.55, 0.94))
    border.width: 1
    border.color: ofgA(mix(0.25, 0.12))

    // keep the last content while fading out
    property var d: null
    onDetailChanged: {
        if (detail) {
            d = detail
            chart.hoverIndex = -1
        }
    }
    onOpenChanged: if (open) { d = detail; chart.hoverIndex = -1; chart.requestPaint(); forceActiveFocus() }
    onDChanged: chart.requestPaint()
    Keys.onEscapePressed: overlay.closeRequested()

    // swallow clicks so tiles underneath are not hit
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: function (w) { w.accepted = true } }

    ColumnLayout {
        x: overlay.tgt.x - overlay.x + overlay.u * 0.9
        y: overlay.tgt.y - overlay.y + overlay.u * 0.9
        width: overlay.tgt.width - overlay.u * 1.8
        height: overlay.tgt.height - overlay.u * 1.8
        spacing: overlay.u * 0.45
        opacity: Math.max(0, (overlay.t - 0.4) / 0.6)
        transform: Translate { y: (1 - overlay.t) * overlay.u * 0.8 }

        RowLayout {
            Layout.fillWidth: true
            spacing: overlay.u * 0.5
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: overlay.d ? overlay.d.title : ""
                    color: overlay.ofg
                    font.pixelSize: overlay.pxFn(0.75)
                    font.weight: Font.DemiBold
                }
                PlasmaComponents.Label {
                    text: overlay.d ? overlay.d.value : ""
                    color: overlay.d && overlay.d.color !== undefined ? overlay.d.color : overlay.ofg
                    font.pixelSize: overlay.pxFn(1.6)
                    font.weight: Font.Light
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: overlay.pxFn(0.8)
                    Layout.fillWidth: true
                }
            }
            Rectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: overlay.pxFn(1.5)
                implicitHeight: implicitWidth
                radius: width / 2
                color: overlay.ofgA(closeHover.hovered || activeFocus ? 0.16 : 0.08)
                Behavior on color { enabled: overlay.animations; ColorAnimation { duration: 150 } }
                activeFocusOnTab: overlay.open
                Accessible.role: Accessible.Button
                Accessible.name: i18n("Close details")
                Keys.onReturnPressed: overlay.closeRequested()
                Keys.onSpacePressed: overlay.closeRequested()
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: overlay.pxFn(0.85)
                    height: width
                    source: "window-close"
                    color: overlay.ofg
                    isMask: true
                }
                HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: overlay.closeRequested() }
            }
        }

        PlasmaComponents.Label {
            visible: text !== ""
            text: overlay.d ? overlay.d.summary : ""
            color: overlay.ofg
            font.pixelSize: overlay.pxFn(0.68)
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        // 24 h interactive chart
        Canvas {
            id: chart
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: overlay.u * 3
            property real reveal: 1
            property int hoverIndex: -1
            readonly property bool hasData: {
                var D = overlay.d
                if (!D || !D.chart || D.chart.v.length < 2) return false
                for (var i = 0; i < D.chart.v.length; i++) {
                    if (D.chart.v[i] !== null && D.chart.v[i] !== undefined) return true
                }
                return false
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onRevealChanged: requestPaint()
            onHoverIndexChanged: requestPaint()
            Connections {
                target: overlay
                function onOpenChanged() {
                    if (overlay.open && overlay.animations) { chart.reveal = 0; revealAnim.restart() }
                }
            }
            SequentialAnimation {
                id: revealAnim
                PauseAnimation { duration: 260 }
                NumberAnimation { target: chart; property: "reveal"; from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic }
            }

            PlasmaComponents.Label {
                visible: !chart.hasData
                anchors.centerIn: parent
                text: i18n("No chart data available")
                color: overlay.ofgA(0.55)
                font.pixelSize: overlay.pxFn(0.68)
            }

            HoverHandler {
                id: chartHover
                onPointChanged: {
                    if (!chart.hasData) { chart.hoverIndex = -1; return }
                    var D = overlay.d
                    var fs = overlay.pxFn(0.55)
                    var left = fs * 3.2, right = overlay.u * 0.3
                    if (D.bars) {
                        var bw = Math.max(2, (chart.width - left - right) / D.chart.v.length * 0.6)
                        left += bw / 2
                        right += bw / 2
                    }
                    var W = chart.width - left - right
                    if (W <= 0) { chart.hoverIndex = -1; return }
                    var x = point.position.x
                    if (x < left - 8 || x > left + W + 8) { chart.hoverIndex = -1; return }
                    var idx = Math.round((x - left) / W * (D.chart.v.length - 1))
                    chart.hoverIndex = Math.max(0, Math.min(D.chart.v.length - 1, idx))
                }
                onHoveredChanged: if (!hovered) chart.hoverIndex = -1
            }

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var D = overlay.d
                if (!chart.hasData) return
                var v = D.chart.v, t = D.chart.t, v2 = D.chart2 ? D.chart2.v : null
                var lo = Infinity, hi = -Infinity, i
                function scan(a) { for (var k = 0; k < a.length; k++) if (a[k] !== null && a[k] !== undefined) { lo = Math.min(lo, a[k]); hi = Math.max(hi, a[k]) } }
                scan(v); if (v2) scan(v2)
                if (D.min !== undefined) lo = Math.min(lo, D.min)
                if (D.max !== undefined) hi = Math.max(hi, D.max)
                if (hi - lo < 1e-6) { hi += 1; lo -= 1 }
                var padY = (hi - lo) * 0.12
                if (D.min === undefined) lo -= padY
                if (D.max === undefined) hi += padY

                var fs = overlay.pxFn(0.55)
                var left = fs * 3.2, right = overlay.u * 0.3, top = fs * 0.8, bottom = fs * 1.8
                var bw = D.bars ? Math.max(2, (width - left - right) / v.length * 0.6) : 0
                if (D.bars) { left += bw / 2; right += bw / 2 }
                var W = width - left - right, H = height - top - bottom
                if (W <= 0 || H <= 0) return
                function X(k) { return left + W * k / (v.length - 1) }
                function Y(val) { return top + H * (1 - (val - lo) / (hi - lo)) }
                var col = D.color !== undefined ? D.color : overlay.loColor
                var last = Math.max(1, Math.round((v.length - 1) * chart.reveal))

                ctx.font = fs + "px \"" + Kirigami.Theme.defaultFont.family + "\""
                ctx.fillStyle = overlay.cssFn(overlay.ofg, 0.75)
                ctx.strokeStyle = overlay.cssFn(overlay.ofg, 0.1)
                ctx.lineWidth = 1
                for (i = 0; i <= 2; i++) {
                    var gv = lo + (hi - lo) * i / 2, gy = Y(gv)
                    ctx.beginPath(); ctx.moveTo(left - bw / 2, gy); ctx.lineTo(left + W + bw / 2, gy); ctx.stroke()
                    var lbl = Math.abs(hi - lo) < 10 ? gv.toFixed(1) : Math.round(gv).toString()
                    ctx.textAlign = "right"
                    ctx.fillText(lbl, left - bw / 2 - fs * 0.4, gy + fs * 0.35)
                }
                // x labels every 6h
                ctx.textAlign = "center"
                for (i = 0; i < t.length; i += 6) ctx.fillText(i === 0 && D.nowLabel !== false ? i18n("Now") : t[i] + "h", X(i), top + H + fs * 1.4)

                if (D.bars) {
                    ctx.fillStyle = overlay.cssFn(col, 0.85)
                    for (i = 0; i <= last; i++) {
                        if (v[i] === null || v[i] === undefined || v[i] <= 0) continue
                        ctx.fillRect(X(i) - bw / 2, Y(v[i]), bw, top + H - Y(v[i]))
                    }
                } else {
                    // area (skip null segments cleanly)
                    var g = ctx.createLinearGradient(0, top, 0, top + H)
                    g.addColorStop(0, overlay.cssFn(col, 0.35))
                    g.addColorStop(1, overlay.cssFn(col, 0.02))
                    ctx.fillStyle = g
                    var segStart = -1
                    for (i = 0; i <= last; i++) {
                        var valid = v[i] !== null && v[i] !== undefined
                        if (valid && segStart < 0) {
                            segStart = i
                            ctx.beginPath()
                            ctx.moveTo(X(i), top + H)
                            ctx.lineTo(X(i), Y(v[i]))
                        } else if (valid) {
                            ctx.lineTo(X(i), Y(v[i]))
                        }
                        if ((!valid || i === last) && segStart >= 0) {
                            var endIdx = valid ? i : i - 1
                            ctx.lineTo(X(endIdx), top + H)
                            ctx.closePath()
                            ctx.fill()
                            segStart = -1
                        }
                    }
                    // line
                    ctx.strokeStyle = overlay.cssFn(col, 1)
                    ctx.lineWidth = Math.max(2, overlay.u * 0.12)
                    ctx.lineJoin = "round"
                    ctx.beginPath()
                    var started = false
                    for (i = 0; i <= last; i++) {
                        if (v[i] === null || v[i] === undefined) { started = false; continue }
                        if (!started) { ctx.moveTo(X(i), Y(v[i])); started = true } else ctx.lineTo(X(i), Y(v[i]))
                    }
                    ctx.stroke()
                }
                // second series (gusts) dashed
                if (v2) {
                    ctx.strokeStyle = overlay.cssFn(overlay.hiColor, 0.9)
                    ctx.lineWidth = Math.max(1.5, overlay.u * 0.08)
                    ctx.setLineDash([4, 4])
                    ctx.beginPath()
                    var started2 = false
                    for (i = 0; i <= last; i++) {
                        if (v2[i] === null || v2[i] === undefined) { started2 = false; continue }
                        if (!started2) { ctx.moveTo(X(i), Y(v2[i])); started2 = true } else ctx.lineTo(X(i), Y(v2[i]))
                    }
                    ctx.stroke()
                    ctx.setLineDash([])
                }
                // now / highlight marker
                var markerIdx = D.highlightIndex !== undefined ? D.highlightIndex : 0
                if (markerIdx >= 0 && markerIdx < v.length && v[markerIdx] !== null && v[markerIdx] !== undefined) {
                    ctx.fillStyle = overlay.cssFn(col, 1)
                    ctx.beginPath(); ctx.arc(X(markerIdx), Y(v[markerIdx]), Math.max(3, overlay.u * 0.2), 0, Math.PI * 2); ctx.fill()
                }

                // interactive hover crosshair & readout
                var hiIdx = chart.hoverIndex
                if (hiIdx >= 0 && hiIdx <= last && v[hiIdx] !== null && v[hiIdx] !== undefined) {
                    var hx = X(hiIdx), hy = Y(v[hiIdx])
                    ctx.strokeStyle = overlay.cssFn(overlay.ofg, 0.35)
                    ctx.lineWidth = 1
                    ctx.beginPath(); ctx.moveTo(hx, top); ctx.lineTo(hx, top + H); ctx.stroke()

                    ctx.fillStyle = overlay.cssFn(col, 1)
                    ctx.beginPath(); ctx.arc(hx, hy, Math.max(4, overlay.u * 0.24), 0, Math.PI * 2); ctx.fill()
                    ctx.strokeStyle = overlay.cssFn(overlay.bg, 0.9)
                    ctx.lineWidth = 1.5
                    ctx.stroke()

                    if (v2 && v2[hiIdx] !== null && v2[hiIdx] !== undefined) {
                        ctx.fillStyle = overlay.cssFn(overlay.hiColor, 1)
                        ctx.beginPath(); ctx.arc(hx, Y(v2[hiIdx]), Math.max(3.5, overlay.u * 0.2), 0, Math.PI * 2); ctx.fill()
                    }

                    var dec = Math.abs(hi - lo) < 10 ? 1 : 0
                    var valTxt = Number(v[hiIdx]).toFixed(dec) + (D.unit || "")
                    if (v2 && v2[hiIdx] !== null && v2[hiIdx] !== undefined) {
                        valTxt += " / " + Number(v2[hiIdx]).toFixed(dec) + (D.unit || "")
                    }
                    var tip = t[hiIdx] + ":00 · " + valTxt
                    ctx.font = "600 " + fs + "px \"" + Kirigami.Theme.defaultFont.family + "\""
                    ctx.fillStyle = overlay.cssFn(overlay.ofg, 0.9)
                    ctx.textAlign = "right"
                    ctx.fillText(tip, left + W, top + fs * 0.2)
                }
            }
        }

        // legend for two-series charts
        RowLayout {
            visible: overlay.d !== null && overlay.d.legend !== undefined
            spacing: overlay.u * 0.8
            Repeater {
                model: overlay.d && overlay.d.legend ? overlay.d.legend : []
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    spacing: overlay.u * 0.25
                    Rectangle {
                        width: overlay.u * 0.7; height: Math.max(2, overlay.u * 0.12); radius: height / 2
                        color: index === 0 ? overlay.loColor : overlay.hiColor
                    }
                    PlasmaComponents.Label { text: modelData; color: overlay.ofg; font.pixelSize: overlay.pxFn(0.55) }
                }
            }
        }

        // extra facts
        GridLayout {
            Layout.fillWidth: true
            columns: overlay.wide ? 5 : 3
            rowSpacing: overlay.u * 0.25
            columnSpacing: overlay.u * 0.25
            Repeater {
                model: overlay.d ? overlay.d.info : []
                delegate: Rectangle {
                    id: infoCard
                    required property var modelData
                    required property int index
                    opacity: overlay.animations ? 0 : 1
                    transform: Translate { id: infoShift; y: overlay.animations ? overlay.u * 0.4 : 0 }
                    Component.onCompleted: if (overlay.animations) infoIn.start()
                    ParallelAnimation {
                        id: infoIn
                        SequentialAnimation {
                            PauseAnimation { duration: 300 + infoCard.index * 50 }
                            NumberAnimation { target: infoCard; property: "opacity"; to: 1; duration: 240 }
                        }
                        SequentialAnimation {
                            PauseAnimation { duration: 300 + infoCard.index * 50 }
                            NumberAnimation { target: infoShift; property: "y"; to: 0; duration: 320; easing.type: Easing.OutBack }
                        }
                    }
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    implicitHeight: infoInner.implicitHeight + overlay.u * 0.4
                    radius: overlay.u * 0.35
                    color: overlay.ofgA(0.07)
                    ColumnLayout {
                        id: infoInner
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: overlay.u * 0.4
                        anchors.rightMargin: overlay.u * 0.3
                        spacing: 0
                        PlasmaComponents.Label {
                            text: modelData[0]
                            color: overlay.ofg
                            font.pixelSize: overlay.pxFn(0.55)
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                        }
                        PlasmaComponents.Label {
                            text: modelData[1]
                            color: overlay.ofg
                            font.pixelSize: overlay.pxFn(0.7)
                            font.weight: Font.DemiBold
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: overlay.pxFn(0.45)
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                        }
                    }
                }
            }
        }
    }
}
