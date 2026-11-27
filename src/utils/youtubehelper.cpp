// SPDX-FileCopyrightText: 2026 Tokodon Contributors
// SPDX-License-Identifier: GPL-3.0-or-later

#include "utils/youtubehelper.h"

#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>

YouTubeHelper::YouTubeHelper(QObject *parent)
    : QObject(parent)
{
}

QString YouTubeHelper::extractVideoId(const QString &urlOrHtml) const
{
    if (urlOrHtml.isEmpty()) {
        return {};
    }

    static const QRegularExpression re(QStringLiteral(
        R"((?:https?://)?(?:www\.|m\.|music\.)?(?:youtube\.com/(?:watch\?(?:[^"'\s<>]*&)?v=|shorts/|live/|embed/)|youtu\.be/)([A-Za-z0-9_-]{11}))"));

    const QRegularExpressionMatch match = re.match(urlOrHtml);
    if (match.hasMatch()) {
        return match.captured(1);
    }
    return {};
}

QString YouTubeHelper::watchUrl(const QString &videoId) const
{
    if (videoId.isEmpty()) {
        return {};
    }
    return QStringLiteral("https://www.youtube.com/watch?v=%1").arg(videoId);
}

void YouTubeHelper::resolveStream(const QString &videoId)
{
    if (videoId.isEmpty()) {
        Q_EMIT streamFailed(videoId, QStringLiteral("Invalid video ID"));
        return;
    }

    if (m_cache.contains(videoId)) {
        Q_EMIT streamResolved(videoId, m_cache.value(videoId));
        return;
    }

    const QString executable = QStandardPaths::findExecutable(QStringLiteral("yt-dlp"));
    if (executable.isEmpty()) {
        Q_EMIT streamFailed(videoId, QStringLiteral("yt-dlp not found"));
        return;
    }

    auto *process = new QProcess(this);
    const QStringList args = {
        QStringLiteral("--no-playlist"),
        QStringLiteral("--no-warnings"),
        QStringLiteral("-f"),
        QStringLiteral("best[ext=mp4][vcodec!=none][acodec!=none]/best[vcodec!=none][acodec!=none]/best"),
        QStringLiteral("-g"),
        watchUrl(videoId),
    };

    connect(process, &QProcess::finished, this, [this, process, videoId](int exitCode, QProcess::ExitStatus exitStatus) {
        const QString output = QString::fromUtf8(process->readAllStandardOutput()).trimmed();
        const QString errOutput = QString::fromUtf8(process->readAllStandardError()).trimmed();
        process->deleteLater();

        if (exitStatus != QProcess::NormalExit || exitCode != 0 || output.isEmpty()) {
            Q_EMIT streamFailed(videoId, errOutput.isEmpty() ? QStringLiteral("Failed to resolve stream") : errOutput);
            return;
        }

        const QString streamUrl = output.section(QLatin1Char('\n'), 0, 0).trimmed();
        if (streamUrl.isEmpty()) {
            Q_EMIT streamFailed(videoId, QStringLiteral("Empty stream URL"));
            return;
        }

        m_cache.insert(videoId, streamUrl);
        Q_EMIT streamResolved(videoId, streamUrl);
    });

    connect(process, &QProcess::errorOccurred, this, [this, process, videoId](QProcess::ProcessError) {
        process->deleteLater();
        Q_EMIT streamFailed(videoId, QStringLiteral("Failed to start yt-dlp"));
    });

    process->start(executable, args);
}
