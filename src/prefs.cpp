#include "prefs.h"
#include "appsettings.h"

#include <QCoreApplication>
#include <QGuiApplication>
#include <QStyleHints>

namespace
{
Prefs *s_instance = nullptr;
}

Prefs::Prefs(QObject *parent)
    : QObject(parent)
{
    s_instance = this;

    if (QGuiApplication::styleHints()) {
        m_systemDark = QGuiApplication::styleHints()->colorScheme() != Qt::ColorScheme::Light;
        connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged, this, [this](Qt::ColorScheme scheme) {
            const bool dark = scheme != Qt::ColorScheme::Light;
            if (dark != m_systemDark) {
                m_systemDark = dark;
                Q_EMIT systemDarkChanged();
            }
        });
    }

    QSettings &store = appSettings();
    const QVariantMap defs = defaults();
    for (auto it = defs.cbegin(); it != defs.cend(); ++it) {
        const QString key = QStringLiteral("Prefs/") + it.key();
        QVariant value = store.contains(key) ? store.value(key) : it.value();
        // Coerce the stored value to the default's type: INI files (and
        // hand-edited configs) can hold "false" or "7" as strings.
        switch (it.value().typeId()) {
        case QMetaType::Bool:
            value = value.toBool();
            break;
        case QMetaType::Int:
            value = value.toInt();
            break;
        case QMetaType::Double:
            value = value.toDouble();
            break;
        case QMetaType::QStringList:
            value = value.toStringList();
            break;
        case QMetaType::QVariantList:
            value = value.toList();
            break;
        case QMetaType::QString:
            value = value.toString();
            break;
        default:
            break;
        }
        m_settings.insert(it.key(), value);
    }
    Q_EMIT settingsChanged();
}

Prefs *Prefs::instance()
{
    if (!s_instance) {
        new Prefs(QCoreApplication::instance());
    }
    return s_instance;
}

Prefs *Prefs::create(QQmlEngine *, QJSEngine *)
{
    Prefs *prefs = instance();
    QQmlEngine::setObjectOwnership(prefs, QQmlEngine::CppOwnership);
    return prefs;
}

QVariantMap Prefs::defaults()
{
    QVariantMap d;
    // Appearance / layout (IINA 1.5 Layout sidebar).
    d.insert(QStringLiteral("theme"), QStringLiteral("dark")); // dark | light | auto
    d.insert(QStringLiteral("liquidOsd"), true);
    d.insert(QStringLiteral("liquidOsc"), true);
    d.insert(QStringLiteral("liquidSidebar"), true);
    d.insert(QStringLiteral("compactInterface"), false);
    d.insert(QStringLiteral("edgeToEdge"), true);
    d.insert(QStringLiteral("lockAspectRatio"), false);
    d.insert(QStringLiteral("oscPosition"), QStringLiteral("floating")); // floating | top | bottom
    d.insert(QStringLiteral("settingsSide"), QStringLiteral("right"));
    d.insert(QStringLiteral("playlistSide"), QStringLiteral("left"));
    d.insert(QStringLiteral("pluginsSide"), QStringLiteral("left"));
    d.insert(QStringLiteral("rightSidebarOpen"), true);
    d.insert(QStringLiteral("leftSidebarOpen"), false);
    d.insert(QStringLiteral("rightSidebarTab"), QStringLiteral("layout")); // layout | video | audio | subtitles
    d.insert(QStringLiteral("leftSidebarTab"), QStringLiteral("playlist")); // playlist | chapters | plugins
    d.insert(QStringLiteral("sidebarWidth"), 360);
    d.insert(QStringLiteral("showOsd"), true);

    // General playback.
    d.insert(QStringLiteral("resumePlayback"), true);
    d.insert(QStringLiteral("keepHistory"), true);
    d.insert(QStringLiteral("seekStep"), 5);
    d.insert(QStringLiteral("volumeStep"), 5);

    // Video.
    d.insert(QStringLiteral("hardwareDecoding"), QStringLiteral("auto")); // auto | copy | disabled
    d.insert(QStringLiteral("videoThreads"), 0);
    d.insert(QStringLiteral("iccProfile"), true);
    d.insert(QStringLiteral("deinterlace"), false);
    d.insert(QStringLiteral("brightness"), 0);
    d.insert(QStringLiteral("contrast"), 0);
    d.insert(QStringLiteral("saturation"), 0);
    d.insert(QStringLiteral("gamma"), 0);
    d.insert(QStringLiteral("hue"), 0);
    d.insert(QStringLiteral("screenshotFormat"), QStringLiteral("png"));

    // Audio.
    d.insert(QStringLiteral("eqPreset"), QStringLiteral("Flat"));
    d.insert(QStringLiteral("eqGains"), QVariantList{0, 0, 0, 0, 0, 0, 0, 0, 0, 0});

    // Subtitles.
    d.insert(QStringLiteral("autoLoadSubtitles"), true);
    d.insert(QStringLiteral("subFont"), QStringLiteral("Inter"));
    d.insert(QStringLiteral("subFontSize"), 55);
    d.insert(QStringLiteral("subColor"), QStringLiteral("#ffffff"));
    d.insert(QStringLiteral("subBorderStyle"), 1); // 0 none, 1 outline and shadow, 2 opaque box
    d.insert(QStringLiteral("subBorderSize"), 3);
    d.insert(QStringLiteral("subBorderColor"), QStringLiteral("#000000"));
    d.insert(QStringLiteral("subShadowOffset"), 0);
    d.insert(QStringLiteral("subShadowColor"), QStringLiteral("#000000"));
    d.insert(QStringLiteral("subAlignX"), QStringLiteral("center"));
    d.insert(QStringLiteral("subVerticalPosition"), 100);
    d.insert(QStringLiteral("subMarginX"), 25);
    d.insert(QStringLiteral("subMarginY"), 22);
    d.insert(QStringLiteral("subLanguage"), QStringLiteral("eng"));

    // Controls.
    d.insert(QStringLiteral("singleClick"), QStringLiteral("playPause")); // playPause | toggleControls | none
    d.insert(QStringLiteral("doubleClick"), QStringLiteral("fullscreen")); // fullscreen | playPause | none
    d.insert(QStringLiteral("scrollAction"), QStringLiteral("volume")); // volume | seek | none
    d.insert(QStringLiteral("wheelSeekStep"), 5);

    // Advanced.
    d.insert(QStringLiteral("extraOptions"), QString());
    // Read on the next start: load mpv.conf and scripts from the config folder.
    d.insert(QStringLiteral("useMpvConfig"), false);

    // Plugins / feature switches.
    d.insert(QStringLiteral("pluginOnlineSubtitles"), true);
    d.insert(QStringLiteral("pluginLocalSubtitles"), true);
    d.insert(QStringLiteral("pluginMusicMode"), true);
    d.insert(QStringLiteral("pluginThumbnails"), true);
    d.insert(QStringLiteral("pluginScreenshots"), true);
    d.insert(QStringLiteral("pluginEqualizer"), true);
    return d;
}

void Prefs::setValue(const QString &key, const QVariant &value)
{
    if (m_settings.contains(key) && m_settings.value(key) == value) {
        return;
    }
    if (!m_settings.contains(key) && value == defaultValue(key)) {
        return;
    }
    m_settings.insert(key, value);
    QSettings &store = appSettings();
    store.setValue(QStringLiteral("Prefs/") + key, value);
    store.sync();
    Q_EMIT settingsChanged();
}

void Prefs::reset(const QString &key)
{
    QSettings &store = appSettings();
    if (key.isEmpty()) {
        for (auto it = m_settings.begin(); it != m_settings.end(); ++it) {
            store.remove(QStringLiteral("Prefs/") + it.key());
        }
        m_settings = defaults();
    } else {
        store.remove(QStringLiteral("Prefs/") + key);
        m_settings.insert(key, defaultValue(key));
    }
    store.sync();
    Q_EMIT settingsChanged();
}

QVariant Prefs::defaultValue(const QString &key) const
{
    return defaults().value(key);
}
