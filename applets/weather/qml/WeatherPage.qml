/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick

import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import org.kde.plasma.weatherdata as WeatherData

Kirigami.ScrollablePage {
    id: root

    property int status: 0

    property int invalidUnit: 0
    property int displaySpeedUnit: 0
    property int displayPressureUnit: 0
    property int displayTemperatureUnit: 0
    property int displayVisibilityUnit: 0
    property int displayPrecipitationUnit: 0

    property var station: null
    property var futureHours: null
    property var futureHoursPoints: null
    property var futureDays: null
    property var futureDaysPoints: null
    property var warnings: null
    property var lastObservation: null
    property var metaData: null

    signal openWarnings

    background: null

    implicitWidth: hourlyLayout.implicitWidth + rightPadding + leftPadding

    implicitHeight: hourlyLayout.implicitHeight + topPadding + bottomPadding

    topPadding: 0
    bottomPadding: 0
    rightPadding: Kirigami.Units.smallSpacing
    leftPadding: Kirigami.Units.smallSpacing

    readonly property bool hasHourlyForecast: !!futureHours && futureHours.hoursNumber > 0 && !!futureHoursPoints

    readonly property bool hasDayForecast: !!futureDays && futureDays.daysNumber > 0 && !!futureDaysPoints

    ColumnLayout {
        id: hourlyLayout

        anchors.fill: parent

        LocationHeader {
            visible: !!root.station

            station: root.station
            warnings: root.warnings

            onOpenWarnings: root.openWarnings()

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
        }

        TopPanel {
            visible: !!root.lastObservation

            station: root.station
            lastObservation: root.lastObservation
            metaData: root.metaData
            futureDays: root.futureDays

            invalidUnit: root.invalidUnit
            displayPressureUnit: root.displayPressureUnit
            displaySpeedUnit: root.displaySpeedUnit
            displayVisibilityUnit: root.displayVisibilityUnit
            displayTemperatureUnit: root.displayTemperatureUnit

            Layout.fillWidth: true
        }

        Loader {
            id: hourlyGraphLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumHeight: Kirigami.Units.gridUnit * 12
            visible: status == Loader.Ready
            active: root.hasHourlyForecast
            sourceComponent: Component {
                HourlyForecastGraph {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    visible: root.hasHourlyForecast

                    futureHoursPoints: root.futureHoursPoints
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
            sourceComponent: DayForecastCards {
                Layout.fillWidth: true

                hasHourlyData: root.hasHourlyForecast

                futureDays: root.futureDays
                metaData: root.metaData

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit
                displayPrecipitationUnit: root.displayPrecipitationUnit

                onCurrentIndexChanged: {
                    if (!hourlyGraphLoader.item) {
                        return;
                    }

                    hourlyGraphLoader.item.scrollToIndex(currentIndex);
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
}
