// SPDX-FileCopyrightText: 2026 Tokodon Contributors
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.tokodon

import "../Components"

Item {
    id: root

    required property string videoId
    property string title: ""
    property string externalUrl: YouTubeHelper.watchUrl(videoId)

    property bool loading: false
    property string streamUrl: ""
    property bool playing: false
    property bool muted: false

    readonly property bool hasPlayer: root.streamUrl.length > 0

    implicitHeight: Math.round(width * 9 / 16)
    Layout.fillWidth: true

    function startPlayback(): void {
        if (root.hasPlayer) {
            playerLoader.item?.play();
            root.playing = true;
            return;
        }
        if (root.loading) {
            return;
        }
        root.loading = true;
        YouTubeHelper.resolveStream(root.videoId);
    }

    Connections {
        target: YouTubeHelper

        function onStreamResolved(videoId: string, url: string): void {
            if (videoId !== root.videoId) {
                return;
            }
            root.loading = false;
            root.streamUrl = url;
            root.playing = true;
        }

        function onStreamFailed(videoId: string, error: string): void {
            if (videoId !== root.videoId) {
                return;
            }
            root.loading = false;
            Qt.openUrlExternally(root.externalUrl);
        }
    }

    Rectangle {
        id: cardContainer
        anchors.fill: parent
        radius: 12
        color: "#0e1013"
        clip: true
        border.width: 1
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10)

        // Thumbnail preview
        Image {
            id: thumbnail
            anchors.fill: parent
            visible: !root.hasPlayer
            source: "https://i.ytimg.com/vi/" + root.videoId + "/hqdefault.jpg"
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }

        // Subtle dark scrim over thumbnail
        Rectangle {
            anchors.fill: parent
            visible: !root.hasPlayer
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.10) }
                GradientStop { position: 0.65; color: Qt.rgba(0, 0, 0, 0.25) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
            }
        }

        // Native QtMultimedia player
        Loader {
            id: playerLoader
            anchors.fill: parent
            active: root.hasPlayer
            visible: active

            sourceComponent: VideoPlayer {
                source: root.streamUrl
                autoPlay: true
                volume: root.muted ? 0.0 : 1.0

                onErrorOccurred: (error, errorString) => {
                    root.streamUrl = "";
                    root.playing = false;
                    Qt.openUrlExternally(root.externalUrl);
                }
            }
        }

        // Click area to toggle play/pause
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!root.hasPlayer) {
                    root.startPlayback();
                } else if (root.playing) {
                    playerLoader.item?.pause();
                    root.playing = false;
                } else {
                    playerLoader.item?.play();
                    root.playing = true;
                }
            }
        }

        // Center Play button / loading indicator
        Rectangle {
            anchors.centerIn: parent
            visible: !root.hasPlayer || !root.playing || root.loading
            width: Kirigami.Units.gridUnit * 3.2
            height: width
            radius: width / 2
            color: Qt.rgba(0.08, 0.09, 0.11, 0.78)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.20)

            Kirigami.Icon {
                anchors.centerIn: parent
                visible: !root.loading
                width: Kirigami.Units.iconSizes.medium
                height: width
                source: "media-playback-start"
                isMask: true
                color: "#ffffff"
            }

            QQC2.BusyIndicator {
                anchors.centerIn: parent
                visible: root.loading
                running: root.loading
                width: Kirigami.Units.iconSizes.medium
                height: width
            }
        }

        // Bottom info & controls bar
        RowLayout {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.smallSpacing

            Rectangle {
                radius: height / 2
                color: Qt.rgba(0.08, 0.09, 0.11, 0.75)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)
                implicitWidth: ytLabel.implicitWidth + Kirigami.Units.largeSpacing * 1.5
                implicitHeight: ytLabel.implicitHeight + Kirigami.Units.smallSpacing * 1.5

                QQC2.Label {
                    id: ytLabel
                    anchors.centerIn: parent
                    text: "YouTube"
                    color: "#ffffff"
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                    font.weight: Font.DemiBold
                }
            }

            QQC2.Label {
                visible: root.title.length > 0 && !root.hasPlayer
                text: root.title
                color: "#f2f2f2"
                elide: Text.ElideRight
                maximumLineCount: 1
                Layout.fillWidth: true
            }

            Item {
                visible: root.title.length === 0 || root.hasPlayer
                Layout.fillWidth: true
            }

            QQC2.RoundButton {
                visible: root.hasPlayer
                icon.name: root.muted ? "audio-volume-muted" : "audio-volume-high"
                QQC2.ToolTip.text: root.muted ? i18n("Unmute") : i18n("Mute")
                QQC2.ToolTip.visible: hovered
                onClicked: root.muted = !root.muted
            }

            QQC2.RoundButton {
                icon.name: "internet-web-browser"
                QQC2.ToolTip.text: i18n("Open in browser")
                QQC2.ToolTip.visible: hovered
                onClicked: Qt.openUrlExternally(root.externalUrl)
            }
        }
    }
}
