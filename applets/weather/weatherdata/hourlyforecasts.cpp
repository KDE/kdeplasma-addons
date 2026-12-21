/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "hourlyforecasts.h"

HourlyForecasts::HourlyForecasts(QObject *parent)
    : QAbstractTableModel(parent)
    , m_hasTemperature(false)
    , m_hasProbability(false)
    , m_hasPrecipitation(false)
    , m_minTemp(std::numeric_limits<qreal>::max())
    , m_maxTemp(std::numeric_limits<qreal>::lowest())
    , m_minPrecipitation(std::numeric_limits<qreal>::max())
    , m_maxPrecipitation(std::numeric_limits<qreal>::lowest())
{
}

HourlyForecasts::~HourlyForecasts()
{
}

void HourlyForecasts::addHour(const HourlyForecast &forecast)
{
    if ((forecast.conditionProbability().has_value()) && !qIsNaN(forecast.conditionProbability().value())) {
        m_hasProbability = true;
    }

    if (forecast.temperature().has_value() && !qIsNaN(forecast.temperature().value())) {
        m_hasTemperature = true;
        m_minTemp = std::min(forecast.temperature().value(), m_minTemp);
        m_maxTemp = std::max(forecast.temperature().value(), m_maxTemp);
    }

    if (forecast.precipitation().has_value() && !qIsNaN(forecast.precipitation().value())) {
        m_hasPrecipitation = true;
        m_minPrecipitation = std::min(forecast.precipitation().value(), m_minPrecipitation);
        m_maxPrecipitation = std::max(forecast.precipitation().value(), m_maxPrecipitation);
    }

    beginInsertColumns(QModelIndex(), m_allHours.size(), m_allHours.size());
    m_allHours.append(forecast);
    endInsertColumns();
}

void HourlyForecasts::addHours(const QList<HourlyForecast> &forecasts)
{
    for (const auto &forecast : forecasts) {
        addHour(forecast);
    }
}

int HourlyForecasts::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return EndRow;
}

int HourlyForecasts::columnCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_allHours.count();
}

QVariant HourlyForecasts::data(const QModelIndex &index, int role) const
{
    if (!index.isValid()) {
        return {};
    }

    if (index.column() >= m_allHours.count()) {
        return {};
    }

    if (role != Qt::DisplayRole) {
        return {};
    }

    auto futureHour = m_allHours.at(index.column());

    if (index.row() == Timestamp) {
        return futureHour.timestamp();
    } else if (index.row() == Temperature) {
        if (futureHour.temperature().has_value()) {
            return normalize(futureHour.temperature().value(), m_minTemp, m_maxTemp);
        }
    } else if (index.row() == Precipitation) {
        if (futureHour.precipitation().has_value()) {
            return normalize(futureHour.precipitation().value(), m_minPrecipitation, m_maxPrecipitation);
        }
    } else if (index.row() == ConditionProbability) {
        if (futureHour.conditionProbability().has_value()) {
            return futureHour.conditionProbability().value();
        }
    }
    return {};
}

QVariant HourlyForecasts::displayTemperature(int dayIndex) const
{
    if (dayIndex < 0 || dayIndex >= m_allHours.count()) {
        return {};
    }

    auto futureHour = m_allHours.at(dayIndex);

    if (futureHour.temperature().has_value()) {
        return futureHour.temperature().value();
    }
    return {};
}

QVariant HourlyForecasts::displayPrecipitation(int dayIndex) const
{
    if (dayIndex < 0 || dayIndex >= m_allHours.count()) {
        return {};
    }

    auto futureHour = m_allHours.at(dayIndex);

    if (futureHour.precipitation().has_value()) {
        return futureHour.precipitation().value();
    }
    return {};
}

QVariant HourlyForecasts::displayConditionProbability(int dayIndex) const
{
    if (dayIndex < 0 || dayIndex >= m_allHours.count()) {
        return {};
    }

    auto futureHour = m_allHours.at(dayIndex);

    if (futureHour.conditionProbability().has_value()) {
        return futureHour.conditionProbability().value();
    }
    return {};
}

qreal HourlyForecasts::normalize(qreal value, qreal min, qreal max) const
{
    const qreal range = max - min;
    if (qFuzzyIsNull(range)) {
        return 0.0;
    }
    return (value - min) / range * 100.0;
}

bool HourlyForecasts::hasTemperature() const
{
    return m_hasTemperature;
}

bool HourlyForecasts::hasPrecipitation() const
{
    return m_hasPrecipitation;
}

bool HourlyForecasts::hasProbability() const
{
    return m_hasProbability;
}

int HourlyForecasts::totalHours() const
{
    return m_allHours.count();
}

int HourlyForecasts::totalDays() const
{
    if (m_allHours.isEmpty()) {
        return 0;
    }

    const QDateTime firstTimestamp = m_allHours.at(0).timestamp();

    int days = 1;
    QDate currentDay = firstTimestamp.date();

    for (int hourPosition = 1; hourPosition < m_allHours.count(); ++hourPosition) {
        const QDateTime timestamp = m_allHours.at(hourPosition).timestamp();
        if (!timestamp.isValid()) {
            break;
        }

        const QDate pointDay = timestamp.date();
        if (pointDay != currentDay) {
            currentDay = pointDay;
            ++days;
        }
    }

    return days;
}

QDateTime HourlyForecasts::minDate() const
{
    if (m_allHours.isEmpty()) {
        return {};
    }

    return m_allHours.at(0).timestamp();
}

QDateTime HourlyForecasts::maxDate() const
{
    if (m_allHours.isEmpty()) {
        return {};
    }

    return m_allHours.at(m_allHours.count() - 1).timestamp();
}

QDateTime HourlyForecasts::firstDayDate() const
{
    auto date = minDate();
    date.setTime(QTime(0, 0));
    return date;
}

QDateTime HourlyForecasts::lastDayDate() const
{
    auto date = maxDate();
    date.setTime(QTime(0, 0));
    return date;
}

qreal HourlyForecasts::minTemp() const
{
    return m_minTemp;
}

qreal HourlyForecasts::maxTemp() const
{
    return m_maxTemp;
}

qreal HourlyForecasts::minPrecipitation() const
{
    return m_minPrecipitation;
}

qreal HourlyForecasts::maxPrecipitation() const
{
    return m_maxPrecipitation;
}

HourlyForecast::HourlyForecast(const QDateTime &timestamp)
    : m_timestamp(timestamp)
{
}

HourlyForecast::~HourlyForecast()
{
}

QDateTime HourlyForecast::timestamp() const
{
    return m_timestamp;
}

std::optional<QString> HourlyForecast::conditionIcon() const
{
    return m_conditionIcon;
}

std::optional<QString> HourlyForecast::condition() const
{
    return m_condition;
}

std::optional<qreal> HourlyForecast::temperature() const
{
    return m_temperature;
}

std::optional<qreal> HourlyForecast::precipitation() const
{
    return m_precipitation;
}

std::optional<qreal> HourlyForecast::conditionProbability() const
{
    return m_conditionProbability;
}

void HourlyForecast::setConditionIcon(const QString &conditionIcon)
{
    m_conditionIcon = conditionIcon;
}

void HourlyForecast::setCondition(const QString &condition)
{
    m_condition = condition;
}

void HourlyForecast::setTemperature(qreal generalTemp)
{
    m_temperature = generalTemp;
}

void HourlyForecast::setPrecipitation(qreal precipitation)
{
    m_precipitation = precipitation;
}

void HourlyForecast::setConditionProbability(qreal conditionProbability)
{
    m_conditionProbability = conditionProbability;
}

#include "moc_hourlyforecasts.cpp"
