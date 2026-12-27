#pragma once
#include <QObject>
#include <QStringList>
#include <QVariant>

// Puente entre la interfaz QML y el sistema: KConfig, D-Bus (KWin, kded,
// ActivityManager…), herramientas de Plasma y lectura de /sys y /proc.
class Backend : public QObject
{
    Q_OBJECT
public:
    explicit Backend(QObject *parent = nullptr);

    // --- KConfig (con KConfig::Notify para que Plasma/KWin/apps se enteren) ---
    Q_INVOKABLE QVariant readConfig(const QString &file, const QStringList &groups, const QString &key, const QVariant &def);
    Q_INVOKABLE void writeConfig(const QString &file, const QStringList &groups, const QString &key, const QVariant &value);
    Q_INVOKABLE void deleteConfig(const QString &file, const QStringList &groups, const QString &key);
    Q_INVOKABLE QStringList configGroups(const QString &file, const QStringList &groups);

    // --- Procesos ---
    Q_INVOKABLE QString run(const QString &program, const QStringList &args, int timeoutMs = 4000, bool cLocale = true);
    Q_INVOKABLE int runAsync(const QString &program, const QStringList &args);
    Q_INVOKABLE bool launch(const QString &program, const QStringList &args);
    Q_INVOKABLE bool hasProgram(const QString &program);
    Q_INVOKABLE void openKcm(const QString &kcm, const QString &title = {}, const QString &icon = {});

    // --- KWin ---
    Q_INVOKABLE void kwinReconfigure();
    Q_INVOKABLE void setEffect(const QString &id, bool enabled);
    Q_INVOKABLE void reconfigureEffect(const QString &id);
    Q_INVOKABLE bool effectEnabled(const QString &id, bool def);
    Q_INVOKABLE QVariantList kwinEffects();
    Q_INVOKABLE QVariantList allModules();
    Q_INVOKABLE QVariantList moduleCategories();
    Q_INVOKABLE bool openEffectConfig(const QString &effectId, const QString &configModule, const QString &title);

    // --- D-Bus genérico (sesión). sig = tipos de los argumentos, p. ej. "us" ---
    Q_INVOKABLE QVariant dbusCall(const QString &service, const QString &path, const QString &iface,
                                  const QString &method, const QVariantList &args = {}, const QString &sig = {});
    Q_INVOKABLE QVariant dbusGet(const QString &service, const QString &path, const QString &iface, const QString &prop);
    Q_INVOKABLE bool dbusSet(const QString &service, const QString &path, const QString &iface, const QString &prop,
                             const QVariant &value, const QString &sig = {});
    Q_INVOKABLE void emitSignal(const QString &path, const QString &iface, const QString &name);
    Q_INVOKABLE void notifyGlobal(int type, int arg);

    // --- Apariencia ---
    Q_INVOKABLE QVariantList lookAndFeels();
    Q_INVOKABLE QVariantList iconThemes();
    Q_INVOKABLE QStringList styles();
    Q_INVOKABLE QStringList fontFamilies(bool fixedOnly = false);
    Q_INVOKABLE QString fontString(const QString &family, double pointSize);
    Q_INVOKABLE QVariantList fontInfo(const QString &fontString);
    Q_INVOKABLE QVariantList wallpapers();
    Q_INVOKABLE QString currentWallpaper();
    Q_INVOKABLE void setLockWallpaper(const QString &path);

    // --- Hardware y sistema ---
    Q_INVOKABLE QVariantMap displays();
    Q_INVOKABLE QVariantList inputDevices();
    Q_INVOKABLE void setInputProp(const QString &sysName, const QString &prop, const QString &cfgKey, const QVariant &value);
    Q_INVOKABLE QVariantMap battery();
    Q_INVOKABLE QVariantList systemInfo();
    Q_INVOKABLE QVariantMap user();

    // --- Aplicaciones ---
    Q_INVOKABLE QVariantList apps(const QStringList &desktopIds);
    Q_INVOKABLE QString desktopExec(const QString &desktopId);
    Q_INVOKABLE QVariantList autostartEntries();
    Q_INVOKABLE void setAutostart(const QString &path, bool enabled);

    // --- Utilidades ---
    Q_INVOKABLE QString readFile(const QString &path);
    Q_INVOKABLE bool fileExists(const QString &path);
    Q_INVOKABLE QString homePath();
    Q_INVOKABLE void copyText(const QString &text);
    Q_INVOKABLE void setBlur(QObject *window, int radius, bool enabled);

Q_SIGNALS:
    void processFinished(int id, int exitCode, const QString &output);

private:
    int m_nextId = 1;
};
