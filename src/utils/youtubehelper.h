// SPDX-FileCopyrightText: 2026 Tokodon Contributors
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QHash>
#include <QObject>
#include <QQmlEngine>

class YouTubeHelper : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit YouTubeHelper(QObject *parent = nullptr);

    Q_INVOKABLE QString extractVideoId(const QString &urlOrHtml) const;
    Q_INVOKABLE QString watchUrl(const QString &videoId) const;
    Q_INVOKABLE void resolveStream(const QString &videoId);

Q_SIGNALS:
    void streamResolved(const QString &videoId, const QString &streamUrl);
    void streamFailed(const QString &videoId, const QString &error);

private:
    QHash<QString, QString> m_cache;
};
