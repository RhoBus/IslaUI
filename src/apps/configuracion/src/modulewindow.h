#pragma once
#include <KPluginMetaData>
#include <QWidget>

class KCModule;
class QPushButton;
class QLabel;

// Ventana propia de la app para cualquier módulo de configuración de KDE
// (efectos de KWin, módulos QML o de widgets de Plasma). Sin decoración de
// Plasma: barra de título de la app con botones circulares, fondo de vidrio
// con desenfoque de KWin, esquinas redondeadas y botones propios.
class ModuleWindow : public QWidget
{
    Q_OBJECT
public:
    // key: identificador único (una sola ventana por módulo/efecto).
    // effectId: si no está vacío, se pide a KWin recargar ese efecto al guardar.
    static void open(const QString &key, const KPluginMetaData &md, const QVariantList &args,
                     const QString &title, const QString &icon, const QString &effectId = {});
    // Ventana informativa (sin módulo) con el mismo marco.
    static void message(const QString &key, const QString &title, const QString &icon, const QString &text);

protected:
    void paintEvent(QPaintEvent *) override;
    void showEvent(QShowEvent *) override;
    void resizeEvent(QResizeEvent *) override;
    void mousePressEvent(QMouseEvent *) override;
    void mouseMoveEvent(QMouseEvent *) override;
    void mouseDoubleClickEvent(QMouseEvent *) override;
    void leaveEvent(QEvent *) override;
    bool eventFilter(QObject *, QEvent *) override;
    void changeEvent(QEvent *) override;

private:
    ModuleWindow(const QString &key, const QString &title, const QString &icon);
    void setModule(KCModule *m, const QString &effectId);
    void setMessage(const QString &text);
    void addButtons(bool hasModule);
    void updateButtons();
    void updateBlur();
    Qt::Edges edgesAt(const QPoint &p) const;
    QRect lightRect(int i) const;
    bool maximized() const { return isMaximized() || isFullScreen(); }
    int radius() const { return maximized() ? 0 : 16; }

    QString m_key;
    QString m_effectId;
    KCModule *m_module = nullptr;
    QWidget *m_body = nullptr;
    QPushButton *m_defaults = nullptr;
    QPushButton *m_cancel = nullptr;
    QPushButton *m_apply = nullptr;
    QPushButton *m_ok = nullptr;
    int m_hoverLights = false;
};
