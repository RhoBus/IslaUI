// Muestra la pantalla de arranque de IslaUI y se cierra sola
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QTimer>

int main(int argc, char **argv)
{
    QQuickWindow::setDefaultAlphaBuffer(true);
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine motor;
    motor.load(QUrl::fromLocalFile(app.applicationDirPath() + QStringLiteral("/Arranque.qml")));
    if (motor.rootObjects().isEmpty())
        return 1;
    // pase lo que pase, nunca se queda tapando el escritorio
    QTimer::singleShot(9000, &app, &QCoreApplication::quit);
    return app.exec();
}
