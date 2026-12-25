/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick

MonotoneSplineSeries {
    id: root

    required property color seriesColor
    required property int selectedIndex
    required property bool graphHovered

    width: 3
    color: seriesColor

    onSelectedIndexChanged: root.selectPoint(root.selectedIndex)
}
