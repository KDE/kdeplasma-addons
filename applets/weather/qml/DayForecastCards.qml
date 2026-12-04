/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 * SPDX-FileCopyrightText: 2022 Ismael Asensio <isma.af@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick

import org.kde.kitemmodels as KItemModels
import org.kde.kirigami as Kirigami

ListView {
    id: root

    required property int invalidUnit
    required property int displayTemperatureUnit
    required property int displayPrecipitationUnit

    required property bool hasHourlyData

    property var metaData: null
    property var futureDays: null

    readonly property real minimalSpacing: Kirigami.Units.smallSpacing

    interactive: false

    // Limit the forecast to 7 days: forecasts beyond 7 days have lower accuracy,
    // don't have hourly data and 7 items fit cleanly within the applet layout.
    model: KItemModels.KSortFilterProxyModel {
        sourceModel: root.futureDays
        filterRowCallback: function (sourceRow, sourceParent) {
            return sourceRow < 7;
        }
    }

    orientation: ListView.Horizontal

    currentIndex: 0

    implicitHeight: currentItem?.height ?? 0
    implicitWidth: currentItem?.width ?? 0

    spacing: {
        if (!currentItem || count <= 1) {
            return 0;
        }

        const itemWidth = currentItem.implicitWidth;
        return Math.max(minimalSpacing, (width - count * itemWidth) / (count - 1));
    }

    delegate: ForecastDelegate {
        isInteractive: root.hasHourlyData
        metaData: root.metaData
        hasProbability: root.futureDays?.hasProbability ?? false
        hasPrecipitation: root.futureDays?.hasPrecipitation ?? false
        displayTemperatureUnit: root.displayTemperatureUnit
        displayPrecipitationUnit: root.displayPrecipitationUnit
        timeFormat: "ddd"
    }
}
