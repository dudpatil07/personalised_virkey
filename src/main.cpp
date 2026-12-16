#include <QGuiApplication>
#include <QImage>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QScreen>
#include <QQuickWindow>
#include <QTimer>
#include <QWindow>

#include <KLocalizedQmlContext>
#include <KLocalizedString>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("floatkeys"));
    app.setOrganizationName(QStringLiteral("KDE"));
    app.setApplicationVersion(QStringLiteral("0.1"));
    KLocalizedString::setApplicationDomain("floatkeys");

    QQmlApplicationEngine engine;
    // Exposes i18n()/i18nc() to QML — without this, every i18n() string
    // in QML silently evaluates to an empty string.
    KLocalization::setupLocalizedContext(&engine);

    // Optional launch options, e.g.:
    //   floatkeys --emoji --width=900 --height=480
    // opens the keyboard straight on the emoji page at that size.
    QString startupPage = QStringLiteral("abc");
    QString startupText;
    QString screenshotPath;
    int startupWidth = 0;
    int startupHeight = 0;
    for (int i = 1; i < argc; ++i) {
        const QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg == QStringLiteral("--emoji")) {
            startupPage = QStringLiteral("emoji");
        } else if (arg == QStringLiteral("--symbols")) {
            startupPage = QStringLiteral("sym");
        } else if (arg.startsWith(QStringLiteral("--width="))) {
            startupWidth = arg.mid(8).toInt();
        } else if (arg.startsWith(QStringLiteral("--height="))) {
            startupHeight = arg.mid(9).toInt();
        } else if (arg.startsWith(QStringLiteral("--demo-text="))) {
            startupText = arg.mid(12);
        } else if (arg.startsWith(QStringLiteral("--screenshot="))) {
            screenshotPath = arg.mid(13);
        }
    }
    engine.rootContext()->setContextProperty(QStringLiteral("startupPage"), startupPage);
    engine.rootContext()->setContextProperty(QStringLiteral("startupText"), startupText);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("FloatKeys"), QStringLiteral("Main"));

    // Place the floating keyboard in the bottom-right corner of the screen,
    // like Gboard's floating mode. The user can then drag it anywhere and
    // resize it from the bottom-right grip (or the window edges).
    if (!engine.rootObjects().isEmpty()) {
        if (auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst())) {
            if (startupWidth > 0 || startupHeight > 0) {
                window->resize(startupWidth > 0 ? startupWidth : window->width(),
                                 startupHeight > 0 ? startupHeight : window->height());
            }
            if (QScreen *screen = QGuiApplication::primaryScreen()) {
                const QRect available = screen->availableGeometry();
                const int margin = 16;
                const int w = window->width() > 0 ? window->width() : 620;
                const int h = window->height() > 0 ? window->height() : 340;
                window->setPosition(available.right() - w - margin,
                                      available.bottom() - h - margin);
            }

            // Screenshot mode (--screenshot=path): grab the window once
            // it has rendered, save it, and exit. Works offscreen, which
            // gives clean README screenshots with no desktop clutter.
            if (!screenshotPath.isEmpty()) {
                auto *win = qobject_cast<QQuickWindow *>(window);
                QTimer::singleShot(1200, &app, [win, screenshotPath]() {
                    const QImage image = win ? win->grabWindow() : QImage();
                    const bool saved = !image.isNull() && image.save(screenshotPath);
                    QCoreApplication::exit(saved ? 0 : 1);
                });
            }
        }
    }

    return app.exec();
}
