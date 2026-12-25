import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents

Item {
    id: arcBox

    required property var sun
    required property var moon
    required property bool showDaylight
    required property bool showMoon
    required property real u
    required property real arcExtra
    required property color fg
    required property color sub
    required property color hiColor
    required property color sunColor
    required property bool animations
    required property var pxFn

    Layout.fillWidth: true
    Layout.preferredHeight: boxH

    // the arc sits in the middle; times and moon fill the space on either side
    readonly property real sideW: u * 4.4
    readonly property real baseR: u * 4.2
    readonly property real pad: u * 0.6
    readonly property real maxR: width / 2 - sideW - pad * 0.5
    readonly property real r: Math.max(u, Math.min(maxR, baseR + arcExtra))
    readonly property real arcH: r + pad * 1.5
    readonly property real boxH: Math.max(arcH, leftInfo.implicitHeight + pad, rightInfo.implicitHeight + pad)
    readonly property real by: boxH - pad * 0.5
    readonly property int fsSmall: Math.max(pxFn(0.58), Math.round(r * 0.11))
    readonly property int fsBig: Math.max(pxFn(0.95), Math.round(r * 0.19))
    readonly property real ry: r
    readonly property real rx: r
    readonly property real cx: width / 2
    readonly property bool day: sun ? sun.day : true
    readonly property real target: sun ? sun.progress : 0
    property real shown: 0

    Behavior on shown {
        enabled: arcBox.animations
        NumberAnimation { duration: 1400; easing.type: Easing.OutCubic }
    }
    onTargetChanged: shown = target
    Component.onCompleted: shown = target
    onShownChanged: arcCanvas.requestPaint()
    onWidthChanged: arcCanvas.requestPaint()
    onHeightChanged: arcCanvas.requestPaint()
    onDayChanged: arcCanvas.requestPaint()
    onFgChanged: arcCanvas.requestPaint()

    function ptX(s) { return cx + rx * Math.cos(Math.PI * (1 - s)) }
    function ptY(s) { return by - ry * Math.sin(Math.PI * (1 - s)) }
    function css(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
               + Math.round(c.b * 255) + "," + a + ")"
    }

    Canvas {
        id: arcCanvas
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: arcBox.boxH
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var b = arcBox, steps = 72, i, s
            var c1 = b.day ? b.hiColor : Qt.rgba(0.478, 0.635, 0.969, 1)
            var c2 = b.day ? b.sunColor : Qt.rgba(0.733, 0.604, 0.969, 1)

            ctx.lineWidth = Math.max(1, b.u * 0.06)
            ctx.strokeStyle = b.css(b.fg, 0.25)
            ctx.beginPath()
            ctx.moveTo(b.cx - b.r - b.pad, b.by)
            ctx.lineTo(b.cx + b.r + b.pad, b.by)
            ctx.stroke()

            ctx.lineWidth = Math.max(1, b.u * 0.08)
            ctx.strokeStyle = b.css(b.fg, 0.3)
            for (i = 0; i < steps; i += 2) {
                ctx.beginPath()
                ctx.moveTo(b.ptX(i / steps), b.ptY(i / steps))
                ctx.lineTo(b.ptX((i + 1) / steps), b.ptY((i + 1) / steps))
                ctx.stroke()
            }

            if (b.shown <= 0.001) return
            var n = Math.max(2, Math.ceil(steps * b.shown))

            var fill = ctx.createLinearGradient(0, b.by - b.ry, 0, b.by)
            fill.addColorStop(0, b.css(c2, 0.28))
            fill.addColorStop(1, b.css(c1, 0.02))
            ctx.fillStyle = fill
            ctx.beginPath()
            ctx.moveTo(b.ptX(0), b.by)
            for (i = 0; i <= n; i++) {
                s = Math.min(b.shown, i / steps)
                ctx.lineTo(b.ptX(s), b.ptY(s))
            }
            ctx.lineTo(b.ptX(b.shown), b.by)
            ctx.closePath()
            ctx.fill()

            var stroke = ctx.createLinearGradient(b.cx - b.rx, 0, b.cx + b.rx, 0)
            stroke.addColorStop(0, b.css(c1, 1))
            stroke.addColorStop(1, b.css(c2, 1))
            ctx.strokeStyle = stroke
            ctx.lineWidth = Math.max(2, b.u * 0.14, b.r * 0.03)
            ctx.lineCap = "round"
            ctx.beginPath()
            ctx.moveTo(b.ptX(0), b.ptY(0))
            for (i = 1; i <= n; i++) {
                s = Math.min(b.shown, i / steps)
                ctx.lineTo(b.ptX(s), b.ptY(s))
            }
            ctx.stroke()
        }
    }

    // the sun (day) or the current moon phase (night) riding the arc
    Item {
        id: body
        width: Math.max(arcBox.u * 1.15, arcBox.r * 0.2)
        height: width
        x: arcBox.ptX(arcBox.shown) - width / 2
        y: arcBox.ptY(arcBox.shown) - height / 2

        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 1.9
            height: width
            radius: width / 2
            color: arcBox.day ? Qt.rgba(1, 0.78, 0.34, 0.22) : Qt.rgba(0.73, 0.6, 0.97, 0.2)
            SequentialAnimation on scale {
                running: arcBox.animations
                loops: Animation.Infinite
                NumberAnimation { from: 0.85; to: 1.15; duration: 1800; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.15; to: 0.85; duration: 1800; easing.type: Easing.InOutSine }
            }
        }
        Rectangle {
            visible: arcBox.day
            anchors.centerIn: parent
            width: parent.width * 0.72
            height: width
            radius: width / 2
            color: arcBox.sunColor
            border.width: Math.max(1, arcBox.u * 0.08)
            border.color: "#ffe3a3"
        }
        PlasmaComponents.Label {
            visible: !arcBox.day
            anchors.centerIn: parent
            text: arcBox.moon.emoji
            font.pixelSize: Math.round(parent.width * 0.85)
        }
    }

    // countdown inside the dome
    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        y: arcBox.by - arcBox.r * 0.62
        spacing: 0
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignHCenter
            text: arcBox.sun ? arcBox.sun.label : ""
            color: arcBox.sub
            font.pixelSize: Math.max(arcBox.pxFn(0.56), Math.round(arcBox.r * 0.1))
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignHCenter
            text: arcBox.sun ? arcBox.sun.left : ""
            color: arcBox.day ? arcBox.sunColor : "#bb9af7"
            font.pixelSize: Math.max(arcBox.pxFn(0.8), Math.round(arcBox.r * 0.16))
            font.weight: Font.DemiBold
        }
    }

    // left: where the arc starts (+ day/night length)
    ColumnLayout {
        id: leftInfo
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: arcBox.pad * 0.2
        width: arcBox.sideW
        spacing: arcBox.u * 0.05
        PlasmaComponents.Label {
            text: arcBox.day ? i18n("Sunrise") : i18n("Sunset")
            color: arcBox.sub
            font.pixelSize: arcBox.fsSmall
        }
        PlasmaComponents.Label {
            text: arcBox.sun ? arcBox.sun.from : ""
            color: arcBox.fg
            font.pixelSize: arcBox.fsBig
            font.weight: Font.DemiBold
        }
        PlasmaComponents.Label {
            visible: arcBox.showDaylight
            Layout.topMargin: arcBox.u * 0.25
            text: arcBox.sun ? arcBox.sun.span : ""
            color: arcBox.sub
            font.pixelSize: arcBox.fsSmall
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    // right: where the arc ends (+ moon phase)
    ColumnLayout {
        id: rightInfo
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: arcBox.pad * 0.2
        width: arcBox.sideW
        spacing: arcBox.u * 0.05
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignRight
            text: arcBox.day ? i18n("Sunset") : i18n("Sunrise")
            color: arcBox.sub
            font.pixelSize: arcBox.fsSmall
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignRight
            text: arcBox.sun ? arcBox.sun.to : ""
            color: arcBox.fg
            font.pixelSize: arcBox.fsBig
            font.weight: Font.DemiBold
        }
        PlasmaComponents.Label {
            visible: arcBox.showMoon
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: arcBox.u * 0.25
            text: arcBox.moon.emoji + " " + arcBox.moon.illum + "%"
            color: arcBox.fg
            font.pixelSize: arcBox.fsSmall
        }
        PlasmaComponents.Label {
            visible: arcBox.showMoon
            Layout.alignment: Qt.AlignRight
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: arcBox.moon.name
            color: arcBox.sub
            font.pixelSize: arcBox.fsSmall
            wrapMode: Text.WordWrap
        }
    }
}
