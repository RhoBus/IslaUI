// Pide a KWin el desenfoque solo detrás de las piezas de cristal de una ventana.
#include <KWindowEffects>
#include <QPainterPath>
#include <QQmlExtensionPlugin>
#include <QQuickItem>
#include <QQuickWindow>
#include <QRegion>
#include <qqml.h>

class Blur : public QObject
{
    Q_OBJECT
public:
    // cada elemento: [x, y, ancho, alto, radio, recorteX, recorteY, recorteAncho, recorteAlto]
    Q_INVOKABLE void apply(QQuickItem *item, const QVariantList &rects)
    {
        if (!item || !item->window())
            return;
        QRegion region;
        for (const QVariant &v : rects) {
            const QVariantList r = v.toList();
            if (r.size() < 9)
                continue;
            QPainterPath path;
            path.addRoundedRect(QRectF(r[0].toDouble(), r[1].toDouble(), r[2].toDouble(), r[3].toDouble()), r[4].toDouble(), r[4].toDouble());
            const QRect clip = QRectF(r[5].toDouble(), r[6].toDouble(), r[7].toDouble(), r[8].toDouble()).toAlignedRect();
            region += QRegion(path.toFillPolygon().toPolygon()) & clip;
        }
        // una región vacía significaría "toda la ventana", así que en ese caso se desactiva
        KWindowEffects::enableBlurBehind(item->window(), !region.isEmpty(), region);
    }
};

class IslaBlurPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override { qmlRegisterType<Blur>(uri, 1, 0, "Blur"); }
};

#include "plugin.moc"
