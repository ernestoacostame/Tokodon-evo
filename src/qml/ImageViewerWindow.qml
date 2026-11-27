// SPDX-FileCopyrightText: 2026 Tokodon Contributors
// SPDX-License-Identifier: GPL-3.0-only

pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.tokodon

Kirigami.ApplicationWindow {
    id: root

    property var attachments: []
    property var identity: null
    property int currentIndex: 0

    readonly property var currentAttachment: (root.attachments && root.currentIndex >= 0 && root.currentIndex < root.attachments.length)
        ? root.attachments[root.currentIndex]
        : null
    readonly property string highResUrl: root.currentAttachment
        ? (root.currentAttachment.remoteUrl || root.currentAttachment.previewUrl || "")
        : ""
    readonly property string captionText: root.currentAttachment ? (root.currentAttachment.caption || "") : ""

    title: root.identity && root.identity.displayName
        ? i18nc("@title:window", "Image — %1", root.identity.displayName)
        : i18nc("@title:window", "Image")

    width: {
        const sw = root.currentAttachment ? root.currentAttachment.sourceWidth : 0;
        return sw > 0 ? Math.min(Math.max(sw, 640), 1400) : 960;
    }
    height: {
        const sh = root.currentAttachment ? root.currentAttachment.sourceHeight : 0;
        return sh > 0 ? Math.min(Math.max(sh, 480), 900) : 720;
    }
    minimumWidth: 420
    minimumHeight: 320

    color: "#111316"
    visible: true

    onClosing: root.destroy()

    Shortcut {
        sequence: StandardKey.Cancel
        onActivated: root.close()
    }
    Shortcut {
        sequence: "Left"
        enabled: root.currentIndex > 0
        onActivated: root.currentIndex--
    }
    Shortcut {
        sequence: "Right"
        enabled: root.attachments && root.currentIndex < root.attachments.length - 1
        onActivated: root.currentIndex++
    }

    Item {
        id: viewerArea
        anchors.fill: parent
        clip: true

        Flickable {
            id: flickable
            anchors.fill: parent
            contentWidth: Math.max(width, imageContainer.width)
            contentHeight: Math.max(height, imageContainer.height)
            clip: true

            property real zoomFactor: 1.0

            function resetZoom(): void {
                zoomFactor = 1.0;
                contentX = 0;
                contentY = 0;
            }

            Item {
                id: imageContainer
                width: Math.max(flickable.width, Math.round(flickable.width * flickable.zoomFactor))
                height: Math.max(flickable.height, Math.round(flickable.height * flickable.zoomFactor))

                Image {
                    id: fullImage
                    anchors.centerIn: parent
                    width: imageContainer.width
                    height: imageContainer.height
                    source: root.highResUrl
                    asynchronous: true
                    cache: true
                    smooth: true
                    fillMode: Image.PreserveAspectFit

                    onStatusChanged: {
                        if (status === Image.Error && root.currentAttachment && root.currentAttachment.previewUrl && source !== root.currentAttachment.previewUrl) {
                            source = root.currentAttachment.previewUrl;
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onDoubleClicked: {
                    if (flickable.zoomFactor > 1.05) {
                        flickable.resetZoom();
                    } else {
                        flickable.zoomFactor = 2.0;
                    }
                }
                onWheel: wheel => {
                    const delta = wheel.angleDelta.y > 0 ? 1.15 : (1.0 / 1.15);
                    flickable.zoomFactor = Math.max(1.0, Math.min(5.0, flickable.zoomFactor * delta));
                }
            }
        }

        QQC2.BusyIndicator {
            anchors.centerIn: parent
            running: fullImage.status === Image.Loading
            visible: running
        }

        // Top floating pill toolbar
        Rectangle {
            anchors {
                top: parent.top
                right: parent.right
                margins: Kirigami.Units.largeSpacing * 1.5
            }
            radius: height / 2
            color: Qt.rgba(0.1, 0.11, 0.13, 0.78)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)
            implicitWidth: topBarLayout.implicitWidth + Kirigami.Units.largeSpacing * 2
            implicitHeight: topBarLayout.implicitHeight + Kirigami.Units.smallSpacing * 2

            RowLayout {
                id: topBarLayout
                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    visible: root.attachments && root.attachments.length > 1
                    text: (root.currentIndex + 1) + " / " + (root.attachments ? root.attachments.length : 1)
                    color: "#ffffff"
                    leftPadding: Kirigami.Units.smallSpacing
                    rightPadding: Kirigami.Units.smallSpacing
                }

                QQC2.ToolButton {
                    icon.name: "zoom-out"
                    icon.color: "#ffffff"
                    enabled: flickable.zoomFactor > 1.05
                    QQC2.ToolTip.text: i18n("Reset zoom")
                    QQC2.ToolTip.visible: hovered
                    onClicked: flickable.resetZoom()
                }

                QQC2.ToolButton {
                    icon.name: "document-save"
                    icon.color: "#ffffff"
                    QQC2.ToolTip.text: i18n("Save image")
                    QQC2.ToolTip.visible: hovered
                    onClicked: {
                        saveAsDialog.selectedFile = saveAsDialog.currentFolder + "/" + FileHelper.fileName(root.highResUrl);
                        saveAsDialog.open();
                    }
                }
            }
        }

        // Previous / Next buttons for multi-image posts
        QQC2.RoundButton {
            visible: root.attachments && root.currentIndex > 0
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
                leftMargin: Kirigami.Units.largeSpacing
            }
            icon.name: "go-previous"
            onClicked: {
                flickable.resetZoom();
                root.currentIndex--;
            }
        }

        QQC2.RoundButton {
            visible: root.attachments && root.currentIndex < root.attachments.length - 1
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
                rightMargin: Kirigami.Units.largeSpacing
            }
            icon.name: "go-next"
            onClicked: {
                flickable.resetZoom();
                root.currentIndex++;
            }
        }

        // Alt-text caption pill at the bottom if present
        Rectangle {
            visible: root.captionText.length > 0
            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
                bottomMargin: Kirigami.Units.largeSpacing * 1.5
            }
            width: Math.min(captionLabel.implicitWidth + Kirigami.Units.largeSpacing * 3, parent.width - Kirigami.Units.largeSpacing * 4)
            height: captionLabel.implicitHeight + Kirigami.Units.largeSpacing * 1.5
            radius: 14
            color: Qt.rgba(0.08, 0.09, 0.11, 0.82)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)

            QQC2.Label {
                id: captionLabel
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 2.5
                text: root.captionText
                color: "#f2f2f2"
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                maximumLineCount: 4
                elide: Text.ElideRight
            }
        }
    }

    FileDialog {
        id: saveAsDialog
        fileMode: FileDialog.SaveFile
        currentFolder: StandardPaths.writableLocation(StandardPaths.DownloadLocation)
        onAccepted: {
            if (!selectedFile) {
                return;
            }
            FileHelper.downloadFile(AccountManager.selectedAccount, root.highResUrl, selectedFile);
        }
    }
}
