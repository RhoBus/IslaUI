#include "modulewindow.h"

#include <KCModule>
#include <KCModuleLoader>
#include <KWindowEffects>

#include <QApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QHBoxLayout>
#include <QHash>
#include <QIcon>
#include <QLabel>
#include <QMouseEvent>
#include <QPainter>
#include <QPainterPath>
#include <QPointer>
#include <QPushButton>
#include <QScreen>
#include <QVBoxLayout>
#include <QWindow>

namespace {
constexpr int kTitleH = 52;     // alto de la barra de título propia
constexpr int kGrip = 6;        // borde para redimensionar
constexpr int kDot = 13;        // diámetro de los botones circulares

QHash<QString, QPointer<ModuleWindow>> &windows()
{
    static QHash<QString, QPointer<ModuleWindow>> h;
    return h;
}

const char *kStyle = R"(
QPushButton#cristal { border: 1px solid rgba(127,127,127,0.35); border-radius: 9px; padding: 6px 16px;
                      background: rgba(127,127,127,0.16); color: palette(window-text); }
QPushButton#cristal:hover { background: rgba(127,127,127,0.26); }
QPushButton#cristal:disabled { color: rgba(127,127,127,0.65); }
QPushButton#primary { border: none; border-radius: 9px; padding: 6px 18px;
                      background: palette(highlight); color: palette(highlighted-text); }
QPushButton#primary:disabled { background: rgba(127,127,127,0.22); color: rgba(127,127,127,0.8); }
)";
} // namespace

// ------------------------------------------------------------------ creación
void ModuleWindow::open(const QString &key, const KPluginMetaData &md, const QVariantList &args,
                        const QString &title, const QString &icon, const QString &effectId)
{
    if (auto w = windows().value(key)) {
        w->showNormal();
        w->raise();
        w->activateWindow();
        return;
    }
    auto *w = new ModuleWindow(key, title, icon);
    KCModule *m = md.isValid() ? KCModuleLoader::loadModule(md, w->m_body, args) : nullptr;
    if (m)
        w->setModule(m, effectId);
    else
        w->setMessage(QStringLiteral("No se pudo cargar este módulo de configuración."));
    windows().insert(key, w);
    w->show();
}

void ModuleWindow::message(const QString &key, const QString &title, const QString &icon, const QString &text)
{
    if (auto w = windows().value(key)) {
        w->raise();
        w->activateWindow();
        return;
    }
    auto *w = new ModuleWindow(key, title, icon);
    w->setMessage(text);
    w->resize(460, 260);
    windows().insert(key, w);
    w->show();
}

ModuleWindow::ModuleWindow(const QString &key, const QString &title, const QString &icon)
    : m_key(key)
{
    setWindowFlag(Qt::FramelessWindowHint);
    setAttribute(Qt::WA_TranslucentBackground);
    setAttribute(Qt::WA_DeleteOnClose);
    setMouseTracking(true);
    qApp->installEventFilter(this);   // para soltar la flecha de redimensionar (ver eventFilter)
    setWindowTitle(title);
    setWindowIcon(QIcon(QStringLiteral(":/cristal-icons/%1.svg").arg(icon)));
    setMinimumSize(440, 300);
    setStyleSheet(QString::fromLatin1(kStyle));

    auto *root = new QVBoxLayout(this);
    root->setContentsMargins(22, kTitleH + 4, 22, 18);
    root->setSpacing(14);

    // Cabecera de contenido: icono propio + título
    auto *head = new QHBoxLayout;
    head->setSpacing(12);
    auto *ic = new QLabel;
    ic->setPixmap(QIcon(QStringLiteral(":/cristal-icons/%1.svg").arg(icon)).pixmap(QSize(40, 40)));
    head->addWidget(ic);
    auto *t = new QLabel(title);
    QFont f = t->font();
    f.setPointSizeF(f.pointSizeF() * 1.35);
    f.setBold(true);
    t->setFont(f);
    t->setWordWrap(true);
    head->addWidget(t, 1);
    root->addLayout(head);

    m_body = new QWidget;
    m_body->setAutoFillBackground(false);
    auto *bl = new QVBoxLayout(m_body);
    bl->setContentsMargins(0, 0, 0, 0);
    root->addWidget(m_body, 1);
}

void ModuleWindow::setModule(KCModule *m, const QString &effectId)
{
    m_module = m;
    m_effectId = effectId;
    QWidget *w = m->widget();
    w->setAutoFillBackground(false);
    m_body->layout()->addWidget(w);
    addButtons(true);
    connect(m, &KCModule::needsSaveChanged, this, &ModuleWindow::updateButtons);
    connect(m, &KCModule::representsDefaultsChanged, this, &ModuleWindow::updateButtons);
    m->load();
    updateButtons();
    const QSize hint = w->sizeHint();
    QSize s(qBound(520, hint.width() + 60, 1100), qBound(360, hint.height() + kTitleH + 150, 860));
    if (QScreen *sc = screen())
        s = s.boundedTo(sc->availableSize() * 0.9);
    resize(s);
}

void ModuleWindow::setMessage(const QString &text)
{
    auto *l = new QLabel(text);
    l->setWordWrap(true);
    l->setAlignment(Qt::AlignCenter);
    l->setEnabled(false);
    m_body->layout()->addWidget(l);
    addButtons(false);
}

void ModuleWindow::addButtons(bool hasModule)
{
    auto *row = new QHBoxLayout;
    if (hasModule) {
        m_defaults = new QPushButton(QStringLiteral("Predeterminados"));
        m_defaults->setObjectName(QStringLiteral("cristal"));
        row->addWidget(m_defaults);
        connect(m_defaults, &QPushButton::clicked, this, [this] { m_module->defaults(); updateButtons(); });
    }
    row->addStretch(1);
    // Módulos que aplican al instante (sin botón Aplicar) solo llevan "Cerrar".
    const bool instant = !hasModule || !(m_module->buttons() & KCModule::Apply);
    if (instant) {
        m_ok = new QPushButton(QStringLiteral("Cerrar"));
        m_ok->setObjectName(QStringLiteral("primary"));
        connect(m_ok, &QPushButton::clicked, this, &QWidget::close);
        if (m_defaults)
            m_defaults->setVisible(m_module->buttons() & KCModule::Default);
    } else {
        m_cancel = new QPushButton(QStringLiteral("Cancelar"));
        m_apply = new QPushButton(QStringLiteral("Aplicar"));
        m_ok = new QPushButton(QStringLiteral("Aceptar"));
        m_cancel->setObjectName(QStringLiteral("cristal"));
        m_apply->setObjectName(QStringLiteral("cristal"));
        m_ok->setObjectName(QStringLiteral("primary"));
        row->addWidget(m_cancel);
        row->addWidget(m_apply);
        auto save = [this] {
            m_module->save();
            if (!m_effectId.isEmpty()) {
                auto msg = QDBusMessage::createMethodCall(QStringLiteral("org.kde.KWin"), QStringLiteral("/Effects"),
                                                          QStringLiteral("org.kde.kwin.Effects"),
                                                          QStringLiteral("reconfigureEffect"));
                msg << m_effectId;
                QDBusConnection::sessionBus().asyncCall(msg);
            }
            updateButtons();
        };
        connect(m_cancel, &QPushButton::clicked, this, &QWidget::close);
        connect(m_apply, &QPushButton::clicked, this, save);
        connect(m_ok, &QPushButton::clicked, this, [this, save] { if (m_module->needsSave()) save(); close(); });
    }
    m_ok->setDefault(true);
    row->addWidget(m_ok);
    static_cast<QVBoxLayout *>(layout())->addLayout(row);
}

void ModuleWindow::updateButtons()
{
    if (!m_module)
        return;
    if (m_apply)
        m_apply->setEnabled(m_module->needsSave());
    if (m_defaults)
        m_defaults->setEnabled(!m_module->representsDefaults());
}

// ------------------------------------------------------------------ dibujo
QRect ModuleWindow::lightRect(int i) const
{
    return QRect(18 + i * (kDot + 8), (kTitleH - kDot) / 2, kDot, kDot);
}

void ModuleWindow::paintEvent(QPaintEvent *)
{
    QPainter p(this);
    p.setRenderHint(QPainter::Antialiasing);
    const QPalette pal = palette();
    const bool dark = pal.color(QPalette::Window).lightnessF() < 0.5;
    const QRectF r = QRectF(rect()).adjusted(0.5, 0.5, -0.5, -0.5);
    QPainterPath shape;
    shape.addRoundedRect(r, radius(), radius());

    // vidrio
    QColor bg = pal.color(QPalette::Window);
    bg.setAlphaF(0.72);
    p.fillPath(shape, bg);
    // borde exterior + reflejo superior
    p.setPen(QPen(dark ? QColor(255, 255, 255, 34) : QColor(0, 0, 0, 40), 1));
    p.drawPath(shape);
    if (!maximized()) {
        QPainterPath inner;
        inner.addRoundedRect(r.adjusted(1, 1, -1, -1), radius() - 1, radius() - 1);
        p.setPen(QPen(dark ? QColor(255, 255, 255, 16) : QColor(255, 255, 255, 120), 1));
        p.drawPath(inner);
    }
    // línea sobre los botones inferiores
    QColor line = pal.color(QPalette::WindowText);
    line.setAlphaF(0.10);
    p.setPen(line);
    p.drawLine(QPointF(22, height() - 66.5), QPointF(width() - 22, height() - 66.5));

    // título centrado en la barra
    QFont tf = font();
    tf.setBold(true);
    p.setFont(tf);
    p.setPen(pal.color(QPalette::WindowText));
    p.drawText(QRect(90, 0, width() - 180, kTitleH), Qt::AlignCenter,
               p.fontMetrics().elidedText(windowTitle(), Qt::ElideRight, width() - 180));

    // botones circulares: cerrar, minimizar, maximizar
    static const QColor fill[] = {QColor(0xff, 0x5f, 0x57), QColor(0xfe, 0xbc, 0x2e), QColor(0x28, 0xc8, 0x40)};
    static const QColor rim[] = {QColor(0xe0, 0x44, 0x3e), QColor(0xde, 0xa1, 0x23), QColor(0x1a, 0xab, 0x29)};
    const bool on = isActiveWindow() || m_hoverLights;
    for (int i = 0; i < 3; ++i) {
        const QRectF d = lightRect(i);
        p.setPen(on ? QPen(rim[i], 0.6) : Qt::NoPen);
        p.setBrush(on ? fill[i] : (dark ? QColor(255, 255, 255, 46) : QColor(0, 0, 0, 40)));
        p.drawEllipse(d);
        if (!m_hoverLights)
            continue;
        p.setPen(QPen(QColor(0, 0, 0, 140), 1.2, Qt::SolidLine, Qt::RoundCap));
        const QPointF c = d.center();
        if (i == 0) {
            p.drawLine(c + QPointF(-2.6, -2.6), c + QPointF(2.6, 2.6));
            p.drawLine(c + QPointF(2.6, -2.6), c + QPointF(-2.6, 2.6));
        } else if (i == 1) {
            p.drawLine(c + QPointF(-3, 0), c + QPointF(3, 0));
        } else {
            p.setPen(Qt::NoPen);
            p.setBrush(QColor(0, 0, 0, 140));
            p.drawPolygon(QPolygonF{c + QPointF(-3.2, 0.2), c + QPointF(-3.2, -3.2), c + QPointF(0.2, -3.2)});
            p.drawPolygon(QPolygonF{c + QPointF(3.2, -0.2), c + QPointF(3.2, 3.2), c + QPointF(-0.2, 3.2)});
        }
    }
}

void ModuleWindow::updateBlur()
{
    QWindow *wh = windowHandle();
    if (!wh)
        return;
    // 1 px por dentro del borde para evitar franjas con escalas fraccionarias
    const QRect r = rect().adjusted(1, 1, -1, -1);
    QPainterPath path;
    path.addRoundedRect(QRectF(r), qMax(0, radius() - 1), qMax(0, radius() - 1));
    const QRegion region = QRegion(path.toFillPolygon().toPolygon()).intersected(r);
    KWindowEffects::enableBlurBehind(wh, true, region);
    KWindowEffects::enableBackgroundContrast(wh, true, 1.0, 1.0, 1.6, region);
    // la zona nueva no se aplica hasta que la ventana vuelve a dibujarse
    update();
}

void ModuleWindow::showEvent(QShowEvent *e)
{
    QWidget::showEvent(e);
    updateBlur();
}

void ModuleWindow::resizeEvent(QResizeEvent *e)
{
    QWidget::resizeEvent(e);
    updateBlur();
}

void ModuleWindow::changeEvent(QEvent *e)
{
    QWidget::changeEvent(e);
    if (e->type() == QEvent::ActivationChange || e->type() == QEvent::WindowStateChange) {
        updateBlur();
        update();
    }
}

// ------------------------------------------------------------------ ratón
Qt::Edges ModuleWindow::edgesAt(const QPoint &p) const
{
    Qt::Edges e;
    if (maximized())
        return e;
    if (p.x() < kGrip) e |= Qt::LeftEdge;
    if (p.x() > width() - kGrip) e |= Qt::RightEdge;
    if (p.y() < kGrip) e |= Qt::TopEdge;
    if (p.y() > height() - kGrip) e |= Qt::BottomEdge;
    return e;
}

void ModuleWindow::mousePressEvent(QMouseEvent *e)
{
    if (e->button() != Qt::LeftButton)
        return;
    const QPoint p = e->position().toPoint();
    for (int i = 0; i < 3; ++i) {
        if (lightRect(i).adjusted(-3, -3, 3, 3).contains(p)) {
            if (i == 0) close();
            else if (i == 1) showMinimized();
            else maximized() ? showNormal() : showMaximized();
            return;
        }
    }
    const Qt::Edges edges = edgesAt(p);
    if (edges && windowHandle())
        windowHandle()->startSystemResize(edges);
    else if (p.y() < kTitleH && windowHandle())
        windowHandle()->startSystemMove();
}

void ModuleWindow::mouseDoubleClickEvent(QMouseEvent *e)
{
    if (e->position().y() < kTitleH && e->position().x() > 90)
        maximized() ? showNormal() : showMaximized();
}

void ModuleWindow::mouseMoveEvent(QMouseEvent *e)
{
    const QPoint p = e->position().toPoint();
    const Qt::Edges ed = edgesAt(p);
    if ((ed & Qt::LeftEdge && ed & Qt::TopEdge) || (ed & Qt::RightEdge && ed & Qt::BottomEdge))
        setCursor(Qt::SizeFDiagCursor);
    else if ((ed & Qt::RightEdge && ed & Qt::TopEdge) || (ed & Qt::LeftEdge && ed & Qt::BottomEdge))
        setCursor(Qt::SizeBDiagCursor);
    else if (ed & (Qt::LeftEdge | Qt::RightEdge))
        setCursor(Qt::SizeHorCursor);
    else if (ed & (Qt::TopEdge | Qt::BottomEdge))
        setCursor(Qt::SizeVerCursor);
    else
        unsetCursor();

    const bool hover = QRect(12, 0, 3 * (kDot + 8) + 10, kTitleH).contains(p);
    if (hover != bool(m_hoverLights)) {
        m_hoverLights = hover;
        update(QRect(0, 0, 100, kTitleH));
    }
}

// al pasar del borde a un control, la ventana deja de recibir el ratón: la flecha no debe quedarse
bool ModuleWindow::eventFilter(QObject *o, QEvent *e)
{
    if (e->type() == QEvent::Enter && o != this && o->isWidgetType()
        && static_cast<QWidget *>(o)->window() == this && testAttribute(Qt::WA_SetCursor))
        unsetCursor();
    return QWidget::eventFilter(o, e);
}

void ModuleWindow::leaveEvent(QEvent *e)
{
    QWidget::leaveEvent(e);
    unsetCursor();
    if (m_hoverLights) {
        m_hoverLights = false;
        update(QRect(0, 0, 100, kTitleH));
    }
}
