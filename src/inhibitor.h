#pragma once

#include <QObject>

#include <memory>

// Keeps the screen on and the PC awake while a video plays, and lets them
// go again on a pause. The platform implementations use D-Bus on Linux and
// SetThreadExecutionState on Windows.
class Inhibitor : public QObject
{
    Q_OBJECT

public:
    explicit Inhibitor(QObject *parent);
    ~Inhibitor() override;

    void setActive(bool active);

private:
    struct Private;
    std::unique_ptr<Private> d;
};
