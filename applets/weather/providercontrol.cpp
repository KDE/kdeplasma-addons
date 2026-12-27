/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriuchuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "providercontrol.h"

#include "weatherdatamonitor_p.h"

ProviderControl::ProviderControl(QObject *parent)
    : QAbstractListModel(parent)
    , m_weatherDataMonitor(WeatherDataMonitor::instance())
{
}

ProviderControl::~ProviderControl() = default;

int ProviderControl::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_providers.count();
}

QVariant ProviderControl::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_providers.count()) {
        return {};
    }

    const Provider &provider = m_providers.at(index.row());

    switch (role) {
    case Qt::DisplayRole:
    case DisplayName:
        return provider.displayName;
    case Name:
        return provider.name;
    case Quality:
        return provider.quality;
    case SupportsCoordinates:
        return provider.supportsCoordinates;
    case SpatialResolution:
        return provider.spatialResolution;
    default:
        return {};
    }
}

QHash<int, QByteArray> ProviderControl::roleNames() const
{
    QHash<int, QByteArray> roles;

    roles[Name] = "name";
    roles[DisplayName] = "displayName";
    roles[Quality] = "quality";
    roles[SupportsCoordinates] = "supportsCoordinates";
    roles[SpatialResolution] = "spatialResolution";

    return roles;
}

int ProviderControl::spatialResolution(const QString &providerName) const
{
    return m_weatherDataMonitor->spatialResolution(providerName);
}

bool ProviderControl::supportsCoordinates(const QString &providerName) const
{
    return m_weatherDataMonitor->supportsCoordinates(providerName);
}

int ProviderControl::providerQuality(const QString &providerName) const
{
    return m_weatherDataMonitor->providerQuality(providerName);
}

QString ProviderControl::providerDisplayName(const QString &providerName) const
{
    return m_weatherDataMonitor->providerDisplayName(providerName);
}

void ProviderControl::loadAvailableProviders()
{
    loadProviders(false);
}

void ProviderControl::loadCoordinateProviders()
{
    loadProviders(true);
}

bool ProviderControl::hasProviders() const
{
    return !m_weatherDataMonitor->getProviders().isEmpty();
}

void ProviderControl::loadProviders(bool coordinateOnly)
{
    const QStringList providers = m_weatherDataMonitor->getProviders();

    beginResetModel();

    m_providers.clear();
    m_providers.reserve(providers.size());

    for (const QString &providerName : providers) {
        const bool supportsCoordinates = m_weatherDataMonitor->supportsCoordinates(providerName);

        if (coordinateOnly && !supportsCoordinates) {
            continue;
        }

        Provider provider;
        provider.name = providerName;
        provider.displayName = m_weatherDataMonitor->providerDisplayName(providerName);
        provider.quality = m_weatherDataMonitor->providerQuality(providerName);
        provider.spatialResolution = m_weatherDataMonitor->spatialResolution(providerName);
        provider.supportsCoordinates = supportsCoordinates;

        m_providers.append(std::move(provider));
    }

    m_count = m_providers.count();

    endResetModel();
}

QBindable<int> ProviderControl::bindableCount()
{
    return &m_count;
}
