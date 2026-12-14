/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "futurehours.h"

FutureHours::FutureHours(QObject *parent)
    : QAbstractTableModel(parent)
    , m_hasProbability(false)
    , m_hasPrecipitation(false)
    , m_minTemp(std::numeric_limits<qreal>::max())
    , m_maxTemp(std::numeric_limits<qreal>::lowest())
    , m_minPrecipitation(std::numeric_limits<qreal>::max())
    , m_maxPrecipitation(std::numeric_limits<qreal>::lowest())
{
}

FutureHours::~FutureHours()
{
}

void FutureHours::addHour(const FutureHourForecast &forecast)
{
    if ((forecast.conditionProbability().has_value()) && !qIsNaN(forecast.conditionProbability().value())) {
        m_hasProbability = true;
    }

    if (forecast.temperature().has_value() && !qIsNaN(forecast.temperature().value())) {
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

void FutureHours::addHours(const QList<FutureHourForecast> &forecasts)
{
    for (const auto &forecast : forecasts) {
        addHour(forecast);
    }
}

int FutureHours::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return EndRow;
}

int FutureHours::columnCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_allHours.count();
}

QVariant FutureHours::data(const QModelIndex &index, int role) const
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

QVariant FutureHours::displayTemperature(int dayIndex) const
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

QVariant FutureHours::displayPrecipitation(int dayIndex) const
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

QVariant FutureHours::displayConditionProbability(int dayIndex) const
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

qreal FutureHours::normalize(qreal value, qreal min, qreal max) const
{
    const qreal range = max - min;
    if (qFuzzyIsNull(range)) {
        return 0.0;
    }
    return (value - min) / range * 100.0;
}

bool FutureHours::hasPrecipitation() const
{
    return m_hasPrecipitation;
}

bool FutureHours::hasProbability() const
{
    return m_hasProbability;
}

int FutureHours::totalHours() const
{
    return m_allHours.count();
}

int FutureHours::totalDays() const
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

QDateTime FutureHours::minDate() const
{
    if (m_allHours.isEmpty()) {
        return {};
    }

    return m_allHours.at(0).timestamp();
}

QDateTime FutureHours::maxDate() const
{
    if (m_allHours.isEmpty()) {
        return {};
    }

    return m_allHours.at(m_allHours.count() - 1).timestamp();
}

QDateTime FutureHours::firstDayDate() const
{
    auto date = minDate();
    date.setTime(QTime(0, 0));
    return date;
}

QDateTime FutureHours::lastDayDate() const
{
    auto date = maxDate();
    date.setTime(QTime(0, 0));
    return date;
}

qreal FutureHours::minTemp() const
{
    return m_minTemp;
}

qreal FutureHours::maxTemp() const
{
    return m_maxTemp;
}

qreal FutureHours::minPrecipitation() const
{
    return m_minPrecipitation;
}

qreal FutureHours::maxPrecipitation() const
{
    return m_maxPrecipitation;
}

FutureHourForecast::FutureHourForecast(const QDateTime &timestamp)
    : m_timestamp(timestamp)
{
}

FutureHourForecast::~FutureHourForecast()
{
}

QDateTime FutureHourForecast::timestamp() const
{
    return m_timestamp;
}

std::optional<QString> FutureHourForecast::conditionIcon() const
{
    return m_conditionIcon;
}

std::optional<QString> FutureHourForecast::condition() const
{
    return m_condition;
}

std::optional<qreal> FutureHourForecast::temperature() const
{
    return m_temperature;
}

std::optional<qreal> FutureHourForecast::precipitation() const
{
    return m_precipitation;
}

std::optional<qreal> FutureHourForecast::conditionProbability() const
{
    return m_conditionProbability;
}

void FutureHourForecast::setConditionIcon(const QString &conditionIcon)
{
    m_conditionIcon = conditionIcon;
}

void FutureHourForecast::setCondition(const QString &condition)
{
    m_condition = condition;
}

void FutureHourForecast::setTemperature(qreal generalTemp)
{
    m_temperature = generalTemp;
}

void FutureHourForecast::setPrecipitation(qreal precipitation)
{
    m_precipitation = precipitation;
}

void FutureHourForecast::setConditionProbability(qreal conditionProbability)
{
    m_conditionProbability = conditionProbability;
}

#include "moc_futurehours.cpp"
