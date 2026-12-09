/*
 *  SPDX-FileCopyrightText: 2015 David Rosca <nowrep@gmail.com>
 *
 *  SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

PlasmaComponents3.ItemDelegate {
    id: iconItem

    required property string favoriteId
    required property string decoration
    required property string description
    required property string url
    required property var actionList
    required property int index
    required property var model // display model role shadows ItemDelegates

    required property Kicker.SimpleFavoritesModel favoritesModel

    property bool isPopupItem: false

    signal launcherDialogRequested()
    signal moveToOtherModelRequested(string favoriteId)

    icon.name: decoration || "fork"
    text: model.display
    Accessible.description: i18nc("@action:button accessible description", "Launch %1",
                                  text || iconItem.description)

    action: Kirigami.Action {
        onTriggered: {
            if (!dragHandler.active) {
                iconItem.favoritesModel.trigger(iconItem.index, "", null)
            }
        }
    }

    Drag.dragType: Drag.Automatic
    Drag.mimeData: { "text/uri-list": [iconItem.url] }
    Drag.proposedAction: Qt.MoveAction
    Drag.supportedActions: Qt.IgnoreAction | Qt.MoveAction

    onActiveFocusChanged: {
        if (activeFocus && iconItem.ListView.view) {
            iconItem.ListView.view.currentIndex = iconItem.index;
        }
    }

    onHoveredChanged: if (hovered && iconItem.isPopupItem) { iconItem.ListView.view.currentIndex = iconItem.index;}

    activeFocusOnTab: true

    Keys.onReturnPressed: action.trigger()
    Keys.onEnterPressed: event => Keys.returnPressed(event)
    Keys.onSelectPressed: event => Keys.returnPressed(event)
    Keys.onMenuPressed: {
            ContextMenu.parentDelegate = iconItem;
            ContextMenu.open(0,0);
    }

    function removeLauncher() {
        favoritesModel.removeFavorite(favoriteId);
    }

    Keys.onDeletePressed: removeLauncher()

    Keys.onLeftPressed: event => handleArrowKeys(event)
    Keys.onRightPressed: event => handleArrowKeys(event)
    Keys.onUpPressed: event => handleArrowKeys(event)
    Keys.onDownPressed: event => handleArrowKeys(event)

    function handleArrowKeys(event: KeyEvent) : void {
        if (!(event.modifiers & Qt.ControlModifier) || !(event.modifiers & Qt.ShiftModifier)) {
            event.accepted = false
            return;
        }

        const isPopupMoveAtEnd = isPopupItem &&
            ((event.key === Qt.Key_Up && iconItem.index === 0) ||
             (event.key === Qt.Key_Down && iconItem.index === favoritesModel.count -1));
        const topEdge = Plasmoid.location === PlasmaCore.Types.TopEdge;
        const leftEdge = Plasmoid.location === PlasmaCore.Types.LeftEdge;
        const rightEdge = Plasmoid.location === PlasmaCore.Types.RightEdge;
        const bottomEdge = Plasmoid.location === PlasmaCore.Types.BottomEdge;

        const moveBetweenModels =
            (event.key === Qt.Key_Up &&
                ((isPopupMoveAtEnd && topEdge) || (!iconItem.isPopupItem && bottomEdge))) ||
            (event.key === Qt.Key_Down &&
                ((isPopupMoveAtEnd && bottomEdge) || (!iconItem.isPopupItem && topEdge))) ||
            (event.key === Qt.Key_Left &&
                ((iconItem.isPopupItem && leftEdge) || (!iconItem.isPopupItem && rightEdge))) ||
            (event.key === Qt.Key_Right &&
                ((iconItem.isPopupItem && rightEdge) || (!iconItem.isPopupItem && leftEdge)));

        if (moveBetweenModels) {
            moveToOtherModelRequested(iconItem.favoriteId);
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
            favoritesModel.moveRow(iconItem.index, Math.max(iconItem.index - 1, 0))
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
            favoritesModel.moveRow(iconItem.index, Math.min(iconItem.index + 1, favoritesModel.count - 1))
        }
    }

    DragHandler {
        id: dragHandler
        enabled: !Plasmoid.immutable
        target: null
        onActiveChanged: if (active) {
            iconItem.grabToImage(function(result) {
                iconItem.Drag.imageSource = result.url
                iconItem.Drag.active = true
            })
        } else {
            iconItem.Drag.active = false
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onPressedChanged: if (pressed) {
            ContextMenu.parentDelegate = iconItem
            // needs callLater or the menu closes immediately
            Qt.callLater(() => ContextMenu.open(point.pressPosition.x, point.pressPosition.y))
        }
    }

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        active: !iconItem.Drag.active && ContextMenu.status === PlasmaExtras.Menu.Closed
        mainText: iconItem.text ?? ""
        subText: iconItem.description ?? ""
        icon: iconItem.icon.name
    }
}
