/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

// Wrap GridLayout in an Item so the parent RowLayout can stretch this container
// to fill available space while GridLayout keeps its natural compact width
// (preventing columns from stretching apart when fewer items are visible)
// and only elides text when capped at parent.width.
Item {
    id: root

    property var lastObservation: null
    property var metaData: null

    property int invalidUnit: 0
    property int displayTemperatureUnit: 0
    property int displayVisibilityUnit: 0
    property int displayPressureUnit: 0
    property int displaySpeedUnit: 0

    readonly property bool hasItems: detailsVisibleModel.length > 0

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    component DetailsEntry: QtObject {
        property string label
        property string text
        property string note: ""
        property bool available: false
    }

    readonly property list<DetailsEntry> detailsModel: [
        DetailsEntry {
            label: i18nc("@label", "Pressure")
            available: !isNaN(root.lastObservation?.pressure) && root.lastObservation.pressure !== 0.0 && !!root.metaData?.pressureUnit
            text: available ? Util.valueToDisplayString(root.displayPressureUnit, root.lastObservation.pressure, root.metaData.pressureUnit, 2) : ""
            note: available && !!root.lastObservation?.pressureTendency ? root.lastObservation.pressureTendency : ""
        },
        DetailsEntry {
            label: i18nc("@label", "Visibility")
            available: (typeof root.lastObservation?.visibility === "string" && root.lastObservation.visibility.length > 0) || (!isNaN(root.lastObservation?.visibility) && !!root.metaData?.visibilityUnit)
            text: {
                if (!available) {
                    return "";
                }
                if (typeof root.lastObservation.visibility === "string") {
                    return root.lastObservation.visibility;
                }
                return Util.valueToDisplayString(root.displayVisibilityUnit, root.lastObservation.visibility, root.metaData.visibilityUnit, 1);
            }
        },
        DetailsEntry {
            label: i18nc("@label", "Wind")
            available: !isNaN(root.lastObservation?.windSpeed) && root.lastObservation.windSpeed !== 0.0 && !!root.metaData?.windSpeedUnit
            text: available ? Util.valueToDisplayString(root.displaySpeedUnit, root.lastObservation.windSpeed, root.metaData.windSpeedUnit, 1) : ""
            note: {
                if (!available || isNaN(root.lastObservation?.windGust) || root.lastObservation.windGust === 0.0) {
                    return "";
                }
                const gustText = Util.valueToDisplayString(root.displaySpeedUnit, root.lastObservation.windGust, root.metaData.windSpeedUnit, 1);
                return i18nc("@label short note showing wind gust speed", "gust %1", gustText);
            }
        },
        DetailsEntry {
            label: i18nc("@label", "Humidity")
            available: !isNaN(root.lastObservation?.humidity) && !!root.metaData?.humidityUnit
            text: available ? Util.percentToDisplayString(root.lastObservation.humidity) : ""
        },
        DetailsEntry {
            label: i18nc("@label ground temperature", "Dewpoint")
            available: !isNaN(root.lastObservation?.dewpoint) && !!root.metaData?.temperatureUnit
            text: available ? Util.temperatureToDisplayString(root.displayTemperatureUnit, root.lastObservation.dewpoint, root.metaData.temperatureUnit) : ""
        }
    ]

    readonly property list<DetailsEntry> detailsVisibleModel: detailsModel.filter(item => item.available)

    GridLayout {
        id: grid

        width: Math.min(parent.width, implicitWidth)

        anchors.right: parent.right

        rows: 2
        columns: 3
        layoutDirection: Qt.RightToLeft
        flow: GridLayout.TopToBottom
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.largeSpacing * 2

        Repeater {
            model: root.detailsVisibleModel

            delegate: ColumnLayout {
                required property DetailsEntry modelData

                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignTop
                spacing: 0

                PlasmaComponents.Label {
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                    textFormat: Text.PlainText
                    text: modelData.label
                }

                PlasmaComponents.Label {
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    textFormat: Text.PlainText
                    text: modelData.text
                }

                PlasmaComponents.Label {
                    visible: modelData.note.length > 0
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                    textFormat: Text.PlainText
                    text: modelData.note
                }
            }
        }
    }
}
