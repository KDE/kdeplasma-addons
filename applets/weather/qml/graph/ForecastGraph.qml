/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick

import QtGraphs as Graphs

import org.kde.kirigami as Kirigami

Item {
    id: root

    property var forecastSeries

    required property int invalidUnit
    required property int displayTemperatureUnit

    required property date minDate
    required property date maxDate

    property real currentPointDateX
    property int xModelRow

    property var currentPointValues: ({})

    property int zoom: 1

    property bool hovered: false

    property var metaData: null
    property var pointsModel: null

    property int currentPointIndex: -1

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

                const colCount = root.pointsModel.columnCount();
                if (colCount <= 0) {
                    root.hovered = false;
                    root.currentPointIndex = -1;
                    return;
                }

                const ratio = xInPlot / plotWidth;
                const visualMin = (forecastGraph.axisX as Graphs.DateTimeAxis).visualMin.getTime();
                const visualMax = (forecastGraph.axisX as Graphs.DateTimeAxis).visualMax.getTime();
                const targetTime = visualMin + ratio * (visualMax - visualMin);

                let left = 0;
                let right = colCount - 1;

                // Binary search for the first timestamp >= targetTime.
                while (left < right) {
                    const mid = Math.floor((left + right) / 2);
                    const time = root.columnTimestamp(mid);

                    if (time < targetTime) {
                        left = mid + 1;
                    } else {
                        right = mid;
                    }
                }

                // Walk outward to find the nearest valid, on-screen column to the left and right
                let prevValid = left - 1;
                while (prevValid >= 0 && !root.isValidVisibleColumn(prevValid, visualMin, visualMax)) {
                    // Stop early if we've already stepped past the left edge of the visible window
                    if (root.columnTimestamp(prevValid) < visualMin) {
                        prevValid = -1;
                        break;
                    }
                    prevValid--;
                }

                let nextValid = left;
                while (nextValid < colCount && !root.isValidVisibleColumn(nextValid, visualMin, visualMax)) {
                    // Stop early if we've already stepped past the right edge of the visible window
                    if (root.columnTimestamp(nextValid) > visualMax) {
                        nextValid = colCount;
                        break;
                    }
                    nextValid++;
                }

                let closest = -1;
                if (prevValid >= 0 && nextValid < colCount) {
                    const prevTime = root.columnTimestamp(prevValid);
                    const nextTime = root.columnTimestamp(nextValid);

                    closest = (Math.abs(prevTime - targetTime) < Math.abs(nextTime - targetTime)) ? prevValid : nextValid;
                } else if (prevValid >= 0) {
                    closest = prevValid;
                } else if (nextValid < colCount) {
                    closest = nextValid;
                }

                if (closest === -1) {
                    root.hovered = false;
                    root.currentPointIndex = -1;
                    return;
                }

                root.currentPointIndex = closest;
                root.hovered = true;
            }
        }

        Component.onCompleted: {
            root.updateSeries();
        }
    }

    function columnTimestamp(col) {
        return new Date(root.pointsModel.data(root.pointsModel.index(root.xModelRow, col), Qt.DisplayRole)).getTime();
    }

    function isValidVisibleColumn(col, visualMin, visualMax) {
        if (!root.pointsModel || col < 0 || col >= root.pointsModel.columnCount()) {
            return false;
        }

        const time = columnTimestamp(col);
        if (Number.isNaN(time) || time < visualMin || time > visualMax) {
            return false;
        }

        for (const definition of root.forecastSeries) {
            if (!definition.visible) {
                continue;
            }
            const val = root.pointsModel.data(root.pointsModel.index(definition.ySection, col), Qt.DisplayRole);
            if (val !== undefined && val !== null && !Number.isNaN(Number(val))) {
                return true;
            }
        }
        return false;
    }

    function hasValidDataAt(col) {
        if (!root.pointsModel || col < 0 || col >= root.pointsModel.columnCount()) {
            return false;
        }
        for (const definition of root.forecastSeries) {
            if (!definition.visible) {
                continue;
            }
            const val = root.pointsModel.data(root.pointsModel.index(definition.ySection, col), Qt.DisplayRole);
            if (val !== undefined && val !== null && !Number.isNaN(Number(val))) {
                return true;
            }
        }
        return false;
    }

    function updateSeries() {
        for (const forecastSeries of [...forecastGraph.seriesList]) {
            forecastGraph.removeSeries(forecastSeries);
        }

        if (!root.pointsModel) {
            return;
        }

        var seriesComponent = Qt.createComponent("ForecastGraphSeries.qml");
        for (const definition of root.forecastSeries) {
            if (!definition.visible) {
                continue;
            }

            const series = seriesComponent.createObject(forecastGraph, {
                seriesColor: definition.color,
                xSection: root.xModelRow,
                ySection: definition.ySection,
                model: root.pointsModel,
                selectedIndex: Qt.binding(function () {
                    return root.currentPointIndex;
                }),
                graphHovered: Qt.binding(function () {
                    return hoverHandler.hovered;
                })
            }) as ForecastGraphSeries;

            series.pointSelected.connect((x, y) => {
                root.currentPointDateX = x;
                root.currentPointValues = Object.assign({}, root.currentPointValues, {
                    [definition.name]: y
                });
            });

            forecastGraph.addSeries(series);
        }
    }
}
