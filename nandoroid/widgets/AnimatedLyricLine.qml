import "../core"
import QtQuick

/**
 * Single-line Spotify-style animated lyric ticker.
 * Double-buffers outgoing and incoming lines so every lyric transition smoothly
 * glides upward with subtle scale and fade instead of abruptly swapping text.
 */
Item {
    id: root

    property string text: ""
    property color color: Appearance.m3colors.m3onSurface
    property string fontFamily: Appearance.font.family.main
    property int fontPixelSize: Appearance.font.pixelSize.small
    property int fontWeight: Font.DemiBold
    property int horizontalAlignment: Text.AlignLeft
    property int elide: Text.ElideRight
    property int textStyle: Text.Normal
    property color styleColor: "transparent"
    property bool animateChanges: true
    property int animationDuration: 320

    // Internal double-buffer state
    property int _activeSlot: 0
    property string _displayedText: ""
    property bool _initialized: false
    readonly property real _slideDist: Math.max(10, Math.round(metricsText.implicitHeight * 0.75))

    implicitWidth: Math.ceil(metricsText.implicitWidth) + 2
    implicitHeight: Math.max(1, Math.ceil(metricsText.implicitHeight) + Math.round(4 * Appearance.effectiveScale))
    clip: true

    // Invisible metrics probe keeps implicitWidth / implicitHeight stable during transitions
    Text {
        id: metricsText
        visible: false
        text: root.text !== "" ? root.text : " "
        font.family: root.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        renderType: Text.NativeRendering
    }

    function _applyTextImmediate(newText) {
        anim0In.stop(); anim0Out.stop()
        anim1In.stop(); anim1Out.stop()
        _displayedText = newText
        if (_activeSlot === 0) {
            slot0.text = newText
            slot0.yOffset = 0
            slot0.opacity = 1
            slot0.scale = 1
            slot1.opacity = 0
            slot1.text = ""
        } else {
            slot1.text = newText
            slot1.yOffset = 0
            slot1.opacity = 1
            slot1.scale = 1
            slot0.opacity = 0
            slot0.text = ""
        }
    }

    function _transitionTo(newText) {
        if (!_initialized) {
            _initialized = true
            _applyTextImmediate(newText)
            return
        }
        if (newText === _displayedText) return

        if (!root.animateChanges || !root.visible) {
            _applyTextImmediate(newText)
            return
        }

        _displayedText = newText
        const incomingSlot = _activeSlot === 0 ? 1 : 0
        _activeSlot = incomingSlot

        if (incomingSlot === 1) {
            anim0In.stop(); anim1Out.stop()
            slot1.text = newText
            slot1.yOffset = root._slideDist
            slot1.opacity = 0
            slot1.scale = 0.96
            anim0Out.restart()
            anim1In.restart()
        } else {
            anim1In.stop(); anim0Out.stop()
            slot0.text = newText
            slot0.yOffset = root._slideDist
            slot0.opacity = 0
            slot0.scale = 0.96
            anim1Out.restart()
            anim0In.restart()
        }
    }

    onTextChanged: _transitionTo(text)
    Component.onCompleted: _transitionTo(text)

    Text {
        id: slot0
        property real yOffset: 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: yOffset
        transformOrigin: root.horizontalAlignment === Text.AlignHCenter ? Item.Center : Item.Left
        font.family: root.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        color: root.color
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        elide: root.elide
        maximumLineCount: 1
        wrapMode: Text.NoWrap
        style: root.textStyle
        styleColor: root.styleColor
        renderType: Text.NativeRendering
    }

    Text {
        id: slot1
        property real yOffset: 0
        opacity: 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: yOffset
        transformOrigin: root.horizontalAlignment === Text.AlignHCenter ? Item.Center : Item.Left
        font.family: root.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        color: root.color
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        elide: root.elide
        maximumLineCount: 1
        wrapMode: Text.NoWrap
        style: root.textStyle
        styleColor: root.styleColor
        renderType: Text.NativeRendering
    }

    ParallelAnimation {
        id: anim0Out
        NumberAnimation {
            target: slot0; property: "yOffset"
            to: -root._slideDist
            duration: Math.round(root.animationDuration * 0.78)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: slot0; property: "opacity"
            to: 0
            duration: Math.round(root.animationDuration * 0.65)
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: slot0; property: "scale"
            to: 0.96
            duration: Math.round(root.animationDuration * 0.78)
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: anim0In
        NumberAnimation {
            target: slot0; property: "yOffset"
            to: 0
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
        }
        NumberAnimation {
            target: slot0; property: "opacity"
            to: 1
            duration: Math.round(root.animationDuration * 0.85)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: slot0; property: "scale"
            to: 1.0
            duration: root.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: anim1Out
        NumberAnimation {
            target: slot1; property: "yOffset"
            to: -root._slideDist
            duration: Math.round(root.animationDuration * 0.78)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: slot1; property: "opacity"
            to: 0
            duration: Math.round(root.animationDuration * 0.65)
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: slot1; property: "scale"
            to: 0.96
            duration: Math.round(root.animationDuration * 0.78)
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: anim1In
        NumberAnimation {
            target: slot1; property: "yOffset"
            to: 0
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
        }
        NumberAnimation {
            target: slot1; property: "opacity"
            to: 1
            duration: Math.round(root.animationDuration * 0.85)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: slot1; property: "scale"
            to: 1.0
            duration: root.animationDuration
            easing.type: Easing.OutCubic
        }
    }
}
