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
    property var hourlyForecasts: null

    property int invalidUnit: 0
    property int displayTemperatureUnit: 0
    property int displayPrecipitationUnit: 0

    readonly property int dateTimeSection: WeatherData.HourlyForecasts.Timestamp

    readonly property int horizontalLabelsCount: 5
    readonly property int verticalLabelsCount: 4

    property int currentPageIndex: 0

    property list<ForecastGraph.SeriesDefinition> seriesDefinitions: [
        ForecastGraph.SeriesDefinition {
            name: "temperature"
            visible: root.hourlyForecasts?.hasTemperature ?? false
            color: "red"
            ySection: WeatherData.HourlyForecasts.Temperature
            legendText: i18nc("@label", "Temperature")
            labelTextFunc: function (pointIndex) {
                if (!root.hourlyForecasts || !root.metaData) {
                    return "";
                }
                const temperature = root.hourlyForecasts.displayTemperature(pointIndex);
                if (isNaN(temperature)) {
                    return "";
                }
                return Util.temperatureToDisplayString(root.displayTemperatureUnit, temperature, root.metaData.temperatureUnit);
            }
        },
        ForecastGraph.SeriesDefinition {
            name: "probability"
            visible: root.hourlyForecasts?.hasProbability ?? false
            color: "deepskyblue"
            ySection: WeatherData.HourlyForecasts.ConditionProbability
            legendText: i18nc("@label", "Chance of precipitation")
            labelTextFunc: function (pointIndex) {
                if (!root.hourlyForecasts) {
                    return "";
                }
                const conditionProbability = root.hourlyForecasts.displayConditionProbability(pointIndex);
                if (isNaN(conditionProbability)) {
                    return "";
                }
                return Util.percentToDisplayString(conditionProbability);
            }
        },
        ForecastGraph.SeriesDefinition {
            name: "precipitation"
            visible: !(root.hourlyForecasts?.hasProbability ?? false) && (root.hourlyForecasts?.hasPrecipitation ?? false)
            color: "deepskyblue"
            ySection: WeatherData.HourlyForecasts.Precipitation
            legendText: i18nc("@label", "Precipitation")
            labelTextFunc: function (pointIndex) {
                if (!root.hourlyForecasts || !root.metaData) {
                    return "";
                }
                const precipitation = root.hourlyForecasts.displayPrecipitation(pointIndex);
                if (isNaN(precipitation)) {
                    return "";
                }
                return Util.valueToDisplayString(root.displayPrecipitationUnit, precipitation, root.metaData.precipUnit, 1);
            }
        }
    ]

    spacing: 0

    function scrollToIndex(dayIndex) {
        // Defer the update until the graph's axis properties have been initialized.
        // Otherwise, changing the page index may leave the graph showing the first day.
        Qt.callLater(() => {
            const totalSpan = forecastGraph.axisX.max - forecastGraph.axisX.min;

            // Calculate the width of the visible window based on zoom level
            // (Zoom is totalDays, making the window exactly 1 day wide)
            const windowWidth = totalSpan / forecastGraph.axisX.zoom;

            // Shift left by dayIndex to bring subsequent days into the view window
            forecastGraph.axisX.pan = forecastGraph.axisX.pan - (currentPageIndex - dayIndex) * windowWidth;

            currentPageIndex = dayIndex;
        });
    }

    // Initialize the position when the data model maps its min and max bounds
    onHourlyForecastsChanged: {
        if (!root.hourlyForecasts) {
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
        Layout.topMargin: Kirigami.Units.smallSpacing

        spacing: 0

        // Use custom graph labels because GraphView does not support custom label sizing
        // or displaying labels on both sides of the graph.
        ForecastGraphLabels {
            id: tempLabels

            readonly property real minTemp: root.hourlyForecasts?.minTemp ?? 0
            readonly property real rawMaxTemp: root.hourlyForecasts?.maxTemp ?? 0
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
            visible: root.hourlyForecasts?.hasTemperature ?? false
            labelsCount: root.verticalLabelsCount
            spacing: Kirigami.Units.largeSpacing
            formatter: function (temp) {
                return !!root.metaData ? Util.temperatureToDisplayString(root.displayTemperatureUnit, temp, root.metaData.temperatureUnit) : "";
            }
        }

        Item {
            id: graphItem
            Layout.fillWidth: true
            Layout.fillHeight: true

            // If the percentage labels are hidden, reserve space on the right equal to the
            // temperature labels' width to keep the graph centered. Do not reserve space
            // when temperature data is unavailable.
            Layout.rightMargin: precipitationLabels.visible || !tempLabels.visible ? 0 : tempLabels.implicitWidth

            implicitHeight: forecastGraph.implicitHeight + forecastLine.timestampLabelHeight

            visible: !!root.hourlyForecasts

            ForecastGraphLabels {
                id: dateLabels
                height: forecastLine.timestampLabelHeight
                width: forecastGraph.plotArea.width
                max: forecastGraph.axisX.visualMax
                min: forecastGraph.axisX.visualMin
                labelsCount: root.horizontalLabelsCount
                horizontal: true
                spacing: Kirigami.Units.smallSpacing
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

                minDate: root.hourlyForecasts?.firstDayDate ?? new Date()

                // Use the end of the last day rather than hourlyForecasts.maxDate so each page displays a full day.
                // This also preserves the layout of the graph.
                maxDate: {
                    if (!root.hourlyForecasts?.lastDayDate) {
                        return new Date();
                    }

                    const maxDate = root.hourlyForecasts.lastDayDate;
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

                zoom: root.hourlyForecasts?.totalDays ?? 0

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit

                pointsModel: root.hourlyForecasts
            }

            ForecastEmptyPlaceholder {
                id: emptyPlaceholder
                anchors.centerIn: forecastGraph
                anchors.verticalCenterOffset: forecastLine.timestampLabelHeight
                visible: {
                    if (!root.hourlyForecasts) {
                        return true;
                    }

                    if (!root.seriesDefinitions.some(series => series.visible)) {
                        return true;
                    }

                    return forecastGraph.axisX.visualMin >= root.hourlyForecasts.maxDate || forecastGraph.axisX.visualMax <= root.hourlyForecasts.minDate;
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

                hasProbability: root.hourlyForecasts?.hasProbability ?? false
                highLowTempPresent: root.hourlyForecasts?.highLowTempPresent ?? false

                maxTemp: root.hourlyForecasts?.maxTemp ?? 0
                minTemp: root.hourlyForecasts?.minTemp ?? 0
            }
        }

        ForecastGraphLabels {
            id: precipitationLabels

            readonly property bool useProbability: root.hourlyForecasts?.hasProbability ?? false
            readonly property bool usePrecipitation: !useProbability && (root.hourlyForecasts?.hasPrecipitation ?? false)

            readonly property real minPrecip: root.hourlyForecasts?.minPrecipitation ?? 0
            readonly property real rawMaxPrecip: root.hourlyForecasts?.maxPrecipitation ?? 0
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
            spacing: Kirigami.Units.largeSpacing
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
        Layout.topMargin: Kirigami.Units.smallSpacing
        Layout.bottomMargin: Kirigami.Units.largeSpacing

        seriesDefinitions: root.seriesDefinitions
    }
}
