/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "weatherdata.h"

WeatherData::WeatherData(const QString &provider, const WeatherLocation &location)
    : m_provider(provider)
    , m_location(location)
{
}

WeatherData::~WeatherData()
{
    Q_EMIT weatherDataRemoved(m_provider, m_location);
}

bool WeatherData::hasCoordinates() const
{
    return std::holds_alternative<QGeoCoordinate>(m_location);
}

QString WeatherData::provider() const
{
    return m_provider;
}

QString WeatherData::placeInfo() const
{
    if (const auto *place = std::get_if<QString>(&m_location)) {
        return *place;
    }

    return {};
}

QGeoCoordinate WeatherData::coordinates() const
{
    if (const auto *coordinates = std::get_if<QGeoCoordinate>(&m_location)) {
        return *coordinates;
    }

    return {};
}

QDateTime WeatherData::lastUpdateTime() const
{
    return m_lastUpdateTime;
}

const std::shared_ptr<Weather> &WeatherData::weather() const
{
    return m_weather;
}

void WeatherData::setWeather(const std::shared_ptr<Weather> &weather)
{
    m_weather = weather;
    m_lastUpdateTime = QDateTime::currentDateTime();
    Q_EMIT weatherUpdated();
}
