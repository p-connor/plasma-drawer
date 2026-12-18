import QtQuick
import QtQuick.Controls

Item {
    id: picker

    readonly property var dialogComponents: ({
            "rename": Qt.resolvedUrl("EditDialogRename.qml")
        // "addApp":      Qt.resolvedUrl("AddApplicationDialog.qml"),
        })

    function openDialog(type, params, callback) {
        const url = picker.dialogComponents[type];
        if (!url) {
            console.log("EditDialogOpener: Unknown dialog type:", type);
            return;
        }

        dialogLoader.setSource(url, {
            "params": params ?? {},
            "onSuccessCallback": callback ?? null
        });
    }

    Loader {
        id: dialogLoader

        anchors.fill: parent

        onLoaded: {
            item.open();
        }

        Connections {
            function onClosed() {
                dialogLoader.source = "";
            }

            target: dialogLoader.item
        }
    }
}
