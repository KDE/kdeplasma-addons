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
    property var hourlyForecasts: null
    property var dayForecasts: null
    property var warnings: null
    property var lastObservation: null
    property var metaData: null

    signal openWarnings
    signal openHourlyGraph(int index)

    background: null

    implicitHeight: compactView.implicitHeight
    implicitWidth: compactView.implicitWidth

    topPadding: 0
    bottomPadding: 0
    rightPadding: Kirigami.Units.smallSpacing
    leftPadding: Kirigami.Units.smallSpacing

    FullView {
        id: fullView

        anchors.fill: parent

        visible: implicitHeight < root.parent.height

        invalidUnit: root.invalidUnit
        displaySpeedUnit: root.displaySpeedUnit
        displayPressureUnit: root.displayPressureUnit
        displayTemperatureUnit: root.displayTemperatureUnit
        displayVisibilityUnit: root.displayVisibilityUnit
        displayPrecipitationUnit: root.displayPrecipitationUnit

        station: root.station
        hourlyForecasts: root.hourlyForecasts
        dayForecasts: root.dayForecasts
        warnings: root.warnings
        lastObservation: root.lastObservation
        metaData: root.metaData

        onOpenWarnings: root.openWarnings()
    }

    CompactView {
        id: compactView

        anchors.fill: parent

        visible: !fullView.visible

        invalidUnit: root.invalidUnit
        displaySpeedUnit: root.displaySpeedUnit
        displayPressureUnit: root.displayPressureUnit
        displayTemperatureUnit: root.displayTemperatureUnit
        displayVisibilityUnit: root.displayVisibilityUnit
        displayPrecipitationUnit: root.displayPrecipitationUnit

        station: root.station
        hourlyForecasts: root.hourlyForecasts
        dayForecasts: root.dayForecasts
        warnings: root.warnings
        lastObservation: root.lastObservation
        metaData: root.metaData

        onOpenWarnings: root.openWarnings()
        onOpenHourlyGraph: index => root.openHourlyGraph(index)
    }
}
