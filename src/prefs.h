#pragma once

#include <QObject>
#include <QQmlEngine>
#include <QVariantMap>

// Persistent preferences for Nyshale Videos (QSettings), exposed to QML as a
// singleton with a reactive settings map: read `Prefs.settings["theme"]`,
// write with `Prefs.setValue("theme", "light")`. Defaults match the IINA 1.5
// look (dark theme, Liquid Glass sidebars, floating OSC, right-hand settings
// sidebar).
class Prefs : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantMap settings READ settings NOTIFY settingsChanged)
    Q_PROPERTY(bool systemDark READ systemDark NOTIFY systemDarkChanged)

public:
    explicit Prefs(QObject *parent = nullptr);
    static Prefs *instance();
    static Prefs *create(QQmlEngine *, QJSEngine *);

    QVariantMap settings() const { return m_settings; }
    bool systemDark() const { return m_systemDark; }

    Q_INVOKABLE void setValue(const QString &key, const QVariant &value);
    Q_INVOKABLE void reset(const QString &key = QString());
    Q_INVOKABLE QVariant defaultValue(const QString &key) const;

    static QVariantMap defaults();

Q_SIGNALS:
    void settingsChanged();
    void systemDarkChanged();

private:
    QVariantMap m_settings;
    bool m_systemDark = true;
};
