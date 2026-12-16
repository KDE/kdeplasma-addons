/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick

import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.components as WorkspaceComponents

Loader {
    id: compactRoot

    property var metaData: null
    property var lastObservation: null

    property int displayTemperatureUnit: 0

    readonly property bool isTemperaturePresent: !isNaN(compactRoot.lastObservation?.temperature) && !!compactRoot.metaData?.temperatureUnit

    readonly property bool vertical: Plasmoid.formFactor == PlasmaCore.Types.Vertical
    readonly property bool showTemperature: Plasmoid.configuration.showTemperatureInCompactMode

    readonly property bool needsToBeSquare: (Plasmoid.containmentType & PlasmaCore.Types.CustomEmbeddedContainment)
        || (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentForcesSquarePlasmoids)
    readonly property bool useBadge: Plasmoid.configuration.showTemperatureInBadge || needsToBeSquare

    signal toggleExpandedRequested
    
    sourceComponent: (compactRoot.isTemperaturePresent && compactRoot.showTemperature && !compactRoot.useBadge) ? iconAndTextComponent : iconComponent
    Layout.fillWidth: compactRoot.vertical
    Layout.fillHeight: !compactRoot.vertical
    Layout.minimumWidth: (item as Item).Layout.minimumWidth
    Layout.minimumHeight: (item as Item).Layout.minimumHeight

    MouseArea {
        id: compactMouseArea
        anchors.fill: parent

        hoverEnabled: true

        onClicked: compactRoot.toggleExpandedRequested()
    }

    Component {
        id: iconComponent

        Kirigami.Icon {
            id: weatherIcon
            readonly property int minIconSize: Math.max((compactRoot.vertical ? compactRoot.width : compactRoot.height), Kirigami.Units.iconSizes.small)

            source: Plasmoid.icon
            fallback: Util.unknownWeatherIcon
            active: compactMouseArea.containsMouse
            // reset implicit size, so layout in free dimension does not stop at the default one
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: Kirigami.Units.iconSizes.small
            Layout.minimumWidth: compactRoot.vertical ? Kirigami.Units.iconSizes.small : minIconSize
            Layout.minimumHeight: compactRoot.vertical ? minIconSize : Kirigami.Units.iconSizes.small

            WorkspaceComponents.BadgeOverlay {
                id: badge

                anchors.right: parent.right
                anchors.bottom: parent.bottom

                visible: compactRoot.isTemperaturePresent && compactRoot.showTemperature && compactRoot.useBadge && text.length > 0

                text: compactRoot.isTemperaturePresent ? Util.temperatureToDisplayString(compactRoot.displayTemperatureUnit, compactRoot.lastObservation.temperature, compactRoot.metaData.temperatureUnit, true, false) : "";
                icon: parent

                // Non-default state to center if the badge is wider than the icon
                states: [
                    State {
                        when: badge.width >= weatherIcon.width
                        AnchorChanges {
                            target: badge
                            anchors.right: undefined
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                ]
            }
        }
    }

    Component {
        id: iconAndTextComponent

        IconAndTextItem {
            vertical: compactRoot.vertical
            iconSource: Plasmoid.icon
            fallback: Util.unknownWeatherIcon
            active: compactMouseArea.containsMouse
            text: compactRoot.isTemperaturePresent ? Util.temperatureToDisplayString(compactRoot.displayTemperatureUnit, compactRoot.lastObservation.temperature, compactRoot.metaData.temperatureUnit, true, false) : "";
        }
    }
}
