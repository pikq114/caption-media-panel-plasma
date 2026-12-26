import QtQuick
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

Item {
    id: root

    property string text: ""
    property font font: Kirigami.Theme.defaultFont
    property color color: Kirigami.Theme.textColor
    property int textFormat: Text.PlainText
    property int horizontalAlignment: Text.AlignLeft
    property int verticalAlignment: Text.AlignVCenter
    property int elide: Text.ElideNone
    property int maximumLineCount: 0
    property int wrapMode: Text.NoWrap

    property bool outlineEnabled: false
    property color outlineColor: "#000000"
    property int outlineWidth: 1

    readonly property int _pad: outlineEnabled ? Math.max(1, outlineWidth) : 0
    readonly property string _outlineText: textFormat === Text.PlainText
    ? text : text.replace(/<[^>]*>/g, "")
    readonly property bool useNativeOutline: outlineEnabled && outlineWidth <= 1
    && textFormat === Text.PlainText
    readonly property bool useOffsetOutline: outlineEnabled && !useNativeOutline

    implicitWidth: mainLabel.implicitWidth + _pad * 2
    implicitHeight: mainLabel.implicitHeight + _pad * 2

    Repeater {
        model: root.useOffsetOutline ? 8 : 0

        delegate: PlasmaComponents3.Label {
            required property int index
            readonly property real angle: index * Math.PI / 4

            x: root._pad + Math.round(Math.cos(angle) * root.outlineWidth)
            y: root._pad + Math.round(Math.sin(angle) * root.outlineWidth)
            width: root.width - root._pad * 2
            height: root.height - root._pad * 2

            text: root._outlineText
            textFormat: Text.PlainText
            font: root.font
            color: root.outlineColor
            horizontalAlignment: root.horizontalAlignment
            verticalAlignment: root.verticalAlignment
            elide: root.elide
            maximumLineCount: root.maximumLineCount
            wrapMode: root.wrapMode
        }
    }

    PlasmaComponents3.Label {
        id: mainLabel

        x: root._pad
        y: root._pad
        width: root.width - root._pad * 2
        height: root.height - root._pad * 2

        text: root.text
        textFormat: root.textFormat
        font: root.font
        color: root.color
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: root.verticalAlignment
        elide: root.elide
        maximumLineCount: root.maximumLineCount
        wrapMode: root.wrapMode

        style: root.useNativeOutline ? Text.Outline : Text.Normal
        styleColor: root.outlineColor
    }
}