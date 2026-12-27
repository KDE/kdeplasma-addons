/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriuchuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "weathercontroller_debug.h"

#include "weatherposition.h"

WeatherPosition::WeatherPosition(QObject *parent)
    : QObject(parent)
    , m_source(QGeoPositionInfoSource::createDefaultSource(this))
    , m_available(m_source != nullptr)
{
    if (!m_source) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherPosition: position source is not available";
        return;
    }

    connect(m_source, &QGeoPositionInfoSource::positionUpdated, this, &WeatherPosition::onPositionUpdated);
    connect(m_source, &QGeoPositionInfoSource::errorOccurred, this, &WeatherPosition::onErrorOccurred);

    connect(this, &WeatherPosition::activeChanged, this, [this] {
        if (!m_source) {
            return;
        }

        if (m_active) {
            m_source->startUpdates();
            m_coordinates = m_source->lastKnownPosition().coordinate();
        } else {
            m_source->stopUpdates();
            m_coordinates = QGeoCoordinate();
        }
    });
}

WeatherPosition::~WeatherPosition() = default;

QBindable<bool> WeatherPosition::bindableAvailable()
{
    return &m_available;
}

QBindable<bool> WeatherPosition::bindableActive()
{
    return &m_active;
}

QBindable<QGeoCoordinate> WeatherPosition::bindableCoordinates()
{
    return &m_coordinates;
}

QBindable<int> WeatherPosition::bindableSpatialResolution()
{
    return &m_spatialResolution;
}

void WeatherPosition::onPositionUpdated(const QGeoPositionInfo &info)
{
    const QGeoCoordinate coordinates = info.coordinate();
    if (!coordinates.isValid()) {
        return;
    }

    if (m_coordinates.value().isValid() && m_spatialResolution > 0 && m_coordinates.value().distanceTo(coordinates) < m_spatialResolution) {
        return;
    }

    m_coordinates = coordinates;
}

void WeatherPosition::onErrorOccurred(QGeoPositionInfoSource::Error error)
{
    Q_UNUSED(error)
    m_coordinates = QGeoCoordinate{};
}
