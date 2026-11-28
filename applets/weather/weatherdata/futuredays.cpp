/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "futuredays.h"

#include <KLocalizedString>

FutureDaysPoints::FutureDaysPoints(const std::shared_ptr<FutureDays> &futureDays, QObject *parent)
    : QAbstractTableModel(parent)
    , m_highLowTempPresent(false)
    , m_minTemp(0)
    , m_maxTemp(0)
    , m_futureDays(futureDays)
{
    if (!m_futureDays->rowCount()) {
        return;
    }

    qreal minTemp = std::numeric_limits<qreal>::max();
    qreal maxTemp = std::numeric_limits<qreal>::lowest();
    for (int dayIndex = 0; dayIndex < m_futureDays->rowCount(); ++dayIndex) {
        QVariant minTempVariant = m_futureDays->data(m_futureDays->index(dayIndex, dayIndex), FutureDays::LowTemp);
        QVariant maxTempVariant = m_futureDays->data(m_futureDays->index(dayIndex, dayIndex), FutureDays::HighTemp);
        QVariant generalTempVariant = m_futureDays->data(m_futureDays->index(dayIndex, dayIndex), FutureDays::GeneralTemp);

        // Calculate min and max values according to what data ion provides
        if (minTempVariant.canConvert<qreal>() && maxTempVariant.canConvert<qreal>()) {
            minTemp = std::min(minTempVariant.toReal(), minTemp);
            maxTemp = std::max(maxTempVariant.toReal(), maxTemp);
            m_highLowTempPresent = true;
        } else if (minTempVariant.canConvert<qreal>()) {
            minTemp = std::min(minTempVariant.toReal(), minTemp);
            maxTemp = std::max(minTempVariant.toReal(), maxTemp);
            m_highLowTempPresent = true;
        } else if (maxTempVariant.canConvert<qreal>()) {
            minTemp = std::min(maxTempVariant.toReal(), minTemp);
            maxTemp = std::max(maxTempVariant.toReal(), maxTemp);
            m_highLowTempPresent = true;
        } else if (generalTempVariant.canConvert<qreal>()) {
            minTemp = std::min(generalTempVariant.toReal(), minTemp);
            maxTemp = std::max(generalTempVariant.toReal(), maxTemp);
        }
    }

    m_maxTemp = maxTemp;
    m_minTemp = minTemp;
}

FutureDaysPoints::~FutureDaysPoints()
{
}

int FutureDaysPoints::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return EndRow;
}

int FutureDaysPoints::columnCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_futureDays->rowCount();
}

QVariant FutureDaysPoints::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || role != Qt::DisplayRole) {
        return {};
    }

    switch (index.row()) {
    case Timestamp:
        return m_futureDays->data(m_futureDays->index(index.column()), FutureDays::Timestamp);
    case ConditionProbability:
        return m_futureDays->data(m_futureDays->index(index.column()), FutureDays::ConditionProbability);
    case GeneralTemp:
        return m_futureDays->data(m_futureDays->index(index.column()), FutureDays::GeneralTemp);
    case HighTemp:
        return m_futureDays->data(m_futureDays->index(index.column()), FutureDays::HighTemp);
    case LowTemp:
        return m_futureDays->data(m_futureDays->index(index.column()), FutureDays::LowTemp);
    }

    return {};
}

bool FutureDaysPoints::hasProbability() const
{
    return m_futureDays->hasProbability();
}

bool FutureDaysPoints::highLowTempPresent() const
{
    return m_highLowTempPresent;
}

qreal FutureDaysPoints::minTemp() const
{
    return m_minTemp;
}

qreal FutureDaysPoints::maxTemp() const
{
    return m_maxTemp;
}

QDateTime FutureDaysPoints::minDate() const
{
    // It is possible that the day forecast is not present. So check for the night forecast too
    QVariant dateVariant = m_futureDays->data(m_futureDays->index(0), FutureDays::Timestamp);
    if (dateVariant.canConvert<QDateTime>()) {
        return dateVariant.toDateTime();
    }
    return {};
}

QDateTime FutureDaysPoints::maxDate() const
{
    // It is possible that the day forecast is not present. So check for the night forecast too
    QVariant dateVariant = m_futureDays->data(m_futureDays->index(m_futureDays->rowCount() - 1), FutureDays::Timestamp);
    if (dateVariant.canConvert<QDateTime>()) {
        return dateVariant.toDateTime();
    }
    return {};
}

int FutureDaysPoints::daysNumber() const
{
    return m_futureDays->daysNumber();
}

FutureDays::FutureDays(QObject *parent)
    : QAbstractListModel(parent)
    , m_hasProbability(false)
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
        return forecast.conditionIcon().has_value() ? forecast.conditionIcon().value() : QVariant();
    case Condition:
        return forecast.condition().has_value() ? forecast.condition().value() : QVariant();
    case HighTemp:
        return forecast.highTemp().has_value() ? forecast.highTemp().value() : QVariant();
    case LowTemp:
        return forecast.lowTemp().has_value() ? forecast.lowTemp().has_value() : QVariant();
    case GeneralTemp:
        return forecast.generalTemp().has_value() ? forecast.generalTemp().value() : QVariant();
    case ConditionProbability:
        return forecast.conditionProbability().has_value() ? forecast.conditionProbability().value() : QVariant();
    }

    return {};
}

void FutureDays::addDay(const FutureForecast &forecast)
{
    if (forecast.conditionProbability().has_value() && forecast.conditionProbability().value() != 0.0) {
        m_hasProbability = true;
    }

    beginInsertColumns(QModelIndex(), m_nextDays.size(), m_nextDays.size());
    m_nextDays.append(forecast);
    endInsertColumns();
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

void FutureForecast::setConditionProbability(qreal conditionProbability)
{
    m_conditionProbability = conditionProbability;
}

#include "moc_futuredays.cpp"
