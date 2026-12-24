/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick

import QtQuick.Layouts

import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root

    property int invalidUnit: 0
    property int displaySpeedUnit: 0
    property int displayPressureUnit: 0
    property int displayTemperatureUnit: 0
    property int displayVisibilityUnit: 0
    property int displayPrecipitationUnit: 0

    property var station: null
    property var hourlyForecasts: null
    property var dayForecasts: null
    property var warnings: null
    property var lastObservation: null
    property var metaData: null

    signal openWarnings

    readonly property bool hasHourlyForecast: !!hourlyForecasts && hourlyForecasts.totalHours > 0

    readonly property bool hasDayForecast: !!dayForecasts && dayForecasts.daysNumber > 0

    spacing: Kirigami.Units.mediumSpacing

    LocationHeader {
        visible: !!root.station

        station: root.station
        warnings: root.warnings

        onOpenWarnings: root.openWarnings()

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
    }

    Loader {
        id: topPanelLoader
        Layout.fillWidth: true
        visible: status == Loader.Ready
        active: !!root.lastObservation
        sourceComponent: Component {
            TopPanel {

                Layout.fillWidth: true

                station: root.station
                lastObservation: root.lastObservation
                metaData: root.metaData
                dayForecasts: root.dayForecasts

                invalidUnit: root.invalidUnit
                displayPressureUnit: root.displayPressureUnit
                displaySpeedUnit: root.displaySpeedUnit
                displayVisibilityUnit: root.displayVisibilityUnit
                displayTemperatureUnit: root.displayTemperatureUnit
            }
        }
    }

    Loader {
        id: hourlyGraphLoader
        Layout.fillWidth: true
        Layout.fillHeight: true
        // Keep the graph large enough to prevent label overlap and ensure readability,
        // but prevent it from stretching too much.
        Layout.maximumHeight: Kirigami.Units.gridUnit * 12
        Layout.minimumHeight: Kirigami.Units.gridUnit * 6
        visible: status == Loader.Ready
        active: root.hasHourlyForecast
        sourceComponent: Component {
            HourlyForecastGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true

                hourlyForecasts: root.hourlyForecasts
                metaData: root.metaData

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit
                displayPrecipitationUnit: root.displayPrecipitationUnit
            }
        }
    }

    Loader {
        id: dayCardsLoader
        Layout.fillWidth: true
        visible: status == Loader.Ready
        active: root.hasDayForecast
        sourceComponent: Component {
            DayForecastCards {
                Layout.fillWidth: true

                hasHourlyData: root.hasHourlyForecast
                highlightSelectedDay: true

                dayForecasts: root.dayForecasts
                metaData: root.metaData

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit
                displayPrecipitationUnit: root.displayPrecipitationUnit

                onDelegateTapped: index => {
                    if (!hourlyGraphLoader.item) {
                        return;
                    }

                    currentIndex = index;

                    hourlyGraphLoader.item.scrollToIndex(index);
                }
            }
        }
    }

    Kirigami.UrlButton {
        Layout.alignment: Qt.AlignBottom | Qt.AlignLeft

        wrapMode: Text.WordWrap
        font.pointSize: Kirigami.Theme.smallFont.pointSize

        text: !!root.metaData?.credit ? root.metaData.credit : ""
        url: !!root.metaData?.creditURL ? root.metaData.creditURL : ""
    }
}
