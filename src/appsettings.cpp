#include "appsettings.h"
#include "paths.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>

namespace
{
// Earlier Linux builds kept QSettings at the platform default,
// ~/.config/nyshale/videos.conf. Bring those keys into the shared folder once.
void importLegacyUnixSettings(const QString &target)
{
#ifndef Q_OS_WIN
    if (QFileInfo::exists(target)) {
        return;
    }
    const QString organization = QCoreApplication::organizationName().isEmpty() ? QStringLiteral("nyshale") : QCoreApplication::organizationName();
    const QString application = QCoreApplication::applicationName().isEmpty() ? QStringLiteral("videos") : QCoreApplication::applicationName();
    QSettings legacy(QSettings::IniFormat, QSettings::UserScope, organization, application);
    if (legacy.allKeys().isEmpty()) {
        return;
    }
    QDir().mkpath(QFileInfo(target).absolutePath());
    QSettings imported(target, QSettings::IniFormat);
    const QStringList keys = legacy.allKeys();
    for (const QString &key : keys) {
        imported.setValue(key, legacy.value(key));
    }
    imported.sync();
#else
    Q_UNUSED(target);
#endif
}

QSettings &openSettings()
{
    const QString file = VideosPaths::prefsFile();
    importLegacyUnixSettings(file);
    QDir().mkpath(QFileInfo(file).absolutePath());
    static QSettings store(file, QSettings::IniFormat);
    return store;
}
}

QSettings &appSettings()
{
    return openSettings();
}
