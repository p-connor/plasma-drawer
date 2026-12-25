import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PC3

Kirigami.Dialog {
    id: root

    property var params: ({
            missingAppEntries: undefined,
            allAppEntries: undefined
        })

    // Called with (appEntriesToAdd[])
    property var onSuccessCallback: null

    title: i18n("Add Apps")
    padding: Kirigami.Units.largeSpacing
    standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
    showCloseButton: false
    flatFooterButtons: false
    preferredWidth: Kirigami.Units.gridUnit * 16
    maximumHeight: Kirigami.Units.gridUnit * 32

    // Overlay sizing is bugged, so we reparent
    Overlay.modal: Rectangle {
        parent: root.parent
        anchors.fill: parent
        color: "#80000000"
    }

    onAccepted: {
        onSuccessCallback(listView.getCheckedEntries());
    }

    ListView {
        id: listView

        property var checkedIndexes: new Set()

        function getCheckedEntries() {
            let checked = model.filter((_entry, index) => checkedIndexes.has(index));
            let cleaned = checked.map(entry => {
                let copy = Object.assign({}, entry);
                delete copy.section;
                return copy;
            });
            let seen = new Set();
            let unique = cleaned.filter(entry => {
                if (seen.has(entry.favoriteId))
                    return false;
                seen.add(entry.favoriteId);
                return true;
            });
            return unique;
        }

        implicitWidth: Kirigami.Units.gridUnit * 16
        implicitHeight: Kirigami.Units.gridUnit * 20
        section.property: "section"
        section.criteria: ViewSection.FullString
        model: {
            let missing = params.missingAppEntries.map(entry => Object.assign({}, entry, {
                    section: "missing"
                }));
            let all = params.allAppEntries.map(entry => Object.assign({}, entry, {
                    section: "all"
                }));
            return [...missing, ...all];
        }

        section.delegate: PC3.Label {
            id: sectionText

            required property string section

            text: section === "missing" ? i18n("Missing") : i18n("All")
            font.pixelSize: 16
        }
        delegate: CheckDelegate {
            text: modelData.display || "none"
            icon.source: modelData.decoration || ""
            checked: listView.checkedIndexes.has(index)

            onToggled: checked ? listView.checkedIndexes.add(index) : listView.checkedIndexes.delete(index)
        }
    }
}
