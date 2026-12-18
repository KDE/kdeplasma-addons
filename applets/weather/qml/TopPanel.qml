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

    property int invalidUnit: 0
    property int displaySpeedUnit: 0
    property int displayTemperatureUnit: 0
    property int displayVisibilityUnit: 0
    property int displayPressureUnit: 0

    readonly property bool isTemperaturePresent: !isNaN(root.lastObservation?.temperature) && root.lastObservation?.temperature !== null && !!root.metaData?.temperatureUnit

    readonly property var currentFeelsLike: {
        if (!root.isTemperaturePresent) {
            return null;
        }
        const candidates = [root.lastObservation?.windchill, root.lastObservation?.heatIndex, root.lastObservation?.humidex];
        for (const value of candidates) {
            if (!isNaN(value)) {
                return value;
            }
        }
        return null;
    }

    spacing: Kirigami.Units.largeSpacing * 2

    RowLayout {
        // Limit the maximum width to implicit width. Otherwise RowLayout will try to
        // resize its children to fill the width and break layout.
        Layout.maximumWidth: dataLabels.implicitWidth + conditionIcon.width + spacing
        Layout.alignment: Qt.AlignVCenter
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            id: conditionIcon

            visible: !!root.lastObservation?.conditionIcon || !!root.dayForecasts?.firstDayIcon

            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.huge
            Layout.preferredHeight: Kirigami.Units.iconSizes.huge

            fallback: Util.unknownWeatherIcon
            source: {
                if (!!root.lastObservation?.conditionIcon && root.lastObservation.conditionIcon !== Util.unknownWeatherIcon) {
                    return root.lastObservation.conditionIcon;
                }
                if (!!root.dayForecasts?.firstDayIcon) {
                    return root.dayForecasts.firstDayIcon;
                }
                return Util.unknownWeatherIcon;
            }
        }

        ColumnLayout {
            id: dataLabels
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            PlasmaComponents.Label {
                id: tempLabel
                visible: root.isTemperaturePresent

                font.pixelSize: Kirigami.Units.gridUnit * 1.5
                font.bold: true
                wrapMode: Text.NoWrap
                textFormat: Text.PlainText

                text: root.isTemperaturePresent ? Util.temperatureToDisplayString(root.displayTemperatureUnit, root.lastObservation.temperature, root.metaData.temperatureUnit, true, false) : ""
            }

            PlasmaComponents.Label {
                id: feelsLikeLabel

                visible: root.currentFeelsLike !== null && root.currentFeelsLike !== root.lastObservation.temperature

                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                opacity: 0.75

                text: {
                    if (!visible) {
                        return "";
                    }
                    const feelsTemperatureString = Util.temperatureToDisplayString(root.displayTemperatureUnit, root.currentFeelsLike, root.metaData.temperatureUnit, true, false);
                    return i18nc("@label %1 is the perceived temperature due to conditions like wind or humidity. Use the common phrasing for this concept and keep it short, adding a colon if necessary", "Feels like %1", feelsTemperatureString);
                }
            }

            PlasmaComponents.Label {
                id: conditionLabel

                Layout.maximumWidth: Kirigami.Units.gridUnit * 5
                visible: !!root.lastObservation?.currentConditions
                text: visible ? root.lastObservation.currentConditions : ""

                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                opacity: 0.75
            }
        }
    }

    DetailsView {
        id: detailsView

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter

        invalidUnit: root.invalidUnit
        displayTemperatureUnit: root.displayTemperatureUnit
        displayVisibilityUnit: root.displayVisibilityUnit
        displayPressureUnit: root.displayPressureUnit
        displaySpeedUnit: root.displaySpeedUnit

        metaData: root.metaData
        lastObservation: root.lastObservation
    }
}
