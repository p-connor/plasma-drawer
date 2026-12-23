/***************************************************************************
 *   Copyright (C) 2014-2015 by Eike Hein <hein@kde.org>                   *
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
import QtQuick.Layouts
import org.kde.kitemmodels as KItemModels
import org.kde.ksvg as KSvg

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import org.kde.plasma.private.kicker as Kicker

PlasmoidItem {
    id: kicker

    property alias systemFavoritesModel: systemModel.favoritesModel
    property bool debugMode: false
    readonly property DrawerTheme drawerTheme: DrawerTheme {}
    readonly property Kicker.AppsModel appsModel: Kicker.AppsModel {
        autoPopulate: true
        flat: false
        showTopLevelItems: true
        sorted: false
        showSeparators: false
        paginate: false
        appletInterface: kicker
        appNameFormat: plasmoid.configuration.appNameFormat

        Component.onCompleted: {
            appsModel.refresh();
        }
    }

    signal reset
    signal requestEditDialog(string type, var params, var callback)

    function logModelChildren(model, leadingSpace = 0) {
        let spacing = Array(leadingSpace + 1).join(" ");
        // console.log(model.description);
        // console.log(model.data(model.index(0, 0), 0));

        var count = ("count" in model ? model.count : 1);

        for (let i = 0; i < count; i++) {
            let hasChildren = model.data(model.index(i, 0), 0x0107);

            console.log(spacing + `${model.data(model.index(i, 0), 0)} - ` +
            // + hasChildren ? `(${model.modelForRow(i).count}) - ` : ' - '
            `${model.data(model.index(i, 0), 0x0101)}, ` + `Deco: ${model.data(model.index(0, 0), 1)}, ` + `IsParent: ${model.data(model.index(i, 0), 0x0106)}, ` + `HasChildren: ${hasChildren}, ` + `Group: ${model.data(model.index(i, 0), 0x0102)}`);

            if (hasChildren || count > 1) {
                logModelChildren(model.modelForRow(i), leadingSpace + 2);
                continue;
            }
        }
    }

    // onActiveFocusItemChanged: {
    //     console.log("activeFocusItem", activeFocusItem);
    // }

    anchors.fill: parent
    preferredRepresentation: fullRepresentation
    compactRepresentation: null
    fullRepresentation: compactRepresentation

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Edit Applications...")
            icon.name: "kmenuedit"

            onTriggered: processRunner.runMenuEditor()
        }
    ]

    KickerProxyModel {
        id: proxyModel

        kickerSource: appsModel
        autoPopulate: false
        customActionDefinitions: ([
                {
                    id: "_entry_remove",
                    getAction: (entry, model, index) => {
                        if (!entry) {
                            return undefined;
                        }
                        let text = i18n("Remove");
                        let enabled = true;
                        if (entry._folderId) {
                            if (!model) {
                                return undefined;
                            } else {
                                let folderModel = model.modelForRow(index);
                                if (folderModel.count !== 0) {
                                    enabled = false;
                                    text = i18n("Remove (must be empty)");
                                }
                            }
                        }
                        return {
                            text,
                            icon: "remove",
                            actionId: "_entry_remove",
                            enabled
                        };
                    },
                    trigger: (model, index, argument) => {
                        model.deepRemove(index);
                    }
                },
                {
                    id: "_entry_duplicate",
                    getAction: entry => {
                        if (!!entry && !entry._folderId) {
                            return {
                                text: i18n("Duplicate"),
                                icon: "edit-duplicate",
                                actionId: "_entry_duplicate"
                            };
                        }
                    },
                    trigger: (model, index, argument) => {
                        model.insert(index + 1, model.get(index));
                    }
                },
                {
                    id: "_entry_empty_contents",
                    getAction: (entry, model, index) => {
                        if (!entry || !entry._folderId) {
                            return undefined;
                        }
                        let folderModel = model && model.modelForRow(index);
                        if (!folderModel || folderModel.count > 0) {
                            return {
                                text: i18n("Empty contents here"),
                                icon: "go-parent-folder-symbolic",
                                actionId: "_entry_empty_contents"
                            };
                        }
                    },
                    trigger: (model, index, argument) => {
                        let folderModel = model.modelForRow(index);
                        for (let i = folderModel.count - 1; i >= 0; i--) {
                            model.insert(index + 1, folderModel.get(i));
                            folderModel.remove(i);
                        }
                    }
                },
                {
                    id: "_entry_rename",
                    getAction: entry => {
                        if (!!entry && entry._folderId) {
                            return {
                                text: i18n("Rename"),
                                icon: "edit-rename",
                                actionId: "_entry_rename"
                            };
                        }
                    },
                    trigger: (model, index, argument) => {
                        let entry = model.get(index);
                        kicker.requestEditDialog("rename", {
                            existingName: entry.display
                        }, newName => {
                            model.setProperty(index, "display", newName);
                        });
                    }
                },
                {
                    id: "_add_app",
                    getAction: entry => {
                        if (!entry) {
                            return {
                                text: i18n("Add Apps"),
                                icon: "add",
                                actionId: "_add_app"
                            };
                        }
                    },
                    trigger: (model, index, argument) => {
                        kicker.requestEditDialog("addApp", {
                            allAppEntries: proxyModel.getAllSourceEntries(),
                            missingAppEntries: proxyModel.getMissingSourceEntries()
                        }, appEntriesToAdd => {
                            appEntriesToAdd.forEach(entry => model.append(entry));
                        });
                    }
                },
                {
                    id: "_create_folder",
                    getAction: entry => {
                        if (!entry) {
                            return {
                                text: i18n("Create Folder"),
                                icon: "folder-new-symbolic",
                                actionId: "_create_folder"
                            };
                        }
                    },
                    trigger: (model, index, argument) => {
                        model.createFolder(model.count);
                        kicker.requestEditDialog("rename", {
                            existingName: ""
                        }, newName => {
                            model.setProperty(model.count - 1, "display", newName);
                        });
                    }
                },
                {
                    id: "_edit_applications",
                    getAction: entry => {
                        if (!entry) {
                            return {
                                text: i18n("Edit Applications"),
                                icon: "kmenuedit",
                                actionId: "_edit_applications",
                            };
                        }
                    },
                    trigger: (model, index, argument) => {
                        processRunner.runMenuEditor();
                        return true;
                    }
                }
            ])

        onModelChanged: function () {
            modelWriteDebounceTimer.restart();
        }
        Component.onCompleted: {
            let initialSnapshot;
            if (plasmoid.configuration.drawerModel) {
                try {
                    initialSnapshot = JSON.parse(plasmoid.configuration.drawerModel);
                } catch (e) {
                    console.log("Failed to load configured drawerModel, resetting to default.", e);
                }
            }
            if (!initialSnapshot) {
                initialSnapshot = proxyModel.snapshotKickerModel(appsModel);
            }
            proxyModel.loadFromSnapshot(initialSnapshot);
        }
    }
    Timer {
        id: modelWriteDebounceTimer

        interval: 500

        onTriggered: {
            let snapshot = JSON.stringify(proxyModel.snapshot());
            plasmoid.configuration.drawerModel = snapshot;
        }
    }
    Component {
        id: compactRepresentation

        CompactRepresentation {}
    }
    Component {
        id: menuRepresentation

        MenuRepresentation {}
    }
    Connections {
        function onCountChanged() {
            if (systemFavoritesModel.count == 0) {
                plasmoid.configuration.showSystemActions = false;
            }
        }
        function onFavoritesChanged() {
            if (target.count > 0 && target.favorites.toString() != plasmoid.configuration.favoriteSystemActions.toString()) {
                plasmoid.configuration.favoriteSystemActions = target.favorites;
            }
        }

        target: systemFavoritesModel
    }
    Kicker.SystemModel {
        id: systemModel

        Component.onCompleted: {
            systemFavoritesModel.enabled = true;
            systemFavoritesModel.maxFavorites = 8;

            // Favorites set on MenuRepresentation visible instead to ensure that system actions are
            // available at set time
            // systemFavoritesModel.favorites = plasmoid.configuration.favoriteSystemActions;
        }
    }

    // Kicker.RunnerModel no longer has the deleteWhenEmpty property, which means we must filter
    // out the empty results sections ourselves using a wrapper FilterProxyModel
    KItemModels.KSortFilterProxyModel {
        id: runnerModel

        property alias query: kickerRunnerModel.query

        function modelForRow(proxyRow) {
            let sourceRow = runnerModel.mapToSource(runnerModel.index(proxyRow, 0)).row;
            return sourceModel.modelForRow(sourceRow);
        }

        filterRowCallback: (sourceRow, sourceParent) => {
            return sourceModel.modelForRow(sourceRow).count > 0;
        }

        sourceModel: Kicker.RunnerModel {
            id: kickerRunnerModel

            appletInterface: kicker
            runners: plasmoid.configuration.searchRunners

            onCountChanged: {
                for (let i = 0; i < count; i++) {
                    kickerRunnerModel.modelForRow(i).countChanged.connect(runnerModel.invalidateFilter);
                }
            }
        }
    }
    Item {
        id: dragProxy

        // Function to be called when the drop is ignored or a copy event
        property var onRestoreSource: null

        Drag.dragType: Drag.Automatic

        Drag.onDragFinished: function (dropAction) {
            if ((dropAction === Qt.IgnoreAction || dropAction === Qt.CopyAction) && typeof onRestoreSource === "function") {
                onRestoreSource(dropAction);
            }
        }
    }
    Kicker.ProcessRunner {
        id: processRunner
    }
}
