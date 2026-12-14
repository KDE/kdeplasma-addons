/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "futuredays.h"

#include <KLocalizedString>

FutureDays::FutureDays(QObject *parent)
    : QAbstractListModel(parent)
    , m_hasProbability(false)
    , m_hasPrecipitation(false)
{
}

FutureDays::~FutureDays()
{
}

QHash<int, QByteArray> FutureDays::roleNames() const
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

int FutureDays::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_nextDays.count();
}

QVariant FutureDays::data(const QModelIndex &index, int role) const
{
    if (!index.isValid()) {
        return {};
    }

    if (index.row() >= m_nextDays.count()) {
        return {};
    }

    const auto &forecast = m_nextDays.at(index.row());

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

void FutureDays::addDay(const FutureForecast &forecast)
{
    if (forecast.conditionProbability() && !qIsNaN(*forecast.conditionProbability())) {
        m_hasProbability = true;
    }

    if (forecast.precipitation() && !qIsNaN(*forecast.precipitation())) {
        m_hasPrecipitation = true;
    }

    beginInsertRows(QModelIndex(), m_nextDays.size(), m_nextDays.size());
    m_nextDays.append(forecast);
    endInsertRows();
}

void FutureDays::addDays(const QList<FutureForecast> &forecasts)
{
    for (const auto &forecast : forecasts) {
        addDay(forecast);
    }
}

QString FutureDays::firstDayIcon() const
{
    const auto &forecast = m_nextDays.at(0);

    if (auto conditionIcon = forecast.conditionIcon(); conditionIcon.has_value()) {
        return *conditionIcon;
    }

    return {};
}

bool FutureDays::hasProbability() const
{
    return m_hasProbability;
}

bool FutureDays::hasPrecipitation() const
{
    return m_hasPrecipitation;
}

int FutureDays::daysNumber() const
{
    return m_nextDays.count();
}

FutureForecast::FutureForecast(const QDateTime &timestamp)
    : m_timestamp(timestamp)
{
}

FutureForecast::~FutureForecast()
{
}

QDateTime FutureForecast::timestamp() const
{
    return m_timestamp;
}

std::optional<QString> FutureForecast::conditionIcon() const
{
    return m_conditionIcon;
}

std::optional<QString> FutureForecast::condition() const
{
    return m_condition;
}

std::optional<qreal> FutureForecast::highTemp() const
{
    return m_highTemp;
}

std::optional<qreal> FutureForecast::lowTemp() const
{
    return m_lowTemp;
}

std::optional<qreal> FutureForecast::generalTemp() const
{
    return m_generalTemp;
}

std::optional<qreal> FutureForecast::precipitation() const
{
    return m_precipitation;
}

std::optional<qreal> FutureForecast::conditionProbability() const
{
    return m_conditionProbability;
}

void FutureForecast::setConditionIcon(const QString &conditionIcon)
{
    m_conditionIcon = conditionIcon;
}

void FutureForecast::setCondition(const QString &condition)
{
    m_condition = condition;
}

void FutureForecast::setHighTemp(qreal highTemp)
{
    m_highTemp = highTemp;
}

void FutureForecast::setLowTemp(qreal lowTemp)
{
    m_lowTemp = lowTemp;
}

void FutureForecast::setGeneralTemp(qreal generalTemp)
{
    m_generalTemp = generalTemp;
}

void FutureForecast::setPrecipitation(qreal precipitation)
{
    m_precipitation = precipitation;
}

void FutureForecast::setConditionProbability(qreal conditionProbability)
{
    m_conditionProbability = conditionProbability;
}

#include "moc_futuredays.cpp"
