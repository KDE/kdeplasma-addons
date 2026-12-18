/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "dayforecasts.h"

#include <KLocalizedString>

DayForecasts::DayForecasts(QObject *parent)
    : QAbstractListModel(parent)
    , m_hasProbability(false)
    , m_hasPrecipitation(false)
{
}

DayForecasts::~DayForecasts()
{
}

QHash<int, QByteArray> DayForecasts::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[Timestamp] = "timestamp";
    roles[Period] = "period";
    roles[ConditionIcon] = "conditionIcon";
    roles[Condition] = "condition";
    roles[HighTemp] = "highTemp";
    roles[LowTemp] = "lowTemp";
    roles[GeneralTemp] = "generalTemp";
    roles[Precipitation] = "precipitation";
    roles[ConditionProbability] = "conditionProbability";
    return roles;
}

int DayForecasts::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_dayForecasts.count();
}

QVariant DayForecasts::data(const QModelIndex &index, int role) const
{
    if (!index.isValid()) {
        return {};
    }

    if (index.row() >= m_dayForecasts.count()) {
        return {};
    }

    const auto &forecast = m_dayForecasts.at(index.row());

    switch (role) {
    case Timestamp:
        return forecast.timestamp();
    case ConditionIcon:
        return forecast.conditionIcon().has_value() ? *forecast.conditionIcon() : QVariant();
    case Condition:
        return forecast.condition().has_value() ? *forecast.condition() : QVariant();
    case HighTemp:
        return forecast.highTemp().has_value() ? *forecast.highTemp() : QVariant();
    case LowTemp:
        return forecast.lowTemp().has_value() ? *forecast.lowTemp() : QVariant();
    case GeneralTemp:
        return forecast.generalTemp().has_value() ? *forecast.generalTemp() : QVariant();
    case Precipitation:
        return forecast.precipitation().has_value() ? *forecast.precipitation() : QVariant();
    case ConditionProbability:
        return forecast.conditionProbability().has_value() ? *forecast.conditionProbability() : QVariant();
    }

    return {};
}

void DayForecasts::addDay(const DayForecast &forecast)
{
    if (forecast.conditionProbability() && !qIsNaN(*forecast.conditionProbability())) {
        m_hasProbability = true;
    }

    if (forecast.precipitation() && !qIsNaN(*forecast.precipitation())) {
        m_hasPrecipitation = true;
    }

    beginInsertRows(QModelIndex(), m_dayForecasts.size(), m_dayForecasts.size());
    m_dayForecasts.append(forecast);
    endInsertRows();
}

void DayForecasts::addDays(const QList<DayForecast> &forecasts)
{
    for (const auto &forecast : forecasts) {
        addDay(forecast);
    }
}

QString DayForecasts::firstDayIcon() const
{
    const auto &forecast = m_dayForecasts.at(0);

    if (auto conditionIcon = forecast.conditionIcon(); conditionIcon.has_value()) {
        return *conditionIcon;
    }

    return {};
}

bool DayForecasts::hasProbability() const
{
    return m_hasProbability;
}

bool DayForecasts::hasPrecipitation() const
{
    return m_hasPrecipitation;
}

int DayForecasts::daysNumber() const
{
    return m_dayForecasts.count();
}

DayForecast::DayForecast(const QDateTime &timestamp)
    : m_timestamp(timestamp)
{
}

DayForecast::~DayForecast()
{
}

QDateTime DayForecast::timestamp() const
{
    return m_timestamp;
}

std::optional<QString> DayForecast::conditionIcon() const
{
    return m_conditionIcon;
}

std::optional<QString> DayForecast::condition() const
{
    return m_condition;
}

std::optional<qreal> DayForecast::highTemp() const
{
    return m_highTemp;
}

std::optional<qreal> DayForecast::lowTemp() const
{
    return m_lowTemp;
}

std::optional<qreal> DayForecast::generalTemp() const
{
    return m_generalTemp;
}

std::optional<qreal> DayForecast::precipitation() const
{
    return m_precipitation;
}

std::optional<qreal> DayForecast::conditionProbability() const
{
    return m_conditionProbability;
}

void DayForecast::setConditionIcon(const QString &conditionIcon)
{
    m_conditionIcon = conditionIcon;
}

void DayForecast::setCondition(const QString &condition)
{
    m_condition = condition;
}

void DayForecast::setHighTemp(qreal highTemp)
{
    m_highTemp = highTemp;
}

void DayForecast::setLowTemp(qreal lowTemp)
{
    m_lowTemp = lowTemp;
}

void DayForecast::setGeneralTemp(qreal generalTemp)
{
    m_generalTemp = generalTemp;
}

void DayForecast::setPrecipitation(qreal precipitation)
{
    m_precipitation = precipitation;
}

void DayForecast::setConditionProbability(qreal conditionProbability)
{
    m_conditionProbability = conditionProbability;
}

#include "moc_dayforecasts.cpp"
