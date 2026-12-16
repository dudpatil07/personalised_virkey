#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QScreen>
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
            if (QScreen *screen = QGuiApplication::primaryScreen()) {
                const QRect available = screen->availableGeometry();
                const int margin = 16;
                const int w = window->width() > 0 ? window->width() : 620;
                const int h = window->height() > 0 ? window->height() : 300;
                window->setPosition(available.right() - w - margin,
                                      available.bottom() - h - margin);
            }
        }
    }

    return app.exec();
}
