#pragma once

#include <QObject>
#include <QPointer>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QRect>
#include <QSize>
#include <QString>

// The window of the one Nyshale Videos process. Opening a video in Files while
// Videos runs hands it to this process, so a second one never starts.
//
// Picture in picture shrinks this same window and keeps it above the others
// (mpv draws into one render context, so a second window cannot show the
// picture too). On Wayland a window can neither stay on top nor place itself,
// so a short KWin script does both and reports where the window was, so it can
// go back there.
class VideosApp : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_CLASSINFO("D-Bus Interface", "org.nyshale.videos.PictureInPicture")

    // Development/preview helpers: a scene name and capture path from the
    // environment, used by headless UI snapshots in CI (`--preview-scene`).
    Q_PROPERTY(QString previewScene READ previewScene CONSTANT)
    Q_PROPERTY(QString previewCapture READ previewCapture CONSTANT)
    Q_PROPERTY(double previewSeek READ previewSeek CONSTANT)
    Q_PROPERTY(bool previewPaused READ previewPaused CONSTANT)
    Q_PROPERTY(QString previewPath READ previewPath CONSTANT)
    // Optional JSON state dump for UI automation tests (empty when unset).
    Q_PROPERTY(QString stateFile READ stateFile CONSTANT)

public:
    explicit VideosApp(QObject *parent = nullptr);
    static VideosApp *instance();
    static VideosApp *create(QQmlEngine *, QJSEngine *);

    void setMainWindow(QQuickWindow *window);
    // Acts on a command line: from this start, or handed over by a second
    // start while Videos is running.
    void handle(const QStringList &arguments, const QString &workingDirectory);
    // The files to open from a command line, made absolute.
    static QStringList filesFrom(const QStringList &arguments, const QString &workingDirectory);

    QString previewScene() const;
    QString previewCapture() const;
    double previewSeek() const;
    bool previewPaused() const;
    QString previewPath() const;
    QString stateFile() const;
    Q_INVOKABLE void writeState(const QVariantMap &state);

    Q_INVOKABLE void showMain();
    // Shrinks the window to `size` in the bottom right corner, above the
    // others; or puts it back where and how big it was.
    // Config, plugin and subtitle folders, and cache clearing (Settings › Utilities).
    Q_INVOKABLE void openConfigFolder();
    Q_INVOKABLE void openPluginFolder();
    Q_INVOKABLE void openSubtitlesFolder();
    Q_INVOKABLE void clearCache();
    Q_INVOKABLE void enterPictureInPicture(const QSize &size);
    Q_INVOKABLE void leavePictureInPicture(const QSize &fallback);

public Q_SLOTS:
    // From the KWin script: where the window was before it shrank,
    // "x,y,width,height".
    Q_SCRIPTABLE void remember(const QString &geometry);

private:
    void activate(QQuickWindow *window);
#ifdef NYSHALE_HAVE_DBUS
    void runKWinScript(const QString &source);
#endif

    QPointer<QQuickWindow> m_main;
    QRect m_before;
};
