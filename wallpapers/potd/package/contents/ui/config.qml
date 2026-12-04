/*
 *   SPDX-FileCopyrightText: 2016 Weng Xuetian <wengxt@gmail.com>
 *
 *   SPDX-License-Identifier: LGPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kquickcontrols as KQC2
import org.kde.kirigami as Kirigami

import org.kde.plasma.wallpapers.potd

Kirigami.Form {
    id: root

    property string cfg_Provider
    property int cfg_FillMode
    property alias cfg_Color: colorButton.color
    property int cfg_UpdateOverMeteredConnection

    // wallpaper configuration API properties, should be defined even if unused
    property Kirigami.FormAlignmentGroup formAlignmentGroup: null
    property var configDialog
    property var wallpaperConfiguration
    readonly property size screenSize: Qt.size(Screen.width, Screen.height)

    Kirigami.FormAlignmentGroup.group: formAlignmentGroup

    PotdBackend {
        id: backend
        identifier: root.cfg_Provider
        arguments: {
            if (identifier === "bing") {
                // Bing supports 1366/1920/UHD resolutions and portrait orientation
                const w = root.screenSize.width * Screen.devicePixelRatio;
                const h = root.screenSize.height * Screen.devicePixelRatio;

                if (h > w) {
                    // Portrait orientation
                    return [1080, 1920];
                } else if (w > 1920 || h > 1080) {
                    // UHD resolution
                    return [3840, 2160];
                } else {
                    return [1920, 1080];
                }
            }
            return [];
        }
        updateOverMeteredConnection: root.cfg_UpdateOverMeteredConnection
    }

    onCfg_FillModeChanged: {
        resizeComboBox.setMethod()
    }

    Kirigami.FormGroup {
        Kirigami.FormEntry {
            title: i18ndc("plasma_wallpaper_org.kde.potd", "@label:listbox", "Positioning:")
            contentItem: QQC2.ComboBox {
                id: resizeComboBox
                model: [
                    {
                        'label': i18ndc("plasma_wallpaper_org.kde.potd", "@item:inlistbox", "Scaled and cropped"),
                        'fillMode': Image.PreserveAspectCrop
                    },
                    {
                        'label': i18ndc("plasma_wallpaper_org.kde.potd", "@item:inlistbox", "Scaled"),
                        'fillMode': Image.Stretch
                    },
                    {
                        'label': i18ndc("plasma_wallpaper_org.kde.potd", "@item:inlistbox", "Scaled, keep proportions"),
                        'fillMode': Image.PreserveAspectFit
                    },
                    {
                        'label': i18ndc("plasma_wallpaper_org.kde.potd", "@item:inlistbox", "Centered"),
                        'fillMode': Image.Pad
                    },
                    {
                        'label': i18ndc("plasma_wallpaper_org.kde.potd", "@item:inlistbox", "Tiled"),
                        'fillMode': Image.Tile
                    }
                ]

                textRole: "label"
                onActivated: root.cfg_FillMode = model[currentIndex]["fillMode"]
                Component.onCompleted: setMethod();

                function setMethod() {
                    for (var i = 0; i < model.length; i++) {
                        if (model[i]["fillMode"] === root.cfg_FillMode) {
                            resizeComboBox.currentIndex = i;
                            break;
                        }
                    }
                }
            }
        }
        Kirigami.FormEntry {
            title: i18ndc("plasma_wallpaper_org.kde.potd", "@label:chooser", "Background color:")
            contentItem: KQC2.ColorButton {
                id: colorButton
                dialogTitle: i18ndc("plasma_wallpaper_org.kde.potd", "@title:window", "Select Background Color")
            }
        }
        Kirigami.FormEntry {
            title: i18ndc("plasma_wallpaper_org.kde.potd", "@label:listbox", "Provider:")

            contentItem: QQC2.ComboBox {
                id: providerComboBox
                model: PotdProviderModel { }
                currentIndex: model.indexOf(root.cfg_Provider)
                textRole: "display"
                valueRole: "id"
                onCurrentValueChanged: {
                    if (currentIndex < 0) {
                        return;
                    }
                    root.cfg_Provider = currentValue;
                    saveMessageEntry.visible = false
                }
            }
            trailingItems: [
                Kirigami.ContextualHelpButton {
                    visible: providerComboBox.model.isNSFW(providerComboBox.currentIndex)
                    toolTipText: i18ndc("plasma_wallpaper_org.kde.potd", "@info:tooltip", "This wallpaper provider does not filter out images that may be sensitive or objectionable. Use caution if these images will be displayed in public.")
                }
            ]
        }
        Kirigami.FormEntry {
            contentItem: QQC2.CheckBox {
                id: updateOverMeteredConnectionCheckBox

                checked: root.cfg_UpdateOverMeteredConnection === 1
                visible: backend.networkInformationAvailable
                text: i18ndc("plasma_wallpaper_org.kde.potd", "@option:check", "Update when using metered network connection")

                onToggled: {
                    root.cfg_UpdateOverMeteredConnection = checked ? 1 : 0;
                }
            }
        }
    }

    Kirigami.FormGroup {
        title: i18ndc("plasma_wallpaper_org.kde.potd", "@title:group preview group", "Preview")
        visible: !!root.cfg_Provider // provider is not empty
        Kirigami.FormEntry {
            title: i18ndc("plasma_wallpaper_org.kde.potd", "@label", "Today's picture:")
            contentItem: WallpaperPreview {
                id: wallpaperPreview
                backend: backend
                screenSize: root.screenSize
                backgroundColor: root.cfg_Color
                fillMode: root.cfg_FillMode
            }
            Layout.bottomMargin: wallpaperPreview.shadowOffset
        }
        Kirigami.FormEntry {
            id: saveMessageEntry
            fullWidth: true
            visible: false
            contentItem: Kirigami.InlineMessage {
                id: saveMessage

                visible: saveMessageEntry.visible
                Layout.fillWidth: true

                showCloseButton: true
                onVisibleChanged: if (!visible) { saveMessageEntry.visible = false }

                actions: [
                    Kirigami.Action {
                        icon.name: "document-open-folder"
                        text: i18ndc("plasma_wallpaper_org.kde.potd", "@action:button", "Open Containing Folder")
                        visible: backend.saveStatus === PotdBackend.Successful
                        onTriggered: Qt.openUrlExternally(backend.savedFolder)

                        Accessible.description: i18ndc("plasma_wallpaper_org.kde.potd", "@info:whatsthis for a button", "Open the destination folder where the wallpaper image was saved.")
                    }
                ]

                onLinkActivated: Qt.openUrlExternally(backend.savedUrl)

                Connections {
                    target: backend

                    function onSaveStatusChanged() {
                        switch (backend.saveStatus) {
                            case PotdBackend.Successful:
                                saveMessage.text = backend.saveStatusMessage;
                                saveMessage.type = Kirigami.MessageType.Positive;
                                break;
                            case PotdBackend.Failed:
                                saveMessage.text = backend.saveStatusMessage;
                                saveMessage.type = Kirigami.MessageType.Error;
                                break;
                            default:
                                return;
                        }

                        saveMessageEntry.visible = true;
                    }
                }
            }
        }
        Kirigami.FormEntry {
            id: titleEntry
            visible: backend.title.length > 0
            title: i18ndc("plasma_wallpaper_org.kde.potd", "@label", "Title:")
            contentItem: Kirigami.SelectableLabel {
                id: titleLabel
                Layout.fillWidth: true
                Layout.maximumWidth: wallpaperPreview.implicitWidth * 1.5
                font.bold: true
                text: backend.title
                Accessible.name: titleEntry.title
            }
        }
        Kirigami.FormEntry {
            id: authorEntry
            visible: backend.author.length > 0
            title: i18ndc("plasma_wallpaper_org.kde.potd", "@label", "Author:")
            contentItem: Kirigami.SelectableLabel {
                id: authorLabel
                Layout.fillWidth: true
                Layout.maximumWidth: wallpaperPreview.implicitWidth * 1.5
                text: backend.author
                Accessible.name: authorEntry.title
            }
        }
    }
}
