/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <plasmaweatherdata_export.h>

#include <QGeoCoordinate>
#include <QObject>
#include <QString>
#include <QVariant>

#include <qqmlintegration.h>

/*!
 * \class Position
 *
 * \brief Data about a resolved geographic position for weather lookup.
 *
 * Data about the position:
 * "displayName": string, human-readable name of the location, optional
 * "code": string, code of the location or station, optional
 * "station": string, id of the location or weather station with the service, optional
 */
class PLASMAWEATHERDATA_EXPORT Position
{
    Q_GADGET

    Q_PROPERTY(QVariant displayName READ displayName CONSTANT)
    Q_PROPERTY(QVariant code READ code CONSTANT)
    Q_PROPERTY(QVariant station READ station CONSTANT)

public:
    Position();
    ~Position();

    bool isError() const;

    QVariant displayName() const;
    QVariant code() const;
    QVariant station() const;

    void setError();

    void setDisplayName(const QString &displayName);
    void setCode(const QString &code);
    void setStation(const QString &station);

private:
    std::optional<QString> m_displayName;
    std::optional<QString> m_code;
    std::optional<QString> m_station;

    bool m_error = false;
};

Q_DECLARE_METATYPE(Position)
