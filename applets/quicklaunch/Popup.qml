/*
 *  SPDX-FileCopyrightText: 2015 David Rosca <nowrep@gmail.com>
 *
 *  SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker

import plasma.applet.org.kde.plasma.quicklaunch

Item {
    id: popup

    property alias model: listView.model
    property alias listView: listView
    required property Kicker.SimpleFavoritesModel favoritesModel

    signal launcherDialogRequested
    signal addToWidgetModelRequested(string id)

    implicitWidth: listView.maxDelegateImplicitWidth
    implicitHeight: listView.contentHeight

    Layout.minimumHeight: Math.min(Math.max(implicitHeight, Kirigami.Units.gridUnit), Math.round(Plasmoid.containment.screenGeometry.height * 0.9))
    Layout.maximumHeight: Layout.minimumHeight
    Layout.minimumWidth: Math.max(implicitWidth, Kirigami.Units.gridUnit * 10)
    Layout.maximumWidth: Layout.minimumWidth

    QuickLaunchDropArea {
        id: dropArea
        anchors.fill: parent
        enabled: !Plasmoid.immutable

        model: listView.model
        view: listView
    }

    ListView {
        id: listView
        anchors.fill: parent

        focus: true
        interactive: true
        keyNavigationWraps: true

        property real maxDelegateImplicitWidth: 0

        delegate: IconItem {
            width: listView.width
            height: implicitHeight

            icon.height: Kirigami.Units.iconSizes.medium
            icon.width: Kirigami.Units.iconSizes.medium

            favoritesModel: popup.favoritesModel
            isPopupItem: true
            onMoveToOtherModelRequested: id => {
                popup.addToWidgetModelRequested(id)
                popup.favoritesModel.removeFavorite(id)
                listView.currentIndex = popup.favoritesModel.count - 1
            }
            onLauncherDialogRequested: popup.launcherDialogRequested()
            onImplicitWidthChanged: listView.maxDelegateImplicitWidth = Math.max(listView.maxDelegateImplicitWidth, implicitWidth)
        }

        highlight: PlasmaExtras.Highlight {}

        highlightMoveDuration: 0
    }
}
