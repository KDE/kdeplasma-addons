/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import org.kde.plasma.weatherdata as WeatherData

ColumnLayout {
    id: root

    property var metaData: null
    property var futureHoursPoints: null

    property int invalidUnit: 0
    property int displayTemperatureUnit: 0

    readonly property int minimalSpacing: Kirigami.Units.largeSpacing

    readonly property int preferredGraphHeight: Kirigami.Units.gridUnit * 6

    readonly property int dateTimeSection: WeatherData.FutureHoursPoints.Timestamp

    readonly property int hoursPerPage: root.futureHoursPoints?.hoursPerDay ?? 0

    readonly property int currentIndex: hoursPerPage * currentPageIndex

    readonly property int horizontalLabelsCount: 5
    readonly property int verticalLabelsCount: 4

    property int currentPageIndex: 0

    property ForecastGraph.SeriesDefinition seriesDefinition: ForecastGraph.SeriesDefinition {
        name: "temperature"
        visible: !root.futureHoursPoints?.highLowTempPresent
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
    }

    spacing: 0

    function scrollToIndex(dayIndex) {
        const totalSpan = forecastGraph.axisX.max - forecastGraph.axisX.min;

        // Calculate the width of the visible window based on zoom level
        // (Zoom is totalDays, making the window exactly 1 day wide)
        const windowWidth = totalSpan / forecastGraph.axisX.zoom;

        // Shift left by dayIndex to bring subsequent days into the view window
        forecastGraph.axisX.pan = forecastGraph.axisX.pan - (currentPageIndex - dayIndex) * windowWidth;

        currentPageIndex = dayIndex;
    }

    // Initialize the position when the data model maps its min and max bounds
    onFutureHoursPointsChanged: {
        if (!root.futureHoursPoints) {
            return;
        }
        // Wait for properties to bind, then align to the first index (0)
        Qt.callLater(() => {
            // Shift the viewport so its left edge aligns with axisX.min.
            const totalWidth = forecastGraph.axisX.max - forecastGraph.axisX.min;
            const visibleWidth = forecastGraph.axisX.visualMax - forecastGraph.axisX.visualMin;
            forecastGraph.axisX.pan = -(totalWidth - visibleWidth) / 2;
        });
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true

        spacing: root.minimalSpacing

        // Use custom graph labels because GraphView does not support custom label sizing
        // or displaying labels on both sides of the graph.
        ForecastGraphLabels {
            id: tempLabels
            Layout.fillHeight: true
            Layout.topMargin: forecastLine.timestampLabelHeight + forecastGraph.marginTop
            Layout.bottomMargin: forecastGraph.marginBottom
            max: root.futureHoursPoints?.maxTemp ?? 0
            min: root.futureHoursPoints?.minTemp ?? 0
            labelsCount: root.verticalLabelsCount
            spacing: root.minimalSpacing
            formatter: function (temp) {
                return !!root.metaData ? Util.temperatureToDisplayString(root.displayTemperatureUnit, temp, root.metaData.temperatureUnit) : "";
            }
        }

        Item {
            id: graphItem
            Layout.fillWidth: true
            Layout.fillHeight: true

            // If the percentage labels are hidden, reserve the same space on the right
            // as the temperature labels occupy on the left to keep the graph centered.
            Layout.rightMargin: percentLabels.visible ? 0 : tempLabels.implicitWidth

            implicitHeight: forecastGraph.implicitHeight + forecastLine.timestampLabelHeight

            visible: !!root.futureHoursPoints

            ForecastGraphLabels {
                id: dateLabels
                height: forecastLine.timestampLabelHeight
                width: forecastGraph.plotArea.width
                max: forecastGraph.axisX.visualMax
                min: forecastGraph.axisX.visualMin
                labelsCount: root.horizontalLabelsCount
                horizontal: true
                spacing: root.minimalSpacing
                visible: !forecastGraph.hovered
                formatter: function (timestamp) {
                    const date = new Date(timestamp);
                    const format = Qt.locale().timeFormat(Locale.ShortFormat);
                    return Qt.formatDateTime(date, format);
                }
            }

            ForecastGraph {
                id: forecastGraph
                anchors.topMargin: forecastLine.timestampLabelHeight

                anchors.fill: parent

                implicitHeight: root.preferredGraphHeight + marginTop + marginBottom

                marginTop: minMaxLabels.labelMaxHeight
                marginLeft: 0
                marginRight: marginLeft

                xModelRow: root.dateTimeSection

                forecastDefinition: root.seriesDefinition

                metaData: root.metaData

                minDate: root.futureHoursPoints?.firstDayDate ?? new Date()

                // Use the end of the last day rather than futureHoursPoints.maxDate so each page displays a full day.
                // This also preserves the layout of the graph.
                maxDate: {
                    if (!root.futureHoursPoints?.lastDayDate) {
                        return new Date();
                    }

                    const maxDate = root.futureHoursPoints.lastDayDate;
                    maxDate.setHours(maxDate.getHours() + 24);

                    // The UTC offset can change between minDate and maxDate due to daylight
                    // saving time. Compensate for this difference to keep the graph's date
                    // range aligned with the expected number of hours.
                    const minDateOffset = minDate.getTimezoneOffset();
                    const maxDateOffset = maxDate.getTimezoneOffset();

                    const dstDifferenceHours = (minDateOffset - maxDateOffset) / 60;

                    maxDate.setHours(maxDate.getHours() + dstDifferenceHours);

                    return maxDate;
                }

                highestPointIndex: {
                    if (!root.futureHoursPoints) {
                        return -1;
                    }

                    const index = root.futureHoursPoints.maxValueIndexInRange(axisX.visualMin, axisX.visualMax, root.seriesDefinition.ySection);

                    if (isNaN(index)) {
                        return -1;
                    }

                    return index;
                }

                lowestPointIndex: {
                    if (!root.futureHoursPoints) {
                        return -1;
                    }

                    const index = root.futureHoursPoints.minValueIndexInRange(axisX.visualMin, axisX.visualMax, root.seriesDefinition.ySection);

                    if (isNaN(index)) {
                        return -1;
                    }

                    return index;
                }

                zoom: root.futureHoursPoints?.totalDays ?? 0

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit

                pointsModel: root.futureHoursPoints
            }

            ForecastEmptyPlaceholder {
                id: emptyPlaceholder
                anchors.centerIn: forecastGraph
                anchors.verticalCenterOffset: forecastLine.timestampLabelHeight
                visible: {
                    if (!root.futureHoursPoints) {
                        return false;
                    }
                    return forecastGraph.axisX.visualMin > root.futureHoursPoints.maxDate || forecastGraph.axisX.visualMax < root.futureHoursPoints.minDate;
                }
            }

            ForecastGraphLine {
                id: forecastLine

                anchors.fill: parent

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit

                graphMarginLeft: forecastGraph.marginLeft
                graphMarginRight: forecastGraph.marginRight
                graphMarginBottom: forecastGraph.marginBottom
                graphMarginTop: forecastGraph.marginTop

                graphHovered: forecastGraph.hovered

                graphVisualMaxX: forecastGraph.axisX.visualMax
                graphVisualMinX: forecastGraph.axisX.visualMin

                currentPointIndex: forecastGraph.currentPointIndex
                currentPointDateX: forecastGraph.currentPointDateX
                currentPointValueY: forecastGraph.currentPointValueY

                forecastDefinition: root.seriesDefinition

                formatter: function (timestamp) {
                    const date = new Date(timestamp);
                    const format = Qt.locale().timeFormat(Locale.ShortFormat);
                    return Qt.formatDateTime(date, format);
                }

                hasProbability: root.futureHoursPoints?.hasProbability ?? false
                highLowTempPresent: root.futureHoursPoints?.highLowTempPresent ?? false

                maxTemp: root.futureHoursPoints?.maxTemp ?? 0
                minTemp: root.futureHoursPoints?.minTemp ?? 0
            }

            ForecastGraphMinMaxLabels {
                id: minMaxLabels

                anchors.fill: parent

                anchors.topMargin: forecastLine.timestampLabelHeight

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit

                graphMarginLeft: forecastGraph.marginLeft
                graphMarginRight: forecastGraph.marginRight
                graphMarginBottom: forecastGraph.marginBottom
                graphMarginTop: forecastGraph.marginTop

                graphHovered: forecastGraph.hovered

                graphVisualMaxX: forecastGraph.axisX.visualMax
                graphVisualMinX: forecastGraph.axisX.visualMin

                maxPointIndex: forecastGraph.highestPointIndex
                maxPointDateX: forecastGraph.highestPointDateX
                maxPointValueY: forecastGraph.highestPointValueY

                minPointIndex: forecastGraph.lowestPointIndex
                minPointDateX: forecastGraph.lowestPointDateX
                minPointValueY: forecastGraph.lowestPointValueY

                forecastDefinition: root.seriesDefinition
            }
        }

        ForecastGraphLabels {
            id: percentLabels
            Layout.fillHeight: true
            Layout.topMargin: forecastLine.timestampLabelHeight + forecastGraph.marginTop
            Layout.bottomMargin: forecastGraph.marginBottom
            leftAlign: true
            max: 100
            min: 0
            labelsCount: root.verticalLabelsCount
            visible: root.futureHoursPoints?.hasProbability ?? false
            spacing: root.minimalSpacing
            formatter: function (conditionProbability) {
                return Util.percentToDisplayString(conditionProbability);
            }
        }
    }
}
