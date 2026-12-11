/***************************************************************************
 *   Copyright (C) 2015 by Eike Hein <hein@kde.org>                        *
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

import "../code/tools.js" as Tools
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons
import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.plasmoid

Item {
    id: item

    property bool showLabel: true
    property var iconColorOverride: undefined
    property bool forceSymbolicIcons: false
    readonly property bool isDirectory: model.hasChildren ?? false
    readonly property var directoryModel: isDirectory ? GridView.view.model.modelForRow(itemIndex) : undefined
    readonly property var displayBox: displayBox
    // For this widget, the only favoritable actions should be system actions
    readonly property bool isSystemAction: (model.favoriteId && GridView.view.model.favoritesModel && GridView.view.model.favoritesModel.enabled) ?? false
    readonly property int itemIndex: model.index
    readonly property url url: model.url != undefined ? model.url : ""
    property bool pressed: false
    readonly property bool hasActionList: ((("hasActionList" in model) && (model.hasActionList == true)) || isSystemAction)
    property int contentSpacing: Kirigami.Units.largeSpacing * 1.5

    function getActionList() {
        return isSystemAction ? Tools.createSystemActionActions(i18n, GridView.view.model.favoritesModel, model.favoriteId) : GridView.view.model.actionListForRow(index);
    }

    width: GridView.view.cellWidth
    height: GridView.view.cellHeight
    Accessible.role: Accessible.MenuItem
    Accessible.name: model.display

    Component {
        id: iconComponent

        Item {
            anchors.centerIn: parent

            Kirigami.Icon {
                id: icon

                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                animated: false
                source: model.decoration + (forceSymbolicIcons ? "-symbolic" : "")
                roundToIconSize: width > Kirigami.Units.iconSizes.huge ? false : true
                isMask: iconColorOverride !== undefined
                color: iconColorOverride ?? "transparent"
            }
        }
    }
    Component {
        id: directoryViewComponent

        Rectangle {
            id: directoryBackgroundBox

            // anchors.fill: parent
            radius: width / 4
            //border.color: Kirigami.Theme.textColor
            //border.width: 2
            color: "#33000005"

            GridView {
                id: directoryGridView

                anchors.fill: parent
                anchors.margins: parent.width / 10
                cellWidth: (width / 2) * 0.9 > Kirigami.Units.iconSizes.small ? width / 2 : width
                cellHeight: cellWidth
                // TODO - don't use clip here for performance reasons
                clip: true
                z: 1 // Make in front of background
                interactive: false
                model: directoryModel

                delegate: Item {
                    width: directoryGridView.cellWidth
                    height: directoryGridView.cellHeight

                    Kirigami.Icon {
                        id: directoryIconItem

                        width: parent.width * 0.9
                        height: parent.height * 0.9
                        anchors.centerIn: parent
                        animated: false
                        source: model.decoration + (forceSymbolicIcons ? "-symbolic" : "")
                        roundToIconSize: width > Kirigami.Units.iconSizes.medium ? false : true
                    }
                }
            }
        }
    }
    Rectangle {
        // states: State {
        //     name: "dragging";
        //     when: displayBox.Drag.active
        //     PropertyChanges {
        //         target: displayBox;
        //         z: 10;
        //         //parent: Overlay.overlay
        //     }
        //     // ParentChange {
        //     //     target: displayBox
        //     //     parent: Overlay.overlay
        //     // }
        //     AnchorChanges {
        //         target: displayBox
        //         anchors.horizontalCenter: undefined
        //         anchors.verticalCenter: undefined
        //     }
        // }
        // Drag.onActiveChanged: {
        //     if (Drag.active) {
        //         displayBox.parent = Overlay.overlay
        //         anchors.horizontalCenter = undefined;
        //     } else {
        //         displayBox.parent = item
        //         displayBox.x = 5; displayBox.y = 5
        //         anchors.horizontalCenter = parent.horizontalCenter;
        //     }
        // }

        id: displayBox

        width: iconSize
        height: width
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: showLabel ? -(label.height + contentSpacing) / 2 : 0
        //y: (item.height / 2) - ((height + (showLabel ? label.height + contentSpacing : 0)) / 2)
        anchors.horizontalCenter: parent.horizontalCenter
        // anchors.verticalCenter: parent.verticalCenter - (showLabel ? label.height / 2 : 0)
        color: "transparent"
        // Drag.active: dragHandler.active
        // Drag.keys: ["grid-item"]
        // Drag.hotSpot.x: width / 2
        // Drag.hotSpot.y: height / 2
        //
        // Drag.onActiveChanged: {
        //     if (Drag.active) {
        //         dropAnimation.stop();
        //         var globalPos = displayBox.mapToItem(Overlay.overlay, 0, 0);
        //         displayBox.anchors.horizontalCenter = undefined;
        //         displayBox.anchors.verticalCenter = undefined;
        //         displayBox.parent = Overlay.overlay;
        //         displayBox.x = globalPos.x;
        //         displayBox.y = globalPos.y;
        //     } else {
        //         var localTargetX = (item.width - displayBox.width) / 2;
        //         var localTargetY = (item.height - displayBox.height) / 2 + displayBox.anchors.verticalCenterOffset;
        //         var overlayTarget = item.mapToItem(Overlay.overlay, localTargetX, localTargetY);
        //         animX.to = overlayTarget.x;
        //         animY.to = overlayTarget.y;
        //         dropAnimation.start();
        //     }
        // }

        // ParallelAnimation {
        //     id: dropAnimation
        //
        //     onFinished: {
        //         displayBox.parent = item;
        //         displayBox.anchors.horizontalCenter = displayBox.parent.horizontalCenter;
        //         displayBox.anchors.verticalCenter = displayBox.parent.verticalCenter;
        //     }
        //
        //     NumberAnimation {
        //         id: animX
        //
        //         target: displayBox
        //         property: "x"
        //         duration: Kirigami.Units.shortDuration
        //         easing.type: Easing.OutCubic
        //     }
        //     NumberAnimation {
        //         id: animY
        //
        //         target: displayBox
        //         property: "y"
        //         duration: Kirigami.Units.shortDuration
        //         easing.type: Easing.OutCubic
        //     }
        // }
        // DragHandler {
        //     id: dragHandler
        // }

        // Load either icon or directory view
        Loader {
            id: displayLoader

            anchors.fill: parent
            sourceComponent: isDirectory && !plasmoid.configuration.useDirectoryIcons ? directoryViewComponent : iconComponent
        }
    }
    PC3.Label {
        id: label

        visible: showLabel && !displayBox.Drag.active
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
        text: model.display
        color: drawerTheme.textColor

        anchors {
            top: displayBox.bottom
            topMargin: contentSpacing
            left: parent.left
            right: parent.right
        }
    }
}
