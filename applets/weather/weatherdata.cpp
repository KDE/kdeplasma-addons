/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "weatherdata.h"

WeatherData::WeatherData(const QString &provider, const QString &place)
    : m_provider(provider)
    , m_placeInfo(place)
{
}

WeatherData::~WeatherData()
{
    Q_EMIT weatherDataRemoved(m_provider, m_placeInfo);
}

QString WeatherData::provider() const
{
    return m_provider;
}

QString WeatherData::placeInfo() const
{
    return m_placeInfo;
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
