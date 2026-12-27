#pragma once
#include <QFile>
#include <QGuiApplication>
#include <QIcon>
#include <QQuickImageProvider>

// image://icon/<nombre> -> icono del tema activo (Brisa por defecto en Plasma)
class IconProvider : public QQuickImageProvider
{
public:
    IconProvider() : QQuickImageProvider(QQuickImageProvider::Pixmap) {}

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requested) override
    {
        // Renderizar a la densidad real de la pantalla (escala 175 %, 200 %…) para
        // que los SVG se vean nítidos; QML los muestra a su tamaño lógico.
        const qreal dpr = qMax<qreal>(2.0, qGuiApp ? qGuiApp->devicePixelRatio() : 1.0);
        const int s = qRound((requested.width() > 0 ? requested.width() : 64) * dpr);
        // Set propio (c-* azulejos, g-* glifos); si no existe, tema del sistema.
        const QString own = QStringLiteral(":/cristal-icons/") + id + QStringLiteral(".svg");
        QIcon icon = QFile::exists(own) ? QIcon(own) : QIcon::fromTheme(id);
        if (icon.isNull())
            icon = QIcon::fromTheme(QStringLiteral("preferences-system"));
        QPixmap pm = icon.pixmap(QSize(s, s));
        if (size)
            *size = pm.size();
        return pm;
    }
};
