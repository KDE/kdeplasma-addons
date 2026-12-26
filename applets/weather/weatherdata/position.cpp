/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "position.h"

Position::Position()
{
}

Position::~Position()
{
}

bool Position::isError() const
{
    return m_error;
}

QVariant Position::displayName() const
{
    if (m_displayName.has_value()) {
        return *m_displayName;
    }
    return {};
}

QVariant Position::code() const
{
    if (m_code.has_value()) {
        return *m_code;
    }
    return {};
}

QVariant Position::station() const
{
    if (m_station.has_value()) {
        return *m_station;
    }
    return {};
}

void Position::setError()
{
    m_error = true;
}

void Position::setDisplayName(const QString &displayName)
{
    m_displayName = displayName;
}

void Position::setCode(const QString &code)
{
    m_code = code;
}

void Position::setStation(const QString &station)
{
    m_station = station;
}

#include "moc_position.cpp"
