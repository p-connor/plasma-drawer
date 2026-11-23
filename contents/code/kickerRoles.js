.pragma library

// Copied from https://invent.kde.org/plasma/plasma-workspace/-/blob/master/applets/kicker/actionlist.h
var RoleIds = {
    display: 0,                 // Qt::DisplayRole
    decoration: 1,              // Qt::DecorationRole
    description: 257,
    group: 258,
    favoriteId: 259,
    isSeparator: 260,
    isDropPlaceholder: 261,
    isParent: 262,
    hasChildren: 263,
    hasActionList: 264,
    actionList: 265,
    url: 266,
    disabled: 267,
    isMultilineText: 268,
    displayWrapped: 269,
    compactName: 270,
    compactNameWrapped: 271,
    isNewlyInstalled: 272
}

var DefaultRoles = [
    "favoriteId",
    "url",
    "display",
    "decoration",
    "description",
    "hasActionList",
    "hasChildren",
    "disabled"
]

function readEntry(model, row, rolesToRead = DefaultRoles) {
    var idx = model.index(row, 0)
    var out = {}
    for (var i = 0; i < rolesToRead.length; ++i) {
        let role = readEntryRole(model, row, rolesToRead[i]);
        if (role) {
            out[rolesToRead[i]] = role;
        }
    }
    return out
}

function readEntryRole(model, row, role) {
    return model.data(model.index(row, 0), RoleIds[role])
}
