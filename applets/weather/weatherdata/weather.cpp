/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "weather.h"

Weather::Weather()
    : m_error(false)
{
}

Weather::~Weather()
{
}

bool Weather::isError() const
{
    return m_error;
}

QVariant Weather::station() const
{
    if (m_station.has_value()) {
        return QVariant::fromValue(*m_station);
    }
    return {};
}

QVariant Weather::metaData() const
{
    if (m_metaData.has_value()) {
        return QVariant::fromValue(*m_metaData);
    }
    return {};
}

QVariant Weather::currentDay() const
{
    if (m_currentDay.has_value()) {
        return QVariant::fromValue(*m_currentDay);
    }
    return {};
}

QVariant Weather::lastDay() const
{
    if (m_lastDay.has_value()) {
        return QVariant::fromValue(*m_lastDay);
    }
    return {};
}

QVariant Weather::lastObservation() const
{
    if (m_lastObservation.has_value()) {
        return QVariant::fromValue(*m_lastObservation);
    }
    return {};
}

DayForecasts *Weather::dayForecasts() const
{
    return m_dayForecasts.get();
}

HourlyForecasts *Weather::hourlyForecasts() const
{
    return m_hourlyForecasts.get();
}

Warnings *Weather::warnings() const
{
    return m_warnings.get();
}

void Weather::setError()
{
    m_error = true;
}

void Weather::setStation(const Station &station)
{
    if (station.isDataPresent()) {
        m_station = station;
    }
}

void Weather::setMetadata(const MetaData &metaData)
{
    if (metaData.isDataPresent()) {
        m_metaData = metaData;
    }
}

void Weather::setCurrentDay(const CurrentDay &currentDay)
{
    if (currentDay.isDataPresent()) {
        m_currentDay = currentDay;
    }
}

void Weather::setLastDay(const LastDay &lastDay)
{
    if (lastDay.isDataPresent()) {
        m_lastDay = lastDay;
    }
}

void Weather::setLastObservation(const LastObservation &lastObservation)
{
    if (lastObservation.isDataPresent()) {
        m_lastObservation = lastObservation;
    }
}

void Weather::setDayForecasts(std::shared_ptr<DayForecasts> dayForecasts)
{
    if (dayForecasts->rowCount()) {
        m_dayForecasts = dayForecasts;
    }
}

void Weather::setHourlyForecasts(std::shared_ptr<HourlyForecasts> hourlyForecasts)
{
    if (hourlyForecasts->columnCount()) {
        m_hourlyForecasts = hourlyForecasts;
    }
}

void Weather::setWarnings(std::shared_ptr<Warnings> warnings)
{
    if (warnings->rowCount()) {
        m_warnings = warnings;
    }
}

#include "moc_weather.cpp"
