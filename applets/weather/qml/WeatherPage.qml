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

    function hourlyForecastHeading(currentIndex, hoursPerDay, shortFormat) {
        if (!root.futureHours || !root.futureHoursPoints) {
            return "";
        }

        const firstIndex = currentIndex;
        if (firstIndex < 0 || firstIndex >= root.futureHours.rowCount()) {
            return "";
        }

        const lastIndex = Math.min(root.futureHours.rowCount() - 1, firstIndex + hoursPerDay - 1);

        const firstDate = root.futureHours.data(root.futureHours.index(firstIndex, 0), WeatherData.FutureHours.Timestamp);
        const lastDate = root.futureHours.data(root.futureHours.index(lastIndex, 0), WeatherData.FutureHours.Timestamp);

        if (!firstDate || !lastDate) {
            return "";
        }

        function isSameDay(a, b) {
            return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
        }

        function getDayName(date) {
            return Qt.locale().dayName(date.getDay(), !shortFormat ? Locale.LongFormat : Locale.ShortFormat);
        }

        const today = new Date();
        const tomorrow = new Date(today);
        tomorrow.setDate(today.getDate() + 1);

        if (isSameDay(firstDate, lastDate)) {
            if (isSameDay(firstDate, today)) {
                return i18nc("@label", "Today");
            } else if (isSameDay(firstDate, tomorrow)) {
                return i18nc("@label", "Tomorrow");
            }
            return getDayName(firstDate);
        } else {
            if (isSameDay(firstDate, today)) {
                if (isSameDay(lastDate, tomorrow)) {
                    return i18nc("@label", "Today to Tomorrow");
                } else {
                    return i18nc("@label %1 is a day of the week", "Today to %1", getDayName(lastDate));
                }
            }
            return i18nc("@label %1 and %2 are days of the week", "%1 to %2", getDayName(firstDate), getDayName(lastDate));
        }

        return "";
    }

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

        ColumnLayout {
            id: hourlyForecast
            Layout.fillWidth: true
            visible: root.hasHourlyForecast

            RowLayout {
                spacing: Kirigami.Units.mediumSpacing

                Kirigami.Heading {
                    level: 3
                    text: i18nc("@title", "Hourly Forecast")
                }

                Kirigami.Heading {
                    level: 3
                    text: !!hourlyGraphLoader.item ? root.hourlyForecastHeading(hourlyGraphLoader.item.currentIndex, hourlyGraphLoader.item.hoursPerPage) : ""
                    opacity: 0.75
                }
            }

            Loader {
                id: hourlyGraphLoader
                Layout.fillWidth: true
                visible: status == Loader.Ready
                active: root.hasHourlyForecast
                sourceComponent: Component {
                    HourlyForecastGraph {

                        Layout.fillWidth: true

                        visible: root.hasHourlyForecast

                        futureHoursPoints: root.futureHoursPoints
                        metaData: root.metaData

                        invalidUnit: root.invalidUnit
                        displayTemperatureUnit: root.displayTemperatureUnit
                        displayPrecipitationUnit: root.displayPrecipitationUnit
                    }
                }
            }
        }

        ColumnLayout {
            id: dayForecast
            Layout.fillWidth: true

            spacing: Kirigami.Units.mediumSpacing

            Kirigami.Heading {
                Layout.fillWidth: true
                level: 3
                text: i18nc("@title %1 is a number of days", "%1-Day Forecast", daysCards.daysCount ?? 0)
            }

            Loader {
                id: dayCardsLoader
                Layout.fillWidth: true
                visible: status == Loader.Ready
                active: root.hasDayForecast
                sourceComponent: DayForecastCards {
                    Layout.fillWidth: true

                    futureDays: root.futureDays
                    metaData: root.metaData

                    invalidUnit: root.invalidUnit
                    displayTemperatureUnit: root.displayTemperatureUnit
                    displayPrecipitationUnit: root.displayPrecipitationUnit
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
