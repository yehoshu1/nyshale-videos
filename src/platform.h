#pragma once

#include <QString>

// Small operating-system services that do not exist in Qt itself.
namespace Platform
{
// Opens the desktop file manager at the folder containing path, with the
// item selected where the platform supports it.
void showInFiles(const QString &path);
}
