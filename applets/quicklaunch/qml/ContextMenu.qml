/*
 *  SPDX-FileCopyrightText: 2015 David Rosca <nowrep@gmail.com>
 *
 *  SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */

pragma ComponentBehavior: Bound
pragma Singleton

import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

PlasmaExtras.Menu {
    id: root

    property IconItem parentDelegate

    visualParent: parentDelegate

    property Instantiator _children: Instantiator {
        id: instantiator

        model: root.parentDelegate?.actionList ?? null
        delegate: PlasmaExtras.MenuItem {
            required property var model // can't be more specific, model may not provide them

            text      : model.text ?? ""
            enabled   : model.type !== "title" && (model.enabled ?? true)
            separator : model.type === "separator"
            section   : model.type === "title"
            icon      : model.icon ?? null
            checkable : model.checkable ?? false
            checked   : model.checked ?? false

            onClicked: {
                root.parentDelegate.favoritesModel.trigger(root.parentDelegate.index, model.actionId, model.actionArgument);
            }
        }

        onObjectAdded: (index, object) => root.addMenuItem(object, jumpListSeparator)
        onObjectRemoved: (index, object) => root.removeMenuItem(object)
    }

    PlasmaExtras.MenuItem {
        id: jumpListSeparator
        separator: true
    }

    PlasmaExtras.MenuItem {
        text: i18nc("@action:inmenu", "Add Launcher…")
        icon: "list-add"
        onClicked: root.parentDelegate.launcherDialogRequested()
    }

    PlasmaExtras.MenuItem {
        text: i18nc("@action:inmenu", "Remove Launcher")
        icon: "list-remove"
        onClicked: root.parentDelegate.removeLauncher()
    }

    PlasmaExtras.MenuItem {
        separator: true
    }

    PlasmaExtras.MenuItem {
        action: root.parentDelegate?.Plasmoid.internalAction("configure") ?? null
    }

    PlasmaExtras.MenuItem {
        action: root.parentDelegate?.Plasmoid.internalAction("remove") ?? null
    }
}
