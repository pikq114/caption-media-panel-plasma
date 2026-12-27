import QtQuick
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

// Lyric-style view: the transcript is a column of lines that slides up by one
// row whenever the cue changes. Animation only runs during that slide.
ListView {
    id: list

    property var cues: []
    property int targetIndex: -1
    property bool active: false
    property int lines: 1
    property real rowHeight: 20
    property font textFont
    property int animationDuration: 250
    property int horizontalAlignment: Text.AlignLeft
    property bool outlineEnabled: false
    property color outlineColor: "#000000"
    property int outlineWidth: 1
    property color textColor: Kirigami.Theme.textColor

    // Current line sits on the first row for 1-2 lines (upcoming line below),
    // and in the middle for 3+ (previous above, upcoming below).
    readonly property int anchorRow: Math.floor((lines - 1) / 2)
    property bool _jumping: false

    model: cues
    interactive: false
    clip: true
    reuseItems: true
    cacheBuffer: 0
    boundsBehavior: Flickable.StopAtBounds

    highlight: Item {}
    highlightFollowsCurrentItem: true
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: anchorRow * rowHeight
    preferredHighlightEnd: preferredHighlightBegin + rowHeight
    highlightMoveVelocity: -1
    // Seeks far away jump straight there instead of scrolling through every line.
    highlightMoveDuration: _jumping ? 0 : animationDuration

    onTargetIndexChanged: {
        const index = Math.max(0, targetIndex);
        _jumping = Math.abs(index - currentIndex) > 2;
        currentIndex = index;
    }
    onCuesChanged: {
        _jumping = true;
        currentIndex = Math.max(0, targetIndex);
    }

    delegate: Item {
        id: rowItem

        required property int index
        required property var modelData

        readonly property bool isCurrent: index === list.targetIndex && list.active
        readonly property int dist: Math.abs(index - list.currentIndex)
        readonly property real rowOpacity: isCurrent
        ? 1.0
        : dist === 1 ? 0.42
        : dist === 2 ? 0.25
        : 0.16

        width: ListView.view.width
        height: list.rowHeight

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            radius: 6
            visible: rowItem.isCurrent
            color: Qt.rgba(Kirigami.Theme.highlightColor.r,
                           Kirigami.Theme.highlightColor.g,
                           Kirigami.Theme.highlightColor.b, 0.18)
            border.width: 0
        }

    OutlinedLabel {
        anchors.fill: parent
        text: rowItem.modelData.text
        font: {
            const f = Qt.font(list.textFont);
            f.bold = rowItem.isCurrent;
            return f;
        }
        color: rowItem.isCurrent
        ? Qt.lighter(list.textColor, 1.25)
        : list.textColor
        elide: Text.ElideRight
        maximumLineCount: 1
        textFormat: Text.PlainText
        horizontalAlignment: list.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        opacity: rowItem.rowOpacity
        outlineEnabled: list.outlineEnabled
        outlineColor: list.outlineColor
        outlineWidth: list.outlineWidth

        Behavior on opacity {
            enabled: list.animationDuration > 0
            OpacityAnimator {
                duration: list.animationDuration
            }
        }
    }
    }
}