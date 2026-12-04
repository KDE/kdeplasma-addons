/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "futurehours.h"

FutureHoursPoints::FutureHoursPoints(const std::shared_ptr<FutureHours> &futureHours, QObject *parent)
    : QAbstractTableModel(parent)
    , m_highLowTempPresent(false)
    , m_minTemp(0)
    , m_maxTemp(0)
    , m_futureHours(futureHours)
{
    if (!m_futureHours->rowCount()) {
        return;
    }

    qreal minTemp = std::numeric_limits<qreal>::max();
    qreal maxTemp = std::numeric_limits<qreal>::min();
    for (int hourIndex = 0; hourIndex < m_futureHours->rowCount(); ++hourIndex) {
        QVariant TempVariant = m_futureHours->data(m_futureHours->index(hourIndex), FutureHours::Temperature);

        if (TempVariant.canConvert<qreal>()) {
            minTemp = std::min(TempVariant.toReal(), minTemp);
            maxTemp = std::max(TempVariant.toReal(), maxTemp);
        }
    }

    m_maxTemp = maxTemp;
    m_minTemp = minTemp;
}

FutureHoursPoints::~FutureHoursPoints()
{
}

int FutureHoursPoints::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return EndRow;
}

int FutureHoursPoints::columnCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_futureHours->rowCount();
}

QVariant FutureHoursPoints::data(const QModelIndex &index, int role) const
{
    if (!index.isValid()) {
        return {};
    }

    if (role != Qt::DisplayRole) {
        return {};
    }

    auto futureHoursIndex = m_futureHours->index(index.column());

    if (index.row() == Timestamp) {
        return m_futureHours->data(futureHoursIndex, FutureHours::Timestamp).toDateTime();
    } else if (index.row() == Temperature) {
        auto generalTempVariant = m_futureHours->data(futureHoursIndex, FutureHours::Temperature);
        if (generalTempVariant.canConvert<qreal>()) {
            return (generalTempVariant.toReal() - m_minTemp) / (m_maxTemp - m_minTemp) * 100;
        }
    } else if (index.row() == ConditionProbability) {
        return m_futureHours->data(futureHoursIndex, FutureHours::ConditionProbability);
    }

    return {};
}

QVariant FutureHoursPoints::displayTemperature(int dayIndex, RowsData row) const
{
    auto futureHoursIndex = m_futureHours->index(dayIndex);

    switch (row) {
    case Temperature:
        return m_futureHours->data(futureHoursIndex, FutureHours::Temperature);
    default:
        return {};
    }
}

QVariant FutureHoursPoints::displayConditionProbability(int dayIndex) const
{
    auto futureHoursIndex = m_futureHours->index(dayIndex);
    return m_futureHours->data(futureHoursIndex, FutureHours::ConditionProbability);
}

bool FutureHoursPoints::highLowTempPresent() const
{
    return m_highLowTempPresent;
}

bool FutureHoursPoints::hasProbability() const
{
    return m_futureHours->hasProbability();
}

int FutureHoursPoints::totalHours() const
{
    return m_futureHours->rowCount();
}

int FutureHoursPoints::hoursPerDay() const
{
    QVariant startDateVariant = m_futureHours->data(m_futureHours->index(0), FutureHours::Timestamp);
    if (!startDateVariant.canConvert<QDateTime>()) {
        return 0;
    }

    QDateTime startDate = startDateVariant.toDateTime();

    int hourCount = 1;
    while (hourCount < m_futureHours->rowCount()) {
        QVariant dateVariant = m_futureHours->data(m_futureHours->index(hourCount), FutureHours::Timestamp);
        if (!dateVariant.canConvert<QDateTime>()) {
            return hourCount;
        }

        QDateTime date = dateVariant.toDateTime();

        // Use a fixed 24-hour window, even across daylight-saving transitions.
        const QDateTime nextDay = startDate.addSecs(24 * 60 * 60);
        if (date >= nextDay) {
            break;
        }

        ++hourCount;
    }

    return hourCount;
}

int FutureHoursPoints::totalDays() const
{
    const int count = m_futureHours->rowCount();
    if (count == 0) {
        return 0;
    }

    const QDateTime firstTimestamp = m_futureHours->data(m_futureHours->index(0), FutureHours::Timestamp).toDateTime();
    if (!firstTimestamp.isValid()) {
        return 0;
    }

    int days = 1;
    QDate currentDay = firstTimestamp.date();

    for (int hourPosition = 1; hourPosition < count; ++hourPosition) {
        const QDateTime timestamp = m_futureHours->data(m_futureHours->index(hourPosition), FutureHours::Timestamp).toDateTime();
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

QDateTime FutureHoursPoints::minDate() const
{
    QVariant date = m_futureHours->data(m_futureHours->index(0), FutureHours::Timestamp);
    if (date.canConvert<QDateTime>()) {
        return date.toDateTime();
    }
    return {};
}

QDateTime FutureHoursPoints::maxDate() const
{
    QVariant date = m_futureHours->data(m_futureHours->index(m_futureHours->rowCount() - 1), FutureHours::Timestamp);
    if (date.canConvert<QDateTime>()) {
        return date.toDateTime();
    }
    return {};
}

QDateTime FutureHoursPoints::firstDayDate() const
{
    auto date = minDate();
    date.setTime(QTime(0, 0));
    return date;
}

QDateTime FutureHoursPoints::lastDayDate() const
{
    auto date = maxDate();
    date.setTime(QTime(0, 0));
    return date;
}

qreal FutureHoursPoints::minTemp() const
{
    return m_minTemp;
}

qreal FutureHoursPoints::maxTemp() const
{
    return m_maxTemp;
}

QVariant FutureHoursPoints::valueIndexInRange(const QDateTime &min, const QDateTime &max, RowsData rowsData, bool findMaximum) const
{
    if (!min.isValid() || !max.isValid() || min > max) {
        return {};
    }

    int role;

    switch (rowsData) {
    case Temperature:
        role = FutureHours::Temperature;
        break;
    case ConditionProbability:
        role = FutureHours::ConditionProbability;
        break;
    default:
        return {};
    }

    int bestIndex = -1;
    qreal bestValue = 0;

    for (int i = 0; i < m_futureHours->rowCount(); ++i) {
        const QModelIndex index = m_futureHours->index(i);

        const QDateTime timestamp = m_futureHours->data(index, FutureHours::Timestamp).toDateTime();

        if (!timestamp.isValid() || timestamp < min || timestamp > max) {
            continue;
        }

        bool ok = false;
        const qreal value = m_futureHours->data(index, role).toReal(&ok);

        if (!ok || qIsNaN(value)) {
            continue;
        }

        if (bestIndex == -1 || (findMaximum ? value > bestValue : value < bestValue)) {
            bestIndex = i;
            bestValue = value;
        }
    }

    if (bestIndex == -1) {
        return {};
    }

    return bestIndex;
}

QVariant FutureHoursPoints::minValueIndexInRange(const QDateTime &min, const QDateTime &max, RowsData rowsData) const
{
    return valueIndexInRange(min, max, rowsData, false);
}

QVariant FutureHoursPoints::maxValueIndexInRange(const QDateTime &min, const QDateTime &max, RowsData rowsData) const
{
    return valueIndexInRange(min, max, rowsData, true);
}

FutureHours::FutureHours(QObject *parent)
    : QAbstractListModel(parent)
    , m_hasProbability(false)
{
}

FutureHours::~FutureHours()
{
}

QHash<int, QByteArray> FutureHours::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[Timestamp] = "timestamp";
    roles[ConditionIcon] = "conditionIcon";
    roles[Condition] = "condition";
    roles[Temperature] = "temperature";
    roles[ConditionProbability] = "conditionProbability";
    return roles;
}

int FutureHours::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_allHours.count();
}

QVariant FutureHours::headerData(int section, Qt::Orientation orientation, int role) const
{
    if (orientation == Qt::Horizontal && m_allHours.count() > 1) {
        if (section >= m_allHours.count()) {
            return {};
        }

        if (role == Timestamp) {
            return m_allHours.at(section).timestamp();
        }
    }
    return {};
}

QVariant FutureHours::data(const QModelIndex &index, int role) const
{
    if (!index.isValid()) {
        return {};
    }

    if (index.row() >= m_allHours.count()) {
        return {};
    }

    const std::optional<FutureHourForecast> &forecast = m_allHours.at(index.row());

    if (!forecast.has_value()) {
        return {};
    }

    switch (role) {
    case Timestamp:
        return forecast->timestamp();
    case ConditionIcon:
        return forecast->conditionIcon().has_value() ? *forecast->conditionIcon() : QVariant();
    case Condition:
        return forecast->condition().has_value() ? *forecast->condition() : QVariant();
    case Temperature:
        return forecast->temperature().has_value() ? *forecast->temperature() : QVariant();
    case ConditionProbability:
        return forecast->conditionProbability().has_value() ? *forecast->conditionProbability() : QVariant();
    }

    return {};
}

void FutureHours::addHour(const FutureHourForecast &forecast)
{
    beginInsertRows(QModelIndex(), m_allHours.size(), m_allHours.size());

    if ((forecast.conditionProbability().has_value()) && (forecast.conditionProbability().value() != qQNaN())) {
        m_hasProbability = true;
    }

    m_allHours.append(forecast);
    endInsertRows();
}

void FutureHours::addHours(const QList<FutureHourForecast> &forecasts)
{
    for (const auto &forecast : forecasts) {
        addHour(forecast);
    }
}

QString FutureHours::firstDayIcon() const
{
    const auto &forecast = m_allHours.at(0);

    // Check first for icon from the datetime forecast
    if (auto conditionIcon = forecast.conditionIcon(); conditionIcon.has_value()) {
        return *conditionIcon;
    }
    return {};
}

bool FutureHours::hasProbability() const
{
    return m_hasProbability;
}

int FutureHours::hoursNumber() const
{
    return m_allHours.count();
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

void FutureHourForecast::setConditionProbability(qreal conditionProbability)
{
    m_conditionProbability = conditionProbability;
}

#include "moc_futurehours.cpp"
