/*
    SPDX-FileCopyrightText: 2014 David Edmundson <davidedmundson@kde.org>
    SPDX-FileCopyrightText: 2014, 2015 Kai Uwe Broulik <kde@privat.broulik.de>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2 // just for desktop-styled context menus
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Dialogs

import org.kde.draganddrop as DragDrop

import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    switchWidth: Kirigami.Units.gridUnit * 5
    switchHeight: Kirigami.Units.gridUnit * 5

    width: Kirigami.Units.gridUnit * 25 // default size for fullRepresentation
    height: Kirigami.Units.gridUnit * 25 // default size for fullRepresentation

    expandedOnDragHover: true

    Plasmoid.icon: "knotes-symbolic"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // this isn't a frameSVG, the default SVG margins take up around 7% of the frame size, so we use that
    readonly property int horizontalMargins: Math.round(fullRepresentationItem.width * 0.07)
    readonly property int verticalMargins: Math.round(fullRepresentationItem.height * 0.07)
    readonly property PlasmaComponents3.TextArea mainTextArea: (fullRepresentationItem as FullRepresentation)?.mainTextArea
    readonly property bool inPanel: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.RightEdge,PlasmaCore.Types.BottomEdge, PlasmaCore.Types.LeftEdge].includes(Plasmoid.location)
    readonly property bool compactInPanel: inPanel && !!compactRepresentationItem?.visible
    // In a panel when it is translucent, the panel background is used, so we use the normal text color, and remove any margins.
    property bool noBackground: false // binding in onCompleted to avoid binding loop

    property Note note: noteManager.loadNote(Plasmoid.configuration.noteId, Plasmoid.id);

    readonly property bool customColor: Plasmoid.configuration.color === "custom"

    // define colors used for icons in ToolButtons and for text in TextArea.
    // this is deliberately _NOT_ the theme color as we are over a known bright background!
    // except in a panel when it is translucent, the panel background is used, so we use the normal text color.
    // an unknown colour over a known colour is a bad move as you end up with white on yellow.
    // a custom text color is the user's explicit choice, so it wins everywhere, panel included.
    readonly property color textIconColor: {
        if (Plasmoid.configuration.useCustomTextColor) {
            return Plasmoid.configuration.customTextColor;
        } else if (noBackground) {
            return Kirigami.Theme.textColor;
        } else if (root.customColor) {
            return Kirigami.ColorUtils.brightnessForColor(Plasmoid.configuration.customColor) === Kirigami.ColorUtils.Dark ? "#dfdfdf" : "#202020";
        } else if (Plasmoid.configuration.color === "black" || Plasmoid.configuration.color === "translucent-light") {
            return "#dfdfdf";
        }
        return "#202020";
    }

    property bool scheduledForDestruction: false
    Plasmoid.onDestroyedChanged: destroyed => scheduledForDestruction = destroyed

    onExternalData: (mimetype, data) => {
        // if we dropped a text file, we want its contents,
        // otherwise we take the external data verbatim
        let contents = NotesHelper.fileContents(data) || data
        mainTextArea.text = String(contents).replace(/\n/g, "<br>") // what about richtext?

        // place cursor at the end of text
        mainTextArea.cursorPosition = mainTextArea.length
        mainTextArea.forceActiveFocus()
    }

    Timer {
        id: forceFocusTimer
        interval: 1
        onTriggered: root.mainTextArea.forceActiveFocus()
    }

    Timer {
        id: throttledTextSaver
        interval: 10000
        repeat: false
        // Trigger once after being created, to ensure any newly-pasted notes
        // have their text saved
        running: true
        onTriggered: root.note.save(root.mainTextArea.text)
    }

    Connections {
        target: Plasmoid
        function onActivated() {
            // FIXME doing forceActiveFocus here directly doesn't work
            forceFocusTimer.restart()
        }
    }

    NoteManager {
        id: noteManager
    }

    Component.onDestruction: {
        if (scheduledForDestruction) {
            noteManager.deleteNoteResources(note.id);
        } else {
            note.save(mainTextArea.text);
        }
    }

    preloadFullRepresentation: true
    fullRepresentation: FullRepresentation { }
    component FullRepresentation: KSvg.SvgItem {
        id: backgroundItem

        // Magic property that makes the popup resizable.
        readonly property QtObject appletInterface: root

        property alias mainTextArea: mainTextArea
        // TODO figure out what element is missing in the requiredWidth calculation...
        Layout.minimumWidth: {
            if (root.inPanel && !root.compactInPanel) {
                return -1 // thick panel, make square
            }
            root.inPanel ? fontButtons.requiredWidth + focusScope.anchors.leftMargin + focusScope.anchors.rightMargin + Kirigami.Units.smallSpacing
                         : Kirigami.Units.gridUnit * 2
        }
        Layout.minimumHeight: {
            if (root.inPanel && !root.compactInPanel) {
                return -1 // thick panel, make square
            }
            return root.inPanel ? Kirigami.Units.gridUnit * 4 + focusScope.anchors.topMargin + focusScope.anchors.bottomMargin
                                : Kirigami.Units.gridUnit * 2
        }

        imagePath: root.noBackground ? "" : "widgets/notes"
        elementId: Plasmoid.configuration.color + "-notes"

        // The theme has no "custom-notes" element, so the item above draws nothing.
        TintedNote {
            anchors.fill: parent
            visible: root.customColor
            tintColor: Plasmoid.configuration.customColor
        }

        DocumentHandler {
            id: documentHandler
            target: mainTextArea
            cursorPosition: mainTextArea.cursorPosition
            selectionStart: mainTextArea.selectionStart
            selectionEnd: mainTextArea.selectionEnd
            defaultFontSize: Plasmoid.configuration.fontSize
        }

        Connections {
            target: root
            function onExpandedChanged(expanded) {
                // don't autofocus when we're on the desktop
                if (expanded && (Plasmoid.formFactor === PlasmaCore.Types.Vertical || Plasmoid.formFactor === PlasmaCore.Types.Horizontal)) {
                    mainTextArea.forceActiveFocus()
                }
            }
        }

        FocusScope {
            id: focusScope
            anchors {
                fill: parent
                leftMargin: root.noBackground ? 0 : root.horizontalMargins
                rightMargin: root.noBackground ? 0 : root.horizontalMargins
                topMargin: root.noBackground ? 0 : root.verticalMargins
                bottomMargin: root.noBackground ? 0 : root.verticalMargins
            }

            PlasmaComponents3.ScrollView {
                id: scrollview
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    bottom: fontButtons.top
                    bottomMargin: Kirigami.Units.largeSpacing
                }

                clip: true

                // avoids a binding loop
                property bool scrollBarNecessary: false
                Binding {
                    scrollview.scrollBarNecessary: mainTextArea.height > scrollview.height
                    delayed: true
                }
                PlasmaComponents3.ScrollBar.vertical.visible: scrollBarNecessary

                PlasmaComponents3.TextArea {
                    id: mainTextArea
                    property int cfgFontPointSize: Plasmoid.configuration.fontSize

                    textFormat: TextEdit.RichText
                    onLinkActivated: link => Qt.openUrlExternally(link)
                    background: null
                    color: root.textIconColor
                    persistentSelection: true
                    wrapMode: TextEdit.Wrap

                    font.pointSize: cfgFontPointSize

                    // Hide the blinking cursor while text is selected, like most rich text editors
                    onSelectedTextChanged: cursorVisible = activeFocus && selectedText.length === 0
                    // TextEdit shows it again whenever it gets focus back
                    onCursorVisibleChanged: {
                        if (cursorVisible && selectedText.length > 0) {
                            cursorVisible = false;
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            if (root.compactRepresentationItem?.visible) {
                                root.expanded = false;
                                event.accepted = true;
                            } else {
                                focusScope.focus = false;
                            }
                        } else if (event.modifiers === Qt.ControlModifier) {
                            if (event.key === Qt.Key_B) {
                                documentHandler.bold = !documentHandler.bold;
                                event.accepted = true;
                            } else if (event.key === Qt.Key_I) {
                                documentHandler.italic = !documentHandler.italic;
                                event.accepted = true;
                            } else if (event.key === Qt.Key_U) {
                                documentHandler.underline = !documentHandler.underline;
                                event.accepted = true;
                            } else if (event.key === Qt.Key_S) {
                                documentHandler.strikeOut = !documentHandler.strikeOut;
                                event.accepted = true;
                            } else if (event.matches(StandardKey.Paste)) {
                                documentHandler.pasteWithoutFormatting();
                                documentHandler.reset();
                                event.accepted = true;
                            } else if (event.matches(StandardKey.Cut)) {
                                cut();
                                documentHandler.reset();
                                event.accepted = true;
                            }
                        }
                    }

                    // Apply the font size change to existing texts
                    onCfgFontPointSizeChanged: {
                        const start = selectionStart;
                        const end = selectionEnd;

                        selectAll();
                        documentHandler.fontSize = cfgFontPointSize;
                        select(start, end);
                    }

                    // Save semi-continuously to prevent possible data loss
                    onTextChanged: {
                        throttledTextSaver?.restart();
                    }

                    // update the note if the source changes, but only if the user isn't editing it currently
                    Binding {
                        target: mainTextArea
                        property: "text"
                        value: root.note.noteText
                        when: !mainTextArea.activeFocus
                        // don't restore an empty value (which IS empty by default when the applet starts up),
                        // instead only remove this binding for the time when the user edits the content.
                        restoreMode: Binding.RestoreBinding
                    }

                    onActiveFocusChanged: {
                        const window = Window.window;
                        if (activeFocus && window && (window.flags & Qt.WindowDoesNotAcceptFocus)) {
                            Plasmoid.status = PlasmaCore.Types.AcceptingInputStatus
                        } else if (!activeFocus) {
                            Plasmoid.status = PlasmaCore.Types.ActiveStatus
                            root.note.save(text);
                        }
                    }

                    onPressed: event => {
                        // Ask the panel for input before taking focus: accepting input moves focus to the panel's first item
                        if (root.inPanel && !root.compactInPanel) {
                            Plasmoid.status = PlasmaCore.Types.AcceptingInputStatus;
                        }
                        if (event.button === Qt.RightButton) {
                            event.accepted = true;
                            contextMenu.popup();
                            forceActiveFocus();
                        }
                        if (event.button === Qt.LeftButton && contextMenu.visible === true) {
                            event.accepted = true;
                            contextMenu.dismiss();
                            forceActiveFocus();
                        }
                    }

                    Component.onCompleted: {
                        if (!Plasmoid.configuration.fontSize) {
                            // Set fontSize to default if it is not set
                            Plasmoid.configuration.fontSize = font.pointSize
                        }
                    }

                    QQC2.Menu {
                        id: contextMenu
                        popupType: QQC2.Menu.Window

                        readonly property bool shortcutsEnabled: contextMenu.visible
                        ShortcutMenuItem {
                            _sequence: StandardKey.Undo
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.canUndo
                            _iconName: "edit-undo"
                            _text: i18nc("@action:inmenu", "Undo")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.undo())
                        }

                        ShortcutMenuItem {
                            _sequence: StandardKey.Redo
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.canRedo
                            _iconName: "edit-redo"
                            _text: i18nc("@action:inmenu", "Redo")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.redo())
                        }

                        QQC2.MenuSeparator {}

                        ShortcutMenuItem {
                            _sequence: StandardKey.Cut
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.selectedText.length > 0
                            _iconName: "edit-cut"
                            _text: i18nc("@action:inmenu", "Cut")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.cut())
                        }

                        ShortcutMenuItem {
                            _sequence: StandardKey.Copy
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.selectedText.length > 0
                            _iconName: "edit-copy"
                            _text: i18nc("@action:inmenu", "Copy")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.copy())
                        }

                        ShortcutMenuItem {
                            _sequence: StandardKey.Paste
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.canPaste
                            _iconName: "edit-paste"
                            _text: i18nc("@action:inmenu", "Paste")
                            onTriggered: contextMenu.retFocus(() => documentHandler.pasteWithoutFormatting())
                        }

                        ShortcutMenuItem {
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.canPaste
                            _text: i18nc("@action:inmenu", "Paste with Full Formatting")
                            _iconName: "edit-paste"
                            onTriggered: contextMenu.retFocus(() => mainTextArea.paste())
                        }

                        ShortcutMenuItem {
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.selectedText.length > 0
                            _text: i18nc("@action:inmenu", "Remove Formatting")
                            _iconName: "edit-clear-all"
                            onTriggered: {
                                const richText = mainTextArea.getFormattedText(mainTextArea.selectionStart, mainTextArea.selectionEnd)
                                let unformattedText = documentHandler.strip(richText)
                                unformattedText = unformattedText.replace(/\n/g, "<br>")
                                mainTextArea.remove(mainTextArea.selectionStart, mainTextArea.selectionEnd)
                                contextMenu.retFocus(() => mainTextArea.insert(mainTextArea.selectionStart, unformattedText))
                            }
                        }

                        ShortcutMenuItem {
                            _sequence: StandardKey.Delete
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.selectedText.length > 0
                            _iconName: "edit-delete"
                            _text: i18nc("@action:inmenu", "Delete")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.remove(mainTextArea.selectionStart, mainTextArea.selectionEnd))
                        }

                        ShortcutMenuItem {
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.text.length > 0
                            _iconName: "edit-clear"
                            _text: i18nc("@action:inmenu", "Clear")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.clear())
                        }

                        QQC2.MenuSeparator {}

                        ShortcutMenuItem {
                            _sequence: StandardKey.SelectAll
                            _enabled: contextMenu.shortcutsEnabled && mainTextArea.text.length > 0
                            _iconName: "edit-select-all"
                            _text: i18nc("@action:inmenu", "Select All")
                            onTriggered: contextMenu.retFocus(() => mainTextArea.selectAll())
                        }

                        function retFocus(f) {
                            f()
                            documentHandler.reset()
                            mainTextArea.forceActiveFocus()
                        }
                    }
                }

                // Save scrolling position when it changes, but throttle to avoid
                // killing a storage disk.
                Connections {
                    target: scrollview.contentItem
                    function onContentXChanged() {
                        throttedScrollSaver.restart();
                    }
                    function onContentYChanged() {
                        throttedScrollSaver.restart();
                    }
                }
                Connections {
                    target: mainTextArea
                    function onCursorPositionChanged() {
                        throttedScrollSaver.restart();
                    }
                }

                Timer {
                    id: throttedScrollSaver
                    interval: Kirigami.Units.humanMoment
                    repeat: false
                    running: false
                    onTriggered: scrollview.saveScroll()
                }

                function saveScroll() {
                    const flickable = scrollview.contentItem as Flickable;
                    Plasmoid.configuration.scrollX = flickable.contentX;
                    Plasmoid.configuration.scrollY = flickable.contentY;
                    Plasmoid.configuration.cursorPosition = mainTextArea.cursorPosition;
                }

                function restoreScroll() {
                    if (Plasmoid.configuration.cursorPosition > -1) {
                        const flickable = scrollview.contentItem as Flickable;
                        flickable.contentX = Plasmoid.configuration.scrollX;
                        flickable.contentY = Plasmoid.configuration.scrollY;
                        mainTextArea.cursorPosition = Plasmoid.configuration.cursorPosition;
                    }
                }

                // Give it some time to lay out the text, because at this
                // point in time content size is not reliable yet.
                Component.onCompleted: Qt.callLater(restoreScroll)
                Component.onDestruction: saveScroll()
            }

            DragDrop.DropArea {
                id: dropArea
                anchors.fill: scrollview

                function positionOfDrop(event) {
                    return mainTextArea.positionAt(event.x, event.y)
                }

                onDrop: event => {
                    const mimeData = event.mimeData
                    let text = ""
                    if (mimeData.hasUrls) {
                        const urls = mimeData.urls
                        for (let i = 0, j = urls.length; i < j; ++i) {
                            const url = urls[i]
                            text += "<a href=\"" + url + "\">" + url + "</a><br>"
                        }
                    } else {
                        text = mimeData.text.replace(/\n/g, "<br>")
                    }

                    mainTextArea.insert(positionOfDrop(event), text)
                    event.accept(Qt.CopyAction)
                }
                onDragMove: event => {
                    // there doesn't seem to be a "just move the cursor", so we move
                    // the selection and then unselect so the cursor follows the mouse
                    mainTextArea.moveCursorSelection(positionOfDrop(event))
                    mainTextArea.deselect()
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.leftMargin: scrollview.leftPadding
                    anchors.rightMargin: scrollview.rightPadding
                    anchors.bottomMargin: scrollview.bottomPadding
                    cursorShape: mainTextArea.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor
                    acceptedButtons: Qt.NoButton
                }
            }

            RowLayout {
                id: fontButtons
                spacing: Kirigami.Units.smallSpacing
                anchors {
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                }
                height: visible ? implicitHeight : 0
                visible: opacity > 0
                opacity: (focusScope.activeFocus || root.compactInPanel) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }

                readonly property int requiredWidth: spacing * (children.length - 1) + formatButtonsRow.width + removeButton.width
                                                     + spacer.implicitWidth + settingsButton.width + (root.compactInPanel ? pinButton.width : 0)
                readonly property bool showFormatButtons: width > requiredWidth

                Row {
                    id: formatButtonsRow
                    spacing: Kirigami.Units.smallSpacing
                    // show format buttons if TextField or any of the buttons have focus
                    enabled: opacity > 0
                    visible: fontButtons.showFormatButtons

                    PlasmaComponents3.ToolButton {
                        focusPolicy: Qt.TabFocus
                        icon.name: "format-text-bold"
                        icon.color: root.textIconColor
                        checked: documentHandler.bold
                        onClicked: documentHandler.bold = !documentHandler.bold
                        text: boldTooltip.text
                        display: PlasmaComponents3.AbstractButton.IconOnly
                        PlasmaComponents3.ToolTip {
                            id: boldTooltip
                            text: i18nc("@info:tooltip", "Bold")
                        }
                    }
                    PlasmaComponents3.ToolButton {
                        focusPolicy: Qt.TabFocus
                        icon.name: "format-text-italic"
                        icon.color: root.textIconColor
                        checked: documentHandler.italic
                        onClicked: documentHandler.italic = !documentHandler.italic
                        text: italicTooltip.text
                        display: PlasmaComponents3.AbstractButton.IconOnly
                        PlasmaComponents3.ToolTip {
                            id: italicTooltip
                            text: i18nc("@info:tooltip", "Italic")
                        }
                    }
                    PlasmaComponents3.ToolButton {
                        focusPolicy: Qt.TabFocus
                        icon.name: "format-text-underline"
                        icon.color: root.textIconColor
                        checked: documentHandler.underline
                        onClicked: documentHandler.underline = !documentHandler.underline
                        text: underlineTooltip.text
                        display: PlasmaComponents3.AbstractButton.IconOnly
                        PlasmaComponents3.ToolTip {
                            id: underlineTooltip
                            text: i18nc("@info:tooltip", "Underline")
                        }
                    }
                    PlasmaComponents3.ToolButton {
                        focusPolicy: Qt.TabFocus
                        icon.name: "format-text-strikethrough"
                        icon.color: root.textIconColor
                        checked: documentHandler.strikeOut
                        onClicked: documentHandler.strikeOut = !documentHandler.strikeOut
                        text: strikethroughTooltip.text
                        display: PlasmaComponents3.AbstractButton.IconOnly
                        PlasmaComponents3.ToolTip {
                            id: strikethroughTooltip
                            text: i18nc("@info:tooltip", "Strikethrough")
                        }
                    }
                }

                Item { // spacer
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                PlasmaComponents3.ToolButton {
                    id: removeButton
                    focusPolicy: Qt.TabFocus
                    icon.name: "edit-delete"
                    icon.color: root.textIconColor
                    onClicked: {
                        // No need to ask for confirmation in the cases when...
                        // ...the note is blank
                        if (mainTextArea.length === 0 ||
                            // ...the note's content is equal to the clipboard text

                            // Note that we are intentionally not using
                            // mainTextArea.getText() because it has a method of
                            // converting the text to plainText that does not produce
                            // the same exact output of various other methods, and if
                            // we go out of our way to match it, we will be
                            // depending on an implementation detail. So we instead
                            // roll our own version to ensure that the conversion
                            // is done in the same way every time.
                            documentHandler.stripAndSimplify(mainTextArea.text) === documentHandler.strippedClipboardText()
                        ) {
                            Plasmoid.internalAction("remove").trigger();
                        } else {
                            discardConfirmationDialogLoader.open();
                        }
                    }
                    Accessible.name: removeTooltip.text
                    PlasmaComponents3.ToolTip {
                        id: removeTooltip
                        text: Plasmoid.internalAction("remove").text
                    }
                }

                Item { // spacer
                    id: spacer
                    implicitWidth: Kirigami.Units.largeSpacing
                }

                PlasmaComponents3.ToolButton {
                    id: settingsButton
                    focusPolicy: Qt.TabFocus
                    icon.name: "configure"
                    icon.color: root.textIconColor
                    onClicked: Plasmoid.internalAction("configure").trigger()
                    text: settingsTooltip.text
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    PlasmaComponents3.ToolTip {
                        id: settingsTooltip
                        text: Plasmoid.internalAction("configure").text
                    }
                }

                PlasmaComponents3.ToolButton {
                    id: pinButton
                    visible: root.compactInPanel
                    checkable: true
                    checked: Plasmoid.configuration.pinOpen
                    focusPolicy: Qt.TabFocus
                    icon.name: "window-pin"
                    icon.color: root.textIconColor
                    text: pinTooltip.text
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    PlasmaComponents3.ToolTip {
                        id: pinTooltip
                        text: i18nc("@action:button pin popup for panel widget", "Keep Open")
                    }
                    Binding {
                        target: root
                        property: "hideOnWindowDeactivate"
                        value: !Plasmoid.configuration.pinOpen
                        restoreMode: Binding.RestoreNone
                    }
                    onToggled: Plasmoid.configuration.pinOpen = checked
                }
            }
        }

        Loader {
            id: discardConfirmationDialogLoader

            function open() {
                const dialog = item as MessageDialog
                if (dialog) {
                    dialog.open();
                } else {
                    active = true;
                }
                dialog.visible = true;
            }

            active: false

            sourceComponent: MessageDialog {
                visible: false
                title: i18nc("@title;window dialog title", "Discard this note?")
                text: i18nc("@info", "Are you sure you want to discard this note?")

                buttons: MessageDialog.Discard | MessageDialog.Cancel

                onButtonClicked: (button, role) => {
                    if (button === MessageDialog.Discard) {
                        Plasmoid.internalAction("remove").trigger()
                        visible = false;
                    }
                }

                onRejected: {
                    visible = false
                }
            }
        }
    }

    PlasmaCore.ActionGroup {
        id: noteColorGroup
    }

    Instantiator {
        model: {
            let model = [
                {text: i18nc("@item:inmenu", "White"), color: "white"},
                {text: i18nc("@item:inmenu", "Black"), color: "black"},
                {text: i18nc("@item:inmenu", "Red"), color: "red"},
                {text: i18nc("@item:inmenu", "Orange"), color: "orange"},
                {text: i18nc("@item:inmenu", "Yellow"), color: "yellow"},
                {text: i18nc("@item:inmenu", "Green"), color: "green"},
                {text: i18nc("@item:inmenu", "Blue"), color: "blue"},
                {text: i18nc("@item:inmenu", "Pink"), color: "pink"},
                // In a panel it really is transparent, on the desktop the note is only translucent.
                {text: root.inPanel ? i18nc("@item:inmenu", "Transparent") : i18nc("@item:inmenu", "Translucent"), color: "translucent"},
            ];
            // Explicit translucent light makes no sense in a panel since it will always be the popup background.
            if (!root.inPanel) {
                model.push({text: i18nc("@item:inmenu", "Translucent Light"), color: "translucent-light"});
            }
            return model;
        }

        onObjectAdded: (index, object) => {
            Plasmoid.contextualActions.push(object);
        }

        PlasmaCore.Action {
            required text
            required property string color

            icon.icon: NotesHelper.noteIcon(color)
            actionGroup: noteColorGroup
            checkable: true
            checked: (Plasmoid.configuration.color === color)
            // Pretend to be translucent if translucent light in a panel to allow roaming between panel and desktop.
                     || (root.inPanel && color === "translucent" && Plasmoid.configuration.color === "translucent-light")
            onTriggered: Plasmoid.configuration.color = color
        }
    }

    Component.onCompleted: {
        // Plasmoid configuration doesn't check before emitting change signal
        // explicit check is needed (at time of writing)
        if (note.id != Plasmoid.configuration.noteId) {
            Plasmoid.configuration.noteId = note.id;
        }

        // set imperatively to avoid binding loop during startup
        root.noBackground = Qt.binding(() => inPanel && (Plasmoid.configuration.color === "translucent" || Plasmoid.configuration.color === "translucent-light"))
    }
}
