/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick

import QtGraphs as Graphs

import org.kde.kirigami as Kirigami

import org.kde.plasma.extras as PlasmaExtras

Item {
    id: root

    required property SeriesDefinition forecastDefinition

    required property int invalidUnit
    required property int displayTemperatureUnit

    required property date minDate
    required property date maxDate

    property int xModelRow

    property real currentPointDateX
    property real currentPointValueY

    property real highestPointDateX
    property real highestPointValueY

    property real lowestPointDateX
    property real lowestPointValueY

    property int zoom: 1

    property bool hovered: false

    property var metaData: null
    property var pointsModel: null

    property int currentPointIndex: -1
    property int highestPointIndex: -1
    property int lowestPointIndex: -1

    property alias marginBottom: forecastGraph.marginBottom
    property alias marginTop: forecastGraph.marginTop
    property alias marginRight: forecastGraph.marginRight
    property alias marginLeft: forecastGraph.marginLeft

    readonly property alias axisX: forecastGraph.axisX
    readonly property alias axisY: forecastGraph.axisY

    readonly property alias plotArea: forecastGraph.plotArea

    component SeriesDefinition: QtObject {
        property string name
        property bool visible
        property color color
        property int ySection
        property string legendText
        property var labelTextFunc
        property var minMaxTextFunc
    }

    // GraphView does not clip the plot area, so it needs to be clipped here.
    // Otherwise, the graph's lines can extend outside the plot area and
    // overlap with other items.
    clip: true

    //Initialize axis min/max values only when pointsModel is
    // to prevent warnings
    onPointsModelChanged: {
        forecastGraph.axisX.min = root.minDate;
        forecastGraph.axisX.max = root.maxDate;
        root.updateSeries();
    }

    onForecastDefinitionChanged: {
        root.updateSeries();
    }

    Graphs.GraphsView {
        id: forecastGraph
        marginBottom: Kirigami.Units.largeSpacing
        marginTop: Kirigami.Units.largeSpacing
        anchors.fill: parent

        // Don't clip the plot area to prevent the point delegates near the
        // bottom and top edge being partially clipped
        clipPlotArea: false

        theme: Graphs.GraphsTheme {
            gridVisible: false
            backgroundVisible: false
            plotAreaBackgroundVisible: false
            grid.mainColor: Kirigami.Theme.activeBackgroundColor
        }

        axisX: Graphs.DateTimeAxis {
            visible: false
            lineVisible: false
            zoom: root.zoom
            pan: 0
        }

        axisY: Graphs.ValueAxis {
            visible: false
            lineVisible: false
            min: 0
            max: 100
        }

        HoverHandler {
            id: hoverHandler

            onHoveredChanged: {
                if (!hovered) {
                    root.hovered = false;
                }
            }

            onPointChanged: {
                if (!root.pointsModel || !hovered) {
                    root.hovered = false;
                    root.currentPointIndex = -1;
                    return;
                }

                const plotWidth = forecastGraph.plotArea.width;
                const xInPlot = point.position.x - root.marginLeft;

                // Ignore the cursor outside the graph area.
                if (xInPlot < 0 || xInPlot > plotWidth) {
                    root.hovered = false;
                    root.currentPointIndex = -1;
                    return;
                }

                const ratio = xInPlot / plotWidth;

                const visualMin = (forecastGraph.axisX as Graphs.DateTimeAxis).visualMin.getTime();
                const visualMax = (forecastGraph.axisX as Graphs.DateTimeAxis).visualMax.getTime();
                const targetTime = visualMin + ratio * (visualMax - visualMin);

                let left = 0;
                let right = root.pointsModel.columnCount() - 1;

                // Binary search for the first timestamp >= targetTime.
                while (left < right) {
                    const mid = Math.floor((left + right) / 2);

                    const time = new Date(root.pointsModel.data(root.pointsModel.index(root.xModelRow, mid), Qt.DisplayRole)).getTime();

                    if (time < targetTime) {
                        left = mid + 1;
                    } else {
                        right = mid;
                    }
                }

                let closest = left;

                // Compare with the previous point to find the nearest one.
                if (left > 0) {
                    const previousTime = new Date(root.pointsModel.data(root.pointsModel.index(root.xModelRow, left - 1), Qt.DisplayRole)).getTime();
                    const currentTime = new Date(root.pointsModel.data(root.pointsModel.index(root.xModelRow, left), Qt.DisplayRole)).getTime();

                    if (Math.abs(previousTime - targetTime) < Math.abs(currentTime - targetTime) || currentTime > visualMax) {
                        closest = left - 1;
                    }
                }

                root.currentPointIndex = closest;
                root.hovered = true;
            }
        }

        Component.onCompleted: {
            root.updateSeries();
        }
    }

    function updateSeries() {
        for (const series of [...forecastGraph.seriesList]) {
            forecastGraph.removeSeries(series);
            series.destroy();
        }

        if (!root.pointsModel) {
            return;
        }

        var splineComponent = Qt.createComponent("ForecastGraphSpline.qml");
        var areaComponent = Qt.createComponent("ForecastGraphArea.qml");
        if (!forecastDefinition.visible) {
            return;
        }

        const splineSeries = splineComponent.createObject(forecastGraph, {
            seriesColor: forecastDefinition.color,
            xSection: root.xModelRow,
            ySection: forecastDefinition.ySection,
            model: root.pointsModel,
            selectedIndex: Qt.binding(function () {
                return root.currentPointIndex;
            }),
            graphHovered: Qt.binding(function () {
                return hoverHandler.hovered;
            }),
            highestIndex: Qt.binding(function () {
                return root.highestPointIndex;
            }),
            lowestIndex: Qt.binding(function () {
                return root.lowestPointIndex;
            })
        }) as ForecastGraphSpline;

        splineSeries.pointSelected.connect((x, y) => {
            root.currentPointDateX = x;
            root.currentPointValueY = y;
        });

        splineSeries.pointHighest.connect((x, y) => {
            root.highestPointDateX = x;
            root.highestPointValueY = y;
        });

        splineSeries.pointLowest.connect((x, y) => {
            root.lowestPointDateX = x;
            root.lowestPointValueY = y;
        });

        forecastGraph.addSeries(splineSeries);

        const areaSeries = areaComponent.createObject(forecastGraph, {
            seriesColor: forecastDefinition.color,
            xSection: root.xModelRow,
            ySection: forecastDefinition.ySection,
            model: root.pointsModel
        }) as ForecastGraphArea;

        forecastGraph.addSeries(areaSeries);
    }
}
