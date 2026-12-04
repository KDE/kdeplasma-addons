/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

import org.kde.plasma.weatherdata as WeatherData

ColumnLayout {
    id: root

    property var metaData: null
    property var futureHoursPoints: null

    property int invalidUnit: 0
    property int displayTemperatureUnit: 0
    property int currentPageIndex: 0

    function scrollToIndex(dayIndex: int): void {
        root.currentPageIndex = dayIndex;
        for (let i = 0; i < chartRepeater.count; ++i) {
            const chart = chartRepeater.itemAt(i);
            if (chart) {
                chart.scrollToIndex(dayIndex);
            }
        }
    }

    property list<ForecastGraph.SeriesDefinition> seriesDefinitions: [
        ForecastGraph.SeriesDefinition {
            name: "temperature"
            visible: true
            color: "red"
            ySection: WeatherData.FutureHoursPoints.Temperature
            legendText: i18nc("@label", "Temperature")
            labelTextFunc: function (pointIndex) {
                if (!root.futureHoursPoints || !root.metaData) {
                    return "";
                }
                const temperature = root.futureHoursPoints.displayTemperature(pointIndex, ySection);
                if (isNaN(temperature)) {
                    return "";
                }
                return Util.temperatureToDisplayString(root.displayTemperatureUnit, temperature, root.metaData.temperatureUnit);
            }
            minMaxTextFunc: function (pointIndex) {
                if (!root.futureHoursPoints || !root.metaData) {
                    return "";
                }
                const temperature = root.futureHoursPoints.displayTemperature(pointIndex, ySection);
                if (isNaN(temperature)) {
                    return "";
                }
                return Util.temperatureToDisplayString(root.displayTemperatureUnit, temperature, root.metaData.temperatureUnit, false, true);
            }
        },
        ForecastGraph.SeriesDefinition {
            name: "probability"
            visible: root.futureHoursPoints?.hasProbability ?? false
            color: "deepskyblue"
            ySection: WeatherData.FutureHoursPoints.ConditionProbability
            legendText: i18nc("@label", "Chance of precipitation")
            labelTextFunc: function (pointIndex) {
                if (!root.futureHoursPoints) {
                    return "";
                }
                const conditionProbability = root.futureHoursPoints.displayConditionProbability(pointIndex);
                if (isNaN(conditionProbability)) {
                    return "";
                }
                return Util.percentToDisplayString(conditionProbability);
            }
            minMaxTextFunc: function (pointIndex) {
                if (!root.futureHoursPoints) {
                    return "";
                }
                const conditionProbability = root.futureHoursPoints.displayConditionProbability(pointIndex);
                if (isNaN(conditionProbability)) {
                    return "";
                }
                return Util.percentToDisplayString(conditionProbability);
            }
        }
    ]

    readonly property var visibleSeries: {
        const list = [];
        for (const def of seriesDefinitions) {
            if (def.visible) {
                list.push(def);
            }
        }
        return list;
    }

    onVisibleSeriesChanged: {
        if (tabBar.currentIndex >= visibleSeries.length) {
            tabBar.currentIndex = 0;
        }
    }

    spacing: Kirigami.Units.smallSpacing

    PlasmaComponents.Label {
        id: headerLabel
        text: root.visibleSeries[0].legendText
        visible: root.visibleSeries.length === 1
        Layout.alignment: Qt.AlignLeft
    }

    PlasmaComponents.TabBar {
        id: tabBar

        visible: root.visibleSeries.length > 1
        Layout.alignment: Qt.AlignLeft
        background: null

        Repeater {
            id: tabRepeater
            model: root.visibleSeries

            PlasmaComponents.TabButton {
                id: tabButton
                required property int index
                required property var modelData

                text: modelData.legendText
                width: implicitWidth
            }
        }
    }

    StackLayout {
        id: chartStack
        Layout.fillWidth: true
        Layout.fillHeight: true

        visible: root.visibleSeries.length > 0
        currentIndex: tabBar.currentIndex

        Repeater {
            id: chartRepeater
            model: root.visibleSeries

            HourlyForecastChart {
                id: chartDelegate
                required property var modelData

                metaData: root.metaData
                futureHoursPoints: root.futureHoursPoints
                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit
                seriesDefinition: modelData

                Component.onCompleted: {
                    if (root.currentPageIndex > 0) {
                        Qt.callLater(() => scrollToIndex(root.currentPageIndex));
                    }
                }

                Connections {
                    target: root
                    function onCurrentPageIndexChanged() {
                        scrollToIndex(root.currentPageIndex);
                    }
                }
            }
        }
    }
}
