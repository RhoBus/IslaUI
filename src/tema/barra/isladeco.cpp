// Decoración "Isla": barra de cristal, semáforo y las cuatro esquinas redondeadas.
#include <QSettings>
#include <QDir>
#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButton>
#include <KDecoration3/DecorationButtonGroup>
#include <KDecoration3/DecorationSettings>
#include <KDecoration3/DecorationShadow>
#include <KPluginFactory>

#include <QFont>
#include <QImage>
#include <QLinearGradient>
#include <QVariant>
#include <QFontMetricsF>
#include <QPainter>
#include <QPainterPath>

namespace Isla
{
static const qreal RADIUS = 14;                  // radio de las esquinas
static const qreal TITLE = 38;                   // alto de la barra
// Misma receta que tus apps: tinte (30,30,32) con la opacidad «glass» de Configuración (62 % si no existe)
static int glassAlpha()
{
    const QSettings s(QDir::homePath() + QStringLiteral("/.config/cristalsettingsrc"), QSettings::IniFormat);
    return qBound(20, s.value(QStringLiteral("glass"), 62).toInt(), 100) * 255 / 100;
}
// Claro u oscuro según el esquema de color elegido en Ajustes de IslaUI
static bool claro()
{
    const QSettings s(QDir::homePath() + QStringLiteral("/.config/kdeglobals"), QSettings::IniFormat);
    return s.value(QStringLiteral("ColorScheme")).toString().contains(QStringLiteral("Claro"));
}
static QColor glass()                                       // el mismo material que las ventanas
{
    return claro() ? QColor(243, 243, 247, glassAlpha()) : QColor(30, 30, 32, glassAlpha());
}

class Decoration : public KDecoration3::Decoration
{
    Q_OBJECT
public:
    explicit Decoration(QObject *parent = nullptr, const QVariantList &args = QVariantList())
        : KDecoration3::Decoration(parent, args)
    {
    }

    bool init() override;
    void paint(QPainter *painter, const QRectF &repaintArea) override;

    KDecoration3::DecorationButtonGroup *left = nullptr;
    KDecoration3::DecorationButtonGroup *right = nullptr;

    bool groupHovered(const KDecoration3::DecorationButton *b) const
    {
        for (auto *g : {left, right}) {
            if (!g)
                continue;
            const auto list = g->buttons();
            bool mine = false, hover = false;
            for (const auto &other : list) {
                mine = mine || other == b;
                hover = hover || other->isHovered();
            }
            if (mine)
                return hover;
        }
        return false;
    }

private:
    bool square() const { return window()->isMaximized(); }
    void layout();
    void shadow();
};

class Button : public KDecoration3::DecorationButton
{
    Q_OBJECT
public:
    Button(KDecoration3::DecorationButtonType type, Decoration *d, QObject *parent)
        : KDecoration3::DecorationButton(type, d, parent)
        , deco(d)
    {
        setGeometry(QRectF(0, 0, 14, 14));
        connect(this, &KDecoration3::DecorationButton::hoveredChanged, d, [d] { d->update(); });
    }

    static KDecoration3::DecorationButton *create(KDecoration3::DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent)
    {
        using T = KDecoration3::DecorationButtonType;
        auto *d = static_cast<Decoration *>(decoration);
        // solo los tres botones de semáforo; los demás que haya configurados no se muestran
        if (type != T::Close && type != T::Minimize && type != T::Maximize)
            return nullptr;
        auto *b = new Button(type, d, parent);
        auto *w = d->window();
        if (type == T::Close) {
            b->setVisible(w->isCloseable());
            connect(w, &KDecoration3::DecoratedWindow::closeableChanged, b, &Button::setVisible);
        } else if (type == T::Minimize) {
            b->setVisible(w->isMinimizeable());
            connect(w, &KDecoration3::DecoratedWindow::minimizeableChanged, b, &Button::setVisible);
        } else {
            b->setVisible(w->isMaximizeable());
            connect(w, &KDecoration3::DecoratedWindow::maximizeableChanged, b, &Button::setVisible);
        }
        return b;
    }

    void paint(QPainter *p, const QRectF &) override
    {
        using T = KDecoration3::DecorationButtonType;
        if (!isVisible())
            return;
        const bool hover = deco->groupHovered(this);
        QColor c = type() == T::Close ? QColor(255, 95, 87) : type() == T::Minimize ? QColor(254, 188, 46) : QColor(40, 200, 64);
        if (!deco->window()->isActive() && !hover)
            c = QColor(92, 92, 98);
        if (isPressed())
            c = c.darker(130);
        const QRectF r = geometry();
        const QPointF m = r.center();
        p->save();
        p->setRenderHint(QPainter::Antialiasing);
        p->setPen(Qt::NoPen);
        p->setBrush(c);
        p->drawEllipse(r);
        if (hover) {
            p->setPen(QPen(QColor(0, 0, 0, 160), 1.5, Qt::SolidLine, Qt::RoundCap));
            const qreal k = 2.6;
            if (type() == T::Close) {
                p->drawLine(m + QPointF(-k, -k), m + QPointF(k, k));
                p->drawLine(m + QPointF(-k, k), m + QPointF(k, -k));
            } else {
                p->drawLine(m + QPointF(-3.2, 0), m + QPointF(3.2, 0));
                if (type() == T::Maximize)
                    p->drawLine(m + QPointF(0, -3.2), m + QPointF(0, 3.2));
            }
        }
        p->restore();
    }

    Decoration *deco;
};

bool Decoration::init()
{
    setOpaque(false);
    left = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Left, this, &Button::create);
    right = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Right, this, &Button::create);

    auto *w = window();
    auto relayout = [this] { layout(); };
    connect(w, &KDecoration3::DecoratedWindow::widthChanged, this, relayout);
    connect(w, &KDecoration3::DecoratedWindow::heightChanged, this, relayout);
    connect(w, &KDecoration3::DecoratedWindow::maximizedChanged, this, [this] {
        layout();
        shadow();
    });
    connect(w, &KDecoration3::DecoratedWindow::activeChanged, this, [this] {
        layout();
        update();
    });
    connect(w, &KDecoration3::DecoratedWindow::captionChanged, this, [this] { update(); });
    // cambiar el lado del semáforo se ve al momento en las ventanas abiertas
    connect(settings().get(), &KDecoration3::DecorationSettings::decorationButtonsLeftChanged, this, relayout, Qt::QueuedConnection);
    connect(settings().get(), &KDecoration3::DecorationSettings::decorationButtonsRightChanged, this, relayout, Qt::QueuedConnection);
    layout();
    shadow();
    return true;
}

void Decoration::layout()
{
    const bool flat = square();
    const qreal r = flat ? 0 : RADIUS;
    const qreal width = window()->width();

    setBorders(QMarginsF(0, TITLE, 0, 0));
    setResizeOnlyBorders(flat ? QMarginsF() : QMarginsF(8, 8, 8, 8));
    setTitleBar(QRectF(0, 0, width, TITLE));
    // KWin recorta las esquinas de abajo del contenido de la aplicación
    setBorderRadius(KDecoration3::BorderRadius(0, 0, r, r));
    // borde fino y parejo alrededor de toda la ventana, dibujado por KWin
    // KWin espera el color ya multiplicado por su opacidad (fallo 513518 de KDE): con 255,255,255 sale blanco intenso
    setBorderOutline(flat ? KDecoration3::BorderOutline()
                          : KDecoration3::BorderOutline(1, QColor(30, 30, 30, 30), KDecoration3::BorderRadius(r)));

    QPainterPath top;
    top.addRoundedRect(QRectF(0, 0, width, TITLE + r), r, r);
    setBlurRegion(QRegion(top.toFillPolygon().toPolygon()).intersected(QRect(0, 0, qRound(width), qRound(TITLE))));

    for (auto *g : {left, right}) {
        g->setSpacing(9);
    }
    left->setPos(QPointF(14, (TITLE - 14) / 2));
    right->setPos(QPointF(width - right->geometry().width() - 14, (TITLE - 14) / 2));
    update();
}

void Decoration::paint(QPainter *p, const QRectF &repaintArea)
{
    const qreal r = square() ? 0 : RADIUS;
    const qreal width = window()->width();
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    p->setClipRect(QRectF(0, 0, width, TITLE), Qt::IntersectClip);
    QPainterPath bar;
    bar.addRoundedRect(QRectF(0, 0, width, TITLE + RADIUS), r, r);
    p->fillPath(bar, glass());
    QFont f = settings()->font();
    f.setWeight(QFont::DemiBold);
    p->setFont(f);
    if (claro())
        p->setPen(window()->isActive() ? QColor(30, 30, 34) : QColor(110, 110, 118));
    else
        p->setPen(window()->isActive() ? QColor(236, 236, 240) : QColor(196, 196, 204));
    const qreal side = 14 + qMax(left->geometry().width(), right->geometry().width()) + 12;
    const QRectF caption(side, 0, qMax(0.0, width - 2 * side), TITLE);
    p->drawText(caption, Qt::AlignCenter | Qt::TextSingleLine, QFontMetricsF(f).elidedText(window()->caption(), Qt::ElideMiddle, caption.width()));
    p->restore();

    left->paint(p, repaintArea);
    right->paint(p, repaintArea);
}

void Decoration::shadow()
{
    if (square()) {
        setShadow(nullptr);
        return;
    }
    static std::shared_ptr<KDecoration3::DecorationShadow> cached;
    if (!cached) {
        const int pad = 40, drop = 8, box = 2 * int(RADIUS) + 1, size = box + 2 * pad;
        QImage img(size, size, QImage::Format_ARGB32_Premultiplied);
        img.fill(Qt::transparent);
        QPainter p(&img);
        p.setRenderHint(QPainter::Antialiasing);
        p.setPen(Qt::NoPen);
        const QRectF window(pad, pad, box, box);
        for (int i = pad - drop; i > 0; --i) {
            p.setBrush(QColor(0, 0, 0, 1 + (pad - drop - i) / 5));
            p.drawRoundedRect(window.translated(0, drop).adjusted(-i, -i, i, i), RADIUS + i, RADIUS + i);
        }
        // nada de sombra debajo de la ventana: se vería a través del cristal
        p.setCompositionMode(QPainter::CompositionMode_DestinationOut);
        p.setBrush(Qt::black);
        p.drawRoundedRect(window, RADIUS, RADIUS);
        p.end();
        cached = std::make_shared<KDecoration3::DecorationShadow>();
        cached->setPadding(QMarginsF(pad, pad, pad, pad));
        cached->setInnerShadowRect(QRectF(size / 2, size / 2, 1, 1));
        cached->setShadow(img);
    }
    setShadow(cached);
}
}

K_PLUGIN_FACTORY_WITH_JSON(IslaDecorationFactory, "isladeco.json", registerPlugin<Isla::Decoration>();)

#include "isladeco.moc"
