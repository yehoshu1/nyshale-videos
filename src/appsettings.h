#pragma once

#include <QSettings>

// The one preferences store: an INI file in VideosPaths::configFolder() on
// every platform. Unix settings from the old per-application location are
// imported once, before the store is handed out.
QSettings &appSettings();
