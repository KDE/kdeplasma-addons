/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "positioncontrol.h"

PositionControl::PositionControl(QObject *parent)
    : QObject(parent)
{
}

QVariant PositionControl::position() const
{
    return m_position.value();
}

QBindable<QVariant> PositionControl::bindablePosition()
{
    return QBindable<QVariant>(&m_position);
}

void PositionControl::setPosition(const QVariant &position)
{
    if (m_position.value() == position) {
        return;
    }
    m_position.setValue(position);
}

void PositionControl::setCoordinate(const QGeoCoordinate &coordinate)
{
    setPosition(QVariant::fromValue(coordinate));
}
