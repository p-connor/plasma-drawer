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

import QtQuick
import QtQuick.Controls
import "../code/kickerRoles.js" as KickerRoles

//import org.kde.draganddrop
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons

import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.extras as PlasmaExtras

// ItemGridView sets implicit size based on assigned numberColumns, numberRows, iconSize.
// Setting width or height explicitly will cause the assigned number of columns or rows to
// grow or shrink to fill the space.
FocusScope {
    id: itemGrid

    property bool dragEnabled: true
    property bool showLabels: true
    property bool setIconColorBasedOnTheme: false
    property bool forceSymbolicIcons: false
    property int iconSize: Kirigami.Units.iconSizes.large
    // If unset, fill any assigned width / height with implicitly sized cells
    property int numberColumns: width != undefined ? Math.floor(width / implicitCellWidth) : 3
    property int numberRows: height != undefined ? Math.floor(height / implicitCellHeight) : 3
    property int cellContentSpacing: Kirigami.Units.largeSpacing * 1.5
    property int implicitCellWidth: implicitCellHeight * (showLabels ? 1.1 : 1)
    property int implicitCellHeight: iconSize + (cellContentSpacing * 2) + (showLabels ? labelRef.implicitHeight + cellContentSpacing : 0) + highlightRef.marginHints.bottom + highlightRef.marginHints.top
    readonly property alias cellWidth: gridView.cellWidth
    readonly property alias cellHeight: gridView.cellHeight
    property alias model: gridView.model
    property alias currentIndex: gridView.currentIndex
    property alias currentItem: gridView.currentItem
    property alias contentItem: gridView.contentItem
    property alias contentY: gridView.contentY
    property alias count: gridView.count
    property alias flow: gridView.flow
    property alias snapMode: gridView.snapMode
    property alias hoverEnabled: mouseArea.hoverEnabled
    property alias populateTransition: gridView.populate

    function itemAtIndex(index) {
        return gridView.itemAtIndex(index);
    }
    function currentRow() {
        if (currentIndex == -1) {
            return -1;
        }

        return Math.floor(currentIndex / numberColumns);
    }
    function currentCol() {
        if (currentIndex == -1) {
            return -1;
        }

        return currentIndex - (currentRow() * numberColumns);
    }
    function lastRow() {
        return numberRows - 1;
    }
    function trySelect(row, col) {
        if (count) {
            // Constrains between 0 and numberRows - 1
            row = Math.min(Math.max(row, 0), numberRows - 1);
            col = Math.min(Math.max(col, 0), numberColumns - 1);
            currentIndex = Math.min(((row * numberColumns) + col), count - 1);

            gridView.forceActiveFocus();
        }
    }
    function trigger(index) {
        if (gridView.model.modelForRow(index) != null) {
            appsGrid.tryEnterDirectory(index);
        } else if ("trigger" in gridView.model) {
            gridView.model.trigger(index, "", null);
            root.toggle();
        }
    }
    function forceLayout() {
        gridView.forceLayout();
    }
    function openActionMenu(x, y, actionList) {
        if (actionList && "length" in actionList && actionList.length > 0) {
            actionMenu.actionList = actionList;
            actionMenu.targetIndex = currentIndex;
            actionMenu.open(x, y);
        }
    }

    implicitWidth: scrollView.implicitWidth + scrollView.ScrollBar.vertical.width
    implicitHeight: scrollView.implicitHeight
    Keys.forwardTo: [gridView]

    ActionMenu {
        id: actionMenu

        property int targetIndex: -1

        visualParent: gridView

        onActionClicked: function (actionId, actionArgument) {
            let closeRequested = model.trigger(targetIndex, actionId, actionArgument);
            if (closeRequested) {
                root.toggle();
            }
        }
        onClosed: {
            currentIndex = -1;
        }
    }
    PlasmaExtras.Highlight {
        id: highlightRef

        visible: false
    }
    PC3.Label {
        id: labelRef

        visible: false
    }
    // TODO: Move off of ScrollView as it hijacks up/down key events
    // See https://code.qt.io/cgit/qt/qtdeclarative.git/tree/src/quicktemplates/qquickscrollview.cpp?h=6.9.3#n642
    PC3.ScrollView {
        id: scrollView

        implicitWidth: gridView.implicitWidth + ScrollBar.vertical.width
        implicitHeight: gridView.implicitHeight
        width: parent.width - ScrollBar.vertical.width
        height: parent.height
        rightPadding: ScrollBar.vertical.width
        anchors.left: parent.left
        anchors.leftMargin: ScrollBar.vertical.width
        anchors.verticalCenter: parent.verticalCenter
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.interactive: true
        focus: true

        GridView {
            id: gridView

            property var lastActiveFocusIndex: undefined

            implicitWidth: numberColumns * implicitCellWidth
            implicitHeight: numberRows * implicitCellHeight
            cellWidth: width / numberColumns
            cellHeight: height / numberRows
            width: parent.availableWidth
            height: parent.availableHeight
            focus: true
            visible: model
            currentIndex: -1
            // clip: true

            keyNavigationWraps: false
            boundsBehavior: Flickable.StopAtBounds
            snapMode: GridView.SnapToRow
            flickDeceleration: 4000
            highlightFollowsCurrentItem: true
            highlightMoveDuration: 0

            highlight: PlasmaExtras.Highlight {
                visible: gridView.highlightFollowsCurrentItem && !dropArea.containsDrag
            }
            delegate: ItemGridDelegate {
                showLabel: itemGrid.showLabels
                iconColorOverride: itemGrid.setIconColorBasedOnTheme && drawerTheme.usingCustomTheme ? drawerTheme.iconColor : undefined
                forceSymbolicIcons: itemGrid.forceSymbolicIcons
                contentSpacing: itemGrid.cellContentSpacing

                DebugRect {}
            }
            move: Transition {
                NumberAnimation {
                    properties: "x,y"
                    duration: Kirigami.Units.veryLongDuration / plasmoid.configuration.animationSpeedMultiplier
                    easing.type: Easing.OutCubic
                }
            }
            displaced: Transition {
                NumberAnimation {
                    properties: "x,y"
                    duration: Kirigami.Units.veryLongDuration / plasmoid.configuration.animationSpeedMultiplier
                    easing.type: Easing.OutCubic
                }
            }

            onModelChanged: {
                currentIndex = -1;
                if (model && !model.actionListForRow) {
                    // Capture model using var
                    var m = model;
                    m.actionListForRow = function (row) {
                        return KickerRoles.readEntryRole(m, row, "actionList");
                    };
                }
            }
            onActiveFocusChanged: {
                if (activeFocus) {
                    currentIndex = lastActiveFocusIndex ?? 0;
                } else {
                    lastActiveFocusIndex = currentIndex;
                    currentIndex = -1;
                }
            }
            Keys.onPressed: function (event) {
                function accept(event) {
                    // Take focus on forwarded key events
                    if (!gridView.activeFocus) {
                        gridView.forceActiveFocus();
                    }
                    event.accepted = true;
                }

                // Returns true if nothing was previously selected
                function ensureSelection(event) {
                    if (currentIndex == -1) {
                        currentIndex = 0;
                        accept(event);
                        return true;
                    }
                    return false;
                }

                switch (event.key) {
                case Qt.Key_Up:
                    if (!ensureSelection(event) && currentRow() != 0) {
                        accept(event);
                        moveCurrentIndexUp();
                        positionViewAtIndex(currentIndex, GridView.Contain);
                    }
                    break;
                case Qt.Key_Down:
                    if (!ensureSelection(event) && currentRow() < itemGrid.lastRow()) {
                        // moveCurrentIndexDown() doesn't handle spatial nav down into partial rows.
                        accept(event);
                        var columns = Math.floor(width / cellWidth);
                        var newIndex = currentIndex + columns;
                        currentIndex = Math.min(newIndex, count - 1);
                        positionViewAtIndex(currentIndex, GridView.Contain);
                    }
                    break;
                case Qt.Key_Left:
                    if (!ensureSelection(event) && !(event.modifiers & Qt.ControlModifier) && currentCol() != 0) {
                        accept(event);
                        moveCurrentIndexLeft();
                    }
                    break;
                case Qt.Key_Right:
                    if (!ensureSelection(event) && !(event.modifiers & Qt.ControlModifier) && currentCol() != numberColumns - 1 && currentIndex != count - 1) {
                        accept(event);
                        moveCurrentIndexRight();
                    }
                    break;
                case Qt.Key_PageUp:
                    if (currentRow() != 0) {
                        accept(event);
                        trySelect(currentRow() - rowsInPage, currentCol());
                        positionViewAtIndex(currentIndex, GridView.Beginning);
                    }
                    break;
                case Qt.Key_PageDown:
                    if (currentRow() != numberRows - 1) {
                        accept(event);
                        trySelect(currentRow() + numberRows, currentCol());
                        positionViewAtIndex(currentIndex, GridView.Beginning);
                    }
                    break;
                case Qt.Key_Menu:
                    if (currentItem && currentItem.hasActionList) {
                        accept(event);
                        openActionMenu(currentItem.x, currentItem.y, currentItem.getActionList());
                    }
                    break;
                case Qt.Key_Enter:
                case Qt.Key_Return:
                    if (currentIndex != -1) {
                        accept(event);
                        itemGrid.trigger(currentIndex);
                    }
                    break;
                }
            }

            DropArea {
                id: dropArea

                property int placeholderIndex: -1
                readonly property string dragEntryMimeFormat: "application/x-p-connor-plasma-drawer-entry"
                readonly property int scrollEdgeThreshold: itemGrid.cellHeight * 0.25
                
                function getEntryData(event) {
                    if (event.formats.includes(dragEntryMimeFormat)) {
                        return deserializeEntry(event.getDataAsString(dragEntryMimeFormat));
                    } else if (event.urls.length === 1) {
                        return model.sourceEntryForUrl(event.urls[0]);
                    }
                    return undefined;
                }
                // Converts raw string back to Qt types
                function deserializeEntry(stringEntry) {
                    let entry = JSON.parse(stringEntry);
                    entry.url = entry.url ? Qt.url(entry.url) : undefined;
                    return entry;
                }

                anchors.fill: parent

                onEntered: function (event) {
                    if (!(event.supportedActions & (Qt.MoveAction | Qt.CopyAction)) || !getEntryData(event)) {
                        event.ignore();
                        return;
                    }
                    var cPos = mapToItem(gridView.contentItem, event.x, event.y);
                    var index = gridView.indexAt(cPos.x, cPos.y);
                    var targetIndex = index === -1 ? model.count : index;

                    model.insert(targetIndex, {
                        display: "",
                        decoration: "",
                        url: Qt.url("")
                    });
                    placeholderIndex = targetIndex;
                }
                onPositionChanged: function (event) {
                    if (event.y < scrollEdgeThreshold && gridView.contentY > gridView.originY) {
                        autoScrollAnimation.scrollDirection = -1;
                        return;
                    } else if (event.y > gridView.height - scrollEdgeThreshold && gridView.contentY < gridView.originY + gridView.contentHeight - gridView.height) {
                        autoScrollAnimation.scrollDirection = 1;
                        return;
                    } else {
                        autoScrollAnimation.scrollDirection = 0;
                    }
                    var cPos = mapToItem(gridView.contentItem, event.x, event.y);
                    var index = gridView.indexAt(cPos.x, cPos.y);
                    var cellPos = Qt.point(gridView.cellWidth * (index % itemGrid.numberColumns), gridView.cellHeight * (Math.floor(index / itemGrid.numberColumns)));
                    var relPos = Qt.point(cPos.x - cellPos.x, cPos.y - cellPos.y);

                    var targetIndex = index;
                    if (index === -1) {
                        // When below all entries
                        targetIndex = model.count - 1;
                    } else if (relPos.x > gridView.cellWidth / 2) {
                        // Right half
                        if (placeholderIndex > index && (index + 1) % numberColumns !== 0 && index !== model.count - 1) {
                            targetIndex = index + 1;
                        }
                    } else {
                        // Left half
                        if (placeholderIndex < index && (index % numberColumns !== 0) && index !== 0) {
                            targetIndex = index - 1;
                        }
                    }
                    var inSweetSpot = false;
                    var inSweetSpot = relPos.x > gridView.cellWidth / 4 && relPos.x < (gridView.cellWidth * 3 / 4) && relPos.y > gridView.cellHeight / 4 && relPos.y < (gridView.cellHeight * 3 / 4);
                    // var inSweetSpot = displayBox.contains(displayBox.mapFromItem(dropArea, event.x, event.y));

                    if (index !== -1 && model.get(index).isParent) {
                        if (inSweetSpot) {
                            if (!sweetSpotDwellTimer.running) {
                                sweetSpotDwellTimer.startOnIndex(index);
                            }
                            if (gapDwellTimer.running) {
                                gapDwellTimer.stop();
                            }
                        } else {
                            if (!gapDwellTimer.running || (gapDwellTimer.running && gapDwellTimer.targetIndex !== targetIndex)) {
                                gapDwellTimer.startOnIndex(targetIndex);
                            }
                            if (sweetSpotDwellTimer.running) {
                                sweetSpotDwellTimer.stop();
                            }
                        }
                        return;
                    }
                    if (gapDwellTimer.running || sweetSpotDwellTimer.running) {
                        gapDwellTimer.stop();
                        sweetSpotDwellTimer.stop();
                    }

                    if (index !== placeholderIndex && targetIndex !== placeholderIndex && !inSweetSpot) {
                        model.moveRow(placeholderIndex, targetIndex);
                        placeholderIndex = targetIndex;
                    }
                }
                onDropped: function (event) {
                    // Internally accepted, treat copy as a move and don't restore source
                    autoScrollAnimation.scrollDirection = 0;
                    dragProxy.onRestoreSource = null;
                    let entryData = getEntryData(event);
                    console.log("dropped entry:", JSON.stringify(entryData));
                    event.acceptProposedAction();
                    model.remove(placeholderIndex);
                    model.insert(placeholderIndex, entryData);
                    sweetSpotDwellTimer.stop();
                    gapDwellTimer.stop();
                }
                onExited: function (event) {
                    autoScrollAnimation.scrollDirection = 0;
                    model.remove(placeholderIndex);
                    sweetSpotDwellTimer.stop();
                    gapDwellTimer.stop();
                }

                DragDwellTimer {
                    id: sweetSpotDwellTimer

                    property int targetIndex: -1
                    property var targetItem: null

                    function startOnIndex(index) {
                        targetItem = gridView.itemAtIndex(index);
                        if (targetItem === null) {
                            return;
                        }
                        var dpos = gridView.mapFromItem(targetItem, targetItem.displayBox.x, targetItem.displayBox.y);
                        width = targetItem.displayBox.width;
                        height = targetItem.displayBox.height;
                        highlight.radius = width / 4;

                        x = dpos.x;
                        y = dpos.y;
                        targetIndex = index;
                        restart();
                    }

                    onTriggered: {
                        appsGrid.tryEnterDirectory(targetIndex);
                    }
                }
                DragDwellTimer {
                    id: gapDwellTimer

                    property int targetIndex: -1

                    function startOnIndex(index) {
                        targetIndex = index;
                        restart();
                    }

                    showHighlight: false
                    interval: Kirigami.Units.longDuration * 1

                    onTriggered: {
                        model.moveRow(dropArea.placeholderIndex, targetIndex);
                        dropArea.placeholderIndex = targetIndex;
                    }
                }
                FrameAnimation {
                    id: autoScrollAnimation
                    // number of pixels / second
                    property real scrollSpeed: itemGrid.cellHeight * 4
                    property int scrollDirection: 0

                    running: scrollDirection !== 0

                    onTriggered: {
                        let delta = scrollDirection * scrollSpeed * frameTime;

                        let minY = gridView.originY;
                        let maxY = Math.max(minY, gridView.originY + gridView.contentHeight - gridView.height);

                        gridView.contentY = Math.max(minY, Math.min(maxY, gridView.contentY + delta));
                    }
                }
                DebugRect {
                    color: "white"
                    anchors.topMargin: dropArea.height - dropArea.scrollEdgeThreshold
                }
                DebugRect {
                    color: "white"
                    anchors.bottomMargin: dropArea.height - dropArea.scrollEdgeThreshold
                }
            }
            MouseArea {
                id: mouseArea

                property int pressX: -1
                property int pressY: -1

                function updatePositionProperties(x, y) {
                    var cPos = mapToItem(gridView.contentItem, x, y);
                    var index = gridView.indexAt(cPos.x, cPos.y);
                    gridView.currentIndex = index;
                    //itemGrid.focus = true;

                    return index;
                }

                anchors.fill: parent
                anchors.bottomMargin: 2 // Prevents autoscrolling down when mouse at bottom of grid

                acceptedButtons: Qt.LeftButton | Qt.RightButton
                enabled: itemGrid.enabled
                hoverEnabled: enabled

                onPressed: function (mouse) {
                    mouse.accepted = true;
                    updatePositionProperties(mouse.x, mouse.y);
                    itemGrid.focus = true;
                    pressX = mouse.x;
                    pressY = mouse.y;

                    if (mouse.button == Qt.RightButton) {
                        if (gridView.currentItem && gridView.currentItem.hasActionList) {
                            openActionMenu(mouse.x, mouse.y, gridView.currentItem.getActionList());
                        } else {
                            let unassociatedActions = gridView.model.actionListForRow();
                            if (unassociatedActions.length > 0) {
                                openActionMenu(mouse.x, mouse.y, unassociatedActions);
                            }
                        }
                    }
                }
                onReleased: function (mouse) {
                    mouse.accepted = true;
                    itemGrid.focus = true;
                    if (gridView.currentItem) {
                        itemGrid.trigger(gridView.currentIndex);
                    } else {//if (!dragHelper.dragging) {
                        // TODO - pass mouse events down to root instead
                        if (mouse.button !== Qt.RightButton) {
                            root.leave();
                        }
                    }

                    pressX = -1;
                    pressY = -1;
                }
                onPressAndHold: function (mouse) {
                    var cPos = mapToItem(gridView.contentItem, mouse.x, mouse.y);
                    var item = gridView.itemAt(cPos.x, cPos.y);

                    if (!item) {
                        return;
                    }

                    item.displayBox.grabToImage(function (result) {
                        dragProxy.Drag.imageSource = result.url;
                        dragProxy.Drag.hotSpot.x = item.displayBox.width / 2;
                        dragProxy.Drag.hotSpot.y = item.displayBox.height / 2;
                        // We only mark CopyAction as supported to ensure that dragging out of the widget
                        // only allows copy. We still treat all internally-initiated drags as moves
                        dragProxy.Drag.supportedActions = Qt.CopyAction;
                        let entry = model.get(item.itemIndex);
                        var entryAsString = JSON.stringify(entry);
                        dragProxy.Drag.mimeData = ({
                                [dropArea.dragEntryMimeFormat]: entryAsString,
                                "text/uri-list": (entry.url && entry.url.toString()) || []
                            });
                        // Scope variables for onRestoreSource
                        var m = model;
                        var i = item.itemIndex;
                        var des = dropArea.deserializeEntry;
                        dragProxy.onRestoreSource = function () {
                            m.insert(i, des(entryAsString));
                        };
                        dragProxy.Drag.active = true;
                        model.remove(item.itemIndex);
                    });
                }
                onPositionChanged: function (mouse) {
                    updatePositionProperties(mouse.x, mouse.y);
                }
                onContainsMouseChanged: {
                    if (!containsMouse) {
                        if (!actionMenu.opened) {
                            gridView.currentIndex = -1;
                        }

                        pressX = -1;
                        pressY = -1;
                        //hoverEnabled = false;
                    }
                }
            }
        }
    }
}
