/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "monotonesplineseries.h"

#include <QDateTime>
#include <QtMath>
#include <QtNumeric>

MonotoneSplineSeries::MonotoneSplineSeries(QObject *parent)
    : QLineSeries(parent)
{
}

QAbstractItemModel *MonotoneSplineSeries::model() const
{
    return m_model;
}

void MonotoneSplineSeries::setModel(QAbstractItemModel *model)
{
    if (m_model == model) {
        return;
    }

    if (m_model) {
        disconnect(m_model, nullptr, this, nullptr);
    }

    m_model = model;

    if (m_model) {
        connect(m_model, &QAbstractItemModel::modelReset, this, &MonotoneSplineSeries::rebuildFromModel);
        connect(m_model, &QAbstractItemModel::dataChanged, this, &MonotoneSplineSeries::rebuildFromModel);
        connect(m_model, &QAbstractItemModel::rowsInserted, this, &MonotoneSplineSeries::rebuildFromModel);
        connect(m_model, &QAbstractItemModel::rowsRemoved, this, &MonotoneSplineSeries::rebuildFromModel);
        connect(m_model, &QAbstractItemModel::columnsInserted, this, &MonotoneSplineSeries::rebuildFromModel);
        connect(m_model, &QAbstractItemModel::columnsRemoved, this, &MonotoneSplineSeries::rebuildFromModel);
    }

    Q_EMIT modelChanged();
    rebuildFromModel();
}

int MonotoneSplineSeries::xSection() const
{
    return m_xSection;
}

void MonotoneSplineSeries::setXSection(int section)
{
    if (m_xSection == section) {
        return;
    }

    m_xSection = section;
    Q_EMIT xSectionChanged();
    rebuildFromModel();
}

int MonotoneSplineSeries::ySection() const
{
    return m_ySection;
}

void MonotoneSplineSeries::setYSection(int section)
{
    if (m_ySection == section) {
        return;
    }

    m_ySection = section;
    Q_EMIT ySectionChanged();
    rebuildFromModel();
}

int MonotoneSplineSeries::subdivisions() const
{
    return m_subdivisions;
}

void MonotoneSplineSeries::setSubdivisions(int subdivisions)
{
    if (m_subdivisions == subdivisions || subdivisions < 1) {
        return;
    }

    m_subdivisions = subdivisions;
    Q_EMIT subdivisionsChanged();
    interpolateAndReplace(m_validPoints);
}

QPointF MonotoneSplineSeries::rawPointAt(int index) const
{
    if (index >= 0 && index < m_rawPoints.size()) {
        return m_rawPoints.at(index);
    }
    return QPointF(qQNaN(), qQNaN());
}

int MonotoneSplineSeries::rawPointCount() const
{
    return m_rawPoints.size();
}

bool MonotoneSplineSeries::selectPoint(int index)
{
    if (index < 0 || index >= m_rawPoints.size()) {
        return false;
    }

    const QPointF pt = m_rawPoints.at(index);
    if (qIsNaN(pt.x())) {
        return false;
    }

    // Emits y = NaN if Y is unavailable so stale values from previous hours are overwritten
    Q_EMIT pointSelected(pt.x(), pt.y());
    return !qIsNaN(pt.y());
}

void MonotoneSplineSeries::rebuildFromModel()
{
    if (!m_model || m_xSection < 0 || m_ySection < 0) {
        m_rawPoints.clear();
        m_validPoints.clear();
        clear();
        return;
    }

    const int colCount = m_model->columnCount();
    if (m_xSection >= m_model->rowCount() || m_ySection >= m_model->rowCount() || colCount <= 0) {
        m_rawPoints.clear();
        m_validPoints.clear();
        clear();
        return;
    }

    m_rawPoints.clear();
    m_rawPoints.reserve(colCount);

    m_validPoints.clear();
    m_validPoints.reserve(colCount);

    for (int col = 0; col < colCount; ++col) {
        const QVariant xVar = m_model->data(m_model->index(m_xSection, col), Qt::DisplayRole);
        const QVariant yVar = m_model->data(m_model->index(m_ySection, col), Qt::DisplayRole);

        bool okX = false;
        qreal x = 0.0;
        if (xVar.typeId() == QMetaType::QDateTime) {
            const QDateTime dt = xVar.toDateTime();
            okX = dt.isValid();
            x = static_cast<qreal>(dt.toMSecsSinceEpoch());
        } else if (!xVar.isNull() && xVar.isValid()) {
            x = xVar.toReal(&okX);
        }

        bool okY = false;
        qreal y = 0.0;
        if (!yVar.isNull() && yVar.isValid()) {
            y = yVar.toReal(&okY);
        }

        if (okX && okY && !qIsNaN(x) && !qIsNaN(y)) {
            const QPointF pt(x, y);
            m_rawPoints.append(pt);
            m_validPoints.append(pt);
        } else {
            // Preserve 1:1 column index alignment with the model
            m_rawPoints.append(QPointF(qQNaN(), qQNaN()));
        }
    }

    interpolateAndReplace(m_validPoints);
}

void MonotoneSplineSeries::interpolateAndReplace(const QList<QPointF> &pts)
{
    const int n = pts.size();
    if (n < 3) {
        replace(pts);
        return;
    }

    // 1. Compute secant slopes (delta) and segment widths (h)
    QList<qreal> h(n - 1);
    QList<qreal> delta(n - 1);
    for (int i = 0; i < n - 1; ++i) {
        h[i] = pts[i + 1].x() - pts[i].x();
        delta[i] = !qFuzzyIsNull(h[i]) ? (pts[i + 1].y() - pts[i].y()) / h[i] : 0.0;
    }

    // 2. Initialize tangents (m)
    QList<qreal> m(n);
    m[0] = delta[0];
    m[n - 1] = delta[n - 2];
    for (int i = 1; i < n - 1; ++i) {
        if (delta[i - 1] * delta[i] <= 0.0) {
            m[i] = 0.0;
        } else {
            m[i] = 0.5 * (delta[i - 1] + delta[i]);
        }
    }

    // 3. Fritsch-Carlson monotonicity adjustment
    for (int i = 0; i < n - 1; ++i) {
        if (qFuzzyIsNull(delta[i])) {
            m[i] = 0.0;
            m[i + 1] = 0.0;
        } else {
            const qreal alpha = m[i] / delta[i];
            const qreal beta = m[i + 1] / delta[i];
            const qreal dist = alpha * alpha + beta * beta;
            if (dist > 9.0) {
                const qreal tau = 3.0 / qSqrt(dist);
                m[i] = tau * alpha * delta[i];
                m[i + 1] = tau * beta * delta[i];
            }
        }
    }

    // 4. Evaluate cubic Hermite polynomial along each segment
    QList<QPointF> smoothPoints;
    smoothPoints.reserve((n - 1) * m_subdivisions + 1);

    for (int i = 0; i < n - 1; ++i) {
        for (int step = 0; step < m_subdivisions; ++step) {
            const qreal t = static_cast<qreal>(step) / m_subdivisions;
            const qreal t2 = t * t;
            const qreal t3 = t2 * t;

            const qreal h00 = 2.0 * t3 - 3.0 * t2 + 1.0;
            const qreal h10 = t3 - 2.0 * t2 + t;
            const qreal h01 = -2.0 * t3 + 3.0 * t2;
            const qreal h11 = t3 - t2;

            const qreal x = pts[i].x() + t * h[i];
            const qreal y = h00 * pts[i].y() + h10 * h[i] * m[i] + h01 * pts[i + 1].y() + h11 * h[i] * m[i + 1];

            smoothPoints.append(QPointF(x, y));
        }
    }
    smoothPoints.append(pts.last());

    replace(smoothPoints);
}
