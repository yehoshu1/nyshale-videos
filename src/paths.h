#pragma once

#include <QDir>
#include <QStandardPaths>
#include <QString>

// Where Nyshale Videos keeps things. Media stays where it is; playback data
// lives under the platform's application data folder, and regenerable files
// (thumbnails and downloaded subtitles) under its cache folder. Preferences
// and mpv.conf share one configuration folder so backup and troubleshooting
// use a single place.
namespace VideosPaths
{
// Tests and portable runs can sandbox every writable folder under one root.
inline QString sandboxRoot()
{
    return qEnvironmentVariable("NYSHALE_VIDEOS_HOME");
}

inline QString videosFolder()
{
    if (!sandboxRoot().isEmpty()) {
        return QDir(sandboxRoot()).filePath(QStringLiteral("Videos"));
    }
    QString videos = QStandardPaths::writableLocation(QStandardPaths::MoviesLocation);
    if (videos.isEmpty()) {
        videos = QDir::home().filePath(QStringLiteral("Videos"));
    }
    // Windows defaults to the localized display name ("Videos" or "Vídeos");
    // the directory on disk is the localized one, so keep what the OS reports.
    return videos;
}

inline QString dataFolder()
{
    if (!sandboxRoot().isEmpty()) {
        return QDir(sandboxRoot()).filePath(QStringLiteral("data"));
    }
    QString base = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
    if (base.isEmpty()) {
        base = QDir::home().filePath(QStringLiteral(".local/share"));
    }
    return QDir(base).filePath(QStringLiteral("nyshale-videos"));
}

inline QString positionsFile()
{
    return QDir(dataFolder()).filePath(QStringLiteral("positions.json"));
}

inline QString cacheFolder()
{
    if (!sandboxRoot().isEmpty()) {
        return QDir(sandboxRoot()).filePath(QStringLiteral("cache"));
    }
#ifdef Q_OS_WIN
    // Qt maps both generic data and generic cache to LocalAppData on Windows.
    // Keep regenerable files in a cache subfolder below the app's data.
    return QDir(dataFolder()).filePath(QStringLiteral("cache"));
#else
    QString base = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation);
    if (base.isEmpty()) {
        base = QDir::home().filePath(QStringLiteral(".cache"));
    }
    return QDir(base).filePath(QStringLiteral("nyshale-videos"));
#endif
}

inline QString thumbnailFolder()
{
    return cacheFolder();
}

inline QString subtitleFolder()
{
    return QDir(cacheFolder()).filePath(QStringLiteral("subtitles"));
}

inline QString configFolder()
{
    if (!sandboxRoot().isEmpty()) {
        return QDir(sandboxRoot()).filePath(QStringLiteral("config"));
    }
    QString base = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    if (base.isEmpty()) {
        base = QDir::home().filePath(QStringLiteral(".config"));
    }
    return QDir(base).filePath(QStringLiteral("nyshale-videos"));
}

inline QString prefsFile()
{
    return QDir(configFolder()).filePath(QStringLiteral("videos.ini"));
}

inline QString pluginFolder()
{
    return QDir(dataFolder()).filePath(QStringLiteral("plugins"));
}

inline QString screenshotFolder()
{
    if (!sandboxRoot().isEmpty()) {
        return QDir(sandboxRoot()).filePath(QStringLiteral("Pictures/Screenshots"));
    }
    QString pictures = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    if (pictures.isEmpty()) {
        pictures = QDir::home().filePath(QStringLiteral("Pictures"));
    }
    return QDir(pictures).filePath(QStringLiteral("Screenshots"));
}

// Paths shown to people use the platform's separators.
inline QString displayPath(const QString &path)
{
    return QDir::toNativeSeparators(path);
}
}
