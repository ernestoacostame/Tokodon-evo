// SPDX-FileCopyrightText: 2021 Carl Schwan <carl@carlschwan.eu>
// SPDX-FileCopyrightText: 2020 Han Young <hanyoung@protonmail.com>
// SPDX-FileCopyrightText: 2020 Devin Lin <espidev@gmail.com>
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick
import org.kde.kirigami as Kirigami
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQml.Models
import org.kde.tokodon

import org.kde.kirigamiaddons.delegates as Delegates

Kirigami.OverlayDrawer {
    id: drawer

    required property TokodonApplication application
    required property bool shouldCollapse
    readonly property bool isCollapsed: !shouldCollapse

    property alias actions: actionsRepeater.model
    property alias bottomActions: bottomActionsRepeater.model

    edge: Qt.application.layoutDirection === Qt.RightToLeft ? Qt.RightEdge : Qt.LeftEdge
    modal: shouldCollapse || !enabled
    z: modal ? Math.round(position * 10000000) : 100
    collapsible: !modal
    collapsed: isCollapsed
    collapsedSize: Kirigami.Units.gridUnit * 3.1
    preferredSize: Kirigami.Units.gridUnit * 14
    width: collapsed ? collapsedSize : preferredSize
    height: parent && (edge === Qt.LeftEdge || edge === Qt.RightEdge) ? (modal ? parent.height : (parent.height - y - (QQC2.ApplicationWindow.window && QQC2.ApplicationWindow.window.footer && QQC2.ApplicationWindow.window.footer.visible ? QQC2.ApplicationWindow.window.footer.height : 0))) : implicitHeight

    Behavior on width {
        NumberAnimation {
            duration: Kirigami.Units.shortDuration
            easing.type: Easing.InOutQuad
        }
    }
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false

    background: Rectangle {
        color: Kirigami.Theme.backgroundColor
    }

    handleClosedIcon.name: "open-menu-symbolic"
    handleOpenIcon.name: "sidebar-collapse"
    handleVisible: !isShowingFullScreenImage && enabled

    onModalChanged: {
        drawerOpen = !modal
        if (!modal) {
            collapsible = true
            collapsed = isCollapsed
        }
    }

    onIsCollapsedChanged: {
        if (!modal) {
            collapsed = isCollapsed
        }
    }

    interactiveResizeEnabled: !isCollapsed && enabled

    leftPadding: parent.SafeArea.margins.left
    rightPadding: parent.SafeArea.margins.right
    topPadding: parent.SafeArea.margins.top
    bottomPadding: parent.SafeArea.margins.bottom

    /// Handles unchecking extra actions that are not part of the main group (e.g. favorited lists)
    function uncheckAuxiliaryActions(): void {
        // favorited lists
        for (let i = 0; i < favoriteListRepeater.count; i++) {
            const actionDelegate = favoriteListRepeater.itemAt(i);
            actionDelegate.checked = false;
        }
    }

    component ActionDelegate: Delegates.RoundedItemDelegate {
        id: delegate

        property int alertCount

        topPadding: drawer.isCollapsed ? Kirigami.Units.largeSpacing : Kirigami.Units.largeSpacing
        bottomPadding: drawer.isCollapsed ? Kirigami.Units.largeSpacing : Kirigami.Units.largeSpacing
        leftPadding: drawer.isCollapsed ? Kirigami.Units.smallSpacing : Kirigami.Units.largeSpacing
        rightPadding: drawer.isCollapsed ? Kirigami.Units.smallSpacing : Kirigami.Units.largeSpacing
        Layout.fillWidth: true
        activeFocusOnTab: true

        display: drawer.isCollapsed ? QQC2.AbstractButton.IconOnly : QQC2.AbstractButton.TextBesideIcon
        icon.width: drawer.isCollapsed ? Kirigami.Units.iconSizes.smallMedium : Kirigami.Units.iconSizes.smallMedium
        icon.height: drawer.isCollapsed ? Kirigami.Units.iconSizes.smallMedium : Kirigami.Units.iconSizes.smallMedium
        icon.color: Kirigami.Theme.textColor

        Binding {
            target: delegate.contentItem ? delegate.contentItem.iconItem : null
            property: "Layout.alignment"
            value: drawer.isCollapsed ? (Qt.AlignHCenter | Qt.AlignVCenter) : Qt.AlignVCenter
        }

        onClicked: {
            if (delegate.checkable) {
                drawer.uncheckAuxiliaryActions();
                checked = true;
            }
            if (drawer.modal) {
                drawer.close();
            }
        }

        // Notification indicator
        Rectangle {
            anchors {
                top: drawer.isCollapsed ? parent.top : undefined
                topMargin: drawer.isCollapsed ? Kirigami.Units.smallSpacing : 0
                verticalCenter: drawer.isCollapsed ? undefined : parent.verticalCenter
                right: parent.right
                rightMargin: drawer.isCollapsed ? Kirigami.Units.smallSpacing + 2 : Kirigami.Units.largeSpacing
            }

            color: Kirigami.Theme.highlightColor
            border.width: drawer.isCollapsed ? 1.5 : 0
            border.color: Kirigami.Theme.backgroundColor

            height: drawer.isCollapsed ? 16 : 18
            width: Math.max(height, badgeLabel.implicitWidth + (drawer.isCollapsed ? 6 : 10))
            radius: height / 2
            visible: delegate.alertCount > 0

            QQC2.Label {
                id: badgeLabel
                anchors.centerIn: parent

                text: delegate.alertCount > 99 ? "99+" : delegate.alertCount
                color: Kirigami.Theme.highlightedTextColor
                font.pixelSize: drawer.isCollapsed ? 10 : 11
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    contentItem: ColumnLayout {
        spacing: 0

        QQC2.ScrollView {
            id: scrollView

            contentWidth: availableWidth
            topPadding: Math.round(Kirigami.Units.smallSpacing / 2)
            bottomPadding: Math.round(Kirigami.Units.smallSpacing / 2)

            QQC2.ScrollBar.vertical.interactive: false

            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                spacing: 0

                width: scrollView.contentWidth
                height: Math.max(scrollView.availableHeight, implicitHeight)

                UserInfo {
                    Layout.fillWidth: true
                    application: drawer.application
                    sidebar: drawer
                }

                Repeater {
                    id: actionsRepeater

                    delegate: ActionDelegate {
                        required property var modelData

                        action: modelData
                        visible: modelData.visible
                        alertCount: modelData.alertCount ?? 0
                    }
                }

                Item {
                    Layout.preferredHeight: Kirigami.Units.gridUnit
                }

                Repeater {
                    id: favoriteListRepeater

                    model: FavoriteListsModel {
                        account: AccountManager.selectedAccount
                    }

                    delegate: ActionDelegate {
                        id: delegate

                        required property string id
                        required property string name

                        action: Kirigami.Action {
                            icon.name: "view-list-text"
                            text: delegate.name
                            checkable: true

                            onTriggered: {
                                pageStack.clear();
                                Navigation.openList(delegate.id, delegate.name);
                                checked = true;
                                drawer.application.uncheckMainActions();
                            }
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                Repeater {
                    id: bottomActionsRepeater

                    delegate: ActionDelegate {
                        required property var modelData

                        action: modelData
                        visible: modelData.visible
                        alertCount: modelData.alertCount ?? 0
                    }
                }
            }
        }
    }
}
