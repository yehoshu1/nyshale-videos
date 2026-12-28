// nyshale-videos: Nyshale Videos, a standalone video and music player for Linux.
// Plays videos with libmpv and draws an IINA-inspired interface in Qt Quick:
// floating glass on-screen controller, sidebars (layout, video, audio,
// subtitles, playlist, chapters, plugins), inspector, history, filters and
// settings. Everything stays on this PC: no accounts, no telemetry.
//
//   nyshale-videos              opens the welcome window (recent videos and
//                               the Videos folder)
//   nyshale-videos FILE|URL...  plays the given media
//
// One instance: a second start hands its arguments to the running one.

#include "inhibitor.h"
#include "library.h"
#include "mpris.h"
#include "player.h"
#include "positions.h"
#include "prefs.h"
#include "thumbnails.h"
#include "videosapp.h"

#include <QApplication>
#include <QColor>
#include <QCommandLineParser>
#include <QDebug>
#include <QDir>
#include <QFileInfo>
#include <QIcon>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QLocalSocket>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QScreen>
#include <QTimer>
#include <QUrl>

#include <clocale>
#include <utility>

namespace
{
// Single-instance channel (no KF6 dependency): a local socket named after the
// user; a second start forwards its command line and exits.
QString serverName()
{
    return QStringLiteral("nyshale-videos-%1").arg(qEnvironmentVariable("USER", QStringLiteral("user")));
}

// Grab the top-most/last visible QML window for headless UI snapshots.
void capturePreview(const QString &path)
{
    QQuickWindow *target = nullptr;
    QWindow *focused = QGuiApplication::focusWindow();
    if (auto *quick = qobject_cast<QQuickWindow *>(focused); quick && quick->isVisible()) {
        target = quick;
    }
    if (!target) {
        const auto windows = QGuiApplication::topLevelWindows();
        for (QWindow *window : windows) {
            if (!window->isVisible()) {
                continue;
            }
            if (auto *quick = qobject_cast<QQuickWindow *>(window)) {
                target = quick;
            }
        }
    }
    if (!target) {
        qWarning() << "preview capture: no visible window";
        QCoreApplication::exit(1);
        return;
    }
    const QImage image = target->grabWindow();
    if (!image.save(path)) {
        qWarning() << "preview capture: cannot write" << path;
        QCoreApplication::exit(1);
        return;
    }
    qInfo() << "preview capture saved" << path << image.size();
    QCoreApplication::quit();
}
}

int main(int argc, char *argv[])
{
    // mpv draws through OpenGL into the scene, so Qt Quick has to use
    // OpenGL too.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);

    QApplication app(argc, argv);
    // libmpv reads numbers with the C locale; Qt has just set the user's.
    std::setlocale(LC_NUMERIC, "C");
    app.setOrganizationDomain(QStringLiteral("nyshale.org"));
    app.setOrganizationName(QStringLiteral("nyshale"));
    app.setApplicationName(QStringLiteral("videos"));
    app.setApplicationDisplayName(QStringLiteral("Nyshale Videos"));
    app.setApplicationVersion(QStringLiteral(NYSHALE_VIDEOS_VERSION));
    app.setDesktopFileName(QStringLiteral("org.nyshale.videos"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("nyshale-videos")));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Nyshale Videos — an IINA-inspired video player"));
    parser.addHelpOption();
    parser.addVersionOption();
    parser.addPositionalArgument(QStringLiteral("file"), QStringLiteral("Video files or URLs to play."), QStringLiteral("[file...]"));
    parser.process(app);

    // Hand over to an already running instance.
    {
        QLocalSocket probe;
        probe.connectToServer(serverName());
        if (probe.waitForConnected(200)) {
            QJsonObject message;
            message.insert(QStringLiteral("dir"), QDir::currentPath());
            message.insert(QStringLiteral("args"), QJsonArray::fromStringList(parser.positionalArguments()));
            probe.write(QJsonDocument(message).toJson(QJsonDocument::Compact));
            probe.flush();
            probe.waitForBytesWritten(500);
            return 0;
        }
    }
    QLocalServer::removeServer(serverName());
    QLocalServer server;
    server.listen(serverName());

    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QQuickWindow::setDefaultAlphaBuffer(true);

    // Order matters: Positions, Thumbnails, Library, Prefs, Player singletons.
    Positions::instance();
    Thumbnails::instance();
    Library::instance();
    Prefs::instance();
    Player *player = Player::instance();
    VideosApp *videos = VideosApp::instance();
    Mpris mpris(&app);
    QObject::connect(&mpris, &Mpris::raiseRequested, videos, &VideosApp::showMain);

    QObject::connect(&server, &QLocalServer::newConnection, &app, [&server, videos] {
        while (QLocalSocket *client = server.nextPendingConnection()) {
            if (!client->waitForReadyRead(300)) {
                client->deleteLater();
                continue;
            }
            const QJsonObject message = QJsonDocument::fromJson(client->readAll()).object();
            QStringList arguments{QStringLiteral("nyshale-videos")};
            const QJsonArray args = message.value(QStringLiteral("args")).toArray();
            for (const QJsonValue &value : args) {
                arguments.append(value.toString());
            }
            videos->handle(arguments, message.value(QStringLiteral("dir")).toString());
            client->disconnectFromServer();
            client->deleteLater();
        }
    });

    // The screen stays on while a video plays, not while one is paused or
    // only sound is playing.
    Inhibitor inhibitor(&app);
    auto inhibit = [player, &inhibitor] {
        inhibitor.setActive(player->playing() && player->hasVideo());
    };
    QObject::connect(player, &Player::playingChanged, &inhibitor, inhibit);
    QObject::connect(player, &Player::tracksChanged, &inhibitor, inhibit);

    const QString previewFile = videos->previewPath();
    const double previewSeek = videos->previewSeek();
    const bool previewPaused = videos->previewPaused();
    const QString capturePath = videos->previewCapture();

    // Open the media before the interface is built: the QML then starts
    // straight in the player layout instead of instantiating (and filling)
    // the welcome library only to discard it a moment later.
    QStringList files = VideosApp::filesFrom(parser.positionalArguments(), QDir::currentPath());
    if (files.isEmpty() && !previewFile.isEmpty() && QFileInfo::exists(previewFile)) {
        files = {previewFile};
    }
    QStringList earlyErrors;
    if (!files.isEmpty()) {
        QObject::connect(player, &Player::failed, &app, [&earlyErrors](const QString &message) {
            earlyErrors.append(message);
        });
        if (previewSeek >= 0 || previewPaused) {
            QObject::connect(player, &Player::loadedChanged, player, [player, previewSeek, previewPaused] {
                if (!player->loaded()) {
                    return;
                }
                QTimer::singleShot(350, player, [player, previewSeek, previewPaused] {
                    if (previewSeek >= 0) {
                        player->seek(previewSeek);
                    }
                    if (previewPaused) {
                        player->pause();
                    }
                });
            });
        }
        player->openFiles(files);
    }

    QQmlApplicationEngine engine;
    engine.loadFromModule(QStringLiteral("Nyshale.Videos"), QStringLiteral("Main"));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    videos->setMainWindow(window);
    if (window) {
        window->show();
        window->requestActivate();
    }
    // A file opened before the window existed may already have failed; let
    // the interface show the message now that it is listening.
    for (const QString &message : std::as_const(earlyErrors)) {
        if (player->path().isEmpty()) {
            Q_EMIT player->failed(message);
        }
    }

    if (!capturePath.isEmpty()) {
        int delay = 2800;
        bool ok = false;
        const int envDelay = qEnvironmentVariable("NYSHALE_VIDEOS_CAPTURE_DELAY").toInt(&ok);
        if (ok && envDelay > 0) {
            delay = envDelay;
        }
        QTimer::singleShot(delay, &app, [capturePath] { capturePreview(capturePath); });
    }

    return app.exec();
}
