/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <plasmaweatherdata_export.h>

#include <QAbstractListModel>
#include <QDateTime>

#include <qqmlintegration.h>

/*!
 * \class FutureHourForecast
 *
 * \brief Data about hour of the day
 */
class PLASMAWEATHERDATA_EXPORT HourlyForecast
{
public:
    explicit HourlyForecast(const QDateTime &timestamp);
    ~HourlyForecast();

    QDateTime timestamp() const;

    std::optional<QString> conditionIcon() const;
    std::optional<QString> condition() const;
    std::optional<qreal> temperature() const;
    std::optional<qreal> precipitation() const;
    std::optional<qreal> conditionProbability() const;

    void setConditionIcon(const QString &conditionIcon);
    void setCondition(const QString &condition);
    void setTemperature(qreal generalTemp);
    void setPrecipitation(qreal precipitation);
    void setConditionProbability(qreal conditionProbability);

private:
    QDateTime m_timestamp;
    std::optional<QString> m_conditionIcon;
    std::optional<QString> m_condition;
    std::optional<qreal> m_temperature;
    std::optional<qreal> m_precipitation;
    std::optional<qreal> m_conditionProbability;
};

class PLASMAWEATHERDATA_EXPORT HourlyForecasts : public QAbstractTableModel
{
    Q_OBJECT
    QML_ANONYMOUS

    Q_PROPERTY(bool hasTemperature READ hasTemperature CONSTANT)
    Q_PROPERTY(bool hasProbability READ hasProbability CONSTANT)
    Q_PROPERTY(bool hasPrecipitation READ hasPrecipitation CONSTANT)
    Q_PROPERTY(int totalHours READ totalHours CONSTANT)
    Q_PROPERTY(int totalDays READ totalDays CONSTANT)
    Q_PROPERTY(QDateTime minDate READ minDate CONSTANT)
    Q_PROPERTY(QDateTime maxDate READ maxDate CONSTANT)
    Q_PROPERTY(QDateTime firstDayDate READ firstDayDate CONSTANT)
    Q_PROPERTY(QDateTime lastDayDate READ lastDayDate CONSTANT)
    Q_PROPERTY(qreal minTemp READ minTemp CONSTANT)
    Q_PROPERTY(qreal maxTemp READ maxTemp CONSTANT)
    Q_PROPERTY(qreal minPrecipitation READ minPrecipitation CONSTANT)
    Q_PROPERTY(qreal maxPrecipitation READ maxPrecipitation CONSTANT)

public:
    enum RowsData {
        Timestamp = 0,
        Temperature,
        Precipitation,
        ConditionProbability,
        EndRow,
    };

    Q_ENUM(RowsData)

    explicit HourlyForecasts(QObject *parent = nullptr);
    ~HourlyForecasts() override;

    void addHour(const HourlyForecast &forecast);
    void addHours(const QList<HourlyForecast> &forecasts);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int columnCount(const QModelIndex &parent = QModelIndex()) const override;

    QVariant data(const QModelIndex &index, int role) const override;

    Q_INVOKABLE QVariant displayTemperature(int dayIndex) const;
    Q_INVOKABLE QVariant displayPrecipitation(int dayIndex) const;
    Q_INVOKABLE QVariant displayConditionProbability(int dayIndex) const;

private:
    qreal normalize(qreal value, qreal min, qreal max) const;

    bool hasTemperature() const;
    bool hasPrecipitation() const;
    bool hasProbability() const;
    int totalHours() const;
    int totalDays() const;
    QDateTime minDate() const;
    QDateTime maxDate() const;
    QDateTime firstDayDate() const;
    QDateTime lastDayDate() const;
    qreal minTemp() const;
    qreal maxTemp() const;
    qreal minPrecipitation() const;
    qreal maxPrecipitation() const;

private:
    bool m_hasTemperature;
    bool m_hasProbability;
    bool m_hasPrecipitation;

    qreal m_minTemp;
    qreal m_maxTemp;

    qreal m_minPrecipitation;
    qreal m_maxPrecipitation;

    QList<HourlyForecast> m_allHours;
};

struct HourlyForecastsForeign {
    Q_GADGET
    QML_FOREIGN(HourlyForecasts)
    QML_NAMED_ELEMENT(HourlyForecasts)
    QML_UNCREATABLE("Enums only")
};
