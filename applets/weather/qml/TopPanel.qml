/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

RowLayout {
    id: root

    property var metaData: null
    property var lastObservation: null
    property var station: null
    property var dayForecasts: null

    property bool detailsExpanded: false

    property int invalidUnit: 0
    property int displaySpeedUnit: 0
    property int displayTemperatureUnit: 0
    property int displayVisibilityUnit: 0
    property int displayPressureUnit: 0

    readonly property bool isUpdateTimeValid: !!lastObservation && !isNaN(lastObservation.observationTimestamp)

    spacing: Kirigami.Units.largeSpacing * 2

    // Keep the back control outside StackLayout so its width is never squeezed
    // while the resting summary and DetailsView cross-fade/slide.
    PlasmaComponents.ToolButton {
        id: backButton

        visible: root.detailsExpanded
        Layout.alignment: Qt.AlignVCenter
        icon.name: "go-previous"
        text: i18nc("@action:button", "Back")
        display: PlasmaComponents.AbstractButton.IconOnly
        Accessible.name: i18nc("@action:button", "Back to current conditions")
        onClicked: root.detailsExpanded = false
    }

    StackLayout {
        id: contentStack

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        currentIndex: root.detailsExpanded ? 1 : 0

        // Lock height to the taller page to avoid vertical chart jumps during transitions.
        implicitHeight: Math.max(summaryView.implicitHeight, detailsView.implicitHeight)

        SummaryView {
            id: summaryView

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter

            opacity: contentStack.currentIndex === 0 ? 1 : 0

            transform: Translate {
                x: contentStack.currentIndex === 0 ? 0 : -Kirigami.Units.gridUnit

                Behavior on x {
                    NumberAnimation {
                        duration: Kirigami.Units.shortDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Kirigami.Units.shortDuration
                }
            }

            metaData: root.metaData
            lastObservation: root.lastObservation
            dayForecasts: root.dayForecasts
            updateTime: root.lastObservation.observationTimestamp
            displayTemperatureUnit: root.displayTemperatureUnit

            hasDetails: detailsView.hasItems

            onDetailsRequested: root.detailsExpanded = true
        }

        DetailsView {
            id: detailsView

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter

            opacity: contentStack.currentIndex === 1 ? 1 : 0
            transform: Translate {
                x: contentStack.currentIndex === 1 ? 0 : Kirigami.Units.gridUnit

                Behavior on x {
                    NumberAnimation {
                        duration: Kirigami.Units.shortDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Kirigami.Units.shortDuration
                }
            }

            invalidUnit: root.invalidUnit
            displayTemperatureUnit: root.displayTemperatureUnit
            displayVisibilityUnit: root.displayVisibilityUnit
            displayPressureUnit: root.displayPressureUnit
            displaySpeedUnit: root.displaySpeedUnit

            metaData: root.metaData
            lastObservation: root.lastObservation

            onHasItemsChanged: {
                if (!hasItems && root.detailsExpanded) {
                    root.detailsExpanded = false;
                }
            }
        }
    }
}
