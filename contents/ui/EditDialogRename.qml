import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.PromptDialog {
    id: textPromptDialog

    property var params: ({
            existingName: undefined
        })
    // Called with (newName)
    property var onSuccessCallback: null

    title: i18n("Rename Item")
    standardButtons: Kirigami.Dialog.NoButton
    preferredWidth: Kirigami.Units.gridUnit * 16

    // Overlay sizing is bugged, so we reparent
    Overlay.modal: Rectangle {
        parent: textPromptDialog.parent
        anchors.fill: parent
        color: "#80000000"
    }
    customFooterActions: [
        Kirigami.Action {
            text: i18n("Rename")
            icon.name: "dialog-ok"
            enabled: textField.text !== ""

            onTriggered: {
                onSuccessCallback(textField.text);
                textPromptDialog.close();
            }
        },
        Kirigami.Action {
            text: i18n("Cancel")
            icon.name: "dialog-cancel"

            onTriggered: {
                textPromptDialog.close();
            }
        }
    ]

    ColumnLayout {
        TextField {
            id: textField

            Layout.fillWidth: true
            placeholderText: i18n("New name")
            text: params.existingName || ""
        }
    }
}
