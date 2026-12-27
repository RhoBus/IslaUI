pragma Singleton
import QtQuick
import CristalBackend

// Lee y escribe cada ajuste. Una fila de Pages.js describe dónde vive su valor:
//   cfg: [archivo, grupo..., clave]   -> KConfig
//   sp:  nombre                       -> lógica especial (herramientas de Plasma)
// y cómo se aplica (apply).
QtObject {
    id: sys
    property var cache: ({})
    signal navigate(string id)

    function cfgRead(c, def) { return Backend.readConfig(c[0], c.slice(1, c.length - 1), c[c.length - 1], def) }
    function cfgWrite(c, v) { Backend.writeConfig(c[0], c.slice(1, c.length - 1), c[c.length - 1], v) }
    function withKey(c, k) { var x = c.slice(); x[x.length - 1] = k; return x }
    function withGroup(c, g) { var x = c.slice(); x[1] = g; return x }
    function sh(p, a) { return Backend.run(p, a || []) }
    function lines(s) { return s.split("\n").map(l => l.trim()).filter(l => l.length) }

    function get(r) {
        if (r.sp) return special(r, undefined, false)
        var v = cfgRead(r.cfg, r.def)
        if (r.zero && String(cfgRead(withKey(r.cfg, r.zero.key), r.zero.on)) === String(r.zero.off)) v = 0
        if (r.inv) v = !v
        return v
    }

    function set(r, v) {
        if (r.sp) { special(r, v, true); return }
        var w = r.inv ? !v : v
        var targets = [r.cfg].concat((r.mirror || []).map(g => withGroup(r.cfg, g)))
        targets.forEach(function (c) {
            if (r.zero) {
                cfgWrite(withKey(c, r.zero.key), v === 0 ? r.zero.off : r.zero.on)
                if (v !== 0) cfgWrite(c, w)
            } else cfgWrite(c, w)
        })
        ;(r.also || []).forEach(a => cfgWrite(a.slice(0, -1), a[a.length - 1]))
        apply(r, v)
    }

    function apply(r, v) {
        var a = r.apply || ""
        if (a === "kwin") Backend.kwinReconfigure()
        else if (a === "effect") Backend.setEffect(r.effect, v)
        else if (a === "fx") Backend.reconfigureEffect(r.effect)
        else if (a.indexOf("global:") === 0) Backend.notifyGlobal(parseInt(a.slice(7)), 0)
        else if (a === "pd") Backend.dbusCall("org.kde.Solid.PowerManagement", "/org/kde/Solid/PowerManagement",
                                              "org.kde.Solid.PowerManagement", "reparseConfiguration")
        else if (a === "locker") Backend.dbusCall("org.freedesktop.ScreenSaver", "/ScreenSaver", "org.kde.screensaver", "configure")
        else if (a === "krunner") Backend.dbusCall("org.kde.krunner", "/App", "org.kde.krunner.App", "reloadConfig")
        else if (a === "kb") { Backend.emitSignal("/Layouts", "org.kde.keyboard", "reloadConfig"); Backend.kwinReconfigure() }
        else if (a === "kaccess") Backend.launch("kaccess", [])
        else if (a === "glass") Theme.glass = v / 100
        else if (a === "cursor") Backend.notifyGlobal(5, 0)
    }

    function special(r, v, write) {
        switch (r.sp) {
        case "colorMode":
            if (!write) {
                var lnf = cfgRead(["kdeglobals", "KDE", "LookAndFeelPackage"], "")
                var cs = cfgRead(["kdeglobals", "General", "ColorScheme"], "BreezeLight")
                return (/dark/i.test(lnf) || /dark/i.test(cs)) ? "dark" : "light"
            }
            Backend.runAsync("plasma-apply-lookandfeel", ["-a", v === "dark" ? "org.kde.breezedark.desktop" : "org.kde.breeze.desktop"])
            return
        case "colorScheme":
            if (!write) return cfgRead(["kdeglobals", "General", "ColorScheme"], "BreezeLight")
            Backend.runAsync("plasma-apply-colorscheme", [v]); return
        case "plasmaTheme":
            if (!write) return cfgRead(["plasmarc", "Theme", "name"], "default")
            Backend.runAsync("plasma-apply-desktoptheme", [v]); return
        case "iconTheme":
            if (!write) return cfgRead(["kdeglobals", "Icons", "Theme"], "breeze")
            Backend.runAsync("/usr/libexec/plasma-changeicons", [v]); return
        case "cursorTheme":
            if (!write) return cfgRead(["kcminputrc", "Mouse", "cursorTheme"], "breeze_cursors")
            Backend.runAsync("plasma-apply-cursortheme", [v]); return
        case "splash":
            if (!write) return cfgRead(["ksplashrc", "KSplash", "Theme"], "org.kde.breeze.desktop")
            cfgWrite(["ksplashrc", "KSplash", "Theme"], v)
            cfgWrite(["ksplashrc", "KSplash", "Engine"], v === "None" ? "none" : "KSplashQML"); return
        case "font":
        case "fontSize": {
            var key = r.key || "font"
            var cur = Backend.fontInfo(cfgRead(["kdeglobals", "General", key], ""))
            if (!write) return r.sp === "font" ? cur[0] : cur[1]
            var fam = r.sp === "font" ? v : cur[0], size = r.sp === "font" ? cur[1] : v
            cfgWrite(["kdeglobals", "General", key], Backend.fontString(fam, size))
            Backend.notifyGlobal(1, 0); return
        }
        case "fxChoice": {
            // una sola opción activa entre varios efectos (p. ej. animación de minimizar)
            if (!write) {
                for (var i = 0; i < r.opts.length; i++) {
                    var id = r.opts[i][1]
                    if (id !== "none" && Backend.effectEnabled(id, id === r.def)) return id
                }
                return "none"
            }
            r.opts.forEach(o => { if (o[1] !== "none") Backend.setEffect(o[1], o[1] === v) })
            return
        }
        case "cbfilter":
            if (!write) return Backend.effectEnabled("colorblindnesscorrection", false)
                        ? cfgRead(["kwinrc", "Effect-colorblindnesscorrection", "Mode"], 0) : -1
            if (v >= 0) {
                cfgWrite(["kwinrc", "Effect-colorblindnesscorrection", "Mode"], v)
                Backend.setEffect("colorblindnesscorrection", true)
                Backend.reconfigureEffect("colorblindnesscorrection")
            } else Backend.setEffect("colorblindnesscorrection", false)
            return
        case "dnd": {
            var c = ["plasmanotifyrc", "DoNotDisturb", "Until"]
            if (!write) {
                var s = String(cfgRead(c, "")).split(",").map(Number)
                return s.length >= 3 && new Date(s[0], s[1] - 1, s[2], s[3] || 0, s[4] || 0) > new Date()
            }
            if (v) cfgWrite(c, "2099,12,31,23,59,0")
            else Backend.deleteConfig(c[0], [c[1]], c[2])
            return
        }
        case "baloo":
            if (!write) return cfgRead(["baloofilerc", "Basic Settings", "Indexing-Enabled"], true)
            Backend.runAsync("balooctl6", [v ? "enable" : "disable"]); return
        case "powerProfile": {
            // Mismo canal que el widget de batería de Plasma (PowerDevil), que a su
            // vez habla con tuned-ppd / power-profiles-daemon.
            var pp = ["org.kde.Solid.PowerManagement", "/org/kde/Solid/PowerManagement/Actions/PowerProfile",
                      "org.kde.Solid.PowerManagement.Actions.PowerProfile"]
            if (!write) return Backend.dbusCall(pp[0], pp[1], pp[2], "currentProfile") || "balanced"
            Backend.dbusCall(pp[0], pp[1], pp[2], "setProfile", [v], "s")
            return
        }
        case "defapp":
            return defaultApp(r, v, write)
        }
    }

    // Aplicaciones predeterminadas: navegador con xdg-settings, terminal en
    // kdeglobals y el resto con xdg-mime (mimeapps.list).
    function defaultApp(r, v, write) {
        if (r.kind === "browser") {
            if (!write) return sh("xdg-settings", ["get", "default-web-browser"]).trim()
            Backend.runAsync("xdg-settings", ["set", "default-web-browser", v]); return
        }
        if (r.kind === "terminal") {
            if (!write) return cfgRead(["kdeglobals", "General", "TerminalService"], "org.kde.konsole.desktop")
            cfgWrite(["kdeglobals", "General", "TerminalService"], v)
            cfgWrite(["kdeglobals", "General", "TerminalApplication"], Backend.desktopExec(v))
            return
        }
        if (!write) return sh("xdg-mime", ["query", "default", r.mimes[0]]).trim()
        Backend.runAsync("xdg-mime", ["default", v].concat(r.mimes))
    }

    function options(r) {
        var name = r.optsFrom
        if (name === "apps") {
            var list = Backend.apps(r.cands)
            return list
        }
        if (cache[name]) return cache[name]
        var res = []
        if (name === "schemes" || name === "plasmaThemes") {
            var out = sh(name === "schemes" ? "plasma-apply-colorscheme" : "plasma-apply-desktoptheme",
                         [name === "schemes" ? "--list-schemes" : "--list-themes"])
            lines(out).forEach(function (l) {
                if (l.indexOf("* ") !== 0) return
                var n = l.slice(2).replace(/\s*\(.*\)\s*$/, "")
                res.push([n === "default" ? "Brisa" : n, n])
            })
        } else if (name === "cursorThemes") {
            lines(sh("plasma-apply-cursortheme", ["--list-themes"])).forEach(function (l) {
                var m = l.match(/^\*\s+(.+?)\s+\[(.+?)\]/)
                if (m) res.push([m[1], m[2]])
            })
        } else if (name === "iconThemes") res = Backend.iconThemes()
        else if (name === "styles") res = Backend.styles().map(s => [s, s])
        else if (name === "fonts") res = Backend.fontFamilies(false).map(f => [f, f])
        else if (name === "monoFonts") res = Backend.fontFamilies(true).map(f => [f, f])
        cache[name] = res
        return res
    }

    // Formato de kglobalshortcutsrc: "actual,predeterminado,descripción"
    function shortcut(c) {
        var raw = String(cfgRead(c, ""))
        var cur = raw.split(",")[0]
        if (!cur || cur === "none") return []
        return cur.split("\t").slice(0, 2)
    }

    function openKcm(k, title) { Backend.openKcm(k, title || "", Theme.page ? "c-" + Theme.page : "") }
}
