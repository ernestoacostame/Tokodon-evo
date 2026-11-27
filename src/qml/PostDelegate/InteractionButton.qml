// SPDX-FileCopyrightText: 2022 Joshua Goins <josh@redstrate.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import QtQuick.Controls as QQC2

/**
 * @brief A specialized button used for the "Favorite", "Boost", etc buttons on a status
 */
QQC2.ToolButton {
    id: control

    required property string iconName
    required property string tooltip

    property string interactedIconName
    property bool interactable: true
    property bool interacted: false
    property color interactionColor

    display: QQC2.AbstractButton.IconOnly
    activeFocusOnTab: interactable
    hoverEnabled: true

    topPadding: Kirigami.Units.smallSpacing + 2
    bottomPadding: Kirigami.Units.smallSpacing + 2
    leftPadding: Kirigami.Units.largeSpacing
    rightPadding: Kirigami.Units.largeSpacing

    background: Rectangle {
        radius: height / 2
        color: {
            if (control.down) {
                return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12);
            }
            if (control.hovered || (control.interactable && control.activeFocus)) {
                return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.07);
            }
            if (control.interacted && control.interactionColor.a > 0) {
                return Qt.rgba(control.interactionColor.r, control.interactionColor.g, control.interactionColor.b, 0.12);
            }
            return "transparent";
        }

        Behavior on color {
            ColorAnimation {
                duration: Kirigami.Units.shortDuration
            }
        }
    }

    QQC2.ToolTip.text: control.tooltip
    QQC2.ToolTip.visible: hovered && QQC2.ToolTip.text !== ""
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

    Accessible.name: tooltip
    Accessible.description: text

    contentItem: RowLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            id: icon

            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter

            source: control.interacted ? control.interactedIconName : control.iconName

            isMask: true
            color: (control.interactable && parent.activeFocus) ? Kirigami.Theme.focusColor : (control.interacted ? control.interactionColor : Kirigami.Theme.textColor)
        }

        QQC2.Label {
            id: label

            text: control.text
            verticalAlignment: Text.AlignVCenter
            visible: control.text
            color: Kirigami.Theme.disabledTextColor

            Layout.rightMargin: Kirigami.Units.smallSpacing
        }
    }
}
