/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick

import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmaExtras.PlaceholderMessage {
    width: parent.width - (Kirigami.Units.gridUnit * 4)

    text: i18nc("@info:status", "Weather data is unavailable")
}
