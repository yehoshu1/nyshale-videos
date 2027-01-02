#include "inhibitor.h"

#ifdef Q_OS_WIN
#include <windows.h>
#endif

// ES_CONTINUOUS keeps the request in force until the next call; releasing it
// clears both ES_SYSTEM_REQUIRED and ES_DISPLAY_REQUIRED.
struct Inhibitor::Private
{
    bool active = false;
};

Inhibitor::Inhibitor(QObject *parent)
    : QObject(parent)
    , d(std::make_unique<Private>())
{
}

Inhibitor::~Inhibitor()
{
#ifdef Q_OS_WIN
    if (d->active) {
        SetThreadExecutionState(ES_CONTINUOUS);
    }
#endif
}

void Inhibitor::setActive(bool active)
{
    if (active == d->active) {
        return;
    }
    d->active = active;
#ifdef Q_OS_WIN
    const EXECUTION_STATE flags = active ? (ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED) : ES_CONTINUOUS;
    SetThreadExecutionState(flags);
#endif
}
