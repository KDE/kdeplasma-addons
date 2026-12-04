/*
    SPDX-FileCopyrightText: 2025 Vlad Zahorodnii <vlad.zahorodnii@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs

import org.kde.kirigami as Kirigami

Kirigami.Form {
    id: root

    property string cfg_Image
    // wallpaper configuration API properties, should be defined even if unused
    property Kirigami.FormAlignmentGroup formAlignmentGroup: null
    property var configDialog
    property var wallpaperConfiguration

    Kirigami.FormAlignmentGroup.group: formAlignmentGroup

    Kirigami.FormGroup {
        Kirigami.FormEntry {
            visible: !root.cfg_Image
            title: i18ndc("plasma_wallpaper_org.kde.tiled", "@label, noun", "Tile:")
            contentItem: Button {
                text: i18ndc("plasma_wallpaper_org.kde.tiled", "@action:button Select a tile image", "Select Image…")
                Accessible.name: i18ndc("plasma_wallpaper_org.kde.tiled", "@action:button", "Select a tile image")
                Accessible.description: i18ndc("plasma_wallpaper_org.kde.tiled", "@info", "No image selected")
                onClicked: fileDialog.open()
            }
        }
        Kirigami.FormEntry {
            visible: !!root.cfg_Image
            title: i18ndc("plasma_wallpaper_org.kde.tiled", "@label, noun", "Tile:")
            contentItem: Button {
                id: tileButton
                Accessible.name: i18ndc("plasma_wallpaper_org.kde.tiled", "@action:button", "Select a tile image")
                Accessible.description: i18ndc("plasma_wallpaper_org.kde.tiled", "@info", "Currently selected: %1", root.cfg_Image)
                ToolTip.delay: Kirigami.Units.toolTipDelay
                ToolTip.text: root.cfg_Image
                ToolTip.visible: hovered || visualFocus
                icon.width: Kirigami.Units.gridUnit * 6
                icon.height: Kirigami.Units.gridUnit * 6
                icon.source: root.cfg_Image
                onClicked: fileDialog.open()
            }
        }
    }
    FileDialog {
        id: fileDialog
        currentFolder: {
            let defaultPaths = StandardPaths.standardLocations(StandardPaths.PicturesLocation);
            if (!defaultPaths.length) {
                defaultPaths = StandardPaths.standardLocations(StandardPaths.HomeLocation);
            }
            return defaultPaths[0];
        }
        fileMode: FileDialog.OpenFiles
        options: FileDialog.ReadOnly
        title: i18ndc("plasma_wallpaper_org.kde.tiled", "@title:window", "Open Image")
        onAccepted: root.cfg_Image = selectedFile;
    }
}
