import QtQuick
import "../code/kickerRoles.js" as KickerRoles
import org.kde.plasma.private.kicker as Kicker

// Wraps a Kicker AbstractModel to allow for in-place modification.
// Can optionally be stored as exported json in the widget config
Item {
    id: root

    // Kicker model which will be used to source all entries.
    // This should be typed Kicker.AbstractModel but it's private :/
    required property var kickerSource

    // If true, will load kickerSource into internal model state on initialization
    property bool autoPopulate: true
    property ListModel rootModel: internal.modelForFolder("/")

    // List of custom actions and whether they should apply to entries
    property var customActionDefinitions: ([])

    signal modelChanged

    // Returns a JS object with the current model state which can be
    // loaded with loadFromSnapshot
    function snapshot() {
        const entries = {};
        const folders = {
            "/": []
        };
        internal.walkTree(root.rootModel, function (model, i, folderPrefix = "/") {
            let entry = model.get(i);
            let entryId;
            if (entry._folderId) {
                entryId = entry._folderId;
                folders[entryId] = [];
                entries[entryId] = entry;
            } else {
                entryId = entry.favoriteId;
            }
            folders[folderPrefix].push(entryId);
            return entryId;
        });
        return {
            entries,
            folders,
            removedSourceIds: [...internal.removedSourceIds]
        };
    }

    // Writes a JS object snapshot to the internal model state
    function loadFromSnapshot(snapshot) {
        let {
            entries,
            folders,
            removedSourceIds
        } = snapshot;
        internal.removedSourceIds = new Set(removedSourceIds || []);
        Object.keys(internal.folderModels).forEach(folderId => {
            if (folderId && !(folderId in folders)) {
                internal.removeFolderModel(folderId);
            }
        });

        Object.entries(folders).forEach(([folderId, childIds]) => {
            let model = internal.modelForFolder(folderId);

            // TODO: update list in place rather than clearing?
            model.clear();
            childIds.forEach(childId => {
                if (childId in entries) {
                    model.append(entries[childId]);
                    return;
                }

                // If childId not in entries, this is a source entry we can look up
                let [entryModel, i] = internal.findInKickerModel(childId) ?? [];
                let entry = entryModel && internal.createProxySourceEntry(entryModel, i);
                if (entry) {
                    model.append(entry);
                    if (internal.removedSourceIds.has(childId)) {
                        // This is an invalid state, just treat it as not removed since its in the model
                        internal.removedSourceIds.delete(childId);
                    }
                    return;
                }

                console.log("Warning: found no entry for id " + childId + " for folder " + folderId);
            });
        });

        internal.syncFromSourceModel();
    }

    // Snapshots a Kicker model in a JS object to be passed to loadFromSnapshot
    function snapshotKickerModel(model) {
        const entries = {};
        const folders = {
            "/": []
        };
        internal.walkTree(model, function (model, i, folderId = "/") {
            let entry = internal.createProxySourceEntry(model, i);
            let entryModel = model.modelForRow(i);
            if (entry.isParent && entryModel && "count" in entryModel) {
                let newFolderId = internal.getNewFolderId(folders);
                entry._folderId = newFolderId;
                folders[folderId].push(entry._folderId);
                entries[entry._folderId] = entry;
                folders[entry._folderId] = [];
                return newFolderId;
            } else if (entry.favoriteId) {
                folders[folderId].push(entry.favoriteId);
            }
        });
        return {
            entries,
            folders,
            removedSourceIds: []
        };
    }
    function getAllSourceEntries(model = root.kickerSource, getEntry = (model, i) => KickerRoles.readEntry(model, i)) {
        let entries = {};
        internal.walkTree(model, function (model, index) {
            var entry = getEntry(model, index);
            if (entry.favoriteId && !(entry.favoriteId in entries)) {
                entries[entry.favoriteId] = entry;
            }
        });
        return Object.values(entries).sort((a, b) => a.display.localeCompare(b.display));
    }
    function getMissingSourceEntries() {
        return Array.from(internal.removedSourceIds).map(favoriteId => internal.findInKickerModel(favoriteId)).filter(entry => entry !== undefined).map(([model, i]) => KickerRoles.readEntry(model, i)).sort((a, b) => a.display.localeCompare(b.display));
    }

    Component.onCompleted: function () {
        if (autoPopulate) {
            loadFromSnapshot(snapshotKickerModel(kickerSource));
        }
    }

    Connections {
        function onCountChanged() {
            internal.syncFromSourceModel();
        }

        target: root.kickerSource
    }

    // Private fields / methods
    QtObject {
        id: internal

        // Mapping of folder ID -> ListModel
        property var folderModels: ({})
        // Contains favorite ids of all removed source entries
        property var removedSourceIds: new Set()

        function modelForFolder(folderId = "/") {
            let model = folderModels[folderId];
            if (!model) {
                model = modelComponent.createObject(root, {});
                folderModels[folderId] = model;
            }
            return model;
        }

        // Removes a folder model (and any child folder models within it)
        function removeFolderModel(folderId) {
            let model = internal.folderModels[folderId];
            if (!model) {
                return;
            }
            // Also clear all child folders
            for (let i = 0; i < model.count; i++) {
                let entry = model.get(i);
                if (entry._folderId) {
                    removeFolderModel(folderId);
                }
            }
            delete internal.folderModels[folderId];
            model.destroy();
        }

        // Returns a new unique folder id out of folders
        function getNewFolderId(folders = folderModels) {
            let folderPrefix = "folder:";
            let id = folderPrefix + generateUuid();
            while (id in folders) {
                id = folderPrefix + generateUuid();
            }
            return id;
        }

        // Generates a uuid
        function generateUuid() {
            return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function (c) {
                var r = Math.random() * 16 | 0;
                var v = c === 'x' ? r : (r & 0x3 | 0x8);
                return v.toString(16);
            });
        }

        // Returns [model, index] for an item within kickerSource with role matching
        // targetValue, or undefined if not found
        function findInKickerModel(targetValue, role = "favoriteId") {
            return findInModel(root.kickerSource, (m, i) => KickerRoles.readEntryRole(m, i, role) === targetValue);
        }
        // Returns [model, index] for an item within rootModel with role matching
        // targetValue, or undefined if not found
        function findInDrawerModel(targetValue, role = "favoriteId") {
            return findInModel(root.rootModel, (m, i) => m.get(i)[role] === targetValue);
        }
        function findInModel(model, predicate) {
            let found = undefined;
            if (typeof predicate === "function") {
                walkTree(model, (model, i) => {
                    if (predicate(model, i)) {
                        found = [model, i];
                        return true;
                    }
                });
            }
            return found;
        }

        // Calls applicator(model, index, parentData) once per visited node.
        // If applicator returns true, the walk stops
        // Any other return value is passed to the children as parentData
        function walkTree(model, applicator, parentData = undefined) {
            if (model === undefined || model === null || typeof model !== "object" || !("count" in model))
                return;

            for (let i = 0; i < model.count; i++) {
                let newParentData = applicator(model, i, parentData);
                if (newParentData === true) {
                    return;
                }
                walkTree(model.modelForRow(i), applicator, newParentData);
            }
        }

        // Returns all eligible custom actions for an entry
        function getCustomActions(entry, model, index) {
            return root.customActionDefinitions.map(actionDef => actionDef.getAction(entry, model, index)).filter(action => action !== undefined);
        }

        // Creates an internal entry for a Kicker source entry
        function createProxySourceEntry(kickerModel, index) {
            const entry = KickerRoles.readEntry(kickerModel, index);
            entry.hasActionList = entry.hasActionList || internal.getCustomActions(entry).length > 0;
            return entry;
        }

        // Removes entries no longer in source model, and adds any new entries to root
        function syncFromSourceModel() {
            let allKickerEntries = getAllSourceEntries(root.kickerSource, internal.createProxySourceEntry);
            let allKickerEntriesMap = allKickerEntries.reduce(function (acc, entry) {
                acc[entry.favoriteId] = entry;
                return acc;
            }, {});
            let allDrawerEntries = [];
            let allDrawerEntryIds = new Set();
            walkTree(root.rootModel, function (model, index) {
                var entry = model.get(index);
                if (entry.favoriteId) {
                    allDrawerEntryIds.add(entry.favoriteId);
                    allDrawerEntries.push({
                        model,
                        index,
                        entry
                    });
                }
            });

            // First update all source entries to match source
            allDrawerEntries.forEach(({
                    model,
                    index,
                    entry
                }) => {
                let kickerEntry = allKickerEntriesMap[entry.favoriteId];
                if (kickerEntry) {
                    model.set(index, kickerEntry);
                }
            });

            // Then remove all drawer entries no longer in source
            allDrawerEntries.filter(({
                    entry
                }) => !(entry.favoriteId in allKickerEntriesMap)).forEach(({
                    model,
                    index,
                    entry
                }) => {
                model.remove(index);
            });

            // Finally add all new kicker entries not marked as removed
            Object.keys(allKickerEntriesMap).filter(kickerId => !allDrawerEntryIds.has(kickerId) && !removedSourceIds.has(kickerId)).forEach(favoriteId => root.rootModel.append(allKickerEntriesMap[favoriteId]));
        }
    }
    Component {
        id: modelComponent

        ListModel {
            id: listModel

            function modelForRow(index) {
                if (index < 0 || index > count) {
                    return undefined;
                }
                return internal.folderModels[get(index)._folderId];
            }
            function actionListForRow(index) {
                if (index === undefined) {
                    return internal.getCustomActions(undefined, listModel, undefined);
                }

                let entry = get(index);
                let customActions = internal.getCustomActions(entry, listModel, index);
                let sourceActions = [];
                let sourceEntry = internal.findInKickerModel(entry.favoriteId);
                if (sourceEntry) {
                    sourceActions = KickerRoles.readEntryRole(sourceEntry[0], sourceEntry[1], "actionList");
                }
                let allActions = [...customActions, ...(customActions.length && sourceActions.length ? [
                            {
                                type: "separator"
                            }
                        ] : []), ...sourceActions];
                return allActions.length > 0 ? allActions : undefined;
            }
            function trigger(index, actionId, argument) {
                let customAction = actionId && root.customActionDefinitions.find(actionDef => actionDef.id === actionId);
                if (customAction) {
                    customAction.trigger(this, index, argument);
                    return;
                }
                let sourceEntry = internal.findInKickerModel(get(index).favoriteId);
                if (sourceEntry) {
                    sourceEntry[0].trigger(sourceEntry[1], actionId, argument);
                }
            }
            function sourceEntryForUrl(url) {
                let sourceEntry = internal.findInKickerModel(url, "url");
                if (sourceEntry) {
                    return KickerRoles.readEntry(sourceEntry[0], sourceEntry[1]);
                }
                return undefined;
            }
            function moveRow(from, to) {
                move(from, to, 1);
            }
            function deepRemove(index) {
                if (index < 0 || index > count) {
                    return;
                }
                let entry = Object.assign({}, get(index));
                if (entry._folderId) {
                    internal.removeFolderModel(entry._folderId);
                }
                remove(index);
                if (entry.favoriteId && internal.findInDrawerModel(entry.favoriteId) === undefined) {
                    internal.removedSourceIds.add(entry.favoriteId);
                }
            }
            function createFolder(index) {
                if (index < 0 || index > count) {
                    return;
                }
                let newId = internal.getNewFolderId();
                internal.modelForFolder(newId);
                let folderEntry = {
                    display: i18n("Folder"),
                    decoration: "folder",
                    isParent: true,
                    _folderId: newId
                };
                folderEntry.hasActionList = internal.getCustomActions(folderEntry).length > 0;
                insert(index, folderEntry);
                return newId;
            }

            onDataChanged: () => root.modelChanged()
            onRowsRemoved: () => root.modelChanged()
            onRowsMoved: () => root.modelChanged()
            onRowsInserted: (parent, first, last) => {
                root.modelChanged();
                for (let i = first; i < last + 1; i++) {
                    let added = get(i);
                    if (added && added.favoriteId && internal.removedSourceIds.has(added.favoriteId)) {
                        internal.removedSourceIds.delete(added.favoriteId);
                    }
                }
            }
            // On first insertion custom roles aren't populated in delegates, so pre-populate
            // possible roles with a dummy element and clear
            Component.onCompleted: {
                append({
                    display: "",
                    decoration: "",
                    description: "",
                    favoriteId: "",
                    url: Qt.url(""),
                    isParent: false,
                    hasActionList: false,
                    disabled: false
                });
                clear();
            }
        }
    }
}
