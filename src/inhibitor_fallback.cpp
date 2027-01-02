#include "inhibitor.h"

// Platforms without a desktop power API still compile; playback simply does
// not ask the system to stay awake.
struct Inhibitor::Private
{
    bool active = false;
};

Inhibitor::Inhibitor(QObject *parent)
    : QObject(parent)
    , d(std::make_unique<Private>())
{
}

Inhibitor::~Inhibitor() = default;

void Inhibitor::setActive(bool active)
{
    d->active = active;
}
