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
    property int displayPrecipitationUnit: 0

    readonly property int minimalSpacing: Kirigami.Units.largeSpacing

    readonly property int dateTimeSection: WeatherData.FutureHoursPoints.Timestamp

    readonly property int horizontalLabelsCount: 5
    readonly property int verticalLabelsCount: 4

    property int currentPageIndex: 0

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
        },
        ForecastGraph.SeriesDefinition {
            name: "precipitation"
            visible: !(root.futureHoursPoints?.hasProbability ?? false) && (root.futureHoursPoints?.hasPrecipitation ?? false)
            color: "deepskyblue"
            ySection: WeatherData.FutureHoursPoints.Precipitation
            legendText: i18nc("@label", "Precipitation")
            labelTextFunc: function (pointIndex) {
                if (!root.futureHoursPoints || !root.metaData) {
                    return "";
                }
                const precipitation = root.futureHoursPoints.displayPrecipitation(pointIndex);
                if (isNaN(precipitation)) {
                    return "";
                }
                return Util.valueToDisplayString(root.displayPrecipitationUnit, precipitation, root.metaData.precipUnit, 1);
            }
        }
    ]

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

            readonly property real minTemp: root.futureHoursPoints?.minTemp ?? 0
            readonly property real rawMaxTemp: root.futureHoursPoints?.maxTemp ?? 0
            // ForecastGraphLabels divides by (max - min) to position labels, so equal min/max
            // values would produce NaN and collapse all labels to the same number.
            // Unlike precipitation, temperatures can be negative, so add a positive step
            // (at least 1 degree per label interval) rather than multiplying minTemp.
            readonly property real maxTemp: rawMaxTemp > minTemp ? rawMaxTemp : minTemp + Math.max(1, root.verticalLabelsCount - 1)

            Layout.fillHeight: true
            Layout.topMargin: forecastLine.timestampLabelHeight + forecastGraph.marginTop
            Layout.bottomMargin: forecastGraph.marginBottom
            max: maxTemp
            min: minTemp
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
            Layout.rightMargin: precipitationLabels.visible ? 0 : tempLabels.implicitWidth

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

            // Use a custom graph grid because DateTimeAxis does not allow
            // arbitrary tick positioning, causing labels to not align with the grid.
            ForecastGraphGrid {
                anchors.fill: forecastGraph
                anchors.topMargin: forecastGraph.marginTop
                anchors.bottomMargin: forecastGraph.marginBottom

                horizontalLinesNumber: root.verticalLabelsCount
                verticalLinesNumber: root.horizontalLabelsCount
            }

            ForecastGraph {
                id: forecastGraph
                anchors.topMargin: forecastLine.timestampLabelHeight

                anchors.fill: parent

                implicitHeight: root.preferredGraphHeight + marginTop + marginBottom

                marginLeft: 0
                marginRight: marginLeft

                xModelRow: root.dateTimeSection

                forecastSeries: root.seriesDefinitions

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
                    if (!root.futureHours) {
                        return false;
                    }
                    return forecastGraph.axisX.visualMin > root.futureHours.maxDate || forecastGraph.axisX.visualMax < root.futureHours.minDate;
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
                currentPointValues: forecastGraph.currentPointValues

                seriesDefinitions: root.seriesDefinitions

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
        }

        ForecastGraphLabels {
            id: precipitationLabels

            readonly property bool useProbability: root.futureHoursPoints?.hasProbability ?? false
            readonly property bool usePrecipitation: !useProbability && (root.futureHoursPoints?.hasPrecipitation ?? false)

            readonly property real minPrecip: root.futureHoursPoints?.minPrecipitation ?? 0
            readonly property real rawMaxPrecip: root.futureHoursPoints?.maxPrecipitation ?? 0
            // ForecastGraphLabels divides by (max - min) to position labels, so equal min/max
            // values would produce NaN and collapse all labels to the same number.
            // Fallback when rawMaxPrecip <= minPrecip:
            // - If minPrecip > 0, double it (minPrecip * 2) to give a proportional upper bound.
            // - If both are 0 (no precipitation), default to 1 so labels still have a valid 0..1 range.
            readonly property real maxPrecip: rawMaxPrecip > minPrecip ? rawMaxPrecip : (minPrecip > 0 ? minPrecip * 2 : 1)

            Layout.fillHeight: true
            Layout.topMargin: forecastLine.timestampLabelHeight + forecastGraph.marginTop
            Layout.bottomMargin: forecastGraph.marginBottom
            leftAlign: true
            max: useProbability ? 100 : (usePrecipitation ? maxPrecip : 0)
            min: useProbability ? 0 : (usePrecipitation ? minPrecip : 0)
            labelsCount: root.verticalLabelsCount
            visible: useProbability || usePrecipitation
            spacing: root.minimalSpacing
            formatter: function (value) {
                if (useProbability) {
                    return Util.percentToDisplayString(value);
                }
                if (usePrecipitation && !!root.metaData?.precipUnit) {
                    return Util.valueToDisplayString(root.displayPrecipitationUnit, value, root.metaData.precipUnit, 1);
                }
                return "";
            }
        }
    }

    ForecastGraphLegend {
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: Kirigami.Units.largeSpacing

        seriesDefinitions: root.seriesDefinitions
    }
}
