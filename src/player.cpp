#include "player.h"
#include "appsettings.h"
#include "library.h"
#include "paths.h"
#include "positions.h"
#include "prefs.h"

#include <mpv/client.h>

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QRandomGenerator>
#include <QSaveFile>
#include <QSettings>
#include <QUrl>

#include <algorithm>
#include <cmath>
#include <list>

#include <zlib.h>

namespace
{
Player *s_instance = nullptr;

enum Observed : quint64 {
    PauseProperty = 1,
    TimeProperty,
    DurationProperty,
    SpeedProperty,
    VolumeProperty,
    MuteProperty,
    EofProperty,
    TracksProperty,
    ChaptersProperty,
    ChapterProperty,
    VideoParamsProperty,
    MetadataProperty,
    FpsProperty,
};

constexpr double minimumSpeed = 0.25;
constexpr double maximumSpeed = 16.0;
constexpr double speedStep = 0.25;

// gunzip data when it starts with the gzip magic; plain data comes back as is.
QByteArray maybeGunzip(const QByteArray &in, QString *error)
{
    if (in.size() < 2 || quint8(in.at(0)) != 0x1f || quint8(in.at(1)) != 0x8b) {
        return in;
    }
    z_stream zs{};
    if (inflateInit2(&zs, 16 + MAX_WBITS) != Z_OK) {
        if (error) {
            *error = QStringLiteral("cannot start gzip");
        }
        return {};
    }
    zs.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(in.constData()));
    zs.avail_in = uInt(in.size());
    QByteArray out;
    char buffer[16384];
    int ret = Z_OK;
    while (ret != Z_STREAM_END) {
        zs.next_out = reinterpret_cast<Bytef *>(buffer);
        zs.avail_out = sizeof(buffer);
        ret = inflate(&zs, Z_NO_FLUSH);
        if (ret != Z_OK && ret != Z_STREAM_END) {
            inflateEnd(&zs);
            if (error) {
                *error = QStringLiteral("invalid gzip data");
            }
            return {};
        }
        out.append(buffer, int(sizeof(buffer) - zs.avail_out));
        if (zs.avail_in == 0 && ret != Z_STREAM_END) {
            break;
        }
    }
    inflateEnd(&zs);
    if (ret != Z_STREAM_END) {
        if (error) {
            *error = QStringLiteral("truncated gzip data");
        }
        return {};
    }
    return out;
}

QString subtitleExtension(const QString &name)
{
    QString ext = QFileInfo(name).suffix().toLower();
    if (ext == QLatin1String("gz")) {
        ext = QFileInfo(QFileInfo(name).completeBaseName()).suffix().toLower();
    }
    if (ext == QLatin1String("srt") || ext == QLatin1String("ass") || ext == QLatin1String("ssa") || ext == QLatin1String("vtt")
        || ext == QLatin1String("sub")) {
        return ext;
    }
    return QStringLiteral("srt");
}

QVariant toVariant(const mpv_node *node)
{
    switch (node->format) {
    case MPV_FORMAT_STRING:
        return QString::fromUtf8(node->u.string);
    case MPV_FORMAT_FLAG:
        return bool(node->u.flag);
    case MPV_FORMAT_INT64:
        return qlonglong(node->u.int64);
    case MPV_FORMAT_DOUBLE:
        return node->u.double_;
    case MPV_FORMAT_NODE_ARRAY: {
        QVariantList list;
        for (int i = 0; i < node->u.list->num; ++i) {
            list.append(toVariant(&node->u.list->values[i]));
        }
        return list;
    }
    case MPV_FORMAT_NODE_MAP: {
        QVariantMap map;
        for (int i = 0; i < node->u.list->num; ++i) {
            map.insert(QString::fromUtf8(node->u.list->keys[i]), toVariant(&node->u.list->values[i]));
        }
        return map;
    }
    default:
        return {};
    }
}

// Fills `node` from a plain value; strings are kept alive in `store` for
// as long as mpv needs them, which is until the call returns.
void toNode(const QVariant &value, mpv_node *node, std::list<QByteArray> &store)
{
    switch (value.typeId()) {
    case QMetaType::Bool:
        node->format = MPV_FORMAT_FLAG;
        node->u.flag = value.toBool() ? 1 : 0;
        break;
    case QMetaType::Int:
    case QMetaType::LongLong:
    case QMetaType::UInt:
    case QMetaType::ULongLong:
        node->format = MPV_FORMAT_INT64;
        node->u.int64 = value.toLongLong();
        break;
    case QMetaType::Double:
    case QMetaType::Float:
        node->format = MPV_FORMAT_DOUBLE;
        node->u.double_ = value.toDouble();
        break;
    default:
        store.push_back(value.toString().toUtf8());
        node->format = MPV_FORMAT_STRING;
        node->u.string = store.back().data();
        break;
    }
}

// The picture shapes the menu offers; anything else saved is ignored.
QStringList shapes()
{
    return {QStringLiteral("16:9"), QStringLiteral("4:3"), QStringLiteral("21:9")};
}

QString languageName(const QString &code)
{
    if (code.isEmpty() || code == QLatin1String("und")) {
        return {};
    }
    const QLocale::Language language = QLocale::codeToLanguage(code, QLocale::AnyLanguageCode);
    if (language == QLocale::AnyLanguage || language == QLocale::C) {
        return code;
    }
    return QLocale::languageToString(language);
}
}

Player::Player(QObject *parent)
    : QObject(parent)
{
    s_instance = this;

    QSettings &settings = appSettings();
    m_volume = std::clamp(settings.value(QStringLiteral("Player/volume"), 100).toInt(), 0, 100);
    m_muted = settings.value(QStringLiteral("Player/muted"), false).toBool();
    m_speed = std::clamp(std::round(settings.value(QStringLiteral("Player/speed"), 1.0).toDouble() / speedStep) * speedStep, minimumSpeed, maximumSpeed);
    m_aspect = settings.value(QStringLiteral("Player/aspect")).toString();
    if (!shapes().contains(m_aspect)) {
        m_aspect.clear();
    }

    m_mpv = mpv_create();
    if (!m_mpv) {
        qFatal("Videos could not start its player (libmpv).");
    }
    // Only the file itself is read: no user config or scripts, no online
    // lookups (ytdl), and none of mpv's own keys or on-screen controls,
    // which Videos draws itself.
    const bool useMpvConfig = Prefs::instance()->settings().value(QStringLiteral("useMpvConfig"), false).toBool();
    const QString configDir = VideosPaths::configFolder();
    if (useMpvConfig) {
        mpv_set_option_string(m_mpv, "config-dir", configDir.toUtf8().constData());
    }
    const char *const options[][2] = {
        {"config", useMpvConfig ? "yes" : "no"},
        {"load-scripts", useMpvConfig ? "yes" : "no"},
        {"ytdl", "no"},
        {"osc", "no"},
        {"input-default-bindings", "no"},
        {"input-vo-keyboard", "no"},
        {"terminal", "no"},
        {"msg-level", "all=error"},
        {"vo", "libmpv"},
        {"hwdec", "auto-safe"},
        {"idle", "yes"},
        // Stops on the last frame instead of closing the file, so the end
        // of a video stays on screen and Play starts it again.
        {"keep-open", "yes"},
        {"sub-auto", "fuzzy"},
        {"sub-font", "Inter"},
        {"audio-client-name", "nyshale-videos"},
        {"screenshot-format", "png"},
        // No sound device (or one that will not open) still shows the
        // picture.
        {"audio-fallback-to-null", "yes"},
        {"audio-display", "no"},
    };
    for (const auto &option : options) {
        mpv_set_option_string(m_mpv, option[0], option[1]);
    }
    const QString mpvLogFile = qEnvironmentVariable("NYSHALE_VIDEOS_MPV_LOG_FILE");
    if (!mpvLogFile.isEmpty()) {
        mpv_set_option_string(m_mpv, "log-file", mpvLogFile.toUtf8().constData());
    }
    // NYSHALE_VIDEOS_MPV_LOG=1 prints mpv's own log, to see why a file
    // will not play. Windows GUI builds have no console for terminal output;
    // NYSHALE_VIDEOS_MPV_LOG_FILE=<path> writes the same log to a file.
    if (qEnvironmentVariableIntValue("NYSHALE_VIDEOS_MPV_LOG") > 0) {
        mpv_set_option_string(m_mpv, "terminal", "yes");
        mpv_set_option_string(m_mpv, "msg-level", "all=v");
    }
    mpv_set_option_string(m_mpv, "volume", QByteArray::number(m_volume).constData());
    mpv_set_option_string(m_mpv, "mute", m_muted ? "yes" : "no");
    mpv_set_option_string(m_mpv, "speed", QByteArray::number(m_speed, 'f', 2).constData());
    if (!m_aspect.isEmpty()) {
        mpv_set_option_string(m_mpv, "video-aspect-override", m_aspect.toLatin1().constData());
    }

    if (mpv_initialize(m_mpv) < 0) {
        qFatal("Videos could not start its player (libmpv).");
    }
    mpv_observe_property(m_mpv, PauseProperty, "pause", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, TimeProperty, "time-pos", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, DurationProperty, "duration", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, SpeedProperty, "speed", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, VolumeProperty, "volume", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, MuteProperty, "mute", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, EofProperty, "eof-reached", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, TracksProperty, "track-list", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, ChaptersProperty, "chapter-list", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, ChapterProperty, "chapter", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, VideoParamsProperty, "video-params", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, MetadataProperty, "metadata", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, FpsProperty, "container-fps", MPV_FORMAT_DOUBLE);
    mpv_set_wakeup_callback(m_mpv, &Player::wakeup, this);

    m_network = new QNetworkAccessManager(this);
    applyPreferences();
    connect(Prefs::instance(), &Prefs::settingsChanged, this, &Player::applyPreferences);
    connect(this, &Player::fileChanged, this, &Player::playlistChanged);
    connect(this, &Player::folderVideosChanged, this, &Player::playlistChanged);
    connect(this, &Player::durationChanged, this, &Player::playlistChanged);

    m_positionClock.start();
    // The place in a video is noted now and then as it plays, so a crash
    // or a power cut loses little.
    m_remember.setInterval(10000);
    connect(&m_remember, &QTimer::timeout, this, &Player::rememberPosition);
    connect(this, &Player::playingChanged, this, [this] {
        if (playing()) {
            m_remember.start();
        } else {
            m_remember.stop();
            rememberPosition();
        }
    });
    m_settings.setSingleShot(true);
    m_settings.setInterval(1000);
    connect(&m_settings, &QTimer::timeout, this, &Player::saveSettings);
    connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit, this, [this] {
        rememberPosition();
        Positions::instance()->save();
        saveSettings();
    });
    connect(Library::instance(), &Library::folderChanged, this, [this](const QString &changed) {
        if (changed == folder()) {
            readFolder();
        }
    });
}

Player::~Player()
{
    // VideoOutput's render context has gone with the windows by now; the
    // core goes last, as mpv requires.
    s_instance = nullptr;
    if (m_mpv) {
        mpv_set_wakeup_callback(m_mpv, nullptr, nullptr);
        mpv_terminate_destroy(m_mpv);
        m_mpv = nullptr;
    }
}

Player *Player::instance()
{
    if (!s_instance) {
        new Player(QCoreApplication::instance());
    }
    return s_instance;
}

Player *Player::create(QQmlEngine *, QJSEngine *)
{
    Player *player = instance();
    QQmlEngine::setObjectOwnership(player, QQmlEngine::CppOwnership);
    return player;
}

void Player::wakeup(void *context)
{
    QMetaObject::invokeMethod(static_cast<Player *>(context), "processEvents", Qt::QueuedConnection);
}

void Player::frameWaiting(void *context)
{
    // Called from mpv's own thread; the signal is queued to the GUI thread.
    QMetaObject::invokeMethod(static_cast<Player *>(context), &Player::frameReady, Qt::QueuedConnection);
}

void Player::processEvents()
{
    while (m_mpv) {
        mpv_event *event = mpv_wait_event(m_mpv, 0);
        if (event->event_id == MPV_EVENT_NONE) {
            break;
        }
        handleEvent(event);
    }
}

void Player::handleEvent(const mpv_event *event)
{
    switch (event->event_id) {
    case MPV_EVENT_PROPERTY_CHANGE: {
        const auto *property = static_cast<const mpv_event_property *>(event->data);
        const bool has = property->format != MPV_FORMAT_NONE && property->data;
        switch (event->reply_userdata) {
        case PauseProperty: {
            const bool paused = has ? *static_cast<int *>(property->data) != 0 : true;
            if (paused != m_paused) {
                m_paused = paused;
                setPositionValue(m_position, true);
                Q_EMIT playingChanged();
            }
            break;
        }
        case TimeProperty:
            if (has && m_loaded) {
                m_positionKnown = true;
            }
            setPositionValue(has ? *static_cast<double *>(property->data) : 0, false);
            break;
        case DurationProperty: {
            const double duration = has ? *static_cast<double *>(property->data) : 0;
            if (duration != m_duration) {
                m_duration = duration;
                Q_EMIT durationChanged();
            }
            break;
        }
        case SpeedProperty:
            if (has && *static_cast<double *>(property->data) != m_speed) {
                m_speed = *static_cast<double *>(property->data);
                Q_EMIT speedChanged();
            }
            break;
        case VolumeProperty:
            if (has && int(std::lround(*static_cast<double *>(property->data))) != m_volume) {
                m_volume = int(std::lround(*static_cast<double *>(property->data)));
                Q_EMIT volumeChanged();
                m_settings.start();
            }
            break;
        case MuteProperty:
            if (has && (*static_cast<int *>(property->data) != 0) != m_muted) {
                m_muted = *static_cast<int *>(property->data) != 0;
                Q_EMIT mutedChanged();
                m_settings.start();
            }
            break;
        case EofProperty: {
            const bool ended = has && *static_cast<int *>(property->data) != 0;
            if (ended != m_ended) {
                m_ended = ended;
                if (ended && m_duration > 0 && Prefs::instance()->settings().value(QStringLiteral("keepHistory"), true).toBool()) {
                    Positions::instance()->markWatched(m_path, m_duration);
                }
                Q_EMIT playingChanged();
                if (ended && (m_queued || m_loopPlaylist) && canNext()) {
                    next();
                }
            }
            break;
        }
        case TracksProperty:
            readTracks(has ? toVariant(static_cast<mpv_node *>(property->data)) : QVariant());
            break;
        case ChaptersProperty:
            readChapters(has ? toVariant(static_cast<mpv_node *>(property->data)) : QVariant());
            break;
        case ChapterProperty: {
            const int chapter = has ? int(*static_cast<qint64 *>(property->data)) : -1;
            if (chapter != m_chapter) {
                m_chapter = chapter;
                Q_EMIT chapterChanged();
            }
            break;
        }
        case VideoParamsProperty: {
            const QVariantMap params = has ? toVariant(static_cast<mpv_node *>(property->data)).toMap() : QVariantMap();
            // The size it is shown at: rotation and the pixel shape applied.
            const int width = params.value(QStringLiteral("dw")).toInt();
            const int height = params.value(QStringLiteral("dh")).toInt();
            m_sourceWidth = params.value(QStringLiteral("w")).toDouble();
            m_sourceHeight = params.value(QStringLiteral("h")).toDouble();
            if (width != m_videoWidth || height != m_videoHeight) {
                m_videoWidth = width;
                m_videoHeight = height;
                Q_EMIT videoSizeChanged();
            }
            if (!m_crop.isEmpty() && m_sourceWidth > 0 && m_sourceHeight > 0) {
                applyCrop();
            }
            break;
        }
        case MetadataProperty:
            readMetadata(has ? toVariant(static_cast<mpv_node *>(property->data)) : QVariant());
            break;
        case FpsProperty: {
            const double fps = has ? *static_cast<double *>(property->data) : 0.0;
            if (fps > 0.0 && std::abs(fps - m_fps) > 0.001) {
                m_fps = fps;
                Q_EMIT fpsChanged();
            }
            break;
        }
        }
        break;
    }
    case MPV_EVENT_FILE_LOADED:
        // The remembered place was for this file only.
        mpv_set_property_string(m_mpv, "start", "none");
        // Delays are per-file mpv options: put ours back for the new file.
        if (m_audioDelay != 0.0) {
            setMpv("audio-delay", m_audioDelay);
        }
        if (m_subtitleDelay != 0.0) {
            setMpv("sub-delay", m_subtitleDelay);
        }
        if (m_rotation != 0) {
            setMpv("video-rotate", m_rotation);
        }
        if (!m_crop.isEmpty()) {
            applyCrop();
        }
        if (!m_loaded) {
            m_loaded = true;
            Q_EMIT loadedChanged();
            Q_EMIT playingChanged();
        }
        if (m_resumeAt > 0) {
            Q_EMIT resumed(m_resumeAt);
            m_resumeAt = 0;
        }
        break;
    case MPV_EVENT_PLAYBACK_RESTART:
        m_positionKnown = true;
        setPositionValue(m_position, true);
        Q_EMIT seeked(m_position);
        break;
    case MPV_EVENT_END_FILE: {
        const auto *end = static_cast<const mpv_event_end_file *>(event->data);
        if (end->reason == MPV_END_FILE_REASON_ERROR) {
            m_loaded = false;
            Q_EMIT loadedChanged();
            Q_EMIT playingChanged();
            Q_EMIT failed(tr("%1 couldn't be played. The file may be damaged, or in a format Videos can't read.").arg(fileName()));
        }
        break;
    }
    default:
        break;
    }
}

void Player::setPositionValue(double position, bool force)
{
    m_position = position;
    // A position comes with every frame; the seek bar and the clock need
    // a tenth of that.
    if (force || m_positionClock.elapsed() >= 100) {
        m_positionClock.restart();
        Q_EMIT positionChanged();
    }
}

void Player::readTracks(const QVariant &list)
{
    QVariantList audio;
    QVariantList subtitles;
    int audioId = -1;
    int subtitleId = 0;
    bool video = false;
    int audioNumber = 0;
    int subtitleNumber = 0;
    QString videoCodec;
    QString audioCodec;
    for (const QVariant &item : list.toList()) {
        const QVariantMap track = item.toMap();
        const QString type = track.value(QStringLiteral("type")).toString();
        const int id = track.value(QStringLiteral("id")).toInt();
        const bool selected = track.value(QStringLiteral("selected")).toBool();
        const QString title = track.value(QStringLiteral("title")).toString();
        const QString codec = track.value(QStringLiteral("codec")).toString();
        const QString language = languageName(track.value(QStringLiteral("lang")).toString());
        if (type == QLatin1String("video")) {
            if (!track.value(QStringLiteral("albumart")).toBool()) {
                video = true;
                if (videoCodec.isEmpty() || selected) {
                    videoCodec = codec;
                }
            }
            continue;
        }
        QString label;
        if (!language.isEmpty() && !title.isEmpty() && title != language) {
            label = language + QStringLiteral(" · ") + title;
        } else if (!language.isEmpty()) {
            label = language;
        } else if (!title.isEmpty()) {
            label = title;
        }
        if (type == QLatin1String("audio")) {
            ++audioNumber;
            if (audioCodec.isEmpty() || selected) {
                audioCodec = codec;
            }
            if (label.isEmpty()) {
                label = tr("Track %1").arg(audioNumber);
            }
            audio.append(QVariantMap{{QStringLiteral("id"), id}, {QStringLiteral("label"), label}, {QStringLiteral("selected"), selected}});
            if (selected) {
                audioId = id;
            }
        } else if (type == QLatin1String("sub")) {
            ++subtitleNumber;
            if (track.value(QStringLiteral("external")).toBool()) {
                // mpv titles a file beside the video by its format ("srt");
                // its name says more, with the language if the name has one.
                const QString file = QFileInfo(track.value(QStringLiteral("external-filename")).toString()).fileName();
                label = language.isEmpty() ? file : tr("%1, from %2").arg(language, file);
            } else if (label.isEmpty()) {
                label = tr("Subtitles %1").arg(subtitleNumber);
            }
            subtitles.append(QVariantMap{{QStringLiteral("id"), id}, {QStringLiteral("label"), label}, {QStringLiteral("selected"), selected}});
            if (selected) {
                subtitleId = id;
            }
        }
    }
    m_audioTracks = audio;
    m_subtitleTracks = subtitles;
    m_audioTrack = audioId;
    m_subtitleTrack = subtitleId;
    m_hasVideo = video;
    m_videoCodec = videoCodec;
    m_audioCodec = audioCodec;
    Q_EMIT tracksChanged();
}

void Player::readMetadata(const QVariant &map)
{
    const QVariantMap m = map.toMap();
    auto pick = [&m](const char *key) {
        return m.value(QString::fromLatin1(key)).toString().trimmed();
    };
    QString title = pick("title");
    if (title.isEmpty()) {
        title = pick("TITLE");
    }
    const QString artist = !pick("artist").isEmpty() ? pick("artist") : pick("ARTIST");
    const QString album = !pick("album").isEmpty() ? pick("album") : pick("ALBUM");
    if (title != m_mediaTitle || artist != m_mediaArtist || album != m_mediaAlbum) {
        m_mediaTitle = title;
        m_mediaArtist = artist;
        m_mediaAlbum = album;
        Q_EMIT metadataChanged();
    }
}

void Player::readChapters(const QVariant &list)
{
    QVariantList chapters;
    int number = 0;
    for (const QVariant &item : list.toList()) {
        const QVariantMap chapter = item.toMap();
        ++number;
        QString title = chapter.value(QStringLiteral("title")).toString();
        if (title.isEmpty()) {
            title = tr("Chapter %1").arg(number);
        }
        chapters.append(QVariantMap{
            {QStringLiteral("title"), title},
            {QStringLiteral("time"), chapter.value(QStringLiteral("time")).toDouble()},
            {QStringLiteral("number"), number},
        });
    }
    m_chapters = chapters;
    Q_EMIT chaptersChanged();
}

void Player::readFolder()
{
    // Opening a video that is not in the queue leaves the queue behind.
    const bool wasQueued = m_queued;
    QStringList videos;
    if (!m_local) {
        m_queue.clear();
        m_queued = false;
        videos = m_path.isEmpty() ? QStringList() : QStringList{m_path};
    } else {
        if (!m_queue.contains(m_path)) {
            m_queue.clear();
        }
        m_queued = !m_queue.isEmpty();
        videos = m_queued ? m_queue : Library::instance()->videosIn(folder());
    }
    if (videos != m_folderVideos || wasQueued != m_queued) {
        m_folderVideos = videos;
        Q_EMIT folderVideosChanged();
    }
    if (wasQueued != m_queued) {
        Q_EMIT playlistChanged();
    }
}

QString Player::title() const
{
    if (m_path.isEmpty()) {
        return {};
    }
    if (!m_local) {
        const QUrl url(m_path);
        QString name = QFileInfo(url.path()).completeBaseName();
        if (name.isEmpty()) {
            name = url.host();
        }
        return name.isEmpty() ? m_path : name;
    }
    return QFileInfo(m_path).completeBaseName();
}

QString Player::fileName() const
{
    if (m_path.isEmpty()) {
        return {};
    }
    if (!m_local) {
        const QUrl url(m_path);
        const QString name = QFileInfo(url.path()).fileName();
        return name.isEmpty() ? url.host() : name;
    }
    return QFileInfo(m_path).fileName();
}

QString Player::folder() const
{
    if (m_path.isEmpty() || !m_local) {
        return {};
    }
    return QFileInfo(m_path).absolutePath();
}

QString Player::place() const
{
    if (!m_local) {
        const QUrl url(m_path);
        if (url.scheme() == QLatin1String("http") || url.scheme() == QLatin1String("https")) {
            return url.host();
        }
        return url.scheme();
    }
    return Library::instance()->placeOf(folder());
}

bool Player::isLocalPath() const
{
    return m_local;
}

QString Player::quality() const
{
    const int side = std::min(m_videoWidth, m_videoHeight);
    if (side <= 0) {
        return {};
    }
    if (side >= 4320) {
        return QStringLiteral("8K");
    }
    if (side >= 2160) {
        return QStringLiteral("4K");
    }
    return QStringLiteral("%1p").arg(side);
}

QStringList Player::playlistPaths() const
{
    if (m_path.isEmpty()) {
        return {};
    }
    if (m_queued) {
        return m_queue.isEmpty() ? QStringList{m_path} : m_queue;
    }
    if (!m_folderVideos.isEmpty()) {
        if (m_folderVideos.contains(m_path)) {
            return m_folderVideos;
        }
        return QStringList{m_path} + m_folderVideos;
    }
    return {m_path};
}

int Player::playlistIndex() const
{
    return int(playlistPaths().indexOf(m_path));
}

bool Player::canNext() const
{
    const QStringList paths = playlistPaths();
    const qsizetype index = paths.indexOf(m_path);
    if (index < 0) {
        return false;
    }
    return index + 1 < paths.size() || (m_loopPlaylist && paths.size() > 1);
}

bool Player::canPrevious() const
{
    const QStringList paths = playlistPaths();
    const qsizetype index = paths.indexOf(m_path);
    if (index < 0) {
        return false;
    }
    return index > 0 || (m_loopPlaylist && paths.size() > 1);
}

void Player::open(const QString &pathOrUrl)
{
    const QUrl url(pathOrUrl);
    const bool local = !pathOrUrl.contains(QLatin1String("://")) || url.isLocalFile();
    QString path = url.isLocalFile() ? url.toLocalFile() : pathOrUrl;
    if (!local) {
        const QString scheme = url.scheme().toLower();
        if (!(scheme == QLatin1String("http") || scheme == QLatin1String("https") || scheme == QLatin1String("rtsp")
              || scheme == QLatin1String("rtmp") || scheme == QLatin1String("rtmps") || scheme == QLatin1String("mms")
              || scheme == QLatin1String("ftp") || scheme == QLatin1String("sftp") || scheme == QLatin1String("hls"))) {
            Q_EMIT failed(tr("%1 is not a link Nyshale Videos can open.").arg(scheme));
            return;
        }
    } else {
        path = QFileInfo(path).absoluteFilePath();
        if (!QFileInfo(path).isFile()) {
            Q_EMIT failed(tr("%1 isn't there any more. It may have been moved or deleted.").arg(QFileInfo(path).fileName()));
            return;
        }
    }
    if (path == m_path && m_loaded) {
        play();
        return;
    }
    rememberPosition();

    const QVariantMap prefs = Prefs::instance()->settings();
    const bool keepHistory = prefs.value(QStringLiteral("keepHistory"), true).toBool();
    m_resumeAt = local && keepHistory && prefs.value(QStringLiteral("resumePlayback"), true).toBool()
        ? Positions::instance()->resumeAt(path)
        : 0;
    mpv_set_property_string(m_mpv, "start", m_resumeAt > 0 ? QByteArray("+" + QByteArray::number(m_resumeAt, 'f', 3)).constData() : "none");
    m_path = path;
    m_local = local;
    m_loaded = false;
    m_positionKnown = false;
    m_ended = false;
    m_position = 0;
    m_duration = 0;
    m_fps = 0;
    m_chapters.clear();
    m_chapter = -1;
    m_audioTracks.clear();
    m_subtitleTracks.clear();
    m_audioTrack = -1;
    m_subtitleTrack = 0;
    m_videoCodec.clear();
    m_audioCodec.clear();
    m_sourceWidth = 0;
    m_sourceHeight = 0;
    m_hasVideo = false;
    m_mediaTitle.clear();
    m_mediaArtist.clear();
    m_mediaAlbum.clear();
    Q_EMIT fileChanged();
    Q_EMIT metadataChanged();
    Q_EMIT fpsChanged();
    Q_EMIT loadedChanged();
    Q_EMIT positionChanged();
    Q_EMIT durationChanged();
    Q_EMIT chaptersChanged();
    Q_EMIT chapterChanged();
    Q_EMIT tracksChanged();
    readFolder();
    if (local) {
        Library::instance()->watch(folder());
    }

    if (m_renderReady) {
        load();
    }
}

void Player::openFiles(const QStringList &pathsOrUrls)
{
    if (pathsOrUrls.isEmpty()) {
        return;
    }
    QStringList files;
    for (const QString &item : pathsOrUrls) {
        const QUrl url(item);
        if (item.contains(QLatin1String("://")) && !url.isLocalFile()) {
            files.append(item);
            continue;
        }
        const QFileInfo info(url.isLocalFile() ? url.toLocalFile() : item);
        if (info.isDir()) {
            files.append(Library::instance()->videosIn(info.absoluteFilePath()));
        } else if (info.isFile()) {
            files.append(info.absoluteFilePath());
        } else if (!item.contains(QLatin1String("://"))) {
            // Keep a bad local path so open() can report it.
            files.append(item);
        }
    }
    files.removeDuplicates();
    if (files.size() < 2) {
        // One file, or nothing that can be played: open() says why.
        open(files.isEmpty() ? pathsOrUrls.first() : files.first());
        return;
    }
    m_queue = files;
    m_queued = true;
    open(files.first());
    // open() does nothing more for the video already playing.
    readFolder();
    Q_EMIT playlistChanged();
}

void Player::load()
{
    command({QStringLiteral("loadfile"), m_path, QStringLiteral("replace")});
    setMpv("pause", false);
}

void Player::setRenderReady()
{
    // mpv picks its video output as a file starts; a file started before
    // VideoOutput had a render context would play without a picture.
    if (m_renderReady) {
        return;
    }
    m_renderReady = true;
    if (!m_path.isEmpty()) {
        load();
    }
}

void Player::play()
{
    if (m_path.isEmpty()) {
        return;
    }
    if (m_ended) {
        seek(0);
    }
    setMpv("pause", false);
}

void Player::pause()
{
    setMpv("pause", true);
}

void Player::playPause()
{
    if (playing()) {
        pause();
    } else {
        play();
    }
}

void Player::stop()
{
    pause();
    seek(0);
}

void Player::close()
{
    if (m_path.isEmpty()) {
        return;
    }
    rememberPosition();
    mpv_set_property_string(m_mpv, "start", "none");
    command({QStringLiteral("stop")});
    m_path.clear();
    m_loaded = false;
    m_positionKnown = false;
    m_ended = false;
    m_position = 0;
    m_duration = 0;
    m_resumeAt = 0;
    m_fps = 0;
    m_chapters.clear();
    m_chapter = -1;
    m_audioTracks.clear();
    m_subtitleTracks.clear();
    m_audioTrack = -1;
    m_subtitleTrack = 0;
    m_videoCodec.clear();
    m_audioCodec.clear();
    m_hasVideo = false;
    m_mediaTitle.clear();
    m_mediaArtist.clear();
    m_mediaAlbum.clear();
    m_folderVideos.clear();
    m_queue.clear();
    m_queued = false;
    Q_EMIT fileChanged();
    Q_EMIT metadataChanged();
    Q_EMIT fpsChanged();
    Q_EMIT loadedChanged();
    Q_EMIT playingChanged();
    Q_EMIT positionChanged();
    Q_EMIT durationChanged();
    Q_EMIT chaptersChanged();
    Q_EMIT chapterChanged();
    Q_EMIT tracksChanged();
    Q_EMIT folderVideosChanged();
    Q_EMIT playlistChanged();
}

void Player::seek(double seconds)
{
    if (!m_loaded) {
        return;
    }
    const double to = m_duration > 0 ? std::clamp(seconds, 0.0, m_duration) : std::max(0.0, seconds);
    m_positionKnown = true;
    setPositionValue(to, true);
    command({QStringLiteral("seek"), to, QStringLiteral("absolute+exact")});
}

void Player::skip(double seconds)
{
    seek(m_position + seconds);
}

void Player::next()
{
    const QStringList paths = playlistPaths();
    const qsizetype index = paths.indexOf(m_path);
    if (index < 0) {
        return;
    }
    if (index + 1 < paths.size()) {
        open(paths.at(index + 1));
    } else if (m_loopPlaylist && !paths.isEmpty()) {
        open(paths.first());
    }
}

void Player::previous()
{
    // As every player does: back to the start first, then the one before.
    if (m_position > 5 || !m_loaded) {
        seek(0);
        return;
    }
    const QStringList paths = playlistPaths();
    const qsizetype index = paths.indexOf(m_path);
    if (index > 0) {
        open(paths.at(index - 1));
    } else if (m_loopPlaylist && !paths.isEmpty()) {
        open(paths.last());
    }
}

void Player::cycleAudioTracks()
{
    if (m_audioTracks.isEmpty()) {
        return;
    }
    int index = 0;
    for (qsizetype i = 0; i < m_audioTracks.size(); ++i) {
        if (m_audioTracks.at(i).toMap().value(QStringLiteral("id")).toInt() == m_audioTrack) {
            index = int(i);
        }
    }
    const int nextIndex = (index + 1) % m_audioTracks.size();
    setAudioTrack(m_audioTracks.at(nextIndex).toMap().value(QStringLiteral("id")).toInt());
}

void Player::setAudioTrack(int id)
{
    setMpv("aid", id > 0 ? QVariant(qlonglong(id)) : QVariant(QStringLiteral("no")));
}

void Player::setSubtitleTrack(int id)
{
    setMpv("sid", id > 0 ? QVariant(qlonglong(id)) : QVariant(QStringLiteral("no")));
}

void Player::cycleSubtitles()
{
    if (m_subtitleTracks.isEmpty()) {
        return;
    }
    int index = -1;
    for (qsizetype i = 0; i < m_subtitleTracks.size(); ++i) {
        if (m_subtitleTracks.at(i).toMap().value(QStringLiteral("id")).toInt() == m_subtitleTrack) {
            index = int(i);
        }
    }
    const int next = index + 1;
    setSubtitleTrack(next < m_subtitleTracks.size() ? m_subtitleTracks.at(next).toMap().value(QStringLiteral("id")).toInt() : 0);
}

void Player::setSpeed(double speed)
{
    speed = std::clamp(std::round(speed * 100.0) / 100.0, minimumSpeed, maximumSpeed);
    if (speed != m_speed) {
        m_speed = speed;
        Q_EMIT speedChanged();
        m_settings.start();
    }
    setMpv("speed", speed);
}

void Player::stepSpeed(int steps)
{
    setSpeed(std::round((m_speed + steps * speedStep) / speedStep) * speedStep);
}

void Player::setVolume(int volume)
{
    volume = std::clamp(volume, 0, 100);
    if (volume != m_volume) {
        m_volume = volume;
        Q_EMIT volumeChanged();
        m_settings.start();
    }
    setMpv("volume", double(volume));
}

void Player::stepVolume(int steps)
{
    adjustVolume(steps * 5);
}

void Player::adjustVolume(int delta)
{
    if (m_muted && delta > 0) {
        setMuted(false);
    }
    setVolume(m_volume + delta);
}

void Player::subSeek(int direction)
{
    if (!m_loaded) {
        return;
    }
    if (m_subtitleTracks.isEmpty() || m_subtitleTrack == 0) {
        Q_EMIT notice(tr("No subtitles are shown"));
        return;
    }
    command({QStringLiteral("sub-seek"), direction < 0 ? -1 : 1});
}

void Player::setMuted(bool muted)
{
    if (muted != m_muted) {
        m_muted = muted;
        Q_EMIT mutedChanged();
        m_settings.start();
    }
    setMpv("mute", muted);
}

void Player::setRotation(int degrees)
{
    degrees = ((degrees % 360) + 360) % 360;
    if (degrees == 90 || degrees == 180 || degrees == 270) {
    } else {
        degrees = 0;
    }
    if (degrees == m_rotation) {
        return;
    }
    m_rotation = degrees;
    setMpv("video-rotate", degrees);
    Q_EMIT rotationChanged();
}

void Player::applyCrop()
{
    if (m_crop.isEmpty() || m_sourceWidth <= 0 || m_sourceHeight <= 0) {
        mpv_set_property_string(m_mpv, "video-crop", "");
        return;
    }
    const QStringList parts = m_crop.split(QLatin1Char(':'));
    const double ratio = (parts.size() == 2 && parts.at(1).toDouble() > 0) ? parts.at(0).toDouble() / parts.at(1).toDouble() : 0.0;
    if (ratio <= 0) {
        mpv_set_property_string(m_mpv, "video-crop", "");
        return;
    }
    double cw = m_sourceWidth;
    double ch = m_sourceHeight;
    if (cw / ch > ratio) {
        cw = ch * ratio;
    } else {
        ch = cw / ratio;
    }
    int width = int(std::round(cw / 2.0)) * 2;
    int height = int(std::round(ch / 2.0)) * 2;
    width = std::clamp(width, 2, int(m_sourceWidth));
    height = std::clamp(height, 2, int(m_sourceHeight));
    const QByteArray value = QByteArray::number(width) + "x" + QByteArray::number(height);
    mpv_set_property_string(m_mpv, "video-crop", value.constData());
}

void Player::setCrop(const QString &aspect)
{
    if (aspect == m_crop) {
        return;
    }
    m_crop = aspect;
    applyCrop();
    Q_EMIT cropChanged();
}

void Player::setAspect(const QString &aspect)
{
    if (aspect == m_aspect) {
        return;
    }
    m_aspect = aspect;
    Q_EMIT aspectChanged();
    m_settings.start();
    setMpv("video-aspect-override", aspect.isEmpty() ? QStringLiteral("no") : aspect);
}

QString Player::chapterAt(double seconds) const
{
    const int index = chapterIndexAt(seconds);
    return index >= 0 ? m_chapters.at(index).toMap().value(QStringLiteral("title")).toString() : QString();
}

int Player::chapterIndexAt(double seconds) const
{
    int found = -1;
    for (qsizetype i = 0; i < m_chapters.size(); ++i) {
        if (m_chapters.at(i).toMap().value(QStringLiteral("time")).toDouble() <= seconds + 0.001) {
            found = int(i);
        }
    }
    return found;
}

void Player::rememberPosition()
{
    // Until the first frame plays the position still reads 0, and noting
    // that would wipe the place a reopened video was picked up from.
    const QVariantMap prefs = Prefs::instance()->settings();
    if (!prefs.value(QStringLiteral("keepHistory"), true).toBool()) {
        return;
    }
    if (!m_path.isEmpty() && m_loaded && m_positionKnown && m_duration > 0) {
        Positions::instance()->remember(m_path, m_ended ? m_duration : m_position, m_duration);
    }
}

void Player::saveSettings()
{
    m_settings.stop();
    QSettings &settings = appSettings();
    settings.setValue(QStringLiteral("Player/volume"), m_volume);
    settings.setValue(QStringLiteral("Player/muted"), m_muted);
    settings.setValue(QStringLiteral("Player/speed"), m_speed);
    settings.setValue(QStringLiteral("Player/aspect"), m_aspect);
    settings.sync();
}

// ---------------------------------------------------------------------------
// IINA-inspired tools: frames, screenshots, subtitles, playlist, mpv options
// ---------------------------------------------------------------------------

int Player::currentFrame() const
{
    return int(std::llround(m_position * fps()));
}

void Player::frameStep(int direction)
{
    if (!m_loaded) {
        return;
    }
    command({direction < 0 ? QStringLiteral("frame-back-step") : QStringLiteral("frame-step")});
}

void Player::jumpToFrame(int frame)
{
    if (!m_loaded) {
        return;
    }
    const double target = std::max(0, frame) / fps();
    const double duration = m_duration;
    seek(duration > 0 ? std::min(target, duration) : target);
}

QString Player::takeScreenshot()
{
    if (!m_loaded) {
        return {};
    }
    if (!Prefs::instance()->settings().value(QStringLiteral("pluginScreenshots"), true).toBool()) {
        Q_EMIT notice(tr("The Screenshots plugin is switched off (Plugins)."));
        return {};
    }
    const QString folder = VideosPaths::screenshotFolder();
    QDir().mkpath(folder);
    const QString stamp = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH.mm.ss.zzz"));
    const QString base = QFileInfo(fileName()).completeBaseName().isEmpty() ? QStringLiteral("Nyshale Videos") : QFileInfo(fileName()).completeBaseName();
    const bool jpeg = Prefs::instance()->settings().value(QStringLiteral("screenshotFormat"), QStringLiteral("png")).toString() == QLatin1String("jpeg");
    const QString path = QDir(folder).filePath(QStringLiteral("%1 %2.%3").arg(base, stamp, jpeg ? QStringLiteral("jpg") : QStringLiteral("png")));
    setOption(QStringLiteral("screenshot-format"), jpeg ? QStringLiteral("jpg") : QStringLiteral("png"));
    command({QStringLiteral("screenshot-to-file"), path, QStringLiteral("video")});
    Q_EMIT notice(tr("Screenshot saved to %1").arg(QDir::toNativeSeparators(path)));
    return path;
}

void Player::addSubtitleFile(const QString &path)
{
    QString file = path;
    const QUrl url(path);
    if (url.isLocalFile()) {
        file = url.toLocalFile();
    }
    if (!QFileInfo::exists(file)) {
        Q_EMIT notice(tr("Subtitle file not found: %1").arg(QFileInfo(file).fileName()));
        return;
    }
    command({QStringLiteral("sub-add"), QFileInfo(file).absoluteFilePath(), QStringLiteral("select")});
    Q_EMIT notice(tr("Subtitle loaded: %1").arg(QFileInfo(file).fileName()));
}

void Player::addAudioFile(const QString &path)
{
    QString file = path;
    const QUrl url(path);
    if (url.isLocalFile()) {
        file = url.toLocalFile();
    }
    if (!QFileInfo::exists(file)) {
        Q_EMIT notice(tr("Audio file not found: %1").arg(QFileInfo(file).fileName()));
        return;
    }
    command({QStringLiteral("audio-add"), QFileInfo(file).absoluteFilePath(), QStringLiteral("select")});
    Q_EMIT notice(tr("Audio track loaded: %1").arg(QFileInfo(file).fileName()));
}

QStringList Player::localSubtitles() const
{
    if (m_path.isEmpty() || !m_local) {
        return {};
    }
    const QFileInfo info(m_path);
    const QDir dir = info.absoluteDir();
    const QString base = info.completeBaseName();
    const QStringList filters{QStringLiteral("*.srt"), QStringLiteral("*.ass"), QStringLiteral("*.ssa"), QStringLiteral("*.vtt"), QStringLiteral("*.sub")};
    QStringList found;
    const QFileInfoList entries = dir.entryInfoList(filters, QDir::Files | QDir::Readable, QDir::Name | QDir::IgnoreCase);
    for (const QFileInfo &entry : entries) {
        const QString name = entry.fileName();
        if (name.startsWith(base + QLatin1Char('.'), Qt::CaseInsensitive) || name.startsWith(base + QLatin1Char('_'), Qt::CaseInsensitive)
            || name.startsWith(base + QLatin1Char('-'), Qt::CaseInsensitive) || name == base + QLatin1Char('.') + entry.suffix()) {
            found.append(entry.absoluteFilePath());
        }
    }
    // Also subtitle files named after the folder (Season 1/Subs/Episode.srt style).
    const QString subsDir = dir.filePath(QStringLiteral("Subtitles"));
    if (QDir(subsDir).exists()) {
        const QFileInfoList more = QDir(subsDir).entryInfoList(filters, QDir::Files | QDir::Readable, QDir::Name | QDir::IgnoreCase);
        for (const QFileInfo &entry : more) {
            if (entry.fileName().startsWith(base, Qt::CaseInsensitive) && !found.contains(entry.absoluteFilePath())) {
                found.append(entry.absoluteFilePath());
            }
        }
    }
    return found;
}

void Player::searchOnlineSubtitles(const QString &query, const QString &language)
{
    if (!Prefs::instance()->settings().value(QStringLiteral("pluginOnlineSubtitles"), true).toBool()) {
        Q_EMIT onlineSubtitlesFailed(tr("Online subtitle search is switched off in Plugins."));
        return;
    }
    QString cleaned = query.trimmed();
    if (cleaned.isEmpty()) {
        cleaned = QFileInfo(title()).completeBaseName();
    }
    if (cleaned.isEmpty()) {
        Q_EMIT onlineSubtitlesFailed(tr("Open a video or type something to search for first."));
        return;
    }
    cleaned.replace(QLatin1Char('.'), QLatin1Char(' ')).replace(QLatin1Char('_'), QLatin1Char(' '));
    // OpenSubtitles' REST API wants words separated by spaces in the path.
    QString encoded = QString::fromUtf8(QUrl::toPercentEncoding(cleaned));
    encoded.replace(QLatin1Char('+'), QLatin1Char(' '));
    QString lang = language.trimmed().toLower();
    if (lang.isEmpty()) {
        lang = QStringLiteral("all");
    }
    const QUrl url(QStringLiteral("https://rest.opensubtitles.org/search/query-%1/sublanguageid-%2").arg(encoded, lang));
    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("NyshaleVideos/0.1"));
    request.setRawHeader("X-User-Agent", "NyshaleVideos/0.1");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    QNetworkReply *reply = m_network->get(request);
    const QString searchTerm = cleaned;
    connect(reply, &QNetworkReply::finished, this, [this, reply, searchTerm] {
        reply->deleteLater();
        if (reply->error() != QNetworkReply::NoError) {
            Q_EMIT onlineSubtitlesFailed(tr("Online subtitle search failed: %1").arg(reply->errorString()));
            return;
        }
        const QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
        if (!doc.isArray()) {
            Q_EMIT onlineSubtitlesFailed(tr("OpenSubtitles did not answer with a list of subtitles."));
            return;
        }
        QVariantList results;
        const QJsonArray array = doc.array();
        for (const QJsonValue &value : array) {
            const QJsonObject o = value.toObject();
            const QString name = o.value(QStringLiteral("SubFileName")).toString();
            const QString download = o.value(QStringLiteral("SubDownloadLink")).toString();
            if (name.isEmpty() || download.isEmpty()) {
                continue;
            }
            results.append(QVariantMap{
                {QStringLiteral("name"), name},
                {QStringLiteral("language"), o.value(QStringLiteral("SubLanguageID")).toString()},
                {QStringLiteral("format"), o.value(QStringLiteral("SubFormat")).toString()},
                {QStringLiteral("downloads"), o.value(QStringLiteral("SubDownloadsCnt")).toString()},
                {QStringLiteral("release"), o.value(QStringLiteral("MovieReleaseName")).toString().trimmed()},
                {QStringLiteral("url"), download},
            });
            if (results.size() >= 40) {
                break;
            }
        }
        if (results.isEmpty()) {
            Q_EMIT onlineSubtitlesFailed(tr("No subtitles found for \"%1\".").arg(searchTerm));
            return;
        }
        Q_EMIT onlineSubtitlesFound(results);
    });
}

void Player::downloadSubtitle(const QString &url, const QString &fileName)
{
    if (url.isEmpty()) {
        return;
    }
    QNetworkRequest request{QUrl(url)};
    request.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("NyshaleVideos/0.1"));
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    QNetworkReply *reply = m_network->get(request);
    const QString suggested = fileName.isEmpty() ? QStringLiteral("subtitle.srt") : fileName;
    connect(reply, &QNetworkReply::finished, this, [this, reply, suggested] {
        reply->deleteLater();
        if (reply->error() != QNetworkReply::NoError) {
            Q_EMIT notice(tr("Could not download the subtitle: %1").arg(reply->errorString()));
            return;
        }
        const QByteArray raw = reply->readAll();
        if (raw.isEmpty() || raw.size() > 16 * 1024 * 1024) {
            Q_EMIT notice(tr("The subtitle file was empty or too large."));
            return;
        }
        QString gzipError;
        const QByteArray data = maybeGunzip(raw, &gzipError);
        if (!gzipError.isEmpty() || data.isEmpty()) {
            Q_EMIT notice(tr("Could not unpack the subtitle: %1").arg(gzipError));
            return;
        }
        const QString ext = subtitleExtension(suggested);
        QString base = QFileInfo(suggested).completeBaseName();
        if (base.endsWith(QLatin1String(".srt"), Qt::CaseInsensitive) || base.endsWith(QLatin1String(".ass"), Qt::CaseInsensitive)) {
            base = QFileInfo(base).completeBaseName();
        }
        base.replace(QRegularExpression(QStringLiteral("[^A-Za-z0-9._ -]")), QStringLiteral("_"));
        if (base.isEmpty()) {
            base = QStringLiteral("subtitle");
        }
        const QString folder = VideosPaths::subtitleFolder();
        QDir().mkpath(folder);
        QString target = QDir(folder).filePath(base + QLatin1Char('.') + ext);
        if (QFileInfo::exists(target)) {
            const QString hash = QString::fromLatin1(QCryptographicHash::hash(target.toUtf8(), QCryptographicHash::Sha1).toHex().left(6));
            target = QDir(folder).filePath(base + QLatin1Char('-') + hash + QLatin1Char('.') + ext);
        }
        QSaveFile out(target);
        if (!out.open(QIODevice::WriteOnly) || out.write(data) != data.size() || !out.commit()) {
            Q_EMIT notice(tr("Could not save the downloaded subtitle."));
            return;
        }
        addSubtitleFile(target);
    });
}

void Player::setAudioDelay(double seconds)
{
    seconds = std::clamp(std::round(seconds * 100.0) / 100.0, -10.0, 10.0);
    if (seconds == m_audioDelay) {
        return;
    }
    m_audioDelay = seconds;
    setMpv("audio-delay", seconds);
    Q_EMIT delayChanged();
}

void Player::setSubtitleDelay(double seconds)
{
    seconds = std::clamp(std::round(seconds * 100.0) / 100.0, -10.0, 10.0);
    if (seconds == m_subtitleDelay) {
        return;
    }
    m_subtitleDelay = seconds;
    setMpv("sub-delay", seconds);
    Q_EMIT delayChanged();
}

void Player::setLoopFile(bool on)
{
    if (on == m_loopFile) {
        return;
    }
    m_loopFile = on;
    setMpv("loop-file", on ? QStringLiteral("inf") : QStringLiteral("no"));
    Q_EMIT loopChanged();
}

void Player::setLoopPlaylist(bool on)
{
    if (on == m_loopPlaylist) {
        return;
    }
    m_loopPlaylist = on;
    Q_EMIT loopChanged();
    Q_EMIT folderVideosChanged();
}

void Player::ensureQueue()
{
    if (m_queued) {
        return;
    }
    m_queue = playlistPaths();
    m_queued = !m_queue.isEmpty();
}

void Player::setShuffle(bool on)
{
    if (on == m_shuffle) {
        return;
    }
    m_shuffle = on;
    if (on) {
        ensureQueue();
        QStringList rest = m_queue;
        rest.removeAll(m_path);
        for (qsizetype i = rest.size() - 1; i > 0; --i) {
            const qsizetype j = QRandomGenerator::global()->bounded(int(i + 1));
            rest.swapItemsAt(i, j);
        }
        if (!m_path.isEmpty() && m_queue.contains(m_path)) {
            m_queue = QStringList{m_path} + rest;
        } else {
            m_queue = rest;
        }
        m_queued = !m_queue.isEmpty();
    }
    Q_EMIT shuffleChanged();
    readFolder();
    Q_EMIT playlistChanged();
}

QVariantList Player::playlist() const
{
    QVariantList items;
    const QStringList paths = playlistPaths();
    for (qsizetype i = 0; i < paths.size(); ++i) {
        const QString &path = paths.at(i);
        QString title;
        QString fileName;
        if (path.contains(QLatin1String("://")) && !QUrl(path).isLocalFile()) {
            title = QFileInfo(QUrl(path).path()).completeBaseName();
            if (title.isEmpty()) {
                title = QUrl(path).host();
            }
            fileName = title;
        } else {
            const QFileInfo info(path);
            title = info.completeBaseName();
            fileName = info.fileName();
        }
        items.append(QVariantMap{
            {QStringLiteral("path"), path},
            {QStringLiteral("title"), title.isEmpty() ? fileName : title},
            {QStringLiteral("fileName"), fileName},
            {QStringLiteral("current"), path == m_path},
            {QStringLiteral("index"), int(i)},
        });
    }
    return items;
}

double Player::totalDuration() const
{
    // QML adds the known durations from Thumbnails; this is the current
    // file's duration as a base when only one item is listed.
    return playlistPaths().size() == 1 ? m_duration : 0.0;
}

void Player::playIndex(int index)
{
    const QStringList paths = playlistPaths();
    if (index >= 0 && index < paths.size()) {
        open(paths.at(index));
    }
}

void Player::appendFiles(const QStringList &pathsOrUrls)
{
    if (pathsOrUrls.isEmpty()) {
        return;
    }
    QStringList incoming;
    for (const QString &item : pathsOrUrls) {
        const QUrl url(item);
        if (item.contains(QLatin1String("://")) && !url.isLocalFile()) {
            incoming.append(item);
            continue;
        }
        const QFileInfo info(url.isLocalFile() ? url.toLocalFile() : item);
        if (info.isDir()) {
            incoming.append(Library::instance()->videosIn(info.absoluteFilePath()));
        } else if (info.isFile()) {
            incoming.append(info.absoluteFilePath());
        }
    }
    if (incoming.isEmpty()) {
        return;
    }
    ensureQueue();
    for (const QString &file : std::as_const(incoming)) {
        if (!m_queue.contains(file)) {
            m_queue.append(file);
        }
    }
    if (m_path.isEmpty()) {
        open(m_queue.first());
    } else {
        readFolder();
    }
    Q_EMIT playlistChanged();
}

void Player::removeIndex(int index)
{
    const QStringList paths = playlistPaths();
    if (index < 0 || index >= paths.size()) {
        return;
    }
    if (paths.size() <= 1) {
        return;
    }
    const QString removed = paths.at(index);
    const bool removingCurrent = removed == m_path;
    if (removingCurrent) {
        rememberPosition();
    }
    QStringList next = paths;
    next.removeAt(index);
    m_queue = next;
    m_queued = true;
    if (removingCurrent) {
        const int target = std::min(index, int(next.size()) - 1);
        open(next.at(target));
    }
    readFolder();
    Q_EMIT playlistChanged();
}

void Player::clearPlaylist()
{
    if (m_path.isEmpty()) {
        return;
    }
    m_queue = {m_path};
    m_queued = true;
    readFolder();
    Q_EMIT playlistChanged();
}

void Player::setOption(const QString &name, const QVariant &value)
{
    if (name.isEmpty()) {
        return;
    }
    const QByteArray key = name.toUtf8();
    setMpv(key.constData(), value);
}

void Player::applyEqualizer(const QVariantList &gains)
{
    if (!Prefs::instance()->settings().value(QStringLiteral("pluginEqualizer"), true).toBool()) {
        command({QStringLiteral("af"), QStringLiteral("set"), QString()});
        return;
    }
    static const double bands[] = {31.0, 62.0, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0, 16000.0};
    bool flat = true;
    QStringList filters;
    for (qsizetype i = 0; i < 10; ++i) {
        const double gain = i < gains.size() ? gains.at(i).toDouble() : 0.0;
        if (std::abs(gain) > 0.01) {
            flat = false;
        }
        const qsizetype index = i < 10 ? i : 0;
        if (std::abs(gain) > 0.01) {
            filters.append(QStringLiteral("equalizer=f=%1:t=q:w=1.0:g=%2").arg(bands[index]).arg(gain, 0, 'f', 1));
        }
    }
    if (flat) {
        command({QStringLiteral("af"), QStringLiteral("set"), QString()});
    } else {
        command({QStringLiteral("af"), QStringLiteral("set"), QStringLiteral("lavfi=[%1]").arg(filters.join(QLatin1Char(',')))});
    }
}

void Player::setEqualizer(const QVariantList &gains)
{
    applyEqualizer(gains);
}

QString Player::mpvProperty(const QString &name) const
{
    if (!m_mpv || name.isEmpty()) {
        return {};
    }
    char *value = mpv_get_property_string(m_mpv, name.toUtf8().constData());
    const QString result = value ? QString::fromUtf8(value) : QString();
    mpv_free(value);
    return result;
}

void Player::applyPreferences()
{
    const QVariantMap p = Prefs::instance()->settings();

    // Only run when a preference that maps to libmpv actually changed. Most
    // settings (theme, sidebar width, panel state, ...) are pure QML and used
    // to trigger ~30 asynchronous mpv property writes for nothing.
    static const char *const mpvKeys[] = {
        "hardwareDecoding", "iccProfile", "deinterlace", "brightness", "contrast", "saturation", "gamma", "hue",
        "subFont", "subFontSize", "subColor", "subBorderStyle", "subBorderSize", "subBorderColor", "subShadowOffset",
        "subShadowColor", "subAlignX", "subVerticalPosition", "subMarginX", "subMarginY", "subLanguage",
        "autoLoadSubtitles", "pluginLocalSubtitles", "videoThreads", "extraOptions", "eqGains", "pluginEqualizer",
    };
    QVariantMap inputs;
    for (const char *key : mpvKeys) {
        const QString name = QString::fromLatin1(key);
        inputs.insert(name, p.value(name));
    }
    if (inputs == m_lastMpvInputs) {
        return;
    }
    m_lastMpvInputs = inputs;

    // Extra mpv options, one `name=value` per line. The value each option
    // had before is remembered, so removing a line restores it.
    const QString extra = p.value(QStringLiteral("extraOptions")).toString();
    QList<QPair<QString, QString>> extraPairs;
    {
        const QStringList lines = extra.split(QLatin1Char('\n'));
        for (const QString &raw : lines) {
            const QString line = raw.trimmed();
            if (line.isEmpty() || line.startsWith(QLatin1Char('#'))) {
                continue;
            }
            const qsizetype eq = line.indexOf(QLatin1Char('='));
            if (eq <= 0) {
                continue;
            }
            extraPairs.append({line.left(eq).trimmed(), line.mid(eq + 1).trimmed()});
        }
    }
    if (extra != m_lastExtraOptions) {
        m_lastExtraOptions = extra;
        QStringList newKeys;
        for (const auto &pair : std::as_const(extraPairs)) {
            newKeys.append(pair.first);
        }
        const QStringList savedKeys = m_extraSaved.keys();
        for (const QString &oldKey : savedKeys) {
            if (newKeys.contains(oldKey)) {
                continue;
            }
            const QString previous = m_extraSaved.take(oldKey);
            if (!previous.isEmpty()) {
                setOption(oldKey, previous);
            }
        }
    }

    const QString hw = p.value(QStringLiteral("hardwareDecoding"), QStringLiteral("auto")).toString();
    if (hw == QLatin1String("disabled")) {
        setOption(QStringLiteral("hwdec"), QStringLiteral("no"));
    } else if (hw == QLatin1String("copy")) {
        setOption(QStringLiteral("hwdec"), QStringLiteral("auto-copy"));
    } else {
        setOption(QStringLiteral("hwdec"), QStringLiteral("auto-safe"));
    }
    setOption(QStringLiteral("icc-profile-auto"), p.value(QStringLiteral("iccProfile"), true).toBool());
    setOption(QStringLiteral("deinterlace"), p.value(QStringLiteral("deinterlace"), false).toBool());
    setOption(QStringLiteral("brightness"), p.value(QStringLiteral("brightness"), 0).toInt());
    setOption(QStringLiteral("contrast"), p.value(QStringLiteral("contrast"), 0).toInt());
    setOption(QStringLiteral("saturation"), p.value(QStringLiteral("saturation"), 0).toInt());
    setOption(QStringLiteral("gamma"), p.value(QStringLiteral("gamma"), 0).toInt());
    setOption(QStringLiteral("hue"), p.value(QStringLiteral("hue"), 0).toInt());

    setOption(QStringLiteral("sub-font"), p.value(QStringLiteral("subFont"), QStringLiteral("Inter")).toString());
    setOption(QStringLiteral("sub-font-size"), p.value(QStringLiteral("subFontSize"), 55).toInt());
    const QString subColor = p.value(QStringLiteral("subColor"), QStringLiteral("#ffffff")).toString();
    setOption(QStringLiteral("sub-color"), subColor);
    const int borderStyle = p.value(QStringLiteral("subBorderStyle"), 1).toInt();
    const int borderSize = p.value(QStringLiteral("subBorderSize"), 3).toInt();
    const QString borderColor = p.value(QStringLiteral("subBorderColor"), QStringLiteral("#000000")).toString();
    const int shadowOffset = p.value(QStringLiteral("subShadowOffset"), 0).toInt();
    const QString shadowColor = p.value(QStringLiteral("subShadowColor"), QStringLiteral("#000000")).toString();
    if (borderStyle == 2) {
        setOption(QStringLiteral("sub-border-size"), 0);
        setOption(QStringLiteral("sub-shadow-offset"), 0);
        setOption(QStringLiteral("sub-back-color"), borderColor);
        setOption(QStringLiteral("sub-border-color"), borderColor);
    } else if (borderStyle == 1) {
        setOption(QStringLiteral("sub-border-size"), borderSize);
        setOption(QStringLiteral("sub-border-color"), borderColor);
        setOption(QStringLiteral("sub-shadow-offset"), shadowOffset);
        // libmpv aliases sub-shadow-color to sub-back-color; do not reset
        // sub-back-color afterwards or the shadow loses its colour.
        setOption(QStringLiteral("sub-shadow-color"), shadowColor);
    } else {
        setOption(QStringLiteral("sub-border-size"), 0);
        setOption(QStringLiteral("sub-shadow-offset"), 0);
        setOption(QStringLiteral("sub-back-color"), QStringLiteral("#00000000"));
    }
    setOption(QStringLiteral("sub-align-x"), p.value(QStringLiteral("subAlignX"), QStringLiteral("center")).toString());
    setOption(QStringLiteral("sub-pos"), p.value(QStringLiteral("subVerticalPosition"), 100).toInt());
    setOption(QStringLiteral("sub-margin-x"), p.value(QStringLiteral("subMarginX"), 25).toInt());
    setOption(QStringLiteral("sub-margin-y"), p.value(QStringLiteral("subMarginY"), 22).toInt());
    const QString subLang = p.value(QStringLiteral("subLanguage"), QStringLiteral("eng")).toString().trimmed();
    setOption(QStringLiteral("slang"), subLang.isEmpty() ? QStringLiteral("auto") : subLang);
    const bool autoSubs = p.value(QStringLiteral("autoLoadSubtitles"), true).toBool() && p.value(QStringLiteral("pluginLocalSubtitles"), true).toBool();
    setOption(QStringLiteral("sub-auto"), autoSubs ? QStringLiteral("fuzzy") : QStringLiteral("no"));
    // 0 means automatic, as in IINA's "Default: 0 (Auto)".
    const int threads = p.value(QStringLiteral("videoThreads"), 0).toInt();
    setOption(QStringLiteral("vd-lavc-threads"), QString::number(std::max(0, threads)));

    // Apply the extra mpv options after the standard ones so they can
    // override them. The first time a key is applied, remember its value.
    for (const auto &pair : std::as_const(extraPairs)) {
        if (!m_extraSaved.contains(pair.first)) {
            const QString current = mpvProperty(pair.first);
            if (!current.isEmpty()) {
                m_extraSaved.insert(pair.first, current);
            }
        }
        setOption(pair.first, pair.second);
    }

    applyEqualizer(p.value(QStringLiteral("eqGains")).toList());
}

void Player::setMpv(const char *name, const QVariant &value)
{
    std::list<QByteArray> store;
    mpv_node node;
    toNode(value, &node, store);
    mpv_set_property_async(m_mpv, 0, name, MPV_FORMAT_NODE, &node);
}

void Player::command(const QVariantList &arguments)
{
    std::list<QByteArray> store;
    QList<mpv_node> values(arguments.size());
    for (qsizetype i = 0; i < arguments.size(); ++i) {
        toNode(arguments.at(i), &values[i], store);
    }
    mpv_node_list list;
    list.num = int(values.size());
    list.values = values.data();
    list.keys = nullptr;
    mpv_node node;
    node.format = MPV_FORMAT_NODE_ARRAY;
    node.u.list = &list;
    mpv_command_node_async(m_mpv, 0, &node);
}
