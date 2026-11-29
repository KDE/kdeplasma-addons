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
class PLASMAWEATHERDATA_EXPORT FutureHourForecast
{
public:
    explicit FutureHourForecast(const QDateTime &timestamp);
    ~FutureHourForecast();

    QDateTime timestamp() const;

    std::optional<QString> conditionIcon() const;
    std::optional<QString> condition() const;
    std::optional<qreal> temperature() const;
    std::optional<qreal> conditionProbability() const;

    void setConditionIcon(const QString &conditionIcon);
    void setCondition(const QString &condition);
    void setTemperature(qreal generalTemp);
    void setConditionProbability(qreal conditionProbability);

private:
    QDateTime m_timestamp;
    std::optional<QString> m_conditionIcon;
    std::optional<QString> m_condition;
    std::optional<qreal> m_temperature;
    std::optional<qreal> m_conditionProbability;
};

/*!
 * \class FutureHours
 *
 * \brief Data about next hours
 *
 * hour: hour of day, required,
 * conditionIcon: xdg icon name for current weather observation, optional,
 * condition: free text string for weather condition, optional
 * temperature: number of general temperature (using general unit).
 * conditionProbability: chance of conditions to happen, optional
 */
class PLASMAWEATHERDATA_EXPORT FutureHours : public QAbstractListModel
{
    Q_OBJECT
    QML_ANONYMOUS

    Q_PROPERTY(bool hasProbability READ hasProbability CONSTANT)
    Q_PROPERTY(int hoursNumber READ hoursNumber CONSTANT)

public:
    enum NextHoursModels {
        Timestamp = Qt::UserRole + 1,
        ConditionIcon,
        Condition,
        Temperature,
        ConditionProbability,
    };

    Q_ENUM(NextHoursModels)

    explicit FutureHours(QObject *parent = nullptr);
    ~FutureHours() override;

    void addHour(const FutureHourForecast &forecast);

    void addHours(const QList<FutureHourForecast> &forecasts);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant headerData(int section, Qt::Orientation orientation, int role) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    bool hasProbability() const;

private:
    QString firstDayIcon() const;
    bool isNightPresent() const;
    bool firstDayExist() const;
    int hoursNumber() const;

private:
    QList<FutureHourForecast> m_allHours;

    bool m_hasProbability;
};

struct FutureHoursForeign {
    Q_GADGET
    QML_FOREIGN(FutureHours)
    QML_NAMED_ELEMENT(FutureHours)
    QML_UNCREATABLE("Enums only")
};

class PLASMAWEATHERDATA_EXPORT FutureHoursPoints : public QAbstractTableModel
{
    Q_OBJECT
    QML_ANONYMOUS

    Q_PROPERTY(bool highLowTempPresent READ highLowTempPresent CONSTANT)
    Q_PROPERTY(bool hasProbability READ hasProbability CONSTANT)
    Q_PROPERTY(int totalHours READ totalHours CONSTANT)
    Q_PROPERTY(int hoursPerDay READ hoursPerDay CONSTANT)
    Q_PROPERTY(int totalDays READ totalDays CONSTANT)
    Q_PROPERTY(QDateTime minDate READ minDate CONSTANT)
    Q_PROPERTY(QDateTime maxDate READ maxDate CONSTANT)
    Q_PROPERTY(QDateTime firstDayDate READ firstDayDate CONSTANT)
    Q_PROPERTY(QDateTime lastDayDate READ lastDayDate CONSTANT)
    Q_PROPERTY(qreal minTemp READ minTemp CONSTANT)
    Q_PROPERTY(qreal maxTemp READ maxTemp CONSTANT)

public:
    enum RowsData {
        Timestamp = 0,
        Temperature,
        ConditionProbability,
        EndRow,
    };

    Q_ENUM(RowsData)

    explicit FutureHoursPoints(const std::shared_ptr<FutureHours> &futureHours, QObject *parent = nullptr);
    ~FutureHoursPoints() override;

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int columnCount(const QModelIndex &parent = QModelIndex()) const override;

    QVariant data(const QModelIndex &index, int role) const override;

    Q_INVOKABLE QVariant displayTemperature(int dayIndex, RowsData row) const;
    Q_INVOKABLE QVariant displayConditionProbability(int dayIndex) const;
    Q_INVOKABLE QVariant minValueIndexInRange(const QDateTime &min, const QDateTime &max, RowsData rowsData) const;
    Q_INVOKABLE QVariant maxValueIndexInRange(const QDateTime &min, const QDateTime &max, RowsData rowsData) const;

private:
    bool highLowTempPresent() const;
    bool hasProbability() const;
    int totalHours() const;
    int hoursPerDay() const;
    int totalDays() const;
    QDateTime minDate() const;
    QDateTime maxDate() const;
    QDateTime firstDayDate() const;
    QDateTime lastDayDate() const;
    qreal minTemp() const;
    qreal maxTemp() const;

    QVariant valueIndexInRange(const QDateTime &minDate, const QDateTime &maxDate, FutureHoursPoints::RowsData rowsData, bool findMaximum) const;

private:
    bool m_highLowTempPresent;

    qreal m_minTemp;
    qreal m_maxTemp;

    std::shared_ptr<FutureHours> m_futureHours;
};

struct FutureHoursPointsForeign {
    Q_GADGET
    QML_FOREIGN(FutureHoursPoints)
    QML_NAMED_ELEMENT(FutureHoursPoints)
    QML_UNCREATABLE("Enums only")
};
