#include "platform.h"

#include <QDesktopServices>
#include <QFileInfo>
#include <QUrl>

void Platform::showInFiles(const QString &path)
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(QFileInfo(path).absolutePath()));
}
