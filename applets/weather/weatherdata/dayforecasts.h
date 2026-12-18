/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <plasmaweatherdata_export.h>

#include <QAbstractTableModel>
#include <QDateTime>

#include <qqmlintegration.h>

/*!
 * \class DayForecast
 *
 * \brief Data about part of the day
 */
class PLASMAWEATHERDATA_EXPORT DayForecast
{
public:
    explicit DayForecast(const QDateTime &timestamp);
    ~DayForecast();

    QDateTime timestamp() const;
    std::optional<QString> conditionIcon() const;
    std::optional<QString> condition() const;
    std::optional<qreal> highTemp() const;
    std::optional<qreal> lowTemp() const;
    std::optional<qreal> generalTemp() const;
    std::optional<qreal> precipitation() const;
    std::optional<qreal> conditionProbability() const;

    void setConditionIcon(const QString &conditionIcon);
    void setCondition(const QString &condition);
    void setHighTemp(qreal highTemp);
    void setLowTemp(qreal lowTemp);
    void setGeneralTemp(qreal generalTemp);
    void setPrecipitation(qreal precipitation);
    void setConditionProbability(qreal conditionProbability);

private:
    QDateTime m_timestamp;
    std::optional<QString> m_conditionIcon;
    std::optional<QString> m_condition;
    std::optional<qreal> m_highTemp;
    std::optional<qreal> m_lowTemp;
    std::optional<qreal> m_generalTemp;
    std::optional<qreal> m_precipitation;
    std::optional<qreal> m_conditionProbability;
};

/*!
 * \class DayForecasts
 *
 * \brief Forecast data for upcoming days
 *
 * Timestamp: date of the forecast, optional,
 * period: time of day, required,
 * conditionIcon: xdg icon name for current weather observation, optional,
 * condition: free text string for weather condition, optional
 * highTemp: number of highest temperature (using general unit), optional
 * lowTemp: number of lowest temperature (using general unit), optional
 * generalTemp: number of general temperature (use if separate low and high temp is not present) (using general unit).
 * precipitation: the amount of precipitation, optional
 * conditionProbability: chance of conditions to happen, optional
 */
class PLASMAWEATHERDATA_EXPORT DayForecasts : public QAbstractListModel
{
    Q_OBJECT
    QML_ANONYMOUS

    Q_PROPERTY(QString firstDayIcon READ firstDayIcon CONSTANT)
    Q_PROPERTY(bool hasProbability READ hasProbability CONSTANT)
    Q_PROPERTY(bool hasPrecipitation READ hasPrecipitation CONSTANT)
    Q_PROPERTY(int daysNumber READ daysNumber CONSTANT)

public:
    enum DayForecastRoles {
        Timestamp = Qt::UserRole + 1,
        Period,
        ConditionIcon,
        Condition,
        HighTemp,
        LowTemp,
        GeneralTemp,
        Precipitation,
        ConditionProbability,
    };

    Q_ENUM(DayForecastRoles)

    explicit DayForecasts(QObject *parent = nullptr);
    ~DayForecasts() override;

    void addDay(const DayForecast &forecast);

    void addDays(const QList<DayForecast> &forecasts);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    bool hasProbability() const;
    bool hasPrecipitation() const;
    int daysNumber() const;

private:
    QString firstDayIcon() const;

private:
    QList<DayForecast> m_dayForecasts;

    bool m_hasProbability;
    bool m_hasPrecipitation;
};

struct DayForecastsForeign {
    Q_GADGET
    QML_FOREIGN(DayForecasts)
    QML_NAMED_ELEMENT(DayForecasts)
    QML_UNCREATABLE("Enums only")
};
