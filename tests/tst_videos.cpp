// Core tests for Nyshale Videos: preferences, libmpv mapping, playback,
// playlist, subtitles, equalizer, screenshots, history and the library.
// Run with ctest (or ./nyshale-videos-tests) under QT_QPA_PLATFORM=offscreen;
// ffmpeg is used to generate small sample clips in a temporary directory.

#include "appsettings.h"
#include "library.h"
#include "player.h"
#include "positions.h"
#include "prefs.h"
#include "paths.h"
#include "videooutput.h"

#include <mpv/client.h>

#include <QApplication>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcess>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QSettings>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QtTest>

#include <cmath>
#include <functional>

namespace
{
QString mpvString(const char *name)
{
    return Player::instance()->mpvProperty(QString::fromLatin1(name));
}

double mpvNumber(const char *name)
{
    return mpvString(name).toDouble();
}

bool waitUntil(const std::function<bool()> &pred, int timeout = 5000)
{
    QElapsedTimer clock;
    clock.start();
    while (!pred() && clock.elapsed() < timeout) {
        QCoreApplication::processEvents(QEventLoop::AllEvents, 20);
        QTest::qWait(15);
    }
    return pred();
}

QString writeFile(const QString &path, const QByteArray &data)
{
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile file(path);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(data);
    }
    return path;
}
}

class TestVideos : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void prefsDefaults();
    void prefsPersistence();
    void storageLayout();
    void prefsMappedToMpv();
    void positionsAndHistory();
    void playbackAndPlaylist();
    void pictureSpeedAndLoops();
    void subtitles();
    void equalizerAndScreenshots();
    void historyGating();
    void libraryTools();
    void cleanupTestCase();

private:
    void resetPrefs();
    void closePlayer();
    QString runFfmpeg(const QStringList &arguments);

    QString rootDir;
    QString mediaDir;
    QString clip1;
    QString clip2;
    QString clip1Sub;
    QString externalSrt;
    Player *player = nullptr;
    QQuickWindow *testWindow = nullptr;
};

void TestVideos::initTestCase()
{
    rootDir = QDir::temp().filePath(QStringLiteral("nyshale-videos-test-%1").arg(QCoreApplication::applicationPid()));
    mediaDir = QDir(rootDir).filePath(QStringLiteral("media"));
    QDir().mkpath(mediaDir);

    Prefs *prefs = Prefs::instance();
    Q_UNUSED(prefs);
    player = Player::instance();
    Positions::instance();
    Library::instance();

    // A hidden window with the real VideoOutput gives mpv an OpenGL render
    // context, so video parameters and screenshots behave as in the app.
    testWindow = new QQuickWindow();
    testWindow->resize(320, 180);
    auto *output = new VideoOutput(testWindow->contentItem());
    output->setSize(QSizeF(320, 180));
    output->setParentItem(testWindow->contentItem());
    testWindow->show();
    QTest::qWait(600);

    clip1 = QDir(mediaDir).filePath(QStringLiteral("clip1.mkv"));
    clip2 = QDir(mediaDir).filePath(QStringLiteral("clip2.mp4"));
    clip1Sub = QDir(mediaDir).filePath(QStringLiteral("clip1.en.srt"));
    externalSrt = QDir(mediaDir).filePath(QStringLiteral("extra-subtitle.srt"));

    const QString meta = writeFile(QDir(mediaDir).filePath(QStringLiteral("meta.txt")),
                                   ";FFMETADATA1\n"
                                   "title=Test Clip One\n"
                                   "artist=Test Artist\n"
                                   "[CHAPTER]\n"
                                   "TIMEBASE=1/1000\n"
                                   "START=0\n"
                                   "END=6000\n"
                                   "title=First Half\n"
                                   "[CHAPTER]\n"
                                   "TIMEBASE=1/1000\n"
                                   "START=6000\n"
                                   "END=12000\n"
                                   "title=Second Half\n");
    const QString out1 = runFfmpeg({QStringLiteral("-v"), QStringLiteral("error"), QStringLiteral("-y"),
                                    QStringLiteral("-f"), QStringLiteral("lavfi"), QStringLiteral("-i"), QStringLiteral("testsrc2=size=320x180:rate=25:duration=12"),
                                    QStringLiteral("-f"), QStringLiteral("lavfi"), QStringLiteral("-i"), QStringLiteral("sine=frequency=330:duration=12"),
                                    QStringLiteral("-i"), meta,
                                    QStringLiteral("-map"), QStringLiteral("0:v"), QStringLiteral("-map"), QStringLiteral("1:a"),
                                    QStringLiteral("-map_metadata"), QStringLiteral("2"), QStringLiteral("-map_chapters"), QStringLiteral("2"),
                                    QStringLiteral("-c:v"), QStringLiteral("libx264"), QStringLiteral("-preset"), QStringLiteral("ultrafast"),
                                    QStringLiteral("-pix_fmt"), QStringLiteral("yuv420p"), QStringLiteral("-c:a"), QStringLiteral("aac"),
                                    QStringLiteral("-shortest"), clip1});
    QVERIFY2(QFileInfo::exists(clip1), qPrintable(out1));

    const QString out2 = runFfmpeg({QStringLiteral("-v"), QStringLiteral("error"), QStringLiteral("-y"),
                                    QStringLiteral("-f"), QStringLiteral("lavfi"), QStringLiteral("-i"), QStringLiteral("smptebars=size=320x180:rate=25:duration=4"),
                                    QStringLiteral("-f"), QStringLiteral("lavfi"), QStringLiteral("-i"), QStringLiteral("sine=frequency=440:duration=4"),
                                    QStringLiteral("-metadata"), QStringLiteral("title=Test Clip Two"),
                                    QStringLiteral("-c:v"), QStringLiteral("libx264"), QStringLiteral("-preset"), QStringLiteral("ultrafast"),
                                    QStringLiteral("-pix_fmt"), QStringLiteral("yuv420p"), QStringLiteral("-c:a"), QStringLiteral("aac"),
                                    QStringLiteral("-shortest"), clip2});
    QVERIFY2(QFileInfo::exists(clip2), qPrintable(out2));

    writeFile(clip1Sub, "1\n00:00:00,500 --> 00:00:02,500\nFirst subtitle line\n\n"
                        "2\n00:00:03,000 --> 00:00:05,000\nSecond subtitle line\n");
    writeFile(externalSrt, "1\n00:00:01,000 --> 00:00:04,000\nExternal subtitle line\n");
}

QString TestVideos::runFfmpeg(const QStringList &arguments)
{
    QProcess process;
    process.start(QStringLiteral("ffmpeg"), arguments);
    if (!process.waitForFinished(60000)) {
        process.kill();
        return QStringLiteral("ffmpeg timed out");
    }
    return QString::fromUtf8(process.readAllStandardError());
}

void TestVideos::resetPrefs()
{
    Prefs::instance()->reset();
    QCoreApplication::processEvents();
}

void TestVideos::closePlayer()
{
    player->close();
    waitUntil([this] { return player->path().isEmpty() && !player->loaded(); }, 3000);
    QCoreApplication::processEvents();
}

void TestVideos::prefsDefaults()
{
    resetPrefs();
    const QVariantMap defaults = Prefs::defaults();
    QVERIFY(defaults.size() >= 55);
    // Settings removed because they could not be implemented honestly.
    for (const char *removed : {"showTitlebar", "onlineSubtitleProvider", "pluginHistory", "pauseOnMinimize"}) {
        QVERIFY2(!defaults.contains(QString::fromLatin1(removed)), removed);
    }
    // Every key in the live settings map is a known default.
    const QStringList liveKeys = Prefs::instance()->settings().keys();
    for (const QString &key : liveKeys) {
        QVERIFY2(defaults.contains(key), qPrintable(key));
    }
    // Functional keys that were previously missing from the defaults.
    QVERIFY(defaults.contains(QStringLiteral("useMpvConfig")));
    QVERIFY(defaults.contains(QStringLiteral("pluginScreenshots")));
    QVERIFY(defaults.contains(QStringLiteral("pluginEqualizer")));
    // Sensible types.
    QCOMPARE(defaults.value(QStringLiteral("oscPosition")).toString(), QStringLiteral("floating"));
    QCOMPARE(defaults.value(QStringLiteral("eqGains")).toList().size(), 10);
}

void TestVideos::prefsPersistence()
{
    resetPrefs();
    Prefs *prefs = Prefs::instance();
    QSettings &store = appSettings();
    prefs->setValue(QStringLiteral("theme"), QStringLiteral("light"));
    QCOMPARE(prefs->settings().value(QStringLiteral("theme")).toString(), QStringLiteral("light"));
    QCOMPARE(store.value(QStringLiteral("Prefs/theme")).toString(), QStringLiteral("light"));

    prefs->setValue(QStringLiteral("seekStep"), 9);
    QCOMPARE(prefs->settings().value(QStringLiteral("seekStep")).toInt(), 9);
    prefs->reset(QStringLiteral("seekStep"));
    QCOMPARE(prefs->settings().value(QStringLiteral("seekStep")).toInt(), 5);
    QVERIFY(!store.contains(QStringLiteral("Prefs/seekStep")));

    prefs->setValue(QStringLiteral("brightness"), 42);
    prefs->reset();
    QCOMPARE(prefs->settings().value(QStringLiteral("brightness")).toInt(), 0);
    QCOMPARE(prefs->settings().value(QStringLiteral("theme")).toString(), QStringLiteral("dark"));
    QVERIFY(!store.contains(QStringLiteral("Prefs/brightness")));
}

void TestVideos::storageLayout()
{
    // The test root redirects every writable folder on every platform.
    const QString root = QDir::cleanPath(qEnvironmentVariable("NYSHALE_VIDEOS_HOME"));
    QVERIFY(!root.isEmpty());
    QCOMPARE(QDir::cleanPath(VideosPaths::videosFolder()), QDir(root).filePath(QStringLiteral("Videos")));
    QCOMPARE(QDir::cleanPath(VideosPaths::dataFolder()), QDir(root).filePath(QStringLiteral("data")));
    QCOMPARE(QDir::cleanPath(VideosPaths::cacheFolder()), QDir(root).filePath(QStringLiteral("cache")));
    QCOMPARE(QDir::cleanPath(VideosPaths::configFolder()), QDir(root).filePath(QStringLiteral("config")));
    QCOMPARE(QDir::cleanPath(VideosPaths::prefsFile()), QDir(VideosPaths::configFolder()).filePath(QStringLiteral("videos.ini")));
    QVERIFY(QDir::cleanPath(VideosPaths::subtitleFolder()).startsWith(QDir::cleanPath(VideosPaths::cacheFolder())));
    QVERIFY(QDir::cleanPath(VideosPaths::screenshotFolder()).startsWith(root));

    // Values reach the INI file itself, not a platform registry.
    resetPrefs();
    Prefs::instance()->setValue(QStringLiteral("seekStep"), 7);
    QSettings file(VideosPaths::prefsFile(), QSettings::IniFormat);
    QCOMPARE(file.value(QStringLiteral("Prefs/seekStep")).toInt(), 7);
    resetPrefs();

    // QML receives display-ready folders in the platform's separators.
    Library *library = Library::instance();
    QCOMPARE(library->dataFolder(), QDir::toNativeSeparators(VideosPaths::dataFolder()));
    QCOMPARE(library->configFolder(), QDir::toNativeSeparators(VideosPaths::configFolder()));
    QCOMPARE(library->mpvConfigFile(), QDir::toNativeSeparators(QDir(VideosPaths::configFolder()).filePath(QStringLiteral("mpv.conf"))));
}

void TestVideos::prefsMappedToMpv()
{
    resetPrefs();
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    player->pause();
    Prefs *prefs = Prefs::instance();

    // Hardware decoding (Disabled / Auto / Auto (Copy)).
    prefs->setValue(QStringLiteral("hardwareDecoding"), QStringLiteral("disabled"));
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("hwdec"), QStringLiteral("no"), 3000);
    prefs->setValue(QStringLiteral("hardwareDecoding"), QStringLiteral("copy"));
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("hwdec"), QStringLiteral("auto-copy"), 3000);
    prefs->setValue(QStringLiteral("hardwareDecoding"), QStringLiteral("auto"));
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("hwdec"), QStringLiteral("auto-safe"), 3000);

    // Decoder settings.
    prefs->setValue(QStringLiteral("iccProfile"), false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("icc-profile-auto"), QStringLiteral("no"), 3000);
    prefs->setValue(QStringLiteral("iccProfile"), true);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("icc-profile-auto"), QStringLiteral("yes"), 3000);
    prefs->setValue(QStringLiteral("deinterlace"), true);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("deinterlace"), QStringLiteral("yes"), 3000);
    prefs->setValue(QStringLiteral("deinterlace"), false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("deinterlace"), QStringLiteral("no"), 3000);
    prefs->setValue(QStringLiteral("videoThreads"), 3);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("vd-lavc-threads"), QStringLiteral("3"), 3000);
    prefs->setValue(QStringLiteral("videoThreads"), 0);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("vd-lavc-threads"), QStringLiteral("0"), 3000);

    // Picture adjustments.
    prefs->setValue(QStringLiteral("brightness"), 17);
    prefs->setValue(QStringLiteral("contrast"), -9);
    prefs->setValue(QStringLiteral("saturation"), 12);
    prefs->setValue(QStringLiteral("gamma"), 5);
    prefs->setValue(QStringLiteral("hue"), -7);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("brightness") - 17) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("contrast") + 9) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("saturation") - 12) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("gamma") - 5) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("hue") + 7) < 0.01, 3000);

    // Subtitle styling.
    prefs->setValue(QStringLiteral("subFont"), QStringLiteral("DejaVu Sans"));
    prefs->setValue(QStringLiteral("subFontSize"), 40);
    prefs->setValue(QStringLiteral("subColor"), QStringLiteral("#ffe066"));
    prefs->setValue(QStringLiteral("subBorderStyle"), 1);
    prefs->setValue(QStringLiteral("subBorderSize"), 4);
    prefs->setValue(QStringLiteral("subBorderColor"), QStringLiteral("#ff0000"));
    prefs->setValue(QStringLiteral("subShadowOffset"), 2);
    prefs->setValue(QStringLiteral("subShadowColor"), QStringLiteral("#00ff00"));
    prefs->setValue(QStringLiteral("subAlignX"), QStringLiteral("left"));
    prefs->setValue(QStringLiteral("subVerticalPosition"), 80);
    prefs->setValue(QStringLiteral("subMarginX"), 31);
    prefs->setValue(QStringLiteral("subMarginY"), 12);
    prefs->setValue(QStringLiteral("subLanguage"), QStringLiteral("spa"));
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-font"), QStringLiteral("DejaVu Sans"), 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-font-size") - 40) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("sub-color").contains(QStringLiteral("FFE066"), Qt::CaseInsensitive), 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-border-size") - 4) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("sub-border-color").contains(QStringLiteral("FF0000"), Qt::CaseInsensitive), 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-shadow-offset") - 2) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("sub-shadow-color").contains(QStringLiteral("00FF00"), Qt::CaseInsensitive), 3000);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-align-x"), QStringLiteral("left"), 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-pos") - 80) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-margin-x") - 31) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-margin-y") - 12) < 0.01, 3000);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("slang"), QStringLiteral("spa"), 3000);

    // Border style None and Opaque Box.
    prefs->setValue(QStringLiteral("subBorderStyle"), 0);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-border-size")) < 0.01, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-shadow-offset")) < 0.01, 3000);
    prefs->setValue(QStringLiteral("subBorderStyle"), 2);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("sub-back-color").contains(QStringLiteral("FF0000"), Qt::CaseInsensitive), 3000);

    // Auto-loading subtitles.
    prefs->setValue(QStringLiteral("subBorderStyle"), 1);
    prefs->setValue(QStringLiteral("autoLoadSubtitles"), false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-auto"), QStringLiteral("no"), 3000);
    prefs->setValue(QStringLiteral("autoLoadSubtitles"), true);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-auto"), QStringLiteral("fuzzy"), 3000);
    prefs->setValue(QStringLiteral("pluginLocalSubtitles"), false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-auto"), QStringLiteral("no"), 3000);
    prefs->setValue(QStringLiteral("pluginLocalSubtitles"), true);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-auto"), QStringLiteral("fuzzy"), 3000);

    // Extra mpv options: applied, can override a standard preference, and
    // removing a line resets the option to mpv's default.
    prefs->setValue(QStringLiteral("subAlignX"), QStringLiteral("left"));
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-align-x"), QStringLiteral("left"), 3000);
    prefs->setValue(QStringLiteral("extraOptions"), QStringLiteral("# comment\nsub-align-x=right\nsub-bold=yes"));
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-align-x"), QStringLiteral("right"), 3000);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-bold"), QStringLiteral("yes"), 3000);
    prefs->setValue(QStringLiteral("extraOptions"), QString());
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-align-x"), QStringLiteral("left"), 3000);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-bold"), QStringLiteral("no"), 3000);

    resetPrefs();
    closePlayer();
}

void TestVideos::positionsAndHistory()
{
    resetPrefs();
    Positions *positions = Positions::instance();
    positions->clearHistory();
    QVERIFY(positions->history().isEmpty());

    positions->remember(clip1, 12.0, 100.0);
    QCOMPARE(positions->resumeAt(clip1), 12.0);
    QVERIFY(std::abs(positions->progress(clip1) - 0.12) < 0.001);
    QVERIFY(!positions->watched(clip1));
    QVERIFY(positions->recent(5).contains(clip1));

    positions->remember(clip1, 96.0, 100.0);
    QVERIFY(positions->watched(clip1));
    QCOMPARE(positions->resumeAt(clip1), 0.0);
    QCOMPARE(positions->progress(clip1), 1.0);

    positions->setWatched(clip1, false);
    QVERIFY(!positions->watched(clip1));
    QVERIFY(!positions->recent(5).contains(clip1));

    QTest::qWait(10);
    positions->remember(clip1, 20.0, 100.0);
    QTest::qWait(10);
    positions->remember(clip2, 6.0, 10.0);
    const QVariantList history = positions->history();
    QCOMPARE(history.size(), 2);
    const QVariantMap newest = history.first().toMap();
    QCOMPARE(newest.value(QStringLiteral("path")).toString(), clip2);
    QVERIFY(newest.value(QStringLiteral("exists")).toBool());
    QVERIFY(std::abs(newest.value(QStringLiteral("progress")).toDouble() - 0.6) < 0.001);
    QVERIFY(newest.value(QStringLiteral("at")).toDouble() > 0);

    positions->removeHistory(clip2);
    QCOMPARE(positions->history().size(), 1);
    positions->save();
    QFile file(VideosPaths::positionsFile());
    QVERIFY(file.open(QIODevice::ReadOnly));
    const QJsonObject root = QJsonDocument::fromJson(file.readAll()).object();
    QVERIFY(root.value(QStringLiteral("videos")).toObject().contains(clip1));

    positions->clearHistory();
    QVERIFY(positions->history().isEmpty());
}

void TestVideos::playbackAndPlaylist()
{
    resetPrefs();
    closePlayer();
    Positions::instance()->clearHistory();
    player->setVolume(100);
    player->setMuted(false);
    player->setSpeed(1.0);
    player->setAspect(QString());
    player->setCrop(QString());
    player->setRotation(0);
    player->setLoopFile(false);
    player->setLoopPlaylist(false);
    player->setShuffle(false);
    player->setAudioDelay(0);
    player->setSubtitleDelay(0);

    QSignalSpy failed(player, &Player::failed);
    player->openFiles({clip1, clip2});
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    QCOMPARE(failed.count(), 0);
    QCOMPARE(player->path(), clip1);
    QVERIFY(player->queued());
    QCOMPARE(player->playlist().size(), 2);
    QCOMPARE(player->playlistIndex(), 0);
    QVERIFY(player->canNext());
    QVERIFY(!player->canPrevious());
    QTRY_VERIFY_WITH_TIMEOUT(player->duration() > 11.0 && player->duration() < 13.0, 3000);
    QCOMPARE(player->chapters().size(), 2);
    QCOMPARE(player->chapters().at(0).toMap().value(QStringLiteral("title")).toString(), QStringLiteral("First Half"));
    QCOMPARE(player->chapters().at(1).toMap().value(QStringLiteral("title")).toString(), QStringLiteral("Second Half"));
    QCOMPARE(player->chapterIndexAt(1.0), 0);
    QCOMPARE(player->chapterIndexAt(8.0), 1);
    QVERIFY(player->fps() > 24.0 && player->fps() < 26.0);
    QTRY_VERIFY2_WITH_TIMEOUT(player->videoWidth() == 320 && player->videoHeight() == 180,
                              qPrintable(QStringLiteral("%1x%2").arg(player->videoWidth()).arg(player->videoHeight())), 3000);
    QVERIFY(!player->videoCodec().isEmpty());
    QVERIFY(!player->audioCodec().isEmpty());
    QCOMPARE(player->mediaArtist(), QStringLiteral("Test Artist"));
    QTRY_VERIFY_WITH_TIMEOUT(player->mediaTitle() == QStringLiteral("Test Clip One"), 3000);
    QTRY_VERIFY_WITH_TIMEOUT(player->playing(), 3000);

    player->pause();
    QTRY_VERIFY_WITH_TIMEOUT(!player->playing(), 2000);
    player->seek(4.0);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(player->position() - 4.0) < 0.4, 3000);
    player->skip(-1.0);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(player->position() - 3.0) < 0.4, 3000);
    player->jumpToFrame(38);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(player->position() - 38.0 / player->fps()) < 0.3, 3000);
    player->frameStep(1);
    player->frameStep(-1);
    QTest::qWait(200);
    QVERIFY(!player->playing());

    // Playlist navigation and editing.
    player->next();
    QTRY_VERIFY_WITH_TIMEOUT(player->loaded() && player->path() == clip2, 5000);
    QCOMPARE(player->playlistIndex(), 1);
    QVERIFY(!player->canNext());
    QVERIFY(player->canPrevious());
    player->previous();
    QTRY_VERIFY_WITH_TIMEOUT(player->loaded() && player->path() == clip1, 5000);

    player->playIndex(1);
    QTRY_VERIFY_WITH_TIMEOUT(player->loaded() && player->path() == clip2, 5000);
    player->removeIndex(0);
    QTRY_COMPARE(player->playlist().size(), 1);
    QCOMPARE(player->path(), clip2);
    player->appendFiles({clip1});
    QTRY_COMPARE(player->playlist().size(), 2);
    player->clearPlaylist();
    QTRY_COMPARE(player->playlist().size(), 1);
    QCOMPARE(player->path(), clip2);
    player->appendFiles({clip1});
    QTRY_COMPARE(player->playlist().size(), 2);
    player->playIndex(1);
    QTRY_VERIFY_WITH_TIMEOUT(player->loaded() && player->path() == clip1 && player->playlistIndex() == 1, 5000);
    QVERIFY(!player->canNext());
    player->setLoopPlaylist(true);
    QVERIFY(player->canNext());
    player->setLoopPlaylist(false);
    QVERIFY(!player->canNext());
    player->setLoopFile(true);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("loop-file"), QStringLiteral("inf"), 3000);
    player->setLoopFile(false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("loop-file"), QStringLiteral("no"), 3000);

    player->setShuffle(true);
    QVERIFY(player->shuffle());
    player->setShuffle(false);

    closePlayer();
    QVERIFY(player->path().isEmpty());
    QVERIFY(player->playlist().isEmpty());
    QCOMPARE(failed.count(), 0);
}

void TestVideos::pictureSpeedAndLoops()
{
    resetPrefs();
    closePlayer();
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    player->pause();
    waitUntil([this] { return player->videoWidth() > 0; }, 2000);

    player->setSpeed(1.5);
    QCOMPARE(player->speed(), 1.5);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("speed") - 1.5) < 0.01, 3000);
    player->stepSpeed(1);
    QCOMPARE(player->speed(), 1.75);
    player->setSpeed(100.0);
    QCOMPARE(player->speed(), 16.0);
    player->setSpeed(0.01);
    QCOMPARE(player->speed(), 0.25);
    player->setSpeed(1.0);
    QCOMPARE(player->speed(), 1.0);

    player->setVolume(30);
    QCOMPARE(player->volume(), 30);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("volume") - 30) < 0.1, 3000);
    player->setMuted(true);
    QVERIFY(player->muted());
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("mute"), QStringLiteral("yes"), 3000);
    player->adjustVolume(5);
    QVERIFY(!player->muted());
    QCOMPARE(player->volume(), 35);
    player->adjustVolume(-40);
    QCOMPARE(player->volume(), 0);
    player->adjustVolume(200);
    QCOMPARE(player->volume(), 100);
    player->stepVolume(-1);
    QCOMPARE(player->volume(), 95);
    player->setVolume(100);

    player->setAspect(QStringLiteral("4:3"));
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("video-aspect-override") - 4.0 / 3.0) < 0.01, 3000);
    player->setAspect(QString());
    QTRY_VERIFY_WITH_TIMEOUT(mpvNumber("video-aspect-override") < 0, 3000);

    player->setCrop(QStringLiteral("4:3"));
    // 320x180 cropped to 4:3 keeps the height: 240x180.
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("video-crop"), QStringLiteral("240x180"), 3000);
    player->setCrop(QString());
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("video-crop"), QString(), 3000);

    player->setRotation(90);
    QCOMPARE(player->rotation(), 90);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("video-rotate"), QStringLiteral("90"), 3000);
    player->setRotation(180);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("video-rotate"), QStringLiteral("180"), 3000);
    player->setRotation(45);
    QCOMPARE(player->rotation(), 0);
    player->setRotation(0);

    player->setAudioDelay(0.25);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("audio-delay") - 0.25) < 0.01, 3000);
    player->setSubtitleDelay(-0.5);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-delay") + 0.5) < 0.01, 3000);
    player->setAudioDelay(0);
    player->setSubtitleDelay(0);

    closePlayer();
}

void TestVideos::subtitles()
{
    resetPrefs();
    closePlayer();
    Prefs *prefs = Prefs::instance();
    prefs->setValue(QStringLiteral("autoLoadSubtitles"), true);
    prefs->setValue(QStringLiteral("pluginLocalSubtitles"), true);

    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    player->pause();
    QTRY_VERIFY_WITH_TIMEOUT(player->subtitleTracks().size() >= 1, 3000);

    // Local subtitle matching beside the video.
    const QStringList local = player->localSubtitles();
    QVERIFY(local.contains(clip1Sub));
    QVERIFY(local.contains(clip1Sub));

    // Track selection and cycling.
    const int firstTrack = player->subtitleTracks().first().toMap().value(QStringLiteral("id")).toInt();
    player->setSubtitleTrack(firstTrack);
    QTRY_COMPARE_WITH_TIMEOUT(player->subtitleTrack(), firstTrack, 2000);
    player->setSubtitleTrack(0);
    QTRY_COMPARE_WITH_TIMEOUT(player->subtitleTrack(), 0, 2000);
    player->cycleSubtitles();
    QTRY_VERIFY_WITH_TIMEOUT(player->subtitleTrack() != 0, 2000);
    player->cycleSubtitles();
    QTRY_VERIFY_WITH_TIMEOUT(player->subtitleTrack() == 0 || player->subtitleTracks().size() > 1, 2000);

    // External subtitle file.
    const int before = player->subtitleTracks().size();
    player->addSubtitleFile(externalSrt);
    QTRY_VERIFY_WITH_TIMEOUT(player->subtitleTracks().size() == before + 1, 3000);
    QVERIFY(player->subtitleTrack() > 0);
    player->subSeek(-1);
    player->subSeek(1);

    // Delays.
    player->setSubtitleDelay(0.5);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(mpvNumber("sub-delay") - 0.5) < 0.01, 3000);
    player->setSubtitleDelay(0);

    // With local auto-loading off, reopening the clip loads no subtitles.
    closePlayer();
    prefs->setValue(QStringLiteral("autoLoadSubtitles"), false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-auto"), QStringLiteral("no"), 3000);
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    QTest::qWait(300);
    QCOMPARE(player->subtitleTracks().size(), 0);

    // Same with the Local Subtitles plugin switched off.
    closePlayer();
    prefs->setValue(QStringLiteral("autoLoadSubtitles"), true);
    prefs->setValue(QStringLiteral("pluginLocalSubtitles"), false);
    QTRY_COMPARE_WITH_TIMEOUT(mpvString("sub-auto"), QStringLiteral("no"), 3000);
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    QTest::qWait(300);
    QCOMPARE(player->subtitleTracks().size(), 0);

    closePlayer();
    resetPrefs();
}

void TestVideos::equalizerAndScreenshots()
{
    resetPrefs();
    closePlayer();
    Prefs *prefs = Prefs::instance();
    const QVariantList gains{3, 2, 1, 0, 0, 0, 0, 0, 0, 0};
    const QVariantList flat{0, 0, 0, 0, 0, 0, 0, 0, 0, 0};

    prefs->setValue(QStringLiteral("eqGains"), gains);
    prefs->setValue(QStringLiteral("eqPreset"), QStringLiteral("Custom"));
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("af").contains(QStringLiteral("equalizer")), 3000);
    player->setEqualizer(flat);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("af").isEmpty(), 3000);
    player->setEqualizer(gains);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("af").contains(QStringLiteral("equalizer")), 3000);
    prefs->setValue(QStringLiteral("pluginEqualizer"), false);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("af").isEmpty(), 3000);
    prefs->setValue(QStringLiteral("pluginEqualizer"), true);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("af").contains(QStringLiteral("equalizer")), 3000);
    prefs->setValue(QStringLiteral("eqGains"), flat);
    QTRY_VERIFY_WITH_TIMEOUT(mpvString("af").isEmpty(), 3000);

    // Online subtitle search plugin switch (no network request when off).
    QSignalSpy onlineFailed(player, &Player::onlineSubtitlesFailed);
    prefs->setValue(QStringLiteral("pluginOnlineSubtitles"), false);
    player->searchOnlineSubtitles(QStringLiteral("anything"), QStringLiteral("eng"));
    QTRY_VERIFY_WITH_TIMEOUT(onlineFailed.count() > 0, 2000);
    prefs->setValue(QStringLiteral("pluginOnlineSubtitles"), true);

    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    // Make sure mpv has actually rendered frames before asking it for a
    // screenshot (it writes the last drawn video frame).
    QSignalSpy frameSpy(player, &Player::frameReady);
    QTRY_VERIFY_WITH_TIMEOUT(frameSpy.count() > 0, 4000);
    player->pause();
    frameSpy.clear();
    player->seek(2.0);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(player->position() - 2.0) < 0.4, 3000);
    QTRY_VERIFY_WITH_TIMEOUT(frameSpy.count() > 0, 4000);

    // PNG screenshot.
    prefs->setValue(QStringLiteral("screenshotFormat"), QStringLiteral("png"));
    const QString png = player->takeScreenshot();
    QVERIFY(!png.isEmpty());
    QCOMPARE(QFileInfo(png).suffix(), QStringLiteral("png"));
    QVERIFY(waitUntil([&png] { return QFileInfo::exists(png) && QFileInfo(png).size() > 500; }, 4000));
    QFile::remove(png);

    // JPEG screenshot.
    prefs->setValue(QStringLiteral("screenshotFormat"), QStringLiteral("jpeg"));
    const QString jpg = player->takeScreenshot();
    QVERIFY(!jpg.isEmpty());
    QCOMPARE(QFileInfo(jpg).suffix(), QStringLiteral("jpg"));
    QVERIFY(waitUntil([&jpg] { return QFileInfo::exists(jpg) && QFileInfo(jpg).size() > 500; }, 4000));
    QFile::remove(jpg);

    // Screenshots plugin switched off.
    QSignalSpy notice(player, &Player::notice);
    prefs->setValue(QStringLiteral("pluginScreenshots"), false);
    QVERIFY(player->takeScreenshot().isEmpty());
    QTRY_VERIFY_WITH_TIMEOUT(notice.count() > 0, 2000);
    prefs->setValue(QStringLiteral("pluginScreenshots"), true);

    closePlayer();
    resetPrefs();
}

void TestVideos::historyGating()
{
    resetPrefs();
    closePlayer();
    Prefs *prefs = Prefs::instance();
    Positions *positions = Positions::instance();
    positions->clearHistory();

    // With history on, a remembered position is picked up next time.
    prefs->setValue(QStringLiteral("keepHistory"), true);
    prefs->setValue(QStringLiteral("resumePlayback"), true);
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    player->seek(7.0);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(player->position() - 7.0) < 0.4, 3000);
    player->pause();
    player->rememberPosition();
    QVERIFY2(positions->resumeAt(clip1) > 6.0, qPrintable(QString::number(positions->resumeAt(clip1)) + " history=" + QString::fromUtf8(QJsonDocument::fromVariant(positions->history()).toJson(QJsonDocument::Compact)) + " playerPos=" + QString::number(player->position()) + " dur=" + QString::number(player->duration())));
    QCOMPARE(positions->history().size(), 1);
    closePlayer();

    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    QTRY_VERIFY_WITH_TIMEOUT(player->position() >= 6.5 && player->position() < 9.0, 3000);
    player->pause();
    closePlayer();

    // "Resume playback" off starts from the beginning even with a saved place.
    prefs->setValue(QStringLiteral("resumePlayback"), false);
    positions->clearHistory();
    positions->remember(clip1, 7.0, 12.0);
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    QTest::qWait(250);
    QVERIFY2(player->position() < 1.2, qPrintable(QString::number(player->position())));
    player->pause();
    closePlayer();

    // "Keep playback history" off stops recording anything.
    prefs->setValue(QStringLiteral("resumePlayback"), true);
    prefs->setValue(QStringLiteral("keepHistory"), false);
    positions->clearHistory();
    player->open(clip1);
    QVERIFY(waitUntil([this] { return player->loaded(); }, 6000));
    player->seek(2.0);
    QTRY_VERIFY_WITH_TIMEOUT(std::abs(player->position() - 2.0) < 0.4, 3000);
    player->pause();
    player->rememberPosition();
    closePlayer();
    QVERIFY(positions->history().isEmpty());
    QCOMPARE(positions->resumeAt(clip1), 0.0);

    resetPrefs();
    positions->clearHistory();
}

void TestVideos::libraryTools()
{
    const QString folder = VideosPaths::videosFolder();
    QDir().mkpath(folder);
    writeFile(QDir(folder).filePath(QStringLiteral("b.mp4")), "x");
    writeFile(QDir(folder).filePath(QStringLiteral("a.mkv")), "x");
    writeFile(QDir(folder).filePath(QStringLiteral("note.txt")), "x");
    writeFile(QDir(folder).filePath(QStringLiteral("Episode 10.mp4")), "x");
    writeFile(QDir(folder).filePath(QStringLiteral("Episode 2.mp4")), "x");
    writeFile(QDir(folder).filePath(QStringLiteral("Sub/one.mkv")), "x");
    writeFile(QDir(folder).filePath(QStringLiteral("Empty/readme.txt")), "x");

    Library *library = Library::instance();
    QVERIFY(Library::isVideo(QStringLiteral("movie.MKV")));
    QVERIFY(!Library::isVideo(QStringLiteral("note.txt")));
    const QStringList videos = library->videosIn(folder);
    QCOMPARE(videos.size(), 4);
    QCOMPARE(QFileInfo(videos.at(0)).fileName(), QStringLiteral("a.mkv"));
    QCOMPARE(QFileInfo(videos.at(1)).fileName(), QStringLiteral("b.mp4"));
    QVERIFY2(QFileInfo(videos.at(2)).fileName() == QStringLiteral("Episode 2.mp4") && QFileInfo(videos.at(3)).fileName() == QStringLiteral("Episode 10.mp4"),
             qPrintable(videos.join(QStringLiteral(", "))));

    const QVariantList folders = library->foldersIn(folder);
    QCOMPARE(folders.size(), 1);
    const QVariantMap sub = folders.first().toMap();
    QCOMPARE(sub.value(QStringLiteral("name")).toString(), QStringLiteral("Sub"));
    QCOMPARE(sub.value(QStringLiteral("count")).toInt(), 1);
    QVERIFY(sub.value(QStringLiteral("cover")).toString().endsWith(QStringLiteral("Sub/one.mkv")));

    QCOMPARE(library->nameOf(clip1), QStringLiteral("clip1"));
    QCOMPARE(library->parentOf(clip1), QFileInfo(clip1).absolutePath());
    QVERIFY(library->placeOf(folder).startsWith(QStringLiteral("Videos")));
    QVERIFY(library->placeOf(QDir(folder).filePath(QStringLiteral("Sub"))).contains(QStringLiteral("Sub")));
    const QVariantMap info = library->fileInfo(clip1);
    QVERIFY(info.value(QStringLiteral("exists")).toBool());
    QVERIFY(info.value(QStringLiteral("size")).toDouble() > 100);
    QCOMPARE(info.value(QStringLiteral("suffix")).toString(), QStringLiteral("mkv"));
    QVERIFY(!info.value(QStringLiteral("remote")).toBool());
}

void TestVideos::cleanupTestCase()
{
    if (player) {
        player->close();
    }
    delete testWindow;
    testWindow = nullptr;
}

int main(int argc, char **argv)
{
    // Isolate every path the app uses before QApplication initialises.
    const QString root = QDir::temp().filePath(QStringLiteral("nyshale-videos-testenv-%1").arg(QCoreApplication::applicationPid()));
    const QString runtimeDir = QDir(root).filePath(QStringLiteral("run"));
    QDir().mkpath(runtimeDir);
    QFile::setPermissions(runtimeDir, QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner);
    qputenv("NYSHALE_VIDEOS_HOME", root.toUtf8());
    qputenv("HOME", root.toUtf8());
    qputenv("XDG_CONFIG_HOME", QDir(root).filePath(QStringLiteral("config")).toUtf8());
    qputenv("XDG_DATA_HOME", QDir(root).filePath(QStringLiteral("data")).toUtf8());
    qputenv("XDG_CACHE_HOME", QDir(root).filePath(QStringLiteral("cache")).toUtf8());
    qputenv("XDG_RUNTIME_DIR", runtimeDir.toUtf8());
    qputenv("USER", "nyshale-test");
    qputenv("USERNAME", "nyshale-test");

    // The real app renders through OpenGL because libmpv draws into Qt
    // Quick's OpenGL context. Qt 6 defaults to Direct3D 11 on Windows, so the
    // test window has to choose the same backend as main.cpp.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QApplication app(argc, argv);
    app.setOrganizationDomain(QStringLiteral("nyshale.org"));
    app.setOrganizationName(QStringLiteral("nyshale"));
    app.setApplicationName(QStringLiteral("videos"));

    TestVideos test;
    const int result = QTest::qExec(&test, argc, argv);
    QDir(root).removeRecursively();
    return result;
}

#include "tst_videos.moc"
