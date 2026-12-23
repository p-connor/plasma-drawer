/***************************************************************************
 *   Copyright (C) 2014 by Weng Xuetian <wengxt@gmail.com>
 *   Copyright (C) 2013-2017 by Eike Hein <hein@kde.org>                   *
 *                                                                         *
 *   This program is free software; you can redistribute it and/or modify  *
 *   it under the terms of the GNU General Public License as published by  *
 *   the Free Software Foundation; either version 2 of the License, or     *
 *   (at your option) any later version.                                   *
 *                                                                         *
 *   This program is distributed in the hope that it will be useful,       *
 *   but WITHOUT ANY WARRANTY; without even the implied warranty of        *
 *   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the         *
 *   GNU General Public License for more details.                          *
 *                                                                         *
 *   You should have received a copy of the GNU General Public License     *
 *   along with this program; if not, write to the                         *
 *   Free Software Foundation, Inc.,                                       *
 *   51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA .        *
 ***************************************************************************/

import Qt5Compat.GraphicalEffects

import QtQuick
import QtQuick.Controls
import QtQuick.Window

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

import org.kde.plasma.plasmoid

AdaptiveDialog {
    id: root

    readonly property bool searching: searchField.text != ""

    function leave() {
        if (!searching && !appsGridView.isAtRoot) {
            appsGridView.tryExitDirectory();
        } else {
            root.toggle();
        }
    }
    function reset() {
        searchField.text = "";
        appsGridView.returnToRootDirectory(false);
        topBox.focus = false;
        content.focus = false;
        systemActionsGrid.focus = false;
    }
    function openActionMenu(x, y, actionList = undefined) {
        if (actionList) {
            actionMenu.actionList = actionList;
        } else {
            actionMenu.model = appsGridView.currentModel;
            actionMenu.actionList = appsGridView.currentModel.actionListForRow();
        }
        actionMenu.open(x, y);
    }

    animated: !plasmoid.configuration.disableAnimations
    windowMode: plasmoid.configuration.windowMode

    background: Loader {
        id: backgroundLoader

        sourceComponent: (windowMode == AdaptiveDialog.WindowMode.Floating && plasmoid.configuration.backgroundType == 0) ? undefined : (plasmoid.configuration.backgroundType == 2) ? backgroundImageComponent : backgroundRectComponent

        Component {
            id: backgroundRectComponent

            Rectangle {
                color: drawerTheme.colorWithAlpha(drawerTheme.backgroundColor, plasmoid.configuration.backgroundOpacity / 100)
            }
        }
        Component {
            id: backgroundImageComponent

            Image {
                source: plasmoid.configuration.customBackgroundImagePath ?? ""
                opacity: plasmoid.configuration.backgroundOpacity / 100
            }
        }
        ActionMenu {
            id: actionMenu

            property var model: null

            visualParent: backgroundLoader

            onActionClicked: function (actionId, actionArgument) {
                if (!model) {
                    return;
                }
                let closeRequested = model.trigger(-1, actionId, actionArgument);
                if (closeRequested) {
                    root.toggle();
                }
            }
        }
    }
    content: FocusScope {
        id: rootContentArea

        // Use screenInfo instead of rootContentArea.height to avoid binding loop
        readonly property int contentSpacing: Kirigami.Units.largeSpacing * (root.windowMode !== AdaptiveDialog.WindowMode.Floating ? 6 : 2)
        readonly property int maxSearchWidth: Kirigami.Units.gridUnit * 32
        readonly property int searchWidth: content.width > maxSearchWidth ? Math.min(content.width * 0.75, maxSearchWidth) : content.width

        focus: true
        LayoutMirroring.enabled: Qt.application.layoutDirection == Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
        implicitWidth: Math.max(content.implicitWidth, systemActionsGrid.implicitWidth)
        implicitHeight: content.implicitHeight + (contentSpacing * 2) + (topBox.visible ? topBox.implicitHeight + contentSpacing : 0) + (systemActionsGrid.visible ? systemActionsGrid.implicitHeight + contentSpacing : 0)
        Keys.forwardTo: [content.currentItem, searchField]

        Keys.onPressed: function (event) {
            if (event.key == Qt.Key_Escape) {
                if (topBox.focus || content.focus || systemActionsGrid.focus) {
                    reset();
                } else {
                    root.leave();
                }
                event.accepted = true;
            }
        }

        EditDialogOpener {
            id: editDialogOpener

            parent: root.mainItem
            anchors.fill: parent
        }
        Connections {
            function onRequestEditDialog(type, params, callback) {
                editDialogOpener.openDialog(type, params, callback);
            }

            target: kicker
        }

        // Switch between search bar or drag out zone based on whether dragging in folder or not
        StackView {
            id: topBox

            property bool draggingInFolder: dragProxy.Drag.active && !appsGridView.isAtRoot

            visible: plasmoid.configuration.showSearch || draggingInFolder
            width: rootContentArea.searchWidth - Kirigami.Units.gridUnit * (rootContentArea.implicitWidth > rootContentArea.maxSearchWidth ? 6 : 2)
            implicitHeight: searchField.implicitHeight
            activeFocusOnTab: true
            replaceEnter: null
            replaceExit: null

            initialItem: Item {
                SearchBar {
                    id: searchField

                    enabled: visible
                    width: parent.width + (leftInset * 2)
                    anchors.horizontalCenter: parent.horizontalCenter
                    focus: true

                    onTextChanged: {
                        runnerModel.query = text;
                    }
                    Keys.onPressed: function (event) {
                        // TODO: replace with key forwarding to content Keys.forwardTo
                        if (searching && (event.key == Qt.Key_Enter || event.key == Qt.Key_Return)) {
                            event.accepted = true;
                            // Pass focus to content who should handle onReleased
                            content.currentItem.forceActiveFocus();
                            return;
                        }
                    }
                    Keys.onUpPressed: function (event) {
                        nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason);
                    }
                    Keys.onDownPressed: function (event) {
                        nextItemInFocusChain(true).forceActiveFocus(Qt.FocusReason);
                    }

                    DebugRect {}
                }
            }

            anchors {
                top: parent.top
                topMargin: rootContentArea.contentSpacing
                horizontalCenter: parent.horizontalCenter
            }
            Component {
                id: dragOutZoneComponent

                DragOutZone {
                    id: dragOutZone

                    onTriggered: function () {
                        appsGridView.tryExitDirectory();
                    }
                }
            }
            Connections {
                function onDraggingInFolderChanged() {
                    if (topBox.draggingInFolder) {
                        topBox.replace(dragOutZoneComponent);
                    } else {
                        topBox.replace(searchField);
                    }
                }
            }
        }

        // Switch between apps grid or runner results based on whether searching or not
        StackView {
            id: content

            implicitWidth: appsGridView.implicitWidth
            implicitHeight: appsGridView.implicitHeight
            focus: true
            activeFocusOnTab: true
            replaceEnter: null
            replaceExit: null

            initialItem: AppsGridView {
                id: appsGridView

                visible: !searching && appsModel.count > 0
                enabled: visible
                focus: true
                iconSize: plasmoid.configuration.appIconSize
                numberColumns: plasmoid.configuration.maxNumberColumns
                model: proxyModel.rootModel

                Binding on numberRows {
                    value: plasmoid.configuration.maxNumberRows
                    when: root.windowMode === AdaptiveDialog.WindowMode.Floating
                }

                DebugRect {}
            }

            Keys.onUpPressed: function (event) {
                nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason);
            }
            Keys.onDownPressed: function (event) {
                nextItemInFocusChain(true).forceActiveFocus(Qt.FocusReason);
            }

            anchors {
                horizontalCenter: parent.horizontalCenter
                top: topBox.visible ? topBox.bottom : parent.top
                bottom: systemActionsGrid.visible ? systemActionsGrid.top : parent.bottom
                topMargin: rootContentArea.contentSpacing
                bottomMargin: anchors.topMargin
            }
            Component {
                id: runnerResultsViewComponent

                RunnerResultsView {
                    id: runnerResultsView

                    width: rootContentArea.searchWidth
                    visible: searching
                    enabled: visible
                    focus: true
                    iconSize: plasmoid.configuration.searchIconSize
                    shrinkIconsToNative: plasmoid.configuration.adaptiveSearchIconSize
                    model: runnerModel

                    anchors {
                        top: content.top
                        bottom: content.bottom
                        horizontalCenter: content.horizontalCenter
                    }
                    DebugRect {}
                }
            }
            Connections {
                function onSearchingChanged() {
                    if (searching) {
                        content.replace(runnerResultsViewComponent);
                    } else {
                        content.replace(appsGridView);
                    }
                }

                target: root
            }
        }
        ParallelAnimation {
            id: contentOpenAnimation

            readonly property int duration: plasmoid.configuration.disableAnimations ? 0 : Kirigami.Units.longDuration * 1.5 / plasmoid.configuration.animationSpeedMultiplier

            onStarted: {
                content.layer.enabled = true;
            }
            onStopped: {
                content.layer.enabled = false;
                content.scale = 1;
                content.opacity = 1;
            }

            NumberAnimation {
                target: content
                property: "scale"
                from: 1.2
                to: 1
                duration: contentOpenAnimation.duration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: content
                property: "opacity"
                from: 0
                to: 1
                duration: contentOpenAnimation.duration
                easing.type: Easing.OutCubic
            }
        }
        ItemGridView {
            id: systemActionsGrid

            model: systemFavoritesModel
            visible: count > 0 && plasmoid.configuration.showSystemActions
            enabled: visible
            activeFocusOnTab: true
            iconSize: plasmoid.configuration.systemActionIconSize
            cellContentSpacing: Kirigami.Units.smallSpacing
            numberRows: 1
            numberColumns: model.count
            opacity: 0.9
            dragEnabled: true
            showLabels: plasmoid.configuration.showSystemActionLabels
            setIconColorBasedOnTheme: true
            forceSymbolicIcons: plasmoid.configuration.useSymbolicSystemActionIcons

            Keys.onUpPressed: function (event) {
                nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason);
            }
            Keys.onDownPressed: function (event) {
                nextItemInFocusChain(true).forceActiveFocus(Qt.FocusReason);
            }

            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: rootContentArea.contentSpacing
            }
            DebugRect {}
        }
    }

    onVisibleChanged: {
        if (visible) {
            // Set favorites here to ensure system actions are available
            systemFavoritesModel.favorites = plasmoid.configuration.favoriteSystemActions;
            contentOpenAnimation.restart();
        } else {
            contentOpenAnimation.stop();
            reset();
        }
    }
    onSearchingChanged: {
        if (!searching) {
            reset();
        }
    }
    onBackgroundReleased: function (mouse) {
        mouse.accepted = true;
        if (mouse.button == Qt.RightButton) {
            if (!searching) {
                root.openActionMenu(mouse.x, mouse.y);
            }
        } else {
            root.leave();
        }
    }
    Component.onCompleted: {
        kicker.reset.connect(reset);
    }
}
