/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <plasmaweatherdata_export.h>

#include "currentday.h"
#include "dayforecasts.h"
#include "hourlyforecasts.h"
#include "lastday.h"
#include "lastobservation.h"
#include "metadata.h"
#include "station.h"
#include "warnings.h"

/*!
 * \class Weather
 *
 * \brief Weather information for a location
 *
 * station: weather station, required,
 * metaData: metadata with additional information, required,
 * lastObservation: latest weather observation, optional,
 * lastDay: data about the previous day, optional,
 * currentDay: data about the current day, optional,
 * warnings: weather warnings, optional,
 * dayForecasts: forecast data for upcoming days, optional,
 * hourlyForecasts: hourly forecast data, optional.
 */
class PLASMAWEATHERDATA_EXPORT Weather
{
    Q_GADGET

    Q_PROPERTY(QVariant station READ station CONSTANT)
    Q_PROPERTY(QVariant metaData READ metaData CONSTANT)
    Q_PROPERTY(QVariant lastObservation READ lastObservation CONSTANT)
    Q_PROPERTY(QVariant lastDay READ lastDay CONSTANT)
    Q_PROPERTY(QVariant currentDay READ currentDay CONSTANT)

    Q_PROPERTY(Warnings *warnings READ warnings CONSTANT)
    Q_PROPERTY(DayForecasts *dayForecasts READ dayForecasts CONSTANT)
    Q_PROPERTY(HourlyForecasts *hourlyForecasts READ hourlyForecasts CONSTANT)

public:
    Weather();
    ~Weather();

    bool isError() const;
    QVariant station() const;
    QVariant metaData() const;
    QVariant currentDay() const;
    QVariant lastDay() const;
    QVariant lastObservation() const;
    DayForecasts *dayForecasts() const;
    HourlyForecasts *hourlyForecasts() const;
    Warnings *warnings() const;

    void setError();
    void setMetadata(const MetaData &metaData);
    void setStation(const Station &station);
    void setCurrentDay(const CurrentDay &currentDay);
    void setLastDay(const LastDay &lastDay);
    void setLastObservation(const LastObservation &lastObservation);
    void setDayForecasts(std::shared_ptr<DayForecasts> dayForecasts);
    void setHourlyForecasts(std::shared_ptr<HourlyForecasts> hourlyForecasts);
    void setWarnings(std::shared_ptr<Warnings> warnings);

private:
    bool m_error;

    std::optional<Station> m_station;
    std::optional<MetaData> m_metaData;
    std::optional<CurrentDay> m_currentDay;
    std::optional<LastDay> m_lastDay;
    std::optional<LastObservation> m_lastObservation;
    std::shared_ptr<DayForecasts> m_dayForecasts;
    std::shared_ptr<HourlyForecasts> m_hourlyForecasts;
    std::shared_ptr<Warnings> m_warnings;
};

Q_DECLARE_METATYPE(Weather)
