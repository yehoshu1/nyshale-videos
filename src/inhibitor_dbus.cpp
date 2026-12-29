#include "inhibitor.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>

// Keeps the screen on and the PC awake through org.freedesktop.ScreenSaver
// and org.freedesktop.PowerManagement. Both are let go by the session if
// Videos quits or crashes, since they belong to its D-Bus connection.
struct Inhibitor::Private
{
    struct Hold {
        QString service;
        QString path;
        QString interface;
        uint cookie = 0;
        bool waiting = false;
    };

    bool active = false;
    Hold screen;
    Hold sleep;

    void take(Hold &hold, QObject *context)
    {
        if (hold.cookie != 0 || hold.waiting) {
            return;
        }
        QDBusMessage message = QDBusMessage::createMethodCall(hold.service, hold.path, hold.interface, QStringLiteral("Inhibit"));
        message << QStringLiteral("Videos") << QCoreApplication::translate("Inhibitor", "Playing a video");
        hold.waiting = true;
        auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(message), context);
        QObject::connect(watcher, &QDBusPendingCallWatcher::finished, context, [this, &hold](QDBusPendingCallWatcher *call) {
            call->deleteLater();
            hold.waiting = false;
            const QDBusPendingReply<uint> reply = *call;
            if (reply.isError()) {
                return;
            }
            hold.cookie = reply.value();
            // Paused again before the answer came.
            if (!active) {
                release(hold);
            }
        });
    }

    static void release(Hold &hold)
    {
        if (hold.cookie == 0) {
            return;
        }
        QDBusMessage message = QDBusMessage::createMethodCall(hold.service, hold.path, hold.interface, QStringLiteral("UnInhibit"));
        message << hold.cookie;
        hold.cookie = 0;
        QDBusConnection::sessionBus().send(message);
    }
};

Inhibitor::Inhibitor(QObject *parent)
    : QObject(parent)
    , d(std::make_unique<Private>())
{
    d->screen = {QStringLiteral("org.freedesktop.ScreenSaver"), QStringLiteral("/org/freedesktop/ScreenSaver"), QStringLiteral("org.freedesktop.ScreenSaver")};
    d->sleep = {QStringLiteral("org.freedesktop.PowerManagement.Inhibit"), QStringLiteral("/org/freedesktop/PowerManagement/Inhibit"),
                QStringLiteral("org.freedesktop.PowerManagement.Inhibit")};
}

Inhibitor::~Inhibitor()
{
    d->active = false;
    Private::release(d->screen);
    Private::release(d->sleep);
}

void Inhibitor::setActive(bool active)
{
    if (active == d->active) {
        return;
    }
    d->active = active;
    if (active) {
        d->take(d->screen, this);
        d->take(d->sleep, this);
    } else {
        Private::release(d->screen);
        Private::release(d->sleep);
    }
}
