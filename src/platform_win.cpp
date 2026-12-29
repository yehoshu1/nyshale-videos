#include "platform.h"

#include <QDesktopServices>
#include <QDir>
#include <QFileInfo>
#include <QProcess>
#include <QUrl>

void Platform::showInFiles(const QString &path)
{
    const QString native = QDir::toNativeSeparators(QFileInfo(path).absoluteFilePath());
    // Explorer wants the switch and path in one argument:
    //   explorer.exe /select,"C:\Videos\clip.mp4"
    if (!QProcess::startDetached(QStringLiteral("explorer.exe"), {QStringLiteral("/select,") + native})) {
        QDesktopServices::openUrl(QUrl::fromLocalFile(QFileInfo(path).absolutePath()));
    }
}
