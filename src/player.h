#pragma once

#include <QElapsedTimer>
#include <QHash>
#include <QObject>
#include <QQmlEngine>
#include <QStringList>
#include <QTimer>
#include <QVariantList>

class QNetworkAccessManager;

struct mpv_handle;
struct mpv_event;

// The one video player of the process, a libmpv core. The picture is drawn
// by VideoOutput through mpv's render API; everything else (the file, the
// place in it, chapters, tracks, speed, volume, colour adjustments, delays,
// the playlist) is read and set here. Positions are remembered as it plays,
// so a video picks up where it was left; the volume, speed and picture shape
// are kept between runs.
class Player : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString path READ path NOTIFY fileChanged)
    Q_PROPERTY(QString title READ title NOTIFY fileChanged)
    Q_PROPERTY(QString fileName READ fileName NOTIFY fileChanged)
    Q_PROPERTY(QString folder READ folder NOTIFY fileChanged)
    // "Videos › Holidays": where the file is, as the overlay names it.
    Q_PROPERTY(QString place READ place NOTIFY fileChanged)
    Q_PROPERTY(bool loaded READ loaded NOTIFY loadedChanged)
    Q_PROPERTY(bool playing READ playing NOTIFY playingChanged)
    Q_PROPERTY(bool ended READ ended NOTIFY playingChanged)
    Q_PROPERTY(double position READ position NOTIFY positionChanged)
    Q_PROPERTY(double duration READ duration NOTIFY durationChanged)
    Q_PROPERTY(int videoWidth READ videoWidth NOTIFY videoSizeChanged)
    Q_PROPERTY(int videoHeight READ videoHeight NOTIFY videoSizeChanged)
    // "1080p", "4K": the short side of the picture.
    Q_PROPERTY(QString quality READ quality NOTIFY videoSizeChanged)
    Q_PROPERTY(bool hasVideo READ hasVideo NOTIFY tracksChanged)
    // [{ title, time, number }], time in seconds.
    Q_PROPERTY(QVariantList chapters READ chapters NOTIFY chaptersChanged)
    Q_PROPERTY(int chapter READ chapter NOTIFY chapterChanged)
    // [{ id, label, selected }]; subtitle id 0 is Off.
    Q_PROPERTY(QVariantList audioTracks READ audioTracks NOTIFY tracksChanged)
    Q_PROPERTY(QVariantList subtitleTracks READ subtitleTracks NOTIFY tracksChanged)
    Q_PROPERTY(int audioTrack READ audioTrack NOTIFY tracksChanged)
    Q_PROPERTY(int subtitleTrack READ subtitleTrack NOTIFY tracksChanged)
    Q_PROPERTY(QString videoCodec READ videoCodec NOTIFY tracksChanged)
    Q_PROPERTY(QString audioCodec READ audioCodec NOTIFY tracksChanged)
    Q_PROPERTY(double speed READ speed WRITE setSpeed NOTIFY speedChanged)
    // 0 to 100.
    Q_PROPERTY(int volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(bool muted READ muted WRITE setMuted NOTIFY mutedChanged)
    // "" for the file's own shape, or "16:9", "4:3", "21:9", "16:10", "5:4".
    Q_PROPERTY(QString aspect READ aspect WRITE setAspect NOTIFY aspectChanged)
    // The videos beside the one playing: its folder's, or the ones opened
    // together (`queued`), which play one after the other.
    Q_PROPERTY(QStringList folderVideos READ folderVideos NOTIFY folderVideosChanged)
    Q_PROPERTY(bool queued READ queued NOTIFY folderVideosChanged)
    Q_PROPERTY(bool canNext READ canNext NOTIFY folderVideosChanged)
    Q_PROPERTY(bool canPrevious READ canPrevious NOTIFY folderVideosChanged)

    // IINA-style additions.
    Q_PROPERTY(QString mediaTitle READ mediaTitle NOTIFY metadataChanged)
    Q_PROPERTY(QString mediaArtist READ mediaArtist NOTIFY metadataChanged)
    Q_PROPERTY(QString mediaAlbum READ mediaAlbum NOTIFY metadataChanged)
    Q_PROPERTY(double fps READ fps NOTIFY fpsChanged)
    // 0, 90, 180 or 270; the picture is turned to match.
    Q_PROPERTY(int rotation READ rotation WRITE setRotation NOTIFY rotationChanged)
    // "", "4:3", "16:9", "16:10" or "21:9": a centre crop of the picture.
    Q_PROPERTY(QString crop READ crop WRITE setCrop NOTIFY cropChanged)
    Q_PROPERTY(int currentFrame READ currentFrame NOTIFY positionChanged)
    Q_PROPERTY(double audioDelay READ audioDelay WRITE setAudioDelay NOTIFY delayChanged)
    Q_PROPERTY(double subtitleDelay READ subtitleDelay WRITE setSubtitleDelay NOTIFY delayChanged)
    Q_PROPERTY(bool loopFile READ loopFile WRITE setLoopFile NOTIFY loopChanged)
    Q_PROPERTY(bool loopPlaylist READ loopPlaylist WRITE setLoopPlaylist NOTIFY loopChanged)
    Q_PROPERTY(bool shuffle READ shuffle WRITE setShuffle NOTIFY shuffleChanged)
    // [{ path, title, fileName, current }], in playing order.
    Q_PROPERTY(QVariantList playlist READ playlist NOTIFY playlistChanged)
    Q_PROPERTY(int playlistIndex READ playlistIndex NOTIFY playlistChanged)
    // The running time of the whole playlist, in seconds (known files only).
    Q_PROPERTY(double totalDuration READ totalDuration NOTIFY playlistChanged)

public:
    // No default constructor: QML would make a second one instead of
    // calling create().
    explicit Player(QObject *parent);
    ~Player() override;
    static Player *instance();
    static Player *create(QQmlEngine *, QJSEngine *);

    mpv_handle *handle() const { return m_mpv; }

    QString path() const { return m_path; }
    QString title() const;
    QString fileName() const;
    QString folder() const;
    QString place() const;
    bool loaded() const { return m_loaded; }
    bool playing() const { return m_loaded && !m_paused && !m_ended; }
    bool ended() const { return m_ended; }
    double position() const { return m_position; }
    double duration() const { return m_duration; }
    int videoWidth() const { return m_videoWidth; }
    int videoHeight() const { return m_videoHeight; }
    QString quality() const;
    bool hasVideo() const { return m_hasVideo; }
    QVariantList chapters() const { return m_chapters; }
    int chapter() const { return m_chapter; }
    QVariantList audioTracks() const { return m_audioTracks; }
    QVariantList subtitleTracks() const { return m_subtitleTracks; }
    int audioTrack() const { return m_audioTrack; }
    int subtitleTrack() const { return m_subtitleTrack; }
    QString videoCodec() const { return m_videoCodec; }
    QString audioCodec() const { return m_audioCodec; }
    double speed() const { return m_speed; }
    void setSpeed(double speed);
    int volume() const { return m_volume; }
    void setVolume(int volume);
    bool muted() const { return m_muted; }
    void setMuted(bool muted);
    QString aspect() const { return m_aspect; }
    void setAspect(const QString &aspect);
    QStringList folderVideos() const { return m_folderVideos; }
    bool queued() const { return m_queued; }
    bool canNext() const;
    bool canPrevious() const;

    QString mediaTitle() const { return m_mediaTitle; }
    QString mediaArtist() const { return m_mediaArtist; }
    QString mediaAlbum() const { return m_mediaAlbum; }
    double fps() const { return m_fps > 0 ? m_fps : 25.0; }
    int rotation() const { return m_rotation; }
    void setRotation(int degrees);
    QString crop() const { return m_crop; }
    void setCrop(const QString &aspect);
    int currentFrame() const;
    double audioDelay() const { return m_audioDelay; }
    void setAudioDelay(double seconds);
    double subtitleDelay() const { return m_subtitleDelay; }
    void setSubtitleDelay(double seconds);
    bool loopFile() const { return m_loopFile; }
    void setLoopFile(bool on);
    bool loopPlaylist() const { return m_loopPlaylist; }
    void setLoopPlaylist(bool on);
    bool shuffle() const { return m_shuffle; }
    void setShuffle(bool on);
    QVariantList playlist() const;
    int playlistIndex() const;
    double totalDuration() const;

    Q_INVOKABLE void open(const QString &pathOrUrl);
    // Several files or folders at once: the first plays and the rest wait
    // in the list.
    Q_INVOKABLE void openFiles(const QStringList &pathsOrUrls);
    Q_INVOKABLE void play();
    Q_INVOKABLE void pause();
    Q_INVOKABLE void playPause();
    Q_INVOKABLE void stop();
    // Leaves the video for the welcome window: its place is noted first,
    // then there is no file at all.
    Q_INVOKABLE void close();
    Q_INVOKABLE void seek(double seconds);
    Q_INVOKABLE void skip(double seconds);
    Q_INVOKABLE void next();
    Q_INVOKABLE void previous();
    Q_INVOKABLE void setAudioTrack(int id);
    Q_INVOKABLE void setSubtitleTrack(int id);
    // C: the next subtitle track, then Off.
    Q_INVOKABLE void cycleSubtitles();
    Q_INVOKABLE void cycleAudioTracks();
    Q_INVOKABLE void stepSpeed(int steps);
    Q_INVOKABLE void stepVolume(int steps);
    // Adds an exact percentage (volumeStep can be any value 1-20).
    Q_INVOKABLE void adjustVolume(int delta);
    // Next / previous subtitle line, as Shift+Left / Shift+Right.
    Q_INVOKABLE void subSeek(int direction);
    // The chapter at a time, for the seek bar's tooltip; "" if none.
    Q_INVOKABLE QString chapterAt(double seconds) const;
    Q_INVOKABLE int chapterIndexAt(double seconds) const;
    // Writes where this video is now, as on a pause.
    Q_INVOKABLE void rememberPosition();

    // IINA-inspired playback tools.
    Q_INVOKABLE void frameStep(int direction);
    Q_INVOKABLE void jumpToFrame(int frame);
    Q_INVOKABLE QString takeScreenshot();
    Q_INVOKABLE void addSubtitleFile(const QString &path);
    Q_INVOKABLE void addAudioFile(const QString &path);
    Q_INVOKABLE QStringList localSubtitles() const;
    Q_INVOKABLE void downloadSubtitle(const QString &url, const QString &fileName);
    // OpenSubtitles REST search (no account needed). Results arrive through
    // onlineSubtitlesFound(): [{ name, language, downloads, release, url, format }].
    Q_INVOKABLE void searchOnlineSubtitles(const QString &query, const QString &language);
    // Generic mpv property setter, used for subtitle styles and other prefs.
    Q_INVOKABLE void setOption(const QString &name, const QVariant &value);
    Q_INVOKABLE void setEqualizer(const QVariantList &gains);
    Q_INVOKABLE void applyPreferences();
    // Reads any libmpv property as a string (used by the UI test state dump).
    Q_INVOKABLE QString mpvProperty(const QString &name) const;

    // Playlist editing (turns the current folder list into a queue when
    // needed, so edits stick for this session).
    Q_INVOKABLE void playIndex(int index);
    Q_INVOKABLE void appendFiles(const QStringList &pathsOrUrls);
    Q_INVOKABLE void removeIndex(int index);
    Q_INVOKABLE void clearPlaylist();

    // From VideoOutput, once mpv has somewhere to draw.
    Q_INVOKABLE void setRenderReady();

    // From mpv's threads: a new frame waits to be drawn, or events wait.
    static void wakeup(void *context);
    static void frameWaiting(void *context);

Q_SIGNALS:
    void fileChanged();
    void loadedChanged();
    void playingChanged();
    void positionChanged();
    void durationChanged();
    void videoSizeChanged();
    void chaptersChanged();
    void chapterChanged();
    void tracksChanged();
    void speedChanged();
    void volumeChanged();
    void mutedChanged();
    void aspectChanged();
    void folderVideosChanged();
    void metadataChanged();
    void fpsChanged();
    void delayChanged();
    void loopChanged();
    void shuffleChanged();
    void playlistChanged();
    void rotationChanged();
    void cropChanged();
    void onlineSubtitlesFound(const QVariantList &results);
    void onlineSubtitlesFailed(const QString &message);
    // A jump, for MPRIS's Seeked; in seconds.
    void seeked(double position);
    // Picked up from a remembered place, in seconds.
    void resumed(double position);
    void failed(const QString &message);
    // A short text for the OSD ("Screenshot saved", "Subtitle downloaded").
    void notice(const QString &text);
    // A new frame is ready for VideoOutput to draw.
    void frameReady();

private Q_SLOTS:
    void processEvents();

private:
    void handleEvent(const mpv_event *event);
    void load();
    void setPositionValue(double position, bool force);
    void readTracks(const QVariant &list);
    void readChapters(const QVariant &list);
    void readMetadata(const QVariant &map);
    void readFolder();
    void setMpv(const char *name, const QVariant &value);
    void command(const QVariantList &arguments);
    void saveSettings();
    QStringList playlistPaths() const;
    void ensureQueue();
    bool isLocalPath() const;
    void applyEqualizer(const QVariantList &gains);
    void applyCrop();

    mpv_handle *m_mpv = nullptr;
    QString m_path;
    bool m_local = true;
    bool m_loaded = false;
    bool m_paused = true;
    bool m_ended = false;
    double m_position = 0;
    double m_duration = 0;
    int m_videoWidth = 0;
    int m_videoHeight = 0;
    bool m_hasVideo = false;
    QVariantList m_chapters;
    int m_chapter = -1;
    QVariantList m_audioTracks;
    QVariantList m_subtitleTracks;
    int m_audioTrack = -1;
    int m_subtitleTrack = 0;
    QString m_videoCodec;
    QString m_audioCodec;
    double m_speed = 1.0;
    int m_volume = 100;
    bool m_muted = false;
    QString m_aspect;
    QStringList m_folderVideos;
    QStringList m_queue;
    bool m_queued = false;
    double m_resumeAt = 0;
    bool m_positionKnown = false;
    bool m_renderReady = false;

    QString m_mediaTitle;
    QString m_mediaArtist;
    QString m_mediaAlbum;
    double m_fps = 0;
    int m_rotation = 0;
    QString m_crop;
    double m_sourceWidth = 0;
    double m_sourceHeight = 0;
    double m_audioDelay = 0;
    double m_subtitleDelay = 0;
    bool m_loopFile = false;
    bool m_loopPlaylist = false;
    bool m_shuffle = false;

    QNetworkAccessManager *m_network = nullptr;
    QString m_lastExtraOptions;
    // Values the extra mpv options overrode, so removing a line restores them.
    QHash<QString, QString> m_extraSaved;
    // Last preference values that affect mpv; unrelated setting changes skip
    // the (async) mpv option round-trip.
    QVariantMap m_lastMpvInputs;

    QElapsedTimer m_positionClock;
    QTimer m_remember;
    QTimer m_settings;
};
