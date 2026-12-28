#pragma once

#include <QDir>
#include <QStandardPaths>
#include <QString>

// Where Nyshale Videos keeps things. The videos stay where they are; the
// places you stopped in them and the playback history live under
// ~/.local/share/nyshale-videos, the thumbnails and downloaded subtitles,
// which can always be made again, under ~/.cache/nyshale-videos.
namespace VideosPaths
{
inline QString videosFolder()
{
    const QString videos = QStandardPaths::writableLocation(QStandardPaths::MoviesLocation);
    return videos.isEmpty() ? QDir::home().filePath(QStringLiteral("Videos")) : videos;
}

inline QString dataFolder()
{
    return QDir(QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)).filePath(QStringLiteral("nyshale-videos"));
}

inline QString positionsFile()
{
    return QDir(dataFolder()).filePath(QStringLiteral("positions.json"));
}

inline QString cacheFolder()
{
    return QDir(QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation)).filePath(QStringLiteral("nyshale-videos"));
}

inline QString thumbnailFolder()
{
    return cacheFolder();
}

inline QString subtitleFolder()
{
    return QDir(cacheFolder()).filePath(QStringLiteral("subtitles"));
}

inline QString screenshotFolder()
{
    QString pictures = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    if (pictures.isEmpty()) {
        pictures = QDir::home().filePath(QStringLiteral("Pictures"));
    }
    return QDir(pictures).filePath(QStringLiteral("Screenshots"));
}
}
