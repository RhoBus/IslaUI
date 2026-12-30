#include "backend.h"
#include "modulewindow.h"

#include <KConfig>
#include <KConfigGroup>
#include <KPluginMetaData>
#include <KWindowEffects>

#include <QClipboard>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusReply>
#include <QDBusVariant>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QHash>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPainterPath>
#include <QProcess>
#include <QRegion>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>
#include <QStyleFactory>
#include <QSysInfo>
#include <QWindow>

#include <pwd.h>
#include <unistd.h>

namespace {
const QString kwinService = QStringLiteral("org.kde.KWin");

KConfigGroup groupFor(KConfig &cfg, const QStringList &groups)
{
    KConfigGroup g = cfg.group(groups.isEmpty() ? QStringLiteral("General") : groups.first());
    for (int i = 1; i < groups.size(); ++i)
        g = g.group(groups.at(i));
    return g;
}

QVariant typed(const QVariant &v, QChar t)
{
    switch (t.toLatin1()) {
    case 'u': return QVariant::fromValue<uint>(v.toUInt());
    case 'i': return QVariant::fromValue<int>(v.toInt());
    case 't': return QVariant::fromValue<qulonglong>(v.toULongLong());
    case 'x': return QVariant::fromValue<qlonglong>(v.toLongLong());
    case 'b': return QVariant::fromValue<bool>(v.toBool());
    case 'd': return QVariant::fromValue<double>(v.toDouble());
    case 's': return QVariant::fromValue<QString>(v.toString());
    default: return v;
    }
}

QVariant unwrap(const QVariant &v)
{
    if (v.canConvert<QDBusVariant>())
        return unwrap(v.value<QDBusVariant>().variant());
    if (v.userType() == qMetaTypeId<QDBusArgument>())
        return QVariant(); // tipos compuestos: no se exponen a QML
    return v;
}

QString readSmall(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly))
        return {};
    return QString::fromUtf8(f.readAll()).trimmed();
}

bool isImage(const QString &name)
{
    static const QStringList ext{QStringLiteral("png"), QStringLiteral("jpg"), QStringLiteral("jpeg"),
                                 QStringLiteral("webp"), QStringLiteral("jxl"), QStringLiteral("avif")};
    return ext.contains(QFileInfo(name).suffix().toLower());
}
} // namespace

Backend::Backend(QObject *parent) : QObject(parent) {}

// ---------------------------------------------------------------- KConfig
QVariant Backend::readConfig(const QString &file, const QStringList &groups, const QString &key, const QVariant &def)
{
    KConfig cfg(file);
    KConfigGroup g = groupFor(cfg, groups);
    if (!g.hasKey(key))
        return def;
    if (!def.isValid())
        return g.readEntry(key, QString());
    return g.readEntry(key, def);
}

void Backend::writeConfig(const QString &file, const QStringList &groups, const QString &key, const QVariant &value)
{
    KConfig cfg(file);
    KConfigGroup g = groupFor(cfg, groups);
    QVariant v = value;
    // QML entrega los enteros como double: escribirlos sin decimales.
    if (v.typeId() == QMetaType::Double && v.toDouble() == double(qint64(v.toDouble())))
        v = QVariant::fromValue<qlonglong>(qint64(v.toDouble()));
    g.writeEntry(key, v, KConfig::Notify | KConfig::Persistent);
    cfg.sync();
}

void Backend::deleteConfig(const QString &file, const QStringList &groups, const QString &key)
{
    KConfig cfg(file);
    KConfigGroup g = groupFor(cfg, groups);
    g.deleteEntry(key, KConfig::Notify | KConfig::Persistent);
    cfg.sync();
}

QStringList Backend::configGroups(const QString &file, const QStringList &groups)
{
    KConfig cfg(file);
    if (groups.isEmpty())
        return cfg.groupList();
    return groupFor(cfg, groups).groupList();
}

// ---------------------------------------------------------------- Procesos
static QProcessEnvironment envFor(bool cLocale)
{
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    if (cLocale)
        env.insert(QStringLiteral("LC_ALL"), QStringLiteral("C"));
    return env;
}

QString Backend::run(const QString &program, const QStringList &args, int timeoutMs, bool cLocale)
{
    QProcess p;
    p.setProcessEnvironment(envFor(cLocale));
    p.start(program, args);
    if (!p.waitForStarted(2000))
        return {};
    if (!p.waitForFinished(timeoutMs)) {
        p.kill();
        p.waitForFinished(500);
    }
    return QString::fromUtf8(p.readAllStandardOutput());
}

int Backend::runAsync(const QString &program, const QStringList &args)
{
    const int id = m_nextId++;
    auto *p = new QProcess(this);
    p->setProcessEnvironment(envFor(true));
    p->setProcessChannelMode(QProcess::MergedChannels);
    connect(p, &QProcess::finished, this, [this, p, id](int code, QProcess::ExitStatus) {
        Q_EMIT processFinished(id, code, QString::fromUtf8(p->readAll()));
        p->deleteLater();
    });
    connect(p, &QProcess::errorOccurred, this, [this, p, id](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) {
            Q_EMIT processFinished(id, -1, QString());
            p->deleteLater();
        }
    });
    p->start(program, args);
    return id;
}

bool Backend::launch(const QString &program, const QStringList &args)
{
    return QProcess::startDetached(program, args);
}

bool Backend::hasProgram(const QString &program)
{
    if (program.startsWith(QLatin1Char('/')))
        return QFileInfo(program).isExecutable();
    return !QStandardPaths::findExecutable(program).isEmpty();
}

// Busca un módulo de configuración de KDE por su id en las carpetas de
// complementos de Plasma y KWin, y lo abre en una ventana propia de la app
// (nunca en Configuración del sistema de Plasma).
static KPluginMetaData findModule(const QString &id, const QStringList &dirs, const QString &hint = {})
{
    // Igual que KWin: los módulos de configuración de efectos suelen no traer
    // metadatos incrustados, así que se cargan por ruta aceptando metadatos vacíos.
    for (const QString &d : dirs) {
        KPluginMetaData md(d + QLatin1Char('/') + id, KPluginMetaData::AllowEmptyMetaData);
        if (md.isValid())
            return md;
    }
    for (const QString &d : dirs) {
        KPluginMetaData md = KPluginMetaData::findPluginById(d, id);
        if (md.isValid())
            return md;
    }
    // Algunos complementos de terceros no usan su nombre de archivo como id.
    for (const QString &d : dirs)
        for (const KPluginMetaData &md : KPluginMetaData::findPlugins(d))
            if (md.pluginId() == id || QFileInfo(md.fileName()).completeBaseName() == id)
                return md;

    // Último recurso: recorrer todas las carpetas de complementos de Qt
    // (incluidas las de ~/.local, donde instalan efectos de terceros) y
    // aceptar un .so cuyo nombre coincida con el módulo o con "<efecto>…config".
    QStringList roots = QCoreApplication::libraryPaths();
    for (const QString &extra : {QDir::homePath() + QStringLiteral("/.local/lib/qt6/plugins"),
                                 QDir::homePath() + QStringLiteral("/.local/lib64/qt6/plugins"),
                                 QStringLiteral("/usr/local/lib/qt6/plugins"), QStringLiteral("/usr/local/lib64/qt6/plugins"),
                                 QStringLiteral("/usr/lib64/qt6/plugins"), QStringLiteral("/usr/lib/qt6/plugins")})
        if (!roots.contains(extra) && QDir(extra).exists())
            roots << extra;
    const QString want = id.toLower();
    const QString h = hint.toLower();
    QString partial;
    for (const QString &root : roots) {
        QDirIterator it(root + QStringLiteral("/kwin"), {QStringLiteral("*.so")}, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString f = it.next();
            const QString base = QFileInfo(f).completeBaseName().toLower();
            if (base == want) {
                KPluginMetaData md(f, KPluginMetaData::AllowEmptyMetaData);
                if (md.isValid())
                    return md;
            }
            if (partial.isEmpty() && !h.isEmpty() && base.contains(QStringLiteral("config")) &&
                (base.contains(h) || base.contains(QString(h).remove(QLatin1Char('_')))))
                partial = f;
        }
    }
    if (!partial.isEmpty()) {
        KPluginMetaData md(partial, KPluginMetaData::AllowEmptyMetaData);
        if (md.isValid())
            return md;
    }
    return {};
}

void Backend::openKcm(const QString &kcm, const QString &title, const QString &icon)
{
    // Los módulos de KDE se abren como proceso aparte con kcmshell6, que los
    // dibuja con el tema del sistema (cargarlos dentro de la app deja fondo
    // negro y controles básicos de Qt en los módulos hechos en QML).
    if (hasProgram(QStringLiteral("kcmshell6"))) {
        if (launch(QStringLiteral("kcmshell6"), {kcm}))
            return;
    }
    // Respaldo si kcmshell6 no está instalado.
    if (launch(QStringLiteral("systemsettings"), {kcm}))
        return;
    const QString t = title.isEmpty() ? kcm : title;
    ModuleWindow::message(kcm, t, icon.isEmpty() ? QStringLiteral("c-comportamiento") : icon,
                          QStringLiteral("No se pudo abrir el módulo «%1».").arg(kcm));
}

// ---------------------------------------------------------------- KWin
void Backend::kwinReconfigure()
{
    auto msg = QDBusMessage::createMethodCall(kwinService, QStringLiteral("/KWin"), QStringLiteral("org.kde.KWin"),
                                              QStringLiteral("reconfigure"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void Backend::setEffect(const QString &id, bool enabled)
{
    writeConfig(QStringLiteral("kwinrc"), {QStringLiteral("Plugins")}, id + QStringLiteral("Enabled"), enabled);
    auto msg = QDBusMessage::createMethodCall(kwinService, QStringLiteral("/Effects"), QStringLiteral("org.kde.kwin.Effects"),
                                              enabled ? QStringLiteral("loadEffect") : QStringLiteral("unloadEffect"));
    msg << id;
    QDBusConnection::sessionBus().asyncCall(msg);
}

void Backend::reconfigureEffect(const QString &id)
{
    auto msg = QDBusMessage::createMethodCall(kwinService, QStringLiteral("/Effects"), QStringLiteral("org.kde.kwin.Effects"),
                                              QStringLiteral("reconfigureEffect"));
    msg << id;
    QDBusConnection::sessionBus().asyncCall(msg);
}

bool Backend::effectEnabled(const QString &id, bool def)
{
    return readConfig(QStringLiteral("kwinrc"), {QStringLiteral("Plugins")}, id + QStringLiteral("Enabled"), def).toBool();
}

// Todos los efectos instalados, igual que el módulo de KDE: complementos
// binarios (kwin/effects/plugins, incluidos los de terceros como Better Blur)
// y efectos en QML/JavaScript (share/kwin/effects).
QVariantList Backend::kwinEffects()
{
    QVariantList out;
    QSet<QString> seen;
    auto add = [&](const KPluginMetaData &md) {
        const QString id = md.pluginId();
        if (id.isEmpty() || seen.contains(id) || md.value(QStringLiteral("X-KWin-Internal"), false))
            return;
        seen.insert(id);
        out << QVariantMap{{QStringLiteral("id"), id},
                           {QStringLiteral("name"), md.name().isEmpty() ? id : md.name()},
                           {QStringLiteral("desc"), md.description()},
                           {QStringLiteral("category"), md.category()},
                           {QStringLiteral("exclusive"), md.value(QStringLiteral("X-KWin-Exclusive-Category"), QString())},
                           {QStringLiteral("config"), md.value(QStringLiteral("X-KDE-ConfigModule"), QString())},
                           {QStringLiteral("enabled"), effectEnabled(id, md.isEnabledByDefault())},
                           {QStringLiteral("def"), md.isEnabledByDefault()},
                           {QStringLiteral("video"), md.value(QStringLiteral("X-KWin-Video-Url"), QString())}};
    };
    for (const KPluginMetaData &md : KPluginMetaData::findPlugins(QStringLiteral("kwin/effects/plugins")))
        add(md);
    const QStringList dirs = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, QStringLiteral("kwin/effects"),
                                                       QStandardPaths::LocateDirectory);
    for (const QString &d : dirs)
        for (const QFileInfo &fi : QDir(d).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot))
            if (QFile::exists(fi.filePath() + QStringLiteral("/metadata.json"))) {
                const int before = out.size();
                add(KPluginMetaData::fromJsonFile(fi.filePath() + QStringLiteral("/metadata.json")));
                // Efectos en QML/JS: solo tienen opciones si traen contents/config/main.xml
                if (out.size() > before && !QFile::exists(fi.filePath() + QStringLiteral("/contents/config/main.xml"))) {
                    QVariantMap m = out.last().toMap();
                    if (m.value(QStringLiteral("config")).toString().contains(QLatin1String("genericscripted")))
                        m.insert(QStringLiteral("config"), QString());
                    out.last() = m;
                }
            }
    return out;
}

bool Backend::openEffectConfig(const QString &effectId, const QString &configModule, const QString &title)
{
    const QString key = QStringLiteral("effect:") + effectId;
    const QString icon = QStringLiteral("c-efectos");
    if (configModule.isEmpty()) {
        ModuleWindow::message(key, title, icon, QStringLiteral("Este efecto no tiene opciones de configuración."));
        return false;
    }
    const KPluginMetaData md = findModule(configModule, {QStringLiteral("kwin/effects/configs"),
                                                         QStringLiteral("kwin/effects/plugins")}, effectId);
    if (!md.isValid()) {
        ModuleWindow::message(key, title, icon,
                              QStringLiteral("No se encontró el módulo de configuración de este efecto.\n\n"
                                             "Efecto: %1\nMódulo buscado: %2").arg(effectId, configModule));
        return false;
    }
    // Los efectos en QML/JS usan un módulo genérico que necesita saber cuál es.
    ModuleWindow::open(key, md, {effectId, QStringLiteral("KWin/Effect")}, title, icon, effectId);
    return true;
}

// Todos los módulos de Preferencias del sistema instalados (de Plasma, de
// KDE Frameworks y de terceros), con los mismos datos que usa systemsettings.
QVariantList Backend::allModules()
{
    QVariantList out;
    QSet<QString> seen;
    const QStringList dirs{QStringLiteral("plasma/kcms/systemsettings"), QStringLiteral("plasma/kcms/systemsettings_qwidgets")};
    for (const QString &d : dirs) {
        for (const KPluginMetaData &md : KPluginMetaData::findPlugins(d)) {
            const QString id = md.pluginId();
            if (id.isEmpty() || seen.contains(id))
                continue;
            seen.insert(id);
            out << QVariantMap{{QStringLiteral("id"), id},
                               {QStringLiteral("name"), md.name().isEmpty() ? id : md.name()},
                               {QStringLiteral("desc"), md.description()},
                               {QStringLiteral("icon"), md.iconName()},
                               {QStringLiteral("category"), md.value(QStringLiteral("X-KDE-System-Settings-Parent-Category"), QString())},
                               {QStringLiteral("keywords"), md.value(QStringLiteral("X-KDE-Keywords"), QString())},
                               {QStringLiteral("weight"), md.value(QStringLiteral("X-KDE-Weight"), QString()).toInt()}};
        }
    }
    return out;
}

// Categorías de Preferencias del sistema (nombre traducido y categoría padre),
// leídas de /usr/share/systemsettings/categories.
QVariantList Backend::moduleCategories()
{
    QVariantList out;
    const QStringList dirs = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation,
                                                       QStringLiteral("systemsettings/categories"),
                                                       QStandardPaths::LocateDirectory);
    QSet<QString> seen;
    for (const QString &d : dirs) {
        for (const QFileInfo &fi : QDir(d).entryInfoList({QStringLiteral("*.desktop")}, QDir::Files)) {
            KConfig cfg(fi.filePath(), KConfig::SimpleConfig);
            const KConfigGroup g = cfg.group(QStringLiteral("Desktop Entry"));
            const QString id = g.readEntry("X-KDE-System-Settings-Category", QString());
            if (id.isEmpty() || seen.contains(id))
                continue;
            seen.insert(id);
            out << QVariantMap{{QStringLiteral("id"), id},
                               {QStringLiteral("name"), g.readEntry("Name", id)},
                               {QStringLiteral("parent"), g.readEntry("X-KDE-System-Settings-Parent-Category", QString())},
                               {QStringLiteral("weight"), g.readEntry("X-KDE-Weight", 100)}};
        }
    }
    return out;
}

// ---------------------------------------------------------------- D-Bus
QVariant Backend::dbusCall(const QString &service, const QString &path, const QString &iface, const QString &method,
                           const QVariantList &args, const QString &sig)
{
    auto msg = QDBusMessage::createMethodCall(service, path, iface, method);
    QVariantList a;
    for (int i = 0; i < args.size(); ++i)
        a << (i < sig.size() ? typed(args.at(i), sig.at(i)) : args.at(i));
    msg.setArguments(a);
    const QDBusMessage reply = QDBusConnection::sessionBus().call(msg, QDBus::Block, 3000);
    if (reply.type() != QDBusMessage::ReplyMessage || reply.arguments().isEmpty())
        return {};
    return unwrap(reply.arguments().first());
}

QVariant Backend::dbusGet(const QString &service, const QString &path, const QString &iface, const QString &prop)
{
    return dbusCall(service, path, QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Get"), {iface, prop});
}

bool Backend::dbusSet(const QString &service, const QString &path, const QString &iface, const QString &prop,
                      const QVariant &value, const QString &sig)
{
    auto msg = QDBusMessage::createMethodCall(service, path, QStringLiteral("org.freedesktop.DBus.Properties"),
                                              QStringLiteral("Set"));
    msg << iface << prop << QVariant::fromValue(QDBusVariant(sig.isEmpty() ? value : typed(value, sig.at(0))));
    return QDBusConnection::sessionBus().call(msg, QDBus::Block, 3000).type() == QDBusMessage::ReplyMessage;
}

void Backend::emitSignal(const QString &path, const QString &iface, const QString &name)
{
    QDBusConnection::sessionBus().send(QDBusMessage::createSignal(path, iface, name));
}

void Backend::notifyGlobal(int type, int arg)
{
    // KGlobalSettings: 0 paleta, 1 fuentes, 2 estilo, 3 ajustes, 4 iconos, 5 cursor
    auto msg = QDBusMessage::createSignal(QStringLiteral("/KGlobalSettings"), QStringLiteral("org.kde.KGlobalSettings"),
                                          QStringLiteral("notifyChange"));
    msg << type << arg;
    QDBusConnection::sessionBus().send(msg);
}

// ---------------------------------------------------------------- Apariencia
QVariantList Backend::lookAndFeels()
{
    QVariantList out;
    QSet<QString> seen;
    const auto dirs = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, QStringLiteral("plasma/look-and-feel"),
                                                QStandardPaths::LocateDirectory);
    const QString lang = QLocale().name().section(QLatin1Char('_'), 0, 0);
    for (const QString &d : dirs) {
        for (const QFileInfo &fi : QDir(d).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot)) {
            if (seen.contains(fi.fileName()))
                continue;
            QFile meta(fi.filePath() + QStringLiteral("/metadata.json"));
            if (!meta.open(QIODevice::ReadOnly))
                continue;
            const QJsonObject kp = QJsonDocument::fromJson(meta.readAll()).object().value(QStringLiteral("KPlugin")).toObject();
            QString name = kp.value(QStringLiteral("Name[%1]").arg(lang)).toString();
            if (name.isEmpty())
                name = kp.value(QStringLiteral("Name")).toString(fi.fileName());
            QString preview = fi.filePath() + QStringLiteral("/contents/previews/preview.png");
            if (!QFile::exists(preview))
                preview.clear();
            seen.insert(fi.fileName());
            out << QVariantMap{{QStringLiteral("id"), fi.fileName()}, {QStringLiteral("name"), name},
                               {QStringLiteral("preview"), preview}};
        }
    }
    return out;
}

QVariantList Backend::iconThemes()
{
    QVariantList out;
    QSet<QString> seen;
    QStringList dirs = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, QStringLiteral("icons"),
                                                 QStandardPaths::LocateDirectory);
    dirs << QDir::homePath() + QStringLiteral("/.icons");
    for (const QString &d : dirs) {
        for (const QFileInfo &fi : QDir(d).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot)) {
            const QString index = fi.filePath() + QStringLiteral("/index.theme");
            if (seen.contains(fi.fileName()) || !QFile::exists(index))
                continue;
            KConfig cfg(index, KConfig::SimpleConfig);
            KConfigGroup g = cfg.group(QStringLiteral("Icon Theme"));
            if (g.readEntry("Hidden", false) || g.readEntry("Directories", QString()).isEmpty())
                continue;
            seen.insert(fi.fileName());
            out << QVariantList{g.readEntry("Name", fi.fileName()), fi.fileName()};
        }
    }
    return out;
}

QStringList Backend::styles()
{
    return QStyleFactory::keys();
}

QStringList Backend::fontFamilies(bool fixedOnly)
{
    QStringList out;
    for (const QString &f : QFontDatabase::families()) {
        if (QFontDatabase::isPrivateFamily(f))
            continue;
        if (fixedOnly && !QFontDatabase::isFixedPitch(f))
            continue;
        out << f;
    }
    return out;
}

QString Backend::fontString(const QString &family, double pointSize)
{
    QFont f(family);
    f.setPointSizeF(pointSize);
    return f.toString();
}

QVariantList Backend::fontInfo(const QString &str)
{
    QFont f;
    if (!str.isEmpty())
        f.fromString(str);
    return {f.family(), f.pointSizeF() > 0 ? f.pointSizeF() : 10.0};
}

QVariantList Backend::wallpapers()
{
    QVariantList out;
    QSet<QString> seen;
    auto add = [&](const QString &path, const QString &thumb, const QString &name) {
        const QString canon = QFileInfo(path).canonicalFilePath();
        if (canon.isEmpty() || seen.contains(canon) || out.size() >= 150)
            return;
        seen.insert(canon);
        out << QVariantMap{{QStringLiteral("path"), path}, {QStringLiteral("thumb"), thumb}, {QStringLiteral("name"), name}};
    };

    // Paquetes de fondos de Plasma (incluyen variantes de día/noche).
    QStringList pkgDirs = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, QStringLiteral("wallpapers"),
                                                    QStandardPaths::LocateDirectory);
    for (const QString &d : pkgDirs) {
        for (const QFileInfo &fi : QDir(d).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name)) {
            const QString images = fi.filePath() + QStringLiteral("/contents/images");
            if (!QDir(images).exists()) {
                continue;
            }
            QString thumb;
            for (const QString &s : {QStringLiteral("/contents/screenshot.png"), QStringLiteral("/contents/screenshot.jpg")})
                if (QFile::exists(fi.filePath() + s))
                    thumb = fi.filePath() + s;
            if (thumb.isEmpty()) {
                // la imagen con menor resolución sirve de miniatura
                int best = INT_MAX;
                static const QRegularExpression re(QStringLiteral("(\\d+)x(\\d+)"));
                for (const QFileInfo &img : QDir(images).entryInfoList(QDir::Files)) {
                    if (!isImage(img.fileName()))
                        continue;
                    const auto m = re.match(img.fileName());
                    const int area = m.hasMatch() ? m.captured(1).toInt() * m.captured(2).toInt() : INT_MAX - 1;
                    if (area < best) {
                        best = area;
                        thumb = img.filePath();
                    }
                }
            }
            QString name = fi.fileName();
            QFile meta(fi.filePath() + QStringLiteral("/metadata.json"));
            if (meta.open(QIODevice::ReadOnly)) {
                const auto kp = QJsonDocument::fromJson(meta.readAll()).object().value(QStringLiteral("KPlugin")).toObject();
                name = kp.value(QStringLiteral("Name")).toString(name);
            }
            if (!thumb.isEmpty())
                add(fi.filePath(), thumb, name);
        }
    }
    // Imágenes sueltas (Fedora instala las suyas en /usr/share/backgrounds).
    const QStringList loose{QStringLiteral("/usr/share/backgrounds"),
                            QDir::homePath() + QStringLiteral("/.local/share/wallpapers")};
    for (const QString &d : loose) {
        QDirIterator it(d, QDir::Files, QDirIterator::Subdirectories | QDirIterator::FollowSymlinks);
        int n = 0;
        while (it.hasNext() && n < 80) {
            const QString f = it.next();
            if (!isImage(f) || f.contains(QStringLiteral("/contents/")))
                continue;
            ++n;
            add(f, f, QFileInfo(f).completeBaseName());
        }
    }
    return out;
}

QString Backend::currentWallpaper()
{
    KConfig cfg(QStringLiteral("plasma-org.kde.plasma.desktop-appletsrc"));
    KConfigGroup conts = cfg.group(QStringLiteral("Containments"));
    for (const QString &id : conts.groupList()) {
        const QString img = conts.group(id).group(QStringLiteral("Wallpaper")).group(QStringLiteral("org.kde.image"))
                                .group(QStringLiteral("General")).readEntry("Image", QString());
        if (!img.isEmpty())
            return QUrl(img).isLocalFile() ? QUrl(img).toLocalFile() : img;
    }
    return {};
}

void Backend::setLockWallpaper(const QString &path)
{
    KConfig cfg(QStringLiteral("kscreenlockerrc"));
    KConfigGroup greeter = cfg.group(QStringLiteral("Greeter"));
    greeter.writeEntry("WallpaperPlugin", QStringLiteral("org.kde.image"), KConfig::Notify | KConfig::Persistent);
    KConfigGroup g = greeter.group(QStringLiteral("Wallpaper")).group(QStringLiteral("org.kde.image")).group(QStringLiteral("General"));
    const QString url = QUrl::fromLocalFile(path).toString();
    g.writeEntry("Image", url, KConfig::Notify | KConfig::Persistent);
    g.writeEntry("PreviewImage", url, KConfig::Notify | KConfig::Persistent);
    cfg.sync();
}

// ---------------------------------------------------------------- Hardware
QVariantMap Backend::displays()
{
    const QString out = run(QStringLiteral("kscreen-doctor"), {QStringLiteral("-j")}, 6000);
    const int start = out.indexOf(QLatin1Char('{'));
    if (start < 0)
        return {{QStringLiteral("error"), QStringLiteral("No se pudo ejecutar kscreen-doctor")}};
    return QJsonDocument::fromJson(out.mid(start).toUtf8()).toVariant().toMap();
}

static QDBusInterface inputDev(const QString &sys)
{
    return QDBusInterface(kwinService, QStringLiteral("/org/kde/KWin/InputDevice/") + sys,
                          QStringLiteral("org.kde.KWin.InputDevice"));
}

QVariantList Backend::inputDevices()
{
    QVariantList out;
    QDBusInterface mgr(kwinService, QStringLiteral("/org/kde/KWin/InputDevice"),
                       QStringLiteral("org.kde.KWin.InputDeviceManager"));
    const QStringList names = mgr.property("devicesSysNames").toStringList();
    static const char *props[] = {"name", "pointer", "touchpad", "keyboard", "naturalScroll", "leftHanded", "tapToClick",
                                  "pointerAcceleration", "disableWhileTyping", "pointerAccelerationProfileFlat",
                                  "middleEmulation", "supportsDisableWhileTyping", "tapFingerCount"};
    for (const QString &s : names) {
        QDBusInterface dev = inputDev(s);
        if (!dev.isValid())
            continue;
        QVariantMap m{{QStringLiteral("sysName"), s}};
        for (const char *p : props)
            m.insert(QString::fromLatin1(p), dev.property(p));
        if (m.value(QStringLiteral("pointer")).toBool() || m.value(QStringLiteral("touchpad")).toBool())
            out << m;
    }
    return out;
}

void Backend::setInputProp(const QString &sysName, const QString &prop, const QString &cfgKey, const QVariant &value)
{
    QDBusInterface dev = inputDev(sysName);
    if (!dev.isValid())
        return;
    QVariant v = value;
    if (prop == QLatin1String("pointerAcceleration"))
        v = QVariant::fromValue<double>(value.toDouble());
    else
        v = QVariant::fromValue<bool>(value.toBool());
    dev.setProperty(prop.toLatin1().constData(), v);

    // Persistir igual que el módulo de KDE: [Libinput][vendor][product][nombre]
    const QString vendor = QString::number(dev.property("vendor").toUInt());
    const QString product = QString::number(dev.property("product").toUInt());
    const QString name = dev.property("name").toString();
    const QStringList grp{QStringLiteral("Libinput"), vendor, product, name};
    if (prop == QLatin1String("pointerAccelerationProfileFlat")) {
        // libinput: 1 = plano, 2 = adaptativo
        dev.setProperty("pointerAccelerationProfileAdaptive", QVariant::fromValue<bool>(!v.toBool()));
        writeConfig(QStringLiteral("kcminputrc"), grp, cfgKey, v.toBool() ? 1 : 2);
        return;
    }
    if (!cfgKey.isEmpty())
        writeConfig(QStringLiteral("kcminputrc"), grp, cfgKey,
                    prop == QLatin1String("pointerAcceleration") ? QVariant(QString::number(v.toDouble(), 'f', 3)) : v);
}

QVariantMap Backend::battery()
{
    QDir dir(QStringLiteral("/sys/class/power_supply"));
    for (const QFileInfo &fi : dir.entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::System)) {
        const QString p = fi.absoluteFilePath() + QLatin1Char('/');
        if (readSmall(p + QStringLiteral("type")) != QLatin1String("Battery") ||
            readSmall(p + QStringLiteral("scope")) == QLatin1String("Device"))
            continue;
        auto num = [&](const char *a, const char *b) {
            double v = readSmall(p + QString::fromLatin1(a)).toDouble();
            return v > 0 ? v : readSmall(p + QString::fromLatin1(b)).toDouble();
        };
        const double full = num("energy_full", "charge_full");
        const double design = num("energy_full_design", "charge_full_design");
        const double now = num("energy_now", "charge_now");
        const double rate = num("power_now", "current_now");
        const QString status = readSmall(p + QStringLiteral("status"));
        double hours = 0;
        if (rate > 0)
            hours = status == QLatin1String("Charging") ? (full - now) / rate : now / rate;
        return {{QStringLiteral("present"), true},
                {QStringLiteral("percent"), readSmall(p + QStringLiteral("capacity")).toInt()},
                {QStringLiteral("status"), status},
                {QStringLiteral("health"), design > 0 ? qRound(full / design * 100) : 0},
                {QStringLiteral("hours"), hours},
                {QStringLiteral("model"), readSmall(p + QStringLiteral("model_name"))}};
    }
    return {{QStringLiteral("present"), false}};
}

QVariantList Backend::systemInfo()
{
    QVariantList out;
    // sin kinfo: en Plasma nuevo abre una ventana
    QString os;
    for (const QString &l : readSmall(QStringLiteral("/etc/os-release")).split(QLatin1Char('\n')))
        if (l.startsWith(QLatin1String("PRETTY_NAME=")))
            os = l.mid(12).remove(QLatin1Char('"'));
    QString cpu;
    int cores = 0;
    for (const QString &l : readSmall(QStringLiteral("/proc/cpuinfo")).split(QLatin1Char('\n'))) {
        if (l.startsWith(QLatin1String("model name"))) {
            cpu = l.section(QLatin1Char(':'), 1).trimmed();
            ++cores;
        }
    }
    const QString mem = readSmall(QStringLiteral("/proc/meminfo")).section(QLatin1Char('\n'), 0, 0).section(QLatin1Char(':'), 1).trimmed();
    const double gib = mem.section(QLatin1Char(' '), 0, 0).toDouble() / 1024 / 1024;
    auto kv = [&out](const QString &k, const QString &v) { out << QVariantMap{{QStringLiteral("k"), k}, {QStringLiteral("v"), v}}; };
    kv(QStringLiteral("Sistema operativo"), os);
    kv(QStringLiteral("Versión de Plasma"), run(QStringLiteral("plasmashell"), {QStringLiteral("--version")}).section(QLatin1Char(' '), 1).trimmed());
    kv(QStringLiteral("Versión de Qt"), QString::fromLatin1(qVersion()));
    kv(QStringLiteral("Kernel"), QSysInfo::kernelVersion());
    kv(QStringLiteral("Procesadores"), QStringLiteral("%1 × %2").arg(cores).arg(cpu));
    kv(QStringLiteral("Memoria"), QStringLiteral("%1 GiB").arg(gib, 0, 'f', 1));
    kv(QStringLiteral("Fabricante"), readSmall(QStringLiteral("/sys/class/dmi/id/sys_vendor")));
    kv(QStringLiteral("Modelo"), readSmall(QStringLiteral("/sys/class/dmi/id/product_name")));
    return out;
}

QVariantMap Backend::user()
{
    const passwd *pw = getpwuid(getuid());
    const QString login = pw ? QString::fromLocal8Bit(pw->pw_name) : qEnvironmentVariable("USER");
    QString real = pw ? QString::fromLocal8Bit(pw->pw_gecos).section(QLatin1Char(','), 0, 0) : QString();
    if (real.isEmpty())
        real = login;
    QString avatar;
    for (const QString &p : {QStringLiteral("/var/lib/AccountsService/icons/") + login,
                             QDir::homePath() + QStringLiteral("/.face.icon"), QDir::homePath() + QStringLiteral("/.face")})
        if (avatar.isEmpty() && QFileInfo(p).isFile())
            avatar = p;
    return {{QStringLiteral("login"), login}, {QStringLiteral("name"), real}, {QStringLiteral("avatar"), avatar},
            {QStringLiteral("host"), QSysInfo::machineHostName()},
            {QStringLiteral("admin"), run(QStringLiteral("id"), {QStringLiteral("-nG")}).split(QLatin1Char(' ')).contains(QStringLiteral("wheel"))}};
}

// ---------------------------------------------------------------- Aplicaciones
QVariantList Backend::apps(const QStringList &ids)
{
    QVariantList out;
    for (const QString &id : ids) {
        const QString path = QStandardPaths::locate(QStandardPaths::ApplicationsLocation, id);
        if (path.isEmpty())
            continue;
        KConfig cfg(path, KConfig::SimpleConfig);
        const KConfigGroup g = cfg.group(QStringLiteral("Desktop Entry"));
        out << QVariantList{g.readEntry("Name", id), id};
    }
    return out;
}

QString Backend::desktopExec(const QString &id)
{
    const QString path = QStandardPaths::locate(QStandardPaths::ApplicationsLocation, id);
    if (path.isEmpty())
        return {};
    KConfig cfg(path, KConfig::SimpleConfig);
    const QString exec = cfg.group(QStringLiteral("Desktop Entry")).readEntry("Exec", QString());
    return QFileInfo(exec.section(QLatin1Char(' '), 0, 0)).fileName();
}

QVariantList Backend::autostartEntries()
{
    QVariantList out;
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/autostart"));
    for (const QFileInfo &fi : dir.entryInfoList({QStringLiteral("*.desktop")}, QDir::Files, QDir::Name)) {
        KConfig cfg(fi.filePath(), KConfig::SimpleConfig);
        const KConfigGroup g = cfg.group(QStringLiteral("Desktop Entry"));
        const bool on = !g.readEntry("Hidden", false) && g.readEntry("X-GNOME-Autostart-enabled", true);
        out << QVariantMap{{QStringLiteral("path"), fi.filePath()},
                           {QStringLiteral("name"), g.readEntry("Name", fi.completeBaseName())},
                           {QStringLiteral("icon"), g.readEntry("Icon", QStringLiteral("application-x-executable"))},
                           {QStringLiteral("exec"), g.readEntry("Exec", QString())},
                           {QStringLiteral("enabled"), on}};
    }
    return out;
}

void Backend::setAutostart(const QString &path, bool enabled)
{
    KConfig cfg(path, KConfig::SimpleConfig);
    KConfigGroup g = cfg.group(QStringLiteral("Desktop Entry"));
    g.writeEntry("Hidden", !enabled);
    if (g.hasKey("X-GNOME-Autostart-enabled"))
        g.writeEntry("X-GNOME-Autostart-enabled", enabled);
    cfg.sync();
}

// ---------------------------------------------------------------- Utilidades
QString Backend::readFile(const QString &path) { return readSmall(path); }
bool Backend::fileExists(const QString &path) { return QFile::exists(path); }
QString Backend::homePath() { return QDir::homePath(); }
void Backend::copyText(const QString &text) { QGuiApplication::clipboard()->setText(text); }

void Backend::setBlur(QObject *obj, int radius, bool enabled)
{
    auto *w = qobject_cast<QWindow *>(obj);
    if (!w)
        return;
    // Zona de desenfoque 1 px por dentro del borde: con escalas fraccionarias
    // (125 %, 175 %…) una zona que toca el borde hace que KWin muestree fuera
    // de la ventana y aparecen franjas horizontales debajo de ella.
    const int inset = 1;
    const QRect r(inset, inset, w->width() - 2 * inset, w->height() - 2 * inset);
    QRegion region;
    if (radius > 0) {
        QPainterPath path;
        path.addRoundedRect(QRectF(r), radius - inset, radius - inset);
        region = QRegion(path.toFillPolygon().toPolygon()).intersected(r);
    } else {
        region = QRegion(r);
    }
    KWindowEffects::enableBlurBehind(w, enabled, region);
    // El contraste (saturación tras el vidrio) solo si el efecto está activo,
    // para no sumar una segunda capa encima de desenfoques de terceros.
    const bool contrast = enabled && effectEnabled(QStringLiteral("contrast"), true);
    KWindowEffects::enableBackgroundContrast(w, contrast, 1.0, 1.0, 1.6, region);
    // la zona nueva no se aplica hasta que la ventana vuelve a dibujarse
    QMetaObject::invokeMethod(w, "update");
}
