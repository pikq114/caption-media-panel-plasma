import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "../code/cues.js" as Cues

// What lives in the panel. The width is computed once per transcript (auto)
// or fixed (manual), so line changes never cause a panel relayout. Without
// a caption the area simply stays empty.
MouseArea {
    id: compact

    readonly property var cfg: Plasmoid.configuration
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool lyricMode: cfg.displayMode === 0
    readonly property int lines: lyricMode ? Math.max(1, Math.min(5, cfg.visibleLines)) : 1
    readonly property int animationDuration: Kirigami.Units.longDuration > 0 ? cfg.animationDuration : 0
    readonly property bool showCaption: root.live && root.transcript.cues.length > 0
    readonly property int textAlignment: [Text.AlignLeft, Text.AlignHCenter, Text.AlignRight][cfg.textAlignment] ?? Text.AlignLeft
    readonly property bool outlineEnabled: cfg.textOutlineEnabled === true
    readonly property color outlineColor: cfg.textOutlineColor || "#000000"
    readonly property int outlineWidth: Math.max(1, Math.min(3, cfg.textOutlineWidth || 1))

    function escapeHtml(s) {
        return String(s)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;");
    }

    function colorHex(c) {
        return Qt.rgba(c.r, c.g, c.b, 1).toString();
    }

    readonly property string titleMarkup: {
        if (!root.live) {
            return "";
        }
        const track = root.media.track || (root.demo ? i18n("Demo") : "");
        const artist = root.media.artist || "";
        if (!track && !artist) {
            return "";
        }
        const a = compact.escapeHtml(artist);
        const t = compact.escapeHtml(track);
        const ac = compact.colorHex(root.artistColor);
        const tc = compact.colorHex(root.trackColor);
        if (artist && track) {
            return `<font color="${ac}">${a}</font> - <font color="${tc}">${t}</font>`;
        }
        if (artist) {
            return `<font color="${ac}">${a}</font>`;
        }
        return `<font color="${tc}">${t}</font>`;
    }

    // 歌名/歌手：默认显示“歌手 - 歌名”；只想显示纯歌名就改成 return track;
    readonly property string titleText: {
        if (!root.live) {
            return "";
        }
        const track = root.media.track || (root.demo ? i18n("Demo") : "");
        if (!track) {
            return "";
        }
        return root.media.artist ? (root.media.artist + " - " + track) : track;
    }
    readonly property bool showTitle: !vertical && titleText.length > 0

    // Font: configured size (or theme default), shrunk until title + all lines fit the panel.
    readonly property font baseFont: {
        const f = Qt.font(Kirigami.Theme.defaultFont);
        if (cfg.fontSize > 0) {
            f.pointSize = cfg.fontSize;
        }
        return f;
    }
    readonly property font baseTitleFont: {
        const f = Qt.font(baseFont);
        f.bold = true;
        if (baseFont.pointSize > 0) {
            f.pointSize = Math.max(6, Math.round(baseFont.pointSize * 0.65));
        } else {
            f.pixelSize = Math.max(8, Math.round(baseFont.pixelSize * 0.65));
        }
        return f;
    }
    readonly property real _scale: {
        if (vertical || height <= 0) {
            return 1;
        }
        const titlePart = showTitle ? baseTitleMetrics.height + (showCaption ? Kirigami.Units.smallSpacing : 0) : 0;
        const lyricPart = showCaption ? baseMetrics.height * lines : 0;
        const needed = titlePart + lyricPart;
        return needed > height ? height / needed : 1;
    }
    readonly property font textFont: {
        const f = Qt.font(baseFont);
        if (baseFont.pointSize > 0) {
            f.pointSize = Math.max(6, baseFont.pointSize * _scale);
        } else {
            f.pixelSize = Math.max(8, Math.floor(baseFont.pixelSize * _scale));
        }
        return f;
    }
    readonly property font titleFont: {
        const f = Qt.font(baseTitleFont);
        if (baseTitleFont.pointSize > 0) {
            f.pointSize = Math.max(5, baseTitleFont.pointSize * _scale);
        } else {
            f.pixelSize = Math.max(6, Math.floor(baseTitleFont.pixelSize * _scale));
        }
        return f;
    }
    readonly property real rowHeight: textMetrics.height
    readonly property real titleRowHeight: titleMetrics.height
    readonly property real titleSpacing: (showTitle && showCaption) ? Math.min(Kirigami.Units.smallSpacing, rowHeight * 0.2) : 0

    // Marquee mode: space between the active and the next line, and the slot
    // the next line gets (longer text fades out).
    readonly property real marqueeGap: Kirigami.Units.gridUnit
    readonly property real marqueeNextWidth: 100

    property real _longestLine: 0
    property real _titleWidth: 0

    readonly property real textWidth: {
        if (cfg.widthMode === 1) {
            return cfg.manualWidth;
        }
        const lyricWidth = showCaption
        ? _longestLine + (lyricMode ? 0 : marqueeGap + marqueeNextWidth)
        : 0;
        const titleW = showTitle ? _titleWidth : 0;
        const content = Math.max(lyricWidth, titleW);
        return Math.ceil(Math.max(Kirigami.Units.gridUnit * 4, Math.min(cfg.maxAutoWidth, content)));
    }

    Layout.minimumWidth: vertical ? -1 : textWidth
    Layout.preferredWidth: vertical ? -1 : textWidth
    Layout.maximumWidth: vertical ? Infinity : textWidth
    Layout.minimumHeight: vertical ? width : -1
    Layout.preferredHeight: vertical ? width : -1

    acceptedButtons: Qt.LeftButton
    hoverEnabled: true
    onClicked: root.expanded = !root.expanded

    function measureLongestLine() {
        const texts = Cues.uniqueTexts(root.transcript.cues);
        let longest = 0;
        for (let i = 0; i < texts.length; ++i) {
            measure.text = texts[i];
            longest = Math.max(longest, measure.advanceWidth);
        }
        measure.text = "";
        measureTitle.text = compact.titleText;
        _titleWidth = measureTitle.advanceWidth;
        measureTitle.text = "";
        // A little room so the longest line is not elided by rounding.
        _longestLine = Math.max(longest, _titleWidth) + Kirigami.Units.smallSpacing;
    }

    Connections {
        target: root.transcript
        function onCuesChanged() {
            compact.measureLongestLine();
        }
    }
    onTextFontChanged: measureLongestLine()
    onTitleFontChanged: measureLongestLine()
    onTitleTextChanged: measureLongestLine()
    Component.onCompleted: measureLongestLine()

    FontMetrics {
        id: baseMetrics
        font: compact.baseFont
    }
    FontMetrics {
        id: textMetrics
        font: compact.textFont
    }
    FontMetrics {
        id: baseTitleMetrics
        font: compact.baseTitleFont
    }
    FontMetrics {
        id: titleMetrics
        font: compact.titleFont
    }
    TextMetrics {
        id: measure
        font: compact.textFont
    }
    TextMetrics {
        id: measureTitle
        font: compact.titleFont
    }

    // Vertical panels are too narrow for text: show an icon, read in the popup.
    Kirigami.Icon {
        anchors.fill: parent
        visible: compact.vertical
        source: "media-view-subtitles-symbolic"
        active: compact.containsMouse
        opacity: root.live ? 1 : 0.5
    }

    Rectangle {
        anchors.fill: parent
        visible: !Plasmoid.configuration.transparentBackground
        color: Kirigami.Theme.backgroundColor
        radius: Kirigami.Units.smallSpacing
        z: -1
    }

    // Behind the caption; declared first, so the text is drawn on top. A
    // compact block (not the caption's width) on the side the text is aligned to.
    Loader {
        id: panelEqualizer

        readonly property int bars: 20
        readonly property real barWidth: Kirigami.Units.smallSpacing
        readonly property real barSpacing: 2

        width: Math.min(parent.width, bars * (barWidth + barSpacing))
        height: parent.height
        x: {
            const free = parent.width - width;
            if (compact.textAlignment === Text.AlignHCenter) {
                return free / 2;
            }
            return compact.textAlignment === Text.AlignRight ? free : 0;
        }
        active: root.panelEqualizerShown
        sourceComponent: EqualizerBars {
            levels: root.audioLevels.levels
            running: root.clock.playing && root.animationsEnabled
            barCount: panelEqualizer.bars
            maxBarWidth: panelEqualizer.barWidth
            spacing: panelEqualizer.barSpacing
            fadeFromLeft: false
            // One render per audio frame instead of per display frame.
            animateLevels: false
            color: root.equalizerColor
            // Faint by default, so the caption on top stays readable.
            opacity: compact.cfg.panelEqualizerOpacity / 100
        }
    }

    Column {
        id: contentColumn
        anchors.fill: parent
        visible: !compact.vertical
        spacing: compact.titleSpacing

        OutlinedLabel {
            id: titleLabel
            width: parent.width
            height: compact.showTitle ? compact.titleRowHeight : 0
            visible: compact.showTitle
            text: compact.titleMarkup
            textFormat: Text.StyledText
            font: compact.titleFont
            color: root.trackColor
            elide: Text.ElideRight
            maximumLineCount: 1
            horizontalAlignment: compact.textAlignment
            verticalAlignment: Text.AlignVCenter
            outlineEnabled: compact.outlineEnabled
            outlineColor: compact.outlineColor
            outlineWidth: compact.outlineWidth
        }

        Item {
            id: lyricContainer
            width: parent.width
            height: parent.height - (compact.showTitle ? titleLabel.height + contentColumn.spacing : 0)
            visible: compact.showCaption

            Loader {
                id: viewLoader
                anchors.fill: parent
                active: lyricContainer.visible
                sourceComponent: compact.lyricMode ? lyricComponent : marqueeComponent
            }
        }
    }

    Component {
        id: lyricComponent
        Item {
            LyricView {
                // Rows stay vertically centred in the remaining panel area.
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: Math.min(parent.height, compact.rowHeight * compact.lines)
                cues: root.transcript.cues
                targetIndex: root.clock.currentIndex
                active: root.clock.active
                lines: compact.lines
                rowHeight: compact.rowHeight
                textFont: compact.textFont
                animationDuration: compact.animationDuration
                horizontalAlignment: compact.textAlignment
                outlineEnabled: compact.outlineEnabled
                outlineColor: compact.outlineColor
                outlineWidth: compact.outlineWidth
                textColor: root.lyricColor
            }
        }
    }

    Component {
        id: marqueeComponent
        MarqueeView {
            cues: root.transcript.cues
            index: root.clock.currentIndex
            active: root.clock.active
            playing: root.clock.playing
            rate: root.clock.rate
            minimumSpeed: compact.cfg.marqueeSpeed
            animationDuration: compact.animationDuration
            textFont: compact.textFont
            horizontalAlignment: compact.textAlignment
            gap: compact.marqueeGap
            nextMaxWidth: compact.marqueeNextWidth
            outlineEnabled: compact.outlineEnabled
            outlineColor: compact.outlineColor
            outlineWidth: compact.outlineWidth
            textColor: root.lyricColor
        }
    }
}