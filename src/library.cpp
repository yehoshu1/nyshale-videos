#include "library.h"
#include "paths.h"
#include "platform.h"

#include <QCollator>
#include <QCoreApplication>
#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QLocale>
#include <QSet>
#include <QUrl>

#include <algorithm>

namespace
{
Library *s_instance = nullptr;

const QSet<QString> &videoSuffixes()
{
    static const QSet<QString> suffixes{
        QStringLiteral("mp4"), QStringLiteral("m4v"), QStringLiteral("mkv"), QStringLiteral("webm"), QStringLiteral("mov"),
        QStringLiteral("avi"), QStringLiteral("wmv"), QStringLiteral("asf"), QStringLiteral("flv"), QStringLiteral("f4v"),
        QStringLiteral("mpg"), QStringLiteral("mpeg"), QStringLiteral("m2v"), QStringLiteral("ts"), QStringLiteral("m2ts"),
        QStringLiteral("mts"), QStringLiteral("3gp"), QStringLiteral("3g2"), QStringLiteral("ogv"), QStringLiteral("ogm"),
        QStringLiteral("dv"), QStringLiteral("vob"), QStringLiteral("divx"), QStringLiteral("mxf"), QStringLiteral("mk3d"),
    };
    return suffixes;
}

QCollator &collator()
{
    // "Episode 2" before "Episode 10", as Files sorts.
    static QCollator c = [] {
        // A fixed locale so "Episode 2" sorts before "Episode 10" even when
        // the session locale is C/POSIX (where QCollator has no numeric rules).
        QCollator made(QLocale(QLocale::English, QLocale::UnitedStates));
        made.setNumericMode(true);
        made.setCaseSensitivity(Qt::CaseInsensitive);
        return made;
    }();
    return c;
}

// Whether a folder holds a video within a few levels, without walking a
// whole disk for it.
bool holdsVideos(const QString &folder, int depth, int *count, QString *cover)
{
    const QDir dir(folder);
    QStringList files = dir.entryList(QDir::Files | QDir::Readable, QDir::NoSort);
    std::sort(files.begin(), files.end(), [](const QString &a, const QString &b) {
        return collator().compare(a, b) < 0;
    });
    for (const QString &name : std::as_const(files)) {
        if (Library::isVideo(name)) {
            if (cover->isEmpty()) {
                *cover = dir.filePath(name);
            }
            ++*count;
        }
    }
    if (depth > 0) {
        for (const QString &sub : dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::Readable, QDir::Name)) {
            holdsVideos(dir.filePath(sub), depth - 1, count, cover);
        }
    }
    return *count > 0;
}
}

Library::Library(QObject *parent)
    : QObject(parent)
{
    s_instance = this;
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &Library::folderChanged);
}

Library *Library::instance()
{
    if (!s_instance) {
        new Library(QCoreApplication::instance());
    }
    return s_instance;
}

Library *Library::create(QQmlEngine *, QJSEngine *)
{
    Library *library = instance();
    QQmlEngine::setObjectOwnership(library, QQmlEngine::CppOwnership);
    return library;
}

QString Library::videosFolder() const
{
    return VideosPaths::videosFolder();
}

QString Library::dataFolder() const
{
    return VideosPaths::displayPath(VideosPaths::dataFolder());
}

QString Library::cacheFolder() const
{
    return VideosPaths::displayPath(VideosPaths::cacheFolder());
}

QString Library::configFolder() const
{
    return VideosPaths::displayPath(VideosPaths::configFolder());
}

QString Library::subtitleFolder() const
{
    return VideosPaths::displayPath(VideosPaths::subtitleFolder());
}

QString Library::screenshotFolder() const
{
    return VideosPaths::displayPath(VideosPaths::screenshotFolder());
}

QString Library::mpvConfigFile() const
{
    return VideosPaths::displayPath(QDir(VideosPaths::configFolder()).filePath(QStringLiteral("mpv.conf")));
}

QString Library::mpvScriptsFolder() const
{
    return VideosPaths::displayPath(QDir(VideosPaths::configFolder()).filePath(QStringLiteral("scripts")));
}

bool Library::isVideo(const QString &path)
{
    const qsizetype dot = path.lastIndexOf(QLatin1Char('.'));
    return dot > 0 && videoSuffixes().contains(path.mid(dot + 1).toLower());
}

QStringList Library::videosIn(const QString &folder) const
{
    if (folder.isEmpty()) {
        return {};
    }
    const QDir dir(folder);
    QStringList names;
    for (const QString &name : dir.entryList(QDir::Files | QDir::Readable, QDir::NoSort)) {
        if (isVideo(name) && !name.startsWith(QLatin1Char('.'))) {
            names.append(name);
        }
    }
    std::sort(names.begin(), names.end(), [](const QString &a, const QString &b) {
        return collator().compare(a, b) < 0;
    });
    QStringList paths;
    paths.reserve(names.size());
    for (const QString &name : std::as_const(names)) {
        paths.append(dir.filePath(name));
    }
    return paths;
}

QVariantList Library::foldersIn(const QString &folder) const
{
    const QDir dir(folder);
    QStringList subs = dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::Readable, QDir::NoSort);
    std::sort(subs.begin(), subs.end(), [](const QString &a, const QString &b) {
        return collator().compare(a, b) < 0;
    });
    QVariantList folders;
    for (const QString &sub : std::as_const(subs)) {
        const QString path = dir.filePath(sub);
        int count = 0;
        QString cover;
        if (holdsVideos(path, 2, &count, &cover)) {
            folders.append(QVariantMap{
                {QStringLiteral("path"), path},
                {QStringLiteral("name"), sub},
                {QStringLiteral("count"), count},
                {QStringLiteral("cover"), cover},
            });
        }
    }
    return folders;
}

QString Library::nameOf(const QString &path) const
{
    return QFileInfo(path).completeBaseName();
}

QString Library::parentOf(const QString &path) const
{
    return QFileInfo(path).absolutePath();
}

bool Library::exists(const QString &path) const
{
    return QFileInfo::exists(path);
}

QString Library::placeOf(const QString &folder) const
{
    if (folder.isEmpty()) {
        return {};
    }
    const QString clean = QDir::cleanPath(folder);
    const QString videos = QDir::cleanPath(videosFolder());
    const QString home = QDir::cleanPath(QDir::homePath());
    const QString arrow = QStringLiteral(" › ");
#ifdef Q_OS_WIN
    constexpr Qt::CaseSensitivity pathCase = Qt::CaseInsensitive;
#else
    constexpr Qt::CaseSensitivity pathCase = Qt::CaseSensitive;
#endif
    const auto isUnder = [](const QString &path, const QString &root) {
        if (path.compare(root, pathCase) == 0) {
            return true;
        }
        const QString prefix = root.endsWith(QLatin1Char('/')) ? root : root + QLatin1Char('/');
        return path.startsWith(prefix, pathCase);
    };
    const auto relParts = [](const QString &root, const QString &path) {
        const QString relative = QDir(root).relativeFilePath(path);
        if (relative == QLatin1String(".") || relative.isEmpty()) {
            return QStringList{};
        }
        return relative.split(QLatin1Char('/'), Qt::SkipEmptyParts);
    };
    QStringList parts;
    if (isUnder(clean, videos)) {
        parts.append(QCoreApplication::translate("Library", "Videos"));
        parts.append(relParts(videos, clean));
    } else if (clean.compare(home, pathCase) == 0) {
        parts.append(QCoreApplication::translate("Library", "Home"));
    } else if (isUnder(clean, home)) {
        parts = relParts(home, clean);
    } else {
        const QString name = QFileInfo(clean).fileName();
        parts.append(name.isEmpty() ? clean : name);
    }
    // The last two places say enough; a deep path would cover the picture.
    if (parts.size() > 2) {
        parts = parts.mid(parts.size() - 2);
    }
    return parts.join(arrow);
}

void Library::showInFiles(const QString &path) const
{
    Platform::showInFiles(path);
}

QVariantMap Library::fileInfo(const QString &path) const
{
    const QFileInfo info(path);
    const QUrl url(path);
    const bool remote = path.contains(QLatin1String("://")) && !url.isLocalFile();
    return QVariantMap{
        {QStringLiteral("exists"), remote ? true : info.exists()},
        {QStringLiteral("size"), remote ? 0.0 : double(info.size())},
        {QStringLiteral("modified"), remote ? 0.0 : double(info.lastModified().toMSecsSinceEpoch())},
        {QStringLiteral("suffix"), info.suffix().toLower()},
        {QStringLiteral("remote"), remote},
    };
}

QString Library::pathFromUrl(const QUrl &url) const
{
    return url.isLocalFile() ? url.toLocalFile() : url.toString();
}

void Library::watch(const QString &folder)
{
    const QStringList watched = m_watcher.directories();
    if (watched.size() == 1 && watched.first() == folder) {
        return;
    }
    if (!watched.isEmpty()) {
        m_watcher.removePaths(watched);
    }
    if (!folder.isEmpty() && QFileInfo(folder).isDir()) {
        m_watcher.addPath(folder);
    }
}
