/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "positiondata.h"

PositionData::PositionData(const QString &provider, const QGeoCoordinate &coordinates)
    : m_provider(provider)
    , m_coordinates(coordinates)
{
}

PositionData::~PositionData()
{
    Q_EMIT positionDataRemoved(m_provider, m_coordinates);
}

QString PositionData::provider() const
{
    return m_provider;
}

QGeoCoordinate PositionData::coordinates() const
{
    return m_coordinates;
}

std::shared_ptr<Position> PositionData::position() const
{
    return m_position;
}

void PositionData::setPosition(const std::shared_ptr<Position> &position)
{
    m_position = position;
}
