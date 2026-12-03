// Console: a home screen for the TV that lists the nxnative games in /Applications and is driven by a game controller.
// It runs in the background from login (LaunchAgent, --hidden) and comes to the front when a controller connects, when it is opened
// again, or when a game started from it ends. A starts the selected game without its settings window; X opens its settings, Y its mods and cheats; + opens the options;
// holding HOME (1.2 s) while a game runs quits the game and comes back here. Arrows, Return, Escape and Tab do the same on a keyboard.
// --snapshot <file.png> draws the screen into a PNG at 1920x1080 and exits (to check the look without taking over the screen).
import AppKit
import SwiftUI
import GameController
import IOKit.ps
import IOKit.hid
import IOBluetooth
import ApplicationServices
import CoreAudio

let cyan = Color(red: 0.0, green: 0.76, blue: 0.89)
let gamePrefix = "org.nxnative."
// Games from other ports, by bundle identifier: one per line in ~/Library/Application Support/Console/extra.txt
let extraIDs: Set<String> = {
    var ids: Set<String> = []
    let f = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Console/extra.txt")
    for l in ((try? String(contentsOf: f, encoding: .utf8)) ?? "").split(separator: "\n") {
        let t = l.trimmingCharacters(in: .whitespaces); if !t.isEmpty && !t.hasPrefix("#") { ids.insert(t) }
    }
    return ids
}()
// The text in the Mac's language (System Settings > General > Language & Region), English for a language it has no text in.
// --lang <code> picks one (to check a translation).
let strings: [String: [String: String]] = [
    "en": ["noGames": "No games found in Applications", "connect": "Connect a controller", "play": "Play", "options": "Options",
           "homeHint": "Hold in a game: back here", "close": "B: close", "m0": "Play with the game's settings", "m1": "Refresh the list",
           "m2": "Swap the A and B buttons", "m3": "Exit to the desktop", "m4": "Put the Mac to sleep", "m5": "Turn off the controller and exit",
           "m6": "Mods and cheats", "mods": "Mods", "cheats": "Cheats", "noAddons": "No mods or cheats for this game", "nextStart": "Changes apply the next time the game starts", "onOff": "A: on / off", "on": "On", "off": "Off", "saveFailed": "Could not save the change",
           "m7": "Game settings", "m8": "Change player", "player": "Player %d", "players": "Who is playing?", "minutes": "%d min played", "hours": "%d h %d min played", "basic": "Settings", "advanced": "More settings", "change": "◀ ▶: change", "choose": "◀ ▶ and A: choose", "noSettings": "This game has no settings to change here", "needs": "needs %@"],
    "es": ["noGames": "No hay juegos en Aplicaciones", "connect": "Conecta un mando", "play": "Jugar", "options": "Opciones",
           "homeHint": "Mantener en el juego: volver aquí", "close": "B: cerrar", "m0": "Jugar con los ajustes del juego", "m1": "Actualizar la lista",
           "m2": "Intercambiar los botones A y B", "m3": "Salir al escritorio", "m4": "Poner el Mac en reposo", "m5": "Apagar el mando y salir",
           "m6": "Mods y trucos", "mods": "Mods", "cheats": "Trucos", "noAddons": "Este juego no tiene mods ni trucos", "nextStart": "Los cambios se aplican la próxima vez que abras el juego", "onOff": "A: activar / desactivar", "on": "Sí", "off": "No", "saveFailed": "No se pudo guardar el cambio",
           "m7": "Ajustes del juego", "m8": "Cambiar de jugador", "player": "Jugador %d", "players": "¿Quién juega?", "minutes": "%d min jugados", "hours": "%d h %d min jugadas", "basic": "Ajustes", "advanced": "Más ajustes", "change": "◀ ▶: cambiar", "choose": "◀ ▶ y A: elegir", "noSettings": "Este juego no tiene ajustes que cambiar aquí", "needs": "necesita %@"],
    "fr": ["noGames": "Aucun jeu dans Applications", "connect": "Connectez une manette", "play": "Jouer", "options": "Options",
           "homeHint": "Maintenir en jeu : revenir ici", "close": "B : fermer", "m0": "Jouer avec les réglages du jeu", "m1": "Actualiser la liste",
           "m2": "Inverser les boutons A et B", "m3": "Quitter vers le bureau", "m4": "Suspendre le Mac", "m5": "Éteindre la manette et quitter",
           "m6": "Mods et codes", "mods": "Mods", "cheats": "Codes", "noAddons": "Aucun mod ni code pour ce jeu", "nextStart": "Les changements s'appliquent au prochain lancement du jeu", "onOff": "A : activer / désactiver", "on": "Oui", "off": "Non", "saveFailed": "Impossible d'enregistrer le changement",
           "m7": "Réglages du jeu", "m8": "Changer de joueur", "player": "Joueur %d", "players": "Qui joue ?", "minutes": "%d min de jeu", "hours": "%d h %d min de jeu", "basic": "Réglages", "advanced": "Plus de réglages", "change": "◀ ▶ : changer", "choose": "◀ ▶ et A : choisir", "noSettings": "Aucun réglage à changer ici pour ce jeu", "needs": "requiert %@"],
    "de": ["noGames": "Keine Spiele in Programme", "connect": "Controller verbinden", "play": "Spielen", "options": "Optionen",
           "homeHint": "Im Spiel halten: hierher zurück", "close": "B: schließen", "m0": "Mit den Spieleinstellungen spielen", "m1": "Liste aktualisieren",
           "m2": "Tasten A und B tauschen", "m3": "Zum Schreibtisch", "m4": "Mac in den Ruhezustand", "m5": "Controller ausschalten und beenden",
           "m6": "Mods und Cheats", "mods": "Mods", "cheats": "Cheats", "noAddons": "Keine Mods oder Cheats für dieses Spiel", "nextStart": "Änderungen gelten beim nächsten Spielstart", "onOff": "A: ein / aus", "on": "Ein", "off": "Aus", "saveFailed": "Änderung konnte nicht gespeichert werden",
           "m7": "Spieleinstellungen", "m8": "Spieler wechseln", "player": "Spieler %d", "players": "Wer spielt?", "minutes": "%d Min. gespielt", "hours": "%d Std. %d Min. gespielt", "basic": "Einstellungen", "advanced": "Weitere Einstellungen", "change": "◀ ▶: ändern", "choose": "◀ ▶ und A: wählen", "noSettings": "Für dieses Spiel gibt es hier keine Einstellungen", "needs": "braucht %@"],
    "it": ["noGames": "Nessun gioco in Applicazioni", "connect": "Collega un controller", "play": "Gioca", "options": "Opzioni",
           "homeHint": "Tieni premuto nel gioco: torna qui", "close": "B: chiudi", "m0": "Gioca con le impostazioni del gioco", "m1": "Aggiorna l'elenco",
           "m2": "Scambia i pulsanti A e B", "m3": "Esci alla scrivania", "m4": "Metti il Mac in stop", "m5": "Spegni il controller ed esci",
           "m6": "Mod e trucchi", "mods": "Mod", "cheats": "Trucchi", "noAddons": "Nessuna mod o trucco per questo gioco", "nextStart": "Le modifiche valgono dal prossimo avvio del gioco", "onOff": "A: attiva / disattiva", "on": "Sì", "off": "No", "saveFailed": "Impossibile salvare la modifica",
           "m7": "Impostazioni del gioco", "m8": "Cambia giocatore", "player": "Giocatore %d", "players": "Chi gioca?", "minutes": "%d min di gioco", "hours": "%d h %d min di gioco", "basic": "Impostazioni", "advanced": "Altre impostazioni", "change": "◀ ▶: cambia", "choose": "◀ ▶ e A: scegli", "noSettings": "Nessuna impostazione da cambiare qui", "needs": "richiede %@"],
    "pt": ["noGames": "Nenhum jogo em Aplicativos", "connect": "Conecte um controle", "play": "Jogar", "options": "Opções",
           "homeHint": "Segure no jogo: voltar aqui", "close": "B: fechar", "m0": "Jogar com os ajustes do jogo", "m1": "Atualizar a lista",
           "m2": "Trocar os botões A e B", "m3": "Sair para a mesa", "m4": "Colocar o Mac em repouso", "m5": "Desligar o controle e sair",
           "m6": "Mods e truques", "mods": "Mods", "cheats": "Truques", "noAddons": "Nenhum mod ou truque para este jogo", "nextStart": "As mudanças valem na próxima vez que o jogo abrir", "onOff": "A: ligar / desligar", "on": "Sim", "off": "Não", "saveFailed": "Não foi possível salvar a mudança",
           "m7": "Ajustes do jogo", "m8": "Trocar de jogador", "player": "Jogador %d", "players": "Quem vai jogar?", "minutes": "%d min jogados", "hours": "%d h %d min jogadas", "basic": "Ajustes", "advanced": "Mais ajustes", "change": "◀ ▶: mudar", "choose": "◀ ▶ e A: escolher", "noSettings": "Este jogo não tem ajustes para mudar aqui", "needs": "precisa de %@"],
]
let lang: String = {
    let a = CommandLine.arguments
    if let i = a.firstIndex(of: "--lang"), i + 1 < a.count { return a[i + 1] }
    let code = String((Locale.preferredLanguages.first ?? "en").prefix(2))
    return strings[code] != nil ? code : "en"
}()
func L(_ k: String) -> String { strings[lang]?[k] ?? strings["en"]?[k] ?? k }

func isGame(_ id: String?) -> Bool { guard let id else { return false }; return id.hasPrefix(gamePrefix) || extraIDs.contains(id) }

struct Game: Identifiable { let id: String; let name: String; let url: URL; let icon: NSImage; let tile: NSImage }

// MARK: mods and cheats
// What nxnative reads at a game's launch, in ~/Library/Application Support/nxnative/<title ID>/:
//  - mods: each folder of mods/ (with a romfs/ or exefs/ inside) is switched on by listing its romfs folder in the DM_ROMFS_OVERLAY= line of env.txt
//    (folders separated by ":", the first one wins when two mods have the same file). A folder whose name starts with "00_" holds files several mods
//    share (a merged size table, merged texts): it is not listed here and stays on, first, while any mod is on.
//    The order is kept per game (modOrder.<title ID>): a mod switched off and on again goes back to its place, so the one meant to win still wins.
//  - cheats: cheats/<build ID>.txt (Atmosphère format: a [Name] line before each cheat's codes; {Name} is always on), with the ones switched on
//    listed in <build ID>.enabled, one name per line (a repeated name's later entries are "Name #2", "Name #3", ...), as nxnative's Cheats menu keeps them.
struct Addon { enum Kind { case mod, cheat }; let kind: Kind; let key: String; let name: String; var on: Bool }

func titleID(_ bundleID: String) -> String? {
    guard bundleID.hasPrefix(gamePrefix) else { return nil }
    let t = bundleID.dropFirst(gamePrefix.count).uppercased()
    return t.count == 16 && t.allSatisfy(\.isHexDigit) ? t : nil
}

struct Addons {
    let dir: URL
    var envURL: URL { dir.appendingPathComponent("env.txt") }
    var modsDir: URL { dir.appendingPathComponent("mods") }
    var cheatsDir: URL { dir.appendingPathComponent("cheats") }
    let orderKey: String

    init?(_ bundleID: String) {
        guard let t = titleID(bundleID) else { return nil }
        dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/nxnative/" + t)
        orderKey = "modOrder." + t
    }

    static func prettyName(_ folder: String) -> String {   // "09_beavis" → "Beavis", "mkw_300cc" → "Mkw 300cc"
        var s = folder
        if let r = s.range(of: #"^\d+[a-z]?_"#, options: .regularExpression) { s.removeSubrange(r) }
        s = s.replacingOccurrences(of: "_", with: " ")
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    func overlayRoots() -> [String] {
        let lines = ((try? String(contentsOf: envURL, encoding: .utf8)) ?? "").components(separatedBy: "\n")
        guard let l = lines.first(where: { $0.hasPrefix("DM_ROMFS_OVERLAY=") }) else { return [] }
        return l.dropFirst("DM_ROMFS_OVERLAY=".count).split(separator: ":").map(String.init).filter { !$0.isEmpty }
    }

    func folders() -> [String] {
        let fm = FileManager.default
        return ((try? fm.contentsOfDirectory(atPath: modsDir.path)) ?? []).filter { f in
            var d: ObjCBool = false
            return !f.hasPrefix(".") && fm.fileExists(atPath: modsDir.appendingPathComponent(f).path, isDirectory: &d) && d.boolValue
                && (fm.fileExists(atPath: modsDir.appendingPathComponent(f + "/romfs").path) || fm.fileExists(atPath: modsDir.appendingPathComponent(f + "/exefs").path))
        }.sorted()
    }

    func root(_ f: String) -> String { modsDir.appendingPathComponent(f + "/romfs").path }

    // All mod folders in winning order: the order kept for this game, else the order of env.txt, then the rest by name
    func order(_ all: [String]) -> [String] {
        let envFolders = overlayRoots().compactMap { r in all.first { root($0) == r } }
        let kept = (UserDefaults.standard.stringArray(forKey: orderKey) ?? []).filter(all.contains)
        var out = kept.isEmpty ? envFolders : kept
        for f in all where !out.contains(f) { out.append(f) }
        let base = out.filter { $0.hasPrefix("00_") }
        return base + out.filter { !$0.hasPrefix("00_") }
    }

    func cheatFile() -> URL? {
        let fm = FileManager.default
        let txts = ((try? fm.contentsOfDirectory(at: cheatsDir, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []).filter {
            $0.pathExtension.lowercased() == "txt" && $0.deletingPathExtension().lastPathComponent.count == 16 && $0.deletingPathExtension().lastPathComponent.allSatisfy(\.isHexDigit)
        }
        func date(_ u: URL) -> Date { (try? u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
        let withEnabled = txts.filter { fm.fileExists(atPath: $0.deletingPathExtension().path + ".enabled") }
        return (withEnabled.isEmpty ? txts : withEnabled).max { date($0) < date($1) }
    }

    func load() -> [Addon] {
        var out: [Addon] = []
        let all = folders(), on = Set(overlayRoots())
        for f in order(all) where !f.hasPrefix("00_") { out.append(Addon(kind: .mod, key: f, name: Self.prettyName(f), on: on.contains(root(f)))) }
        if let cf = cheatFile() {
            let enabled = Set(((try? String(contentsOf: URL(fileURLWithPath: cf.deletingPathExtension().path + ".enabled"), encoding: .utf8)) ?? "")
                .components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
            var seen: [String: Int] = [:]
            for l in ((try? String(contentsOf: cf, encoding: .utf8)) ?? "").components(separatedBy: .newlines) {
                let t = l.trimmingCharacters(in: .whitespaces)
                guard t.hasPrefix("["), t.hasSuffix("]"), t.count > 2 else { continue }
                let name = String(t.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                let n = (seen[name] ?? 0) + 1; seen[name] = n
                let key = n == 1 ? name : "\(name) #\(n)"
                let shown = key.replacingOccurrences(of: #"\s*\((made|by)[^)]*\)"#, with: "", options: .regularExpression)   // "(made by …)" credits stay in the file
                out.append(Addon(kind: .cheat, key: key, name: shown.isEmpty ? key : shown, on: enabled.contains(key)))
            }
        }
        return out
    }

    // Writes what the list says: the mods' line of env.txt (other lines and folders outside mods/ kept) and the cheats' .enabled file
    func save(_ list: [Addon]) throws {
        let all = folders(), ord = order(all)
        UserDefaults.standard.set(ord, forKey: orderKey)
        let onMods = Set(list.filter { $0.kind == .mod && $0.on }.map(\.key))
        var roots = onMods.isEmpty ? [] : ord.filter { $0.hasPrefix("00_") || onMods.contains($0) }.map(root)
        let mine = Set(all.map(root))
        roots += overlayRoots().filter { !mine.contains($0) }   // a folder elsewhere that someone listed by hand stays, after these
        var lines = ((try? String(contentsOf: envURL, encoding: .utf8)) ?? "").components(separatedBy: "\n")
        if lines.last == "" { lines.removeLast() }
        let newLine = roots.isEmpty ? nil : "DM_ROMFS_OVERLAY=" + roots.joined(separator: ":")
        if let i = lines.firstIndex(where: { $0.hasPrefix("DM_ROMFS_OVERLAY=") }) {
            if let n = newLine { lines[i] = n } else { lines.remove(at: i) }
        } else if let n = newLine { lines.append(n) }
        if lines.isEmpty, !FileManager.default.fileExists(atPath: envURL.path) {} else {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try (lines.joined(separator: "\n") + (lines.isEmpty ? "" : "\n")).write(to: envURL, atomically: true, encoding: .utf8)
        }
        if let cf = cheatFile() {
            let names = list.filter { $0.kind == .cheat && $0.on }.map(\.key)
            try (names.joined(separator: "\n") + (names.isEmpty ? "" : "\n")).write(to: URL(fileURLWithPath: cf.deletingPathExtension().path + ".enabled"), atomically: true, encoding: .utf8)
        }
    }
}

// The tile as the screen shows it, drawn once: the picture with rounded corners and its drop shadow, on a canvas TILE_PAD larger on each side.
// SwiftUI drawing a blurred shadow per tile on every frame of a move made the screen stutter at TV resolution.
let TILE_PAD: CGFloat = 0.10
func bakedTile(_ img: NSImage) -> NSImage {
    let S: CGFloat = 512, P = S * TILE_PAD, side = S + 2 * P
    let out = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
        let r = NSRect(x: P, y: P, width: S, height: S), path = NSBezierPath(roundedRect: r, xRadius: S * 0.03, yRadius: S * 0.03)
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow(); sh.shadowColor = NSColor.black.withAlphaComponent(0.5); sh.shadowBlurRadius = S * 0.04; sh.shadowOffset = NSSize(width: 0, height: -S * 0.02)
        sh.set(); NSColor.black.setFill(); path.fill()
        NSGraphicsContext.restoreGraphicsState()
        path.addClip(); img.draw(in: r)
        return true
    }
    var rect = NSRect(x: 0, y: 0, width: side, height: side)
    guard let cg = out.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return out }
    return NSImage(cgImage: cg, size: out.size)   // a bitmap now, not a drawing handler run again at each draw
}

// The icon of an app as a square tile picture. Icons drawn as a macOS rounded square with a transparent margin (the ones made from
// box art) are cropped to the inside of that square, so that every tile is a full square picture like the game icons from the games' own data.
func tileImage(_ url: URL) -> NSImage {
    var img: NSImage?
    if let f = Bundle(url: url)?.object(forInfoDictionaryKey: "CFBundleIconFile") as? String {
        img = NSImage(contentsOf: url.appendingPathComponent("Contents/Resources/" + (f.hasSuffix(".icns") ? f : f + ".icns")))
    }
    let base = img ?? NSWorkspace.shared.icon(forFile: url.path)
    var r = NSRect(x: 0, y: 0, width: 1024, height: 1024)
    guard let cg = base.cgImage(forProposedRect: &r, context: nil, hints: nil) else { return base }
    let w = cg.width, h = cg.height
    if let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                           bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
        ctx.draw(cg, in: CGRect(x: -2, y: 3 - CGFloat(h), width: CGFloat(w), height: CGFloat(h)))   // the pixel 2,2 from the top left
        if let d = ctx.data, d.load(fromByteOffset: 3, as: UInt8.self) < 16 {
            let s = CGFloat(w) / 1024
            if let c = cg.cropping(to: CGRect(x: 154 * s, y: 164 * s, width: 716 * s, height: 716 * s)) { return NSImage(cgImage: c, size: NSSize(width: 512, height: 512)) }
        }
    }
    return NSImage(cgImage: cg, size: NSSize(width: 512, height: 512))
}


// MARK: game settings
// The settings of a game's launch window, from its Resources/dm/launcher.json, kept where nxnative's launcher keeps them: the app's preferences
// domain (its bundle ID), one string per setting under launcher.<VAR>, and only when it differs from the tested default (docs/frontends.md, Saved choices).
struct Setting {
    enum Kind { case choice, toggle, range }
    let env: String, label: String, kind: Kind, basic: Bool, def: String
    let options: [(String, String)]      // choice: (value, label); toggle: on and off
    let min: Double, max: Double, step: Double, needs: String?
    var value: String
    var shown: String {
        switch kind {
        case .choice: return T(options.first { $0.0 == value }?.1 ?? value)
        case .toggle: return value == options.first?.0 ? L("on") : L("off")
        case .range: return value
        }
    }
}

// The labels of the launch window in the Mac's language, for the settings most games have; anything else stays as nxnative writes it
let settingWords: [String: [String: String]] = [
    "es": ["Frame rate": "Fotogramas por segundo", "Console mode": "Modo de la consola", "Docked": "Sobremesa", "Handheld": "Portátil", "Game language": "Idioma del juego",
           "Display mode": "Pantalla", "Window": "Ventana", "Fullscreen": "Pantalla completa", "Game rumble": "Vibración", "Rumble strength": "Fuerza de la vibración",
           "Render scale": "Escala de render", "Upscaling": "Escalado", "Standard": "Estándar", "Game's upscaler": "Escalado del juego", "Texture filtering": "Filtrado de texturas",
           "Picture": "Imagen", "Fit": "Ajustar", "Fill": "Llenar", "Performance HUD": "Datos de rendimiento", "Dynamic resolution": "Resolución dinámica", "Microphone": "Micrófono",
           "Spanish": "Español", "Latin American Spanish": "Español de Latinoamérica", "American English": "Inglés de EE. UU.", "British English": "Inglés británico",
           "Japanese": "Japonés", "French": "Francés", "German": "Alemán", "Italian": "Italiano", "Portuguese": "Portugués", "Game": "Juego", "Off": "No", "On": "Sí"],
    "fr": ["Frame rate": "Images par seconde", "Console mode": "Mode de la console", "Docked": "Station d'accueil", "Handheld": "Portable", "Game language": "Langue du jeu",
           "Display mode": "Affichage", "Window": "Fenêtre", "Fullscreen": "Plein écran", "Game rumble": "Vibrations", "Render scale": "Échelle de rendu", "Spanish": "Espagnol", "French": "Français"],
    "de": ["Frame rate": "Bildrate", "Console mode": "Konsolenmodus", "Docked": "TV-Modus", "Handheld": "Handheld", "Game language": "Spielsprache",
           "Display mode": "Anzeige", "Window": "Fenster", "Fullscreen": "Vollbild", "Game rumble": "Vibration", "Render scale": "Renderskalierung", "German": "Deutsch"],
    "it": ["Frame rate": "Fotogrammi al secondo", "Console mode": "Modalità console", "Docked": "TV", "Handheld": "Portatile", "Game language": "Lingua del gioco",
           "Display mode": "Schermo", "Window": "Finestra", "Fullscreen": "Schermo intero", "Game rumble": "Vibrazione", "Italian": "Italiano"],
    "pt": ["Frame rate": "Quadros por segundo", "Console mode": "Modo do console", "Docked": "Na base", "Handheld": "Portátil", "Game language": "Idioma do jogo",
           "Display mode": "Tela", "Window": "Janela", "Fullscreen": "Tela cheia", "Game rumble": "Vibração", "Portuguese": "Português"],
]
func T(_ s: String) -> String { settingWords[lang]?[s] ?? s }

struct GameSettings {
    let domain: String
    let url: URL
    init?(_ g: Game) { guard g.id.hasPrefix(gamePrefix) else { return nil }; domain = g.id; url = g.url.appendingPathComponent("Contents/Resources/dm/launcher.json") }

    func load() -> [Setting] {
        guard let d = try? Data(contentsOf: url), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let list = j["settings"] as? [[String: Any]] else { return [] }
        CFPreferencesAppSynchronize(domain as CFString)
        var out: [Setting] = []
        for r in list {
            guard let env = r["env"] as? String, let label = r["label"] as? String, let k = r["kind"] as? String else { continue }
            let def = (r["default"] as? String) ?? "\(r["default"] ?? "")"
            var kind = Setting.Kind.choice, opts: [(String, String)] = []
            switch k {
            case "choice": opts = ((r["options"] as? [[Any]]) ?? []).compactMap { o in o.count >= 2 ? ("\(o[0])", "\(o[1])") : nil }; if opts.isEmpty { continue }
            case "toggle": kind = .toggle; opts = [("\(r["on"] ?? "1")", "On"), ("\(r["off"] ?? "0")", "Off")]
            case "range": kind = .range
            default: continue
            }
            let saved = CFPreferencesCopyAppValue(("launcher." + env) as CFString, domain as CFString)
            var v = saved.map { "\($0)" } ?? def
            if kind != .range, !opts.contains(where: { $0.0 == v }) { v = def }   // a value this build no longer offers: the launcher ignores it too
            out.append(Setting(env: env, label: label, kind: kind, basic: (r["level"] as? String) == "basic", def: def, options: opts,
                               min: (r["min"] as? Double) ?? 0, max: (r["max"] as? Double) ?? 1, step: (r["step"] as? Double) ?? 0.1, needs: r["needs"] as? String, value: v))
        }
        return out.filter(\.basic) + out.filter { !$0.basic }
    }

    // The next value one way (-1 / +1); written at once: removed when it is the default, as the launch window does
    func step(_ s: inout Setting, _ dir: Int) {
        switch s.kind {
        case .choice, .toggle:
            let i = s.options.firstIndex { $0.0 == s.value } ?? 0
            s.value = s.options[(i + dir + s.options.count) % s.options.count].0
        case .range:
            let cur = Double(s.value) ?? s.min, n = Swift.min(Swift.max(cur + Double(dir) * s.step, s.min), s.max)
            let decimals = s.step < 1 ? Swift.max(1, Int((-log10(s.step)).rounded(.up))) : 0
            s.value = String(format: "%.\(decimals)f", n)
        }
        let isDefault = s.kind == .range ? Double(s.value) == Double(s.def) : s.value == s.def
        CFPreferencesSetAppValue(("launcher." + s.env) as CFString, isDefault ? nil : s.value as CFString, domain as CFString)
        CFPreferencesAppSynchronize(domain as CFString)
    }
}

// MARK: players
// Four players, each with their own saves: player 1 plays with the game's usual save (Application Support/nxnative/<title ID>/save, the one a start
// from Finder uses), players 2 to 4 with profiles/<n>/save beside it, handed to the game's launcher as DM_SAVE in its launch environment.
// Their names: defaults write io.github.vtanco.console playerNames -array "Ana" "Luis" "Marta" "Pablo"
let playerColors: [Color] = [Color(red: 0.93, green: 0.25, blue: 0.25), Color(red: 0.2, green: 0.5, blue: 0.95), Color(red: 0.2, green: 0.75, blue: 0.4), Color(red: 0.98, green: 0.75, blue: 0.15)]
let playerSymbols = ["star.fill", "moon.fill", "leaf.fill", "bolt.fill"]
func playerName(_ i: Int) -> String {
    let names = UserDefaults.standard.stringArray(forKey: "playerNames") ?? []
    return i < names.count && !names[i].isEmpty ? names[i] : String(format: L("player"), i + 1)
}
func saveFolder(_ g: Game, player: Int) -> URL? {
    guard player > 0, let t = titleID(g.id) else { return nil }
    return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/nxnative/\(t)/profiles/\(player + 1)/save")
}

func playTimeText(_ secs: Double) -> String? {
    let m = Int(secs / 60); guard m >= 1 else { return nil }
    return m < 60 ? String(format: L("minutes"), m) : String(format: L("hours"), m / 60, m % 60)
}

final class Model: ObservableObject {
    @Published var games: [Game] = []
    @Published var sel = 0
    @Published var launching: Game?
    @Published var controller: String?
    @Published var now = Date()
    @Published var battery: Int?
    @Published var charging = false
    @Published var menuOpen = false
    @Published var menuSel = 0
    @Published var logo = false       // the opening: the logo on black
    @Published var logoIn = false     // the logo has come in
    @Published var revealed = true    // the bars and the tiles are in place (they come in one after another)
    @Published var addonsOpen = false // the selected game's mods and cheats
    @Published var addons: [Addon] = []
    @Published var addonsSel = 0
    @Published var addonsNote: String?
    @Published var settingsOpen = false   // the selected game's launch settings
    @Published var settings: [Setting] = []
    @Published var settingsSel = 0
    @Published var playersOpen = false    // who is playing
    @Published var playersSel = 0
    @Published var player = UserDefaults.standard.integer(forKey: "player") { didSet { UserDefaults.standard.set(player, forKey: "player") } }
    @Published var padBattery: Int?       // the controller's battery, when it reports one
    @Published var padCharging = false
    var playTime: [String: Double] {
        get { UserDefaults.standard.dictionary(forKey: "playTime") as? [String: Double] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "playTime") }
    }
    let menuItems = ["m7", "m6", "m8", "m0", "m1", "m2", "m3", "m5", "m4"].map { L($0) }   // the order on screen

    var lastPlayed: [String: Double] {
        get { UserDefaults.standard.dictionary(forKey: "lastPlayed") as? [String: Double] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "lastPlayed") }
    }

    // The covers made once per app (by its path and modification time), so coming up redraws none of them: reading and baking all of them
    // held the screen up 0.6 s before its opening
    var covers: [String: (Date, NSImage, NSImage)] = [:]

    func scan() {
        let fm = FileManager.default; var out: [Game] = []; var seen = Set<String>()
        for d in [URL(fileURLWithPath: "/Applications"), fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications")] {
            for u in (try? fm.contentsOfDirectory(at: d, includingPropertiesForKeys: nil)) ?? [] where u.pathExtension == "app" {
                guard let b = Bundle(url: u), let id = b.bundleIdentifier, isGame(id), !seen.contains(id) else { continue }
                seen.insert(id)
                let mtime = (try? fm.attributesOfItem(atPath: u.path)[.modificationDate] as? Date) ?? .distantPast
                let icon: NSImage, tile: NSImage
                if let c = covers[u.path], c.0 == mtime { (icon, tile) = (c.1, c.2) }
                else { icon = tileImage(u); tile = bakedTile(icon); covers[u.path] = (mtime, icon, tile) }
                out.append(Game(id: id, name: u.deletingPathExtension().lastPathComponent, url: u, icon: icon, tile: tile))
            }
        }
        let lp = lastPlayed
        out.sort { let a = lp[$0.id] ?? 0, b = lp[$1.id] ?? 0; return a != b ? a > b : $0.name < $1.name }
        games = out
        if sel >= games.count { sel = max(0, games.count - 1) }
    }

    func readBattery() {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { battery = nil; return }
        for ps in list {
            if let d = IOPSGetPowerSourceDescription(info, ps)?.takeUnretainedValue() as? [String: Any], let cur = d[kIOPSCurrentCapacityKey] as? Int {
                battery = cur; charging = (d[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
            }
        }
    }
}

struct HomeView: View {
    @ObservedObject var m: Model
    var snapshot = false   // ImageRenderer draws no ScrollView content: the snapshot lays the row out without one

    func font(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w, design: .rounded) }

    var body: some View {
        GeometryReader { geo in
            let H = geo.size.height, tile = H * 0.30
            ZStack {
                LinearGradient(colors: [Color(white: 0.20), Color(white: 0.13)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                VStack(spacing: 0) {
                    topBar(H)
                        .opacity(m.revealed ? 1 : 0).offset(y: m.revealed ? 0 : -H * 0.04)
                        .animation(.easeOut(duration: 0.5).delay(0.05), value: m.revealed)
                    Spacer()
                    if m.games.isEmpty {
                        Text(L("noGames")).font(font(H * 0.035)).foregroundColor(.gray)
                    } else if snapshot {
                        HStack(alignment: .bottom, spacing: tile * 0.09) {
                            ForEach(Array(m.games.enumerated()), id: \.element.id) { i, g in tileView(g, i, tile, H) }
                        }
                        .padding(.horizontal, H * 0.09).padding(.vertical, H * 0.05)
                        .frame(width: geo.size.width, alignment: .leading).clipped()
                    } else {
                        ScrollViewReader { proxy in
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .bottom, spacing: tile * 0.09) {
                                    ForEach(Array(m.games.enumerated()), id: \.element.id) { i, g in
                                        tileView(g, i, tile, H).id(i)
                                    }
                                }
                                .padding(.horizontal, H * 0.09).padding(.vertical, H * 0.05)
                            }
                            .onChange(of: m.sel) { _, new in withAnimation(.easeOut(duration: 0.18)) { proxy.scrollTo(new, anchor: .center) } }
                            .onAppear { proxy.scrollTo(m.sel, anchor: .center) }
                        }
                    }
                    Spacer()
                    bottomBar(H)
                        .opacity(m.revealed ? 1 : 0).offset(y: m.revealed ? 0 : H * 0.04)
                        .animation(.easeOut(duration: 0.5).delay(0.15), value: m.revealed)
                }
                if m.logo { logoView(H).transition(.asymmetric(insertion: .identity, removal: .opacity.combined(with: .scale(scale: 1.12)))) }
                if let g = m.launching { launchingView(g, H).transition(.opacity) }
                if m.menuOpen { menuView(H).transition(.opacity) }
                if m.addonsOpen { addonsView(H).transition(.opacity) }
                if m.settingsOpen { settingsView(H).transition(.opacity) }
                if m.playersOpen { playersView(H).transition(.opacity) }
            }
            .animation(.easeOut(duration: 0.2), value: m.menuOpen)
            .animation(.easeOut(duration: 0.2), value: m.addonsOpen)
            .animation(.easeOut(duration: 0.2), value: m.settingsOpen)
            .animation(.easeOut(duration: 0.2), value: m.playersOpen)
            .animation(.easeIn(duration: 0.45), value: m.logo)
            .animation(.easeOut(duration: 0.25), value: m.launching?.id)
        }
    }

    func topBar(_ H: CGFloat) -> some View {
        HStack(spacing: H * 0.02) {
            avatar(m.player, H * 0.062)
            Text(playerName(m.player)).font(font(H * 0.028, .medium))
            Spacer()
            if let b = m.padBattery {
                HStack(spacing: H * 0.006) {
                    Image(systemName: "gamecontroller.fill").font(.system(size: H * 0.026))
                    Text("\(b)%").font(font(H * 0.026))
                    if m.padCharging { Image(systemName: "bolt.fill").font(.system(size: H * 0.02)) }
                }
                .foregroundColor(b <= 15 && !m.padCharging ? .red : .white)
                .padding(.trailing, H * 0.015)
            }
            Text(m.now, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)).font(font(H * 0.032, .medium))
            if let b = m.battery {
                HStack(spacing: H * 0.006) {
                    Text("\(b)%").font(font(H * 0.026))
                    Image(systemName: m.charging ? "battery.100.bolt" : b > 70 ? "battery.100" : b > 40 ? "battery.75" : b > 15 ? "battery.25" : "battery.0")
                        .font(.system(size: H * 0.03))
                }
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, H * 0.06).padding(.top, H * 0.045)
    }

    func tileView(_ g: Game, _ i: Int, _ tile: CGFloat, _ H: CGFloat) -> some View {
        let on = i == m.sel
        return VStack(alignment: .leading, spacing: H * 0.018) {
            VStack(alignment: .leading, spacing: H * 0.004) {
                Text(g.name).font(font(H * 0.032, .medium)).foregroundColor(cyan).lineLimit(1).fixedSize()
                Text(playTimeText(m.playTime[g.id] ?? 0) ?? " ").font(font(H * 0.022)).foregroundColor(Color(white: 0.7)).lineLimit(1).fixedSize()
            }
            .frame(width: tile, alignment: .leading).opacity(on ? 1 : 0)
            Image(nsImage: g.tile).resizable().interpolation(.high)
                .frame(width: tile * (1 + 2 * TILE_PAD), height: tile * (1 + 2 * TILE_PAD)).padding(-tile * TILE_PAD)
                .overlay(RoundedRectangle(cornerRadius: tile * 0.05).stroke(on ? cyan : .clear, lineWidth: H * 0.006).padding(-H * 0.009))
                .scaleEffect(on ? 1.04 : 1)
                .animation(.easeOut(duration: 0.15), value: on)
        }
        .opacity(m.revealed ? 1 : 0).offset(y: m.revealed ? 0 : H * 0.10).scaleEffect(m.revealed ? 1 : 0.9)
        .animation(.spring(response: 0.6, dampingFraction: 0.78).delay(0.08 + Double(min(i, 8)) * 0.07), value: m.revealed)
    }

    func logoView(_ H: CGFloat) -> some View {
        let red = LinearGradient(colors: [Color(red: 0.97, green: 0.18, blue: 0.18), Color(red: 0.76, green: 0.04, blue: 0.08)], startPoint: .top, endPoint: .bottom)
        return ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [Color(red: 0.9, green: 0.1, blue: 0.12).opacity(m.logoIn ? 0.28 : 0), .clear], center: .center, startRadius: 0, endRadius: H * 0.6)
                .ignoresSafeArea()
            VStack(spacing: H * 0.04) {
                RoundedRectangle(cornerRadius: H * 0.05).fill(red).frame(width: H * 0.22, height: H * 0.22)
                    .overlay(Image(systemName: "gamecontroller.fill").font(.system(size: H * 0.105, weight: .semibold)).foregroundColor(.white))
                    .shadow(color: Color.red.opacity(m.logoIn ? 0.55 : 0), radius: H * 0.05)
                    .rotationEffect(.degrees(m.logoIn ? 0 : -12))
                Text("CONSOLE").font(font(H * 0.04, .heavy)).foregroundColor(.white).tracking(m.logoIn ? H * 0.012 : H * 0.04)
                    .opacity(m.logoIn ? 1 : 0)
            }
            .scaleEffect(m.logoIn ? 1 : 0.6).opacity(m.logoIn ? 1 : 0).blur(radius: m.logoIn ? 0 : H * 0.015)
        }
        .animation(.spring(response: 0.7, dampingFraction: 0.7), value: m.logoIn)
    }

    func hint(_ symbol: String, _ text: String, _ H: CGFloat) -> some View {
        HStack(spacing: H * 0.008) { Image(systemName: symbol).font(.system(size: H * 0.032)); Text(text).font(font(H * 0.024)) }
    }

    func bottomBar(_ H: CGFloat) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1).padding(.horizontal, H * 0.04)
            HStack(spacing: H * 0.035) {
                Image(systemName: "gamecontroller.fill").font(.system(size: H * 0.03)).foregroundColor(m.controller == nil ? .gray : cyan)
                Text(m.controller ?? L("connect")).font(font(H * 0.024))
                Spacer()
                hint("a.circle.fill", L("play"), H)
                hint("x.circle.fill", L("basic"), H)
                hint("y.circle.fill", L("m6"), H)
                hint("plus.circle.fill", L("options"), H)
                hint("house.circle.fill", L("homeHint"), H)
            }
            .foregroundColor(.white).padding(.horizontal, H * 0.06).frame(height: H * 0.10)
        }
    }

    func launchingView(_ g: Game, _ H: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()
            VStack(spacing: H * 0.03) {
                Image(nsImage: g.icon).resizable().interpolation(.high).frame(width: H * 0.3, height: H * 0.3)
                    .clipShape(RoundedRectangle(cornerRadius: H * 0.012))
                Text(g.name).font(font(H * 0.04, .semibold)).foregroundColor(.white)
                ProgressView().controlSize(.large).tint(.white)
            }
        }
    }

    func menuView(_ H: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(alignment: .leading, spacing: H * 0.012) {
                Text(L("options")).font(font(H * 0.04, .bold)).foregroundColor(.white).padding(.bottom, H * 0.01)
                ForEach(m.menuItems.indices, id: \.self) { i in
                    Text(m.menuItems[i]).font(font(H * 0.03)).foregroundColor(.white)
                        .padding(.horizontal, H * 0.025).padding(.vertical, H * 0.014)
                        .frame(width: H * 0.75, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: H * 0.012).fill(i == m.menuSel ? cyan.opacity(0.22) : .clear))
                        .overlay(RoundedRectangle(cornerRadius: H * 0.012).stroke(i == m.menuSel ? cyan : .clear, lineWidth: H * 0.004))
                }
                Text(L("close")).font(font(H * 0.022)).foregroundColor(.gray).padding(.top, H * 0.01)
            }
            .padding(H * 0.045)
            .background(RoundedRectangle(cornerRadius: H * 0.025).fill(Color(white: 0.21)))
        }
    }

    // The selected game's mods and cheats, each switched on or off with A; written at once, used at the game's next start
    func addonsView(_ H: CGFloat) -> some View {
        let g = m.games.indices.contains(m.sel) ? m.games[m.sel] : nil
        return ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(alignment: .leading, spacing: H * 0.012) {
                HStack(spacing: H * 0.02) {
                    if let g { Image(nsImage: g.icon).resizable().interpolation(.high).frame(width: H * 0.07, height: H * 0.07).clipShape(RoundedRectangle(cornerRadius: H * 0.01)) }
                    VStack(alignment: .leading, spacing: H * 0.004) {
                        Text(L("m6")).font(font(H * 0.04, .bold)).foregroundColor(.white)
                        if let g { Text(g.name).font(font(H * 0.024)).foregroundColor(cyan).lineLimit(1) }
                    }
                }
                .padding(.bottom, H * 0.01)
                if m.addons.isEmpty {
                    Text(L("noAddons")).font(font(H * 0.028)).foregroundColor(.gray).frame(width: H * 1.05, alignment: .leading).padding(.vertical, H * 0.04)
                } else if snapshot {
                    VStack(alignment: .leading, spacing: H * 0.006) { ForEach(Array(m.addons.prefix(9).enumerated()), id: \.offset) { i, a in addonRow(a, i, H) } }
                } else {
                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(alignment: .leading, spacing: H * 0.006) {
                                ForEach(Array(m.addons.enumerated()), id: \.offset) { i, a in addonRow(a, i, H).id(i) }
                            }
                        }
                        .frame(height: H * 0.58)
                        .onChange(of: m.addonsSel) { _, new in withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo(new, anchor: .center) } }
                        .onAppear { proxy.scrollTo(m.addonsSel, anchor: .center) }
                    }
                }
                Text(m.addonsNote ?? L("nextStart")).font(font(H * 0.022)).foregroundColor(m.addonsNote == nil ? .gray : .orange).padding(.top, H * 0.01)
                HStack(spacing: H * 0.03) {
                    if !m.addons.isEmpty { Text(L("onOff")) }
                    Text(L("close"))
                }
                .font(font(H * 0.022)).foregroundColor(.gray)
            }
            .padding(H * 0.045)
            .background(RoundedRectangle(cornerRadius: H * 0.025).fill(Color(white: 0.21)))
        }
    }

    func avatar(_ i: Int, _ size: CGFloat) -> some View {
        Circle().fill(playerColors[i % 4]).frame(width: size, height: size)
            .overlay(Image(systemName: playerSymbols[i % 4]).font(.system(size: size * 0.45, weight: .bold)).foregroundColor(.white))
    }

    func panel<C: View>(_ H: CGFloat, @ViewBuilder _ c: () -> C) -> some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(alignment: .leading, spacing: H * 0.012) { c() }
                .padding(H * 0.045)
                .background(RoundedRectangle(cornerRadius: H * 0.025).fill(Color(white: 0.21)))
        }
    }

    func gameHeader(_ title: String, _ H: CGFloat) -> some View {
        let g = m.games.indices.contains(m.sel) ? m.games[m.sel] : nil
        return HStack(spacing: H * 0.02) {
            if let g { Image(nsImage: g.icon).resizable().interpolation(.high).frame(width: H * 0.07, height: H * 0.07).clipShape(RoundedRectangle(cornerRadius: H * 0.01)) }
            VStack(alignment: .leading, spacing: H * 0.004) {
                Text(title).font(font(H * 0.04, .bold)).foregroundColor(.white)
                if let g { Text(g.name).font(font(H * 0.024)).foregroundColor(cyan).lineLimit(1) }
            }
        }
        .padding(.bottom, H * 0.01)
    }

    // The selected game's launch settings: ◀ ▶ (or A) changes the selected one, written at once
    func settingsView(_ H: CGFloat) -> some View {
        panel(H) {
            gameHeader(L("m7"), H)
            if m.settings.isEmpty {
                Text(L("noSettings")).font(font(H * 0.028)).foregroundColor(.gray).frame(width: H * 1.05, alignment: .leading).padding(.vertical, H * 0.04)
            } else if snapshot {
                VStack(alignment: .leading, spacing: H * 0.006) { ForEach(Array(m.settings.prefix(9).enumerated()), id: \.offset) { i, s in settingRow(s, i, H) } }
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: H * 0.006) { ForEach(Array(m.settings.enumerated()), id: \.offset) { i, s in settingRow(s, i, H).id(i) } }
                    }
                    .frame(height: H * 0.58)
                    .onChange(of: m.settingsSel) { _, new in withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo(new, anchor: .center) } }
                    .onAppear { proxy.scrollTo(m.settingsSel, anchor: .center) }
                }
            }
            Text(L("nextStart")).font(font(H * 0.022)).foregroundColor(.gray).padding(.top, H * 0.01)
            HStack(spacing: H * 0.03) { if !m.settings.isEmpty { Text(L("change")) }; Text(L("close")) }.font(font(H * 0.022)).foregroundColor(.gray)
        }
    }

    func settingRow(_ s: Setting, _ i: Int, _ H: CGFloat) -> some View {
        let on = i == m.settingsSel
        let header = i == 0 || m.settings[i - 1].basic != s.basic
        let blocked = s.needs.map { need -> Bool in
            let parts = need.split(separator: "=", maxSplits: 1).map(String.init)
            guard parts.count == 2, let other = m.settings.first(where: { $0.env == parts[0] }) else { return false }
            return other.value != parts[1]
        } ?? false
        return VStack(alignment: .leading, spacing: H * 0.006) {
            if header {
                Text(s.basic ? L("basic") : L("advanced")).font(font(H * 0.024, .semibold)).foregroundColor(.gray)
                    .padding(.top, i == 0 ? 0 : H * 0.016).padding(.leading, H * 0.025)
            }
            HStack(spacing: H * 0.02) {
                Text(T(s.label)).font(font(H * 0.027)).foregroundColor(blocked ? .gray : .white).lineLimit(1)
                Spacer(minLength: H * 0.02)
                HStack(spacing: H * 0.012) {
                    if on { Image(systemName: "chevron.left").font(.system(size: H * 0.018, weight: .bold)) }
                    Text(s.shown).font(font(H * 0.025, .semibold)).lineLimit(1)
                    if on { Image(systemName: "chevron.right").font(.system(size: H * 0.018, weight: .bold)) }
                }
                .foregroundColor(on ? cyan : Color(white: 0.8))
            }
            .padding(.horizontal, H * 0.025).padding(.vertical, H * 0.011)
            .frame(width: H * 1.05, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: H * 0.012).fill(on ? cyan.opacity(0.22) : .clear))
            .overlay(RoundedRectangle(cornerRadius: H * 0.012).stroke(on ? cyan : .clear, lineWidth: H * 0.004))
        }
    }

    // Who is playing: four players, each with their own saves
    func playersView(_ H: CGFloat) -> some View {
        panel(H) {
            Text(L("players")).font(font(H * 0.04, .bold)).foregroundColor(.white).padding(.bottom, H * 0.02)
            HStack(spacing: H * 0.05) {
                ForEach(0..<4, id: \.self) { i in
                    let on = i == m.playersSel
                    VStack(spacing: H * 0.018) {
                        avatar(i, H * 0.16)
                            .overlay(Circle().stroke(on ? cyan : .clear, lineWidth: H * 0.007).padding(-H * 0.012))
                            .overlay(alignment: .bottomTrailing) {
                                if i == m.player { Image(systemName: "checkmark.circle.fill").font(.system(size: H * 0.04)).foregroundColor(.white).background(Circle().fill(Color(white: 0.21))) }
                            }
                            .scaleEffect(on ? 1.06 : 1).animation(.easeOut(duration: 0.15), value: on)
                        Text(playerName(i)).font(font(H * 0.028, on ? .semibold : .regular)).foregroundColor(on ? cyan : .white)
                    }
                }
            }
            .padding(.horizontal, H * 0.02).padding(.bottom, H * 0.02)
            HStack(spacing: H * 0.03) { Text(L("choose")); Text(L("close")) }.font(font(H * 0.022)).foregroundColor(.gray)
        }
    }

    func addonRow(_ a: Addon, _ i: Int, _ H: CGFloat) -> some View {
        let on = i == m.addonsSel
        let header = i == 0 || m.addons[i - 1].kind != a.kind
        return VStack(alignment: .leading, spacing: H * 0.006) {
            if header {
                Text(a.kind == .mod ? L("mods") : L("cheats")).font(font(H * 0.024, .semibold)).foregroundColor(.gray)
                    .padding(.top, i == 0 ? 0 : H * 0.016).padding(.leading, H * 0.025)
            }
            HStack(spacing: H * 0.02) {
                Image(systemName: a.kind == .mod ? "puzzlepiece.extension.fill" : "wand.and.stars").font(.system(size: H * 0.026)).foregroundColor(a.on ? cyan : .gray)
                    .frame(width: H * 0.035)
                Text(a.name).font(font(H * 0.027)).foregroundColor(.white).lineLimit(1)
                Spacer(minLength: H * 0.02)
                Text(a.on ? L("on") : L("off")).font(font(H * 0.022, .semibold))
                    .foregroundColor(a.on ? .black : Color(white: 0.75))
                    .padding(.horizontal, H * 0.016).padding(.vertical, H * 0.006)
                    .background(Capsule().fill(a.on ? cyan : Color(white: 0.32)))
            }
            .padding(.horizontal, H * 0.025).padding(.vertical, H * 0.011)
            .frame(width: H * 1.05, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: H * 0.012).fill(on ? cyan.opacity(0.22) : .clear))
            .overlay(RoundedRectangle(cornerRadius: H * 0.012).stroke(on ? cyan : .clear, lineWidth: H * 0.004))
        }
    }
}

final class HomeWindow: NSWindow {
    var onKey: ((UInt16) -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func keyDown(with e: NSEvent) { onKey?(e.keyCode) }
}

func isBuiltIn(_ s: NSScreen) -> Bool {
    guard let n = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return true }
    return CGDisplayIsBuiltin(n.uint32Value) != 0
}

// The audio outputs: (id, name, transport type)
func outputDevices() -> [(AudioDeviceID, String, UInt32)] {
    let sys = AudioObjectID(kAudioObjectSystemObject)
    var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(sys, &addr, 0, nil, &size) == noErr else { return [] }
    var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
    guard AudioObjectGetPropertyData(sys, &addr, 0, nil, &size, &ids) == noErr else { return [] }
    return ids.compactMap { id in
        var sa = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var ss: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &sa, 0, nil, &ss) == noErr, ss > 0 else { return nil }   // no output streams: a microphone
        var t: UInt32 = 0, ts = UInt32(MemoryLayout<UInt32>.size)
        var ta = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyTransportType, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        AudioObjectGetPropertyData(id, &ta, 0, nil, &ts, &t)
        var name: Unmanaged<CFString>?, ns = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var na = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        AudioObjectGetPropertyData(id, &na, 0, nil, &ns, &name)
        return (id, (name?.takeRetainedValue() as String?) ?? "?", t)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let m = Model()
    var window: HomeWindow!
    var timer: Timer?
    var running: String?          // the game started from here (or the one HOME asked to quit)
    let startedAt = Date()
    var lastDir = 0, dirSince = Date.distantPast, lastRepeat = Date.distantPast
    var prevA = false, prevB = false, prevMenu = false, prevY = false, prevX = false, prevView = false
    var sessions: [String: Date] = [:]   // games running now, since when (for the time played)
    var homeSince: Date?, homeDone = false, prevHome = false
    var quietUntil = Date.distantPast   // a controller turned off from here may connect again for a moment: no coming up for it
    var hadController = false, lastCheck = Date.distantPast, prevWake = false
    var cursorHidden = false
    var lastPoll = Date.distantPast   // a gap between two looks at the controller is the main thread held up: logged while the screen shows
    var lastDismiss = Date.distantPast, askedAccess = false

    // ~/Library/Logs/Console/console.log: controllers coming and going, the buttons that bring this screen up, showing and hiding
    let logURL: URL = {
        let d = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Console")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d.appendingPathComponent("console.log")
    }()
    func log(_ text: String) {
        let line = "\(Date()) \(text)\n"
        if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
        else { try? line.write(to: logURL, atomically: true, encoding: .utf8) }
    }

    func setCursorHidden(_ hidden: Bool) {   // NSCursor.hide and unhide nest: one of each
        guard hidden != cursorHidden else { return }
        cursorHidden = hidden
        if hidden { NSCursor.hide() } else { NSCursor.unhide() }
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        GCController.shouldMonitorBackgroundEvents = true   // HOME must work while a game is in front
        window = HomeWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 720), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: HomeView(m: m))
        window.backgroundColor = .black
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.fullScreenNone, .canJoinAllSpaces]
        window.onKey = { [weak self] k in self?.key(k) }
        let nc = NotificationCenter.default
        nc.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] n in
            self?.log("controller connected: \((n.object as? GCController)?.vendorName ?? "?")"); self?.controllerConnected()
        }
        nc.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] n in
            self?.log("controller disconnected: \((n.object as? GCController)?.vendorName ?? "?")"); self?.updateController()
        }
        nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            if self?.window.isVisible == true { self?.place() }
        }
        // Apple's Games app (which the controller's HOME button opens) is closed as it opens, and this screen comes up in its place, unless a
        // game runs. defaults write io.github.vtanco.console replaceGamesApp -bool false turns that off.
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication, app.bundleIdentifier == "com.apple.games",
                  UserDefaults.standard.object(forKey: "replaceGamesApp") as? Bool ?? true else { return }
            self.log("Games app opened: closing it")
            app.forceTerminate()
            let gameRunning = NSWorkspace.shared.runningApplications.contains { isGame($0.bundleIdentifier) }
            if self.running == nil && !gameRunning { self.show(intro: !self.window.isVisible) }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let id = app.bundleIdentifier, id == self.running else { return }
            self.gameEnded(id)
        }
        // Time played: from a game's start to its end, whether it was started here or from Finder
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, let id = (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier, isGame(id), self.sessions[id] == nil else { return }
            self.sessions[id] = Date()
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, let id = (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier, let t0 = self.sessions.removeValue(forKey: id) else { return }
            let secs = Date().timeIntervalSince(t0)
            if secs > 0, secs < 24 * 3600 { var pt = self.m.playTime; pt[id, default: 0] += secs; self.m.playTime = pt; self.log("played \(id) for \(Int(secs / 60)) min") }
        }
        for a in NSWorkspace.shared.runningApplications { if let id = a.bundleIdentifier, isGame(id) { sessions[id] = a.launchDate ?? Date() } }
        timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.poll() }
        RunLoop.main.add(timer!, forMode: .common)
        m.readBattery()
        updateController()
        hadController = m.controller != nil
        log("started\(CommandLine.arguments.contains("--hidden") ? " (hidden)" : ""), controller: \(m.controller ?? "none")")
        if CommandLine.arguments.contains("--hidden") { NSApp.setActivationPolicy(.accessory); m.scan() } else { show() }   // hidden: the covers made now
    }

    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows f: Bool) -> Bool { if running == nil { show() }; return false }
    func applicationDidBecomeActive(_ n: Notification) {
        if window.isVisible { NSApp.presentationOptions = [.hideDock, .hideMenuBar]; setCursorHidden(true) }
    }
    func applicationDidResignActive(_ n: Notification) { if running != nil { parkPointer() }; setCursorHidden(false) }   // a game or another app in front gets its pointer back

    // MARK: showing and hiding

    func show(intro: Bool = true) {
        let wasVisible = window.isVisible
        m.scan(); m.sel = 0; m.launching = nil; m.menuOpen = false; m.addonsOpen = false; m.settingsOpen = false; m.playersOpen = false; m.now = Date(); m.readBattery()
        if !wasVisible { opening(full: intro) }
        NSApp.setActivationPolicy(.regular)
        place()
        window.level = .floating   // over the other windows even when macOS does not let this app in front
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        NSRunningApplication.current.activate(options: [.activateAllWindows])
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self, self.window.isVisible else { return }
            if !NSApp.isActive { NSApp.activate(ignoringOtherApps: true) }
            self.log(NSApp.isActive ? "in front" : "shown, but macOS kept another app in front (the controller works anyway)")
        }
        setCursorHidden(true)
        log("shown")
        routeAudioToTV()
        if !askedAccess {   // closing notification banners needs Accessibility: macOS asks once (System Settings › Privacy & Security › Accessibility)
            askedAccess = true
            _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        }
        log("Accessibility (to close notifications): \(AXIsProcessTrusted() ? "allowed" : "not allowed")")
        dismissNotifications()
    }

    // Closes the notification banners on screen (the top right corner), as their close button does: a controller cannot reach them.
    // Notification Center's elements with a close or clear action, in the languages the menus are in. Needs Accessibility; without it, nothing.
    let axQueue = DispatchQueue(label: "notifications")
    var axBusy = false
    // Off the main thread: reading Notification Center through Accessibility can take tens of milliseconds, a stutter on the screen each time.
    // Its windows are looked at first, and the walk runs only when one is up.
    func dismissNotifications() {
        guard !axBusy, AXIsProcessTrusted(),
              let nc = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.notificationcenterui").first else { return }
        axBusy = true
        let pid = nc.processIdentifier
        axQueue.async { [weak self] in
            let closed = Self.closeBanners(pid)
            DispatchQueue.main.async { self?.axBusy = false; if closed > 0 { self?.log("closed \(closed) notification(s)") } }
        }
    }

    static func closeBanners(_ pid: pid_t) -> Int {
        let app = AXUIElementCreateApplication(pid)
        var wins: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &wins) == .success, let list = wins as? [AXUIElement], !list.isEmpty else { return 0 }
        let words = ["close", "clear", "dismiss", "cerrar", "borrar", "fermer", "effacer", "schließen", "löschen", "chiudi", "cancella", "fechar", "limpar"]
        var closed = 0
        func walk(_ e: AXUIElement, _ depth: Int) {
            guard depth < 14 else { return }
            var names: CFArray?
            if AXUIElementCopyActionNames(e, &names) == .success, let acts = names as? [String],
               let close = acts.first(where: { a in let l = a.lowercased(); return words.contains { l.contains($0) } }) {
                if AXUIElementPerformAction(e, close as CFString) == .success { closed += 1 }
                return
            }
            var kids: CFTypeRef?
            if AXUIElementCopyAttributeValue(e, kAXChildrenAttribute as CFString, &kids) == .success, let list = kids as? [AXUIElement] {
                for k in list { walk(k, depth + 1) }
            }
        }
        for w in list { walk(w, 1) }
        return closed
    }

    // The opening: the logo comes in on black, then fades out larger while the bars and the tiles come in one after another.
    // Back from a game there is no logo, only the tiles coming in.
    func opening(full: Bool) {
        m.revealed = false; m.logoIn = false; m.logo = full
        if full {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self.m.logoIn = true; self.sound("Glass") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.m.logo = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { self.m.revealed = true }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.m.revealed = true }
        }
    }

    // The sound to the TV: the first audio output on HDMI or DisplayPort (a TV on a USB-C dock comes as either) becomes the Mac's output,
    // for games and for alerts. Unplugging the TV puts macOS back on the Mac's speakers by itself. defaults write io.github.vtanco.console
    // audioToTV -bool false turns it off.
    // Off the main thread: changing the output to an HDMI device makes coreaudiod set up the TV's audio, and the call waits for it (about
    // 10 s measured with an LG TV), which froze the screen, its opening and the controller. Nothing is changed when the TV is already the output.
    let audioQueue = DispatchQueue(label: "audio")
    // audioOutput: "tv" (the default), "mac" (the Mac's own speakers, as macOS often moves the output to a TV when it is plugged in, and
    // some docks pass no sound to it) or "off" (left as it is). The older audioToTV false is "off".
    func routeAudioToTV() {
        let pref = UserDefaults.standard.string(forKey: "audioOutput") ?? (UserDefaults.standard.object(forKey: "audioToTV") as? Bool == false ? "off" : "tv")
        guard pref != "off" else { return }
        audioQueue.async { [weak self] in
            let mine = pref == "mac" ? [kAudioDeviceTransportTypeBuiltIn] : [kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort]
            guard let tv = outputDevices().first(where: { mine.contains($0.2) }) else { return }
            let sys = AudioObjectID(kAudioObjectSystemObject)
            var cur = AudioDeviceID(0), size = UInt32(MemoryLayout<AudioDeviceID>.size)
            var da = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            if AudioObjectGetPropertyData(sys, &da, 0, nil, &size, &cur) == noErr, cur == tv.0 { return }
            let t0 = Date()
            var id = tv.0
            for sel in [kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDefaultSystemOutputDevice] {
                var addr = AudioObjectPropertyAddress(mSelector: sel, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
                AudioObjectSetPropertyData(sys, &addr, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &id)
            }
            let took = Date().timeIntervalSince(t0)
            DispatchQueue.main.async { self?.log("sound to \(tv.1) (\(String(format: "%.1f", took)) s)") }
        }
    }

    // The pointer off the picture while a game runs: to the bottom right corner of the Mac's own screen when the TV is another screen,
    // else of the only screen. The games hide it at a controller press, until the mouse moves; out of the way, a nudge does not show it on the TV.
    func parkPointer() {
        let screens = NSScreen.screens
        guard let primary = screens.first else { return }
        let target = (screens.count > 1 ? screens.first(where: { isBuiltIn($0) }) : nil) ?? screens.first(where: { !isBuiltIn($0) }) ?? primary
        let f = target.frame
        CGWarpMouseCursorPosition(CGPoint(x: f.maxX - 1, y: primary.frame.maxY - (f.minY + 1)))   // Quartz: the top left of the primary screen is 0,0
        CGAssociateMouseAndMouseCursorPosition(1)
    }

    func place() {   // the TV (any screen that is not the Mac's own) when there is one
        let s = NSScreen.screens.first(where: { !isBuiltIn($0) }) ?? NSScreen.main ?? NSScreen.screens[0]
        window.setFrame(s.frame, display: true)
    }

    func hide() {
        log("hidden")
        setCursorHidden(false)
        NSApp.presentationOptions = []
        window.orderOut(nil)
        NSApp.setActivationPolicy(.accessory)
    }

    func controllerConnected() {
        updateController()
        let gameRunning = NSWorkspace.shared.runningApplications.contains { isGame($0.bundleIdentifier) }
        let ok = Date().timeIntervalSince(startedAt) > 3 && Date() > quietUntil && running == nil && !gameRunning && !window.isVisible
        if !window.isVisible { log(ok ? "coming up for the controller" : "not coming up (\(Date() <= quietUntil ? "just turned off" : running != nil || gameRunning ? "a game runs" : "starting"))") }
        if ok { show() }
    }

    func updateController() {
        let c = GCController.controllers().first(where: { $0.extendedGamepad != nil })
        m.controller = c.map { $0.vendorName ?? $0.productCategory }
        readPadBattery(c)
    }

    // A DualShock 4 on Bluetooth sends short input reports, with no battery in them, until asked for a feature report (0x02): then it sends
    // its full ones, and GameController reports its battery (and macOS its motion). Asked once per connection, and again while the battery stays unknown.
    var sonyAsked = Date.distantPast
    func askSonyFullReports() {
        guard Date().timeIntervalSince(sonyAsked) > 20 else { return }
        sonyAsked = Date()
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(mgr, [kIOHIDVendorIDKey: 0x054C] as CFDictionary)   // Sony
        guard IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else { return }
        for d in (IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice>) ?? [] {
            let pid = IOHIDDeviceGetProperty(d, kIOHIDProductIDKey as CFString) as? Int ?? 0
            guard [0x05C4, 0x09CC, 0x0BA0].contains(pid) else { continue }   // DualShock 4, its second model and its USB dongle
            var len = 64; var buf = [UInt8](repeating: 0, count: 64)
            let r = IOHIDDeviceGetReport(d, kIOHIDReportTypeFeature, 0x02, &buf, &len)
            log("DualShock 4: full reports asked (\(r == kIOReturnSuccess ? "ok" : String(format: "0x%x", r)))")
        }
        IOHIDManagerClose(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    func readPadBattery(_ c: GCController?) {
        guard let b = c?.battery, b.batteryState != .unknown || b.batteryLevel > 0 else {
            m.padBattery = nil
            if let c, (c.vendorName ?? "").localizedCaseInsensitiveContains("dualshock") || c.productCategory.localizedCaseInsensitiveContains("dualshock") || (c.vendorName ?? "") == "PS4" {
                askSonyFullReports(); DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.readPadBattery(GCController.controllers().first(where: { $0.extendedGamepad != nil })) }
            }
            return
        }
        let level = Int((b.batteryLevel * 100).rounded())
        if m.padBattery != level { if m.padBattery == nil { log("controller battery: \(level)%") }; m.padBattery = level }
        let ch = b.batteryState == .charging || b.batteryState == .full
        if m.padCharging != ch { m.padCharging = ch }
    }

    // MARK: games

    func setSettingsWindow(_ id: String, shown: Bool?) {
        CFPreferencesSetAppValue("window.show" as CFString, shown.map { $0 as CFBoolean } ?? nil, id as CFString)
        CFPreferencesAppSynchronize(id as CFString)
    }

    func launch(_ g: Game, settings: Bool = false) {
        guard running == nil else { return }
        if !settings && g.id.hasPrefix(gamePrefix) { setSettingsWindow(g.id, shown: false) }   // straight into the game with its saved settings
        var lp = m.lastPlayed; lp[g.id] = Date().timeIntervalSince1970; m.lastPlayed = lp
        running = g.id; m.launching = g; m.menuOpen = false
        sound("Pop")
        let cfg = NSWorkspace.OpenConfiguration(); cfg.activates = true
        if let save = saveFolder(g, player: m.player) {   // players 2 to 4: their own save folder, which the launcher keeps over its own
            try? FileManager.default.createDirectory(at: save, withIntermediateDirectories: true)
            cfg.environment = ["DM_SAVE": save.path]
            log("\(g.name) as \(playerName(m.player)): saves in \(save.path)")
        }
        NSWorkspace.shared.openApplication(at: g.url, configuration: cfg) { [weak self] _, err in
            DispatchQueue.main.async {
                guard let self else { return }
                if err != nil { if g.id.hasPrefix(gamePrefix) { self.setSettingsWindow(g.id, shown: nil) }; self.running = nil; self.m.launching = nil; return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { if self.running == g.id { self.hide() } }
            }
        }
    }

    func gameEnded(_ id: String) {
        if id.hasPrefix(gamePrefix) { setSettingsWindow(id, shown: nil) }   // opened from Finder, the game shows its settings window again
        running = nil
        show(intro: false)
    }

    func homeHeld() {   // quit the game in front (⌘Q, so the game can close cleanly), then this screen comes back
        let games = NSWorkspace.shared.runningApplications.filter { isGame($0.bundleIdentifier) }
        if games.isEmpty { if !window.isVisible { show() }; return }
        sound("Pop")
        for g in games {
            if running == nil { running = g.bundleIdentifier }
            g.terminate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { if !g.isTerminated { g.forceTerminate() } }
        }
    }

    // MARK: input

    // NSSound(named:) is one shared sound: play() while it still plays does nothing (every other move was silent), so it is restarted
    // On the audio queue too: a sound played while the output is moving to the TV waits for coreaudiod, and on the main thread that wait
    // was the freeze; queued behind the move, it plays once the TV is ready
    func sound(_ name: String) {
        audioQueue.async { if let s = NSSound(named: NSSound.Name(name)) { s.volume = 0.25; s.stop(); s.play() } }
    }

    func poll() {
        let now = Date()
        let gap = now.timeIntervalSince(lastPoll); lastPoll = now
        if window.isVisible, gap > 0.5, gap < 3600 { log(String(format: "screen held up for %.1f s", gap)) }
        if now.timeIntervalSince(m.now) >= 1 {
            m.now = now
            if Int(now.timeIntervalSince1970) % 30 == 0 { m.readBattery() }
            if Int(now.timeIntervalSince1970) % 10 == 0 { readPadBattery(GCController.controllers().first(where: { $0.extendedGamepad != nil })) }
        }
        // A controller that has appeared since the last look (once a second): as the connect notification, which a controller turned off
        // and on again does not always bring
        if window.isVisible, now.timeIntervalSince(lastDismiss) >= 2 { lastDismiss = now; dismissNotifications() }   // the ones that come while it shows
        if now.timeIntervalSince(lastCheck) >= 1 {
            lastCheck = now
            let has = GCController.controllers().contains { $0.extendedGamepad != nil }
            if has && !hadController { log("controller seen"); controllerConnected() } else if !has && hadController { updateController() }
            hadController = has
        }
        guard let ctl = GCController.controllers().first(where: { $0.extendedGamepad != nil }), let pad = ctl.extendedGamepad else { return }
        // HOME or OPTIONS (+) pressed while this screen is away and no game runs: come back (a controller left on after exiting to the desktop).
        // OPTIONS too, as macOS may keep HOME for itself (Launchpad or the Games app) and then no app sees it.
        let wake = (pad.buttonHome?.isPressed ?? false) || pad.buttonMenu.isPressed
        if wake && !prevWake && !window.isVisible && running == nil
            && !NSWorkspace.shared.runningApplications.contains(where: { isGame($0.bundleIdentifier) }) { log("HOME/OPTIONS pressed on the desktop"); show() }
        prevWake = wake
        if let home = pad.buttonHome, home.isPressed {
            if homeSince == nil { homeSince = now } else if !homeDone, now.timeIntervalSince(homeSince!) > 1.2 { homeDone = true; homeHeld() }
        } else { homeSince = nil; homeDone = false }
        // Nintendo controllers have A on the right: confirm with the right button there, with the bottom one elsewhere (the options swap them)
        let cat = (ctl.productCategory + " " + (ctl.vendorName ?? "")).lowercased()
        let nintendo = cat.contains("switch") || cat.contains("joy-con") || cat.contains("pro controller")
        let swap = nintendo != UserDefaults.standard.bool(forKey: "swapAB")
        let a = (swap ? pad.buttonB : pad.buttonA).isPressed, b = (swap ? pad.buttonA : pad.buttonB).isPressed, menu = pad.buttonMenu.isPressed
        let yb = (swap ? pad.buttonX : pad.buttonY).isPressed   // the top button (△ on PlayStation, Y on Xbox; X on Nintendo controllers, where Y and X swap with A and B)
        let xb = (swap ? pad.buttonY : pad.buttonX).isPressed   // the left button (□ on PlayStation)
        let view = pad.buttonOptions?.isPressed ?? false         // Share / View / −
        defer { prevA = a; prevB = b; prevMenu = menu; prevY = yb; prevX = xb; prevView = view }
        // While this screen shows, the controller drives it whether or not macOS made this app the active one: an app that comes up by
        // itself (a controller connecting) is not always let in front, and the controller's input reaches it in the background anyway.
        guard window.isVisible, running == nil, !m.logo else { lastDir = 0; return }
        let x = pad.dpad.xAxis.value + pad.leftThumbstick.xAxis.value, y = pad.dpad.yAxis.value + pad.leftThumbstick.yAxis.value
        var dir = 0
        if abs(x) > 0.5, abs(x) >= abs(y) { dir = x > 0 ? 1 : -1 } else if abs(y) > 0.5 { dir = y > 0 ? 2 : -2 }
        if dir != lastDir { lastDir = dir; dirSince = now; lastRepeat = now; if dir != 0 { move(dir) } }
        else if dir != 0, now.timeIntervalSince(dirSince) > 0.4, now.timeIntervalSince(lastRepeat) > 0.11 { lastRepeat = now; move(dir) }
        if a && !prevA { confirm() }
        if b && !prevB { back() }
        if menu && !prevMenu { toggleMenu() }
        if yb && !prevY { openAddons() }
        if xb && !prevX { openSettings() }
        if view && !prevView { openPlayers() }
    }

    func key(_ k: UInt16) {
        guard running == nil else { return }
        switch k {
        case 123: move(-1)
        case 124: move(1)
        case 126: move(2)
        case 125: move(-2)
        case 36, 76: confirm()
        case 53: if m.menuOpen || m.addonsOpen || m.settingsOpen || m.playersOpen { back() } else { hide() }
        case 48: toggleMenu()
        case 16: openAddons()   // Y
        case 7: openSettings()  // X
        case 35: openPlayers()  // P
        default: break
        }
    }

    func move(_ dir: Int) {   // 1 right, -1 left, 2 up, -2 down
        if m.settingsOpen {
            guard !m.settings.isEmpty else { return }
            if abs(dir) == 2 {
                let n = min(max(m.settingsSel + (dir > 0 ? -1 : 1), 0), m.settings.count - 1)
                if n != m.settingsSel { m.settingsSel = n; sound("Tink") }
            } else { changeSetting(dir) }
            return
        }
        if m.playersOpen {
            guard abs(dir) == 1 else { return }
            let n = min(max(m.playersSel + dir, 0), 3)
            if n != m.playersSel { m.playersSel = n; sound("Tink") }
            return
        }
        if m.addonsOpen {
            guard abs(dir) == 2, !m.addons.isEmpty else { return }
            let n = min(max(m.addonsSel + (dir > 0 ? -1 : 1), 0), m.addons.count - 1)
            if n != m.addonsSel { m.addonsSel = n; sound("Tink") }
            return
        }
        if m.menuOpen {
            guard abs(dir) == 2 else { return }
            let n = min(max(m.menuSel + (dir > 0 ? -1 : 1), 0), m.menuItems.count - 1)
            if n != m.menuSel { m.menuSel = n; sound("Tink") }
            return
        }
        guard abs(dir) == 1, !m.games.isEmpty else { return }
        let n = min(max(m.sel + dir, 0), m.games.count - 1)
        if n != m.sel { m.sel = n; sound("Tink") }
    }

    func confirm() {
        if m.settingsOpen { changeSetting(1); return }
        if m.playersOpen { m.player = m.playersSel; m.playersOpen = false; sound("Pop"); log("player: \(playerName(m.player))"); return }
        if m.addonsOpen { toggleAddon(); return }
        if m.menuOpen { menuAction(m.menuSel); return }
        if m.games.indices.contains(m.sel) { launch(m.games[m.sel]) }
    }

    func back() {
        if m.settingsOpen { m.settingsOpen = false } else if m.playersOpen { m.playersOpen = false }
        else if m.addonsOpen { m.addonsOpen = false } else if m.menuOpen { m.menuOpen = false }
    }

    var anyPanel: Bool { m.addonsOpen || m.settingsOpen || m.playersOpen }

    func openSettings() {
        guard !anyPanel, m.games.indices.contains(m.sel) else { return }
        m.settings = GameSettings(m.games[m.sel])?.load() ?? []; m.settingsSel = 0; m.menuOpen = false; m.settingsOpen = true
        sound("Tink")
    }

    func changeSetting(_ dir: Int) {
        guard m.settings.indices.contains(m.settingsSel), m.games.indices.contains(m.sel), let gs = GameSettings(m.games[m.sel]) else { return }
        var st = m.settings[m.settingsSel]; gs.step(&st, dir); m.settings[m.settingsSel] = st
        sound("Tink"); log("\(m.games[m.sel].name): \(st.env) = \(st.value)")
    }

    func openPlayers() {
        guard !anyPanel else { return }
        m.playersSel = m.player; m.menuOpen = false; m.playersOpen = true
        sound("Tink")
    }

    // The selected game's mods and cheats (games nxnative built; others have none)
    func openAddons() {
        guard !anyPanel, m.games.indices.contains(m.sel) else { return }
        let g = m.games[m.sel]
        m.addons = Addons(g.id)?.load() ?? []; m.addonsSel = 0; m.addonsNote = nil; m.menuOpen = false; m.addonsOpen = true
        log("mods and cheats of \(g.name): \(m.addons.filter { $0.kind == .mod }.count) mods, \(m.addons.filter { $0.kind == .cheat }.count) cheats")
        sound("Tink")
    }

    func toggleAddon() {
        guard m.addons.indices.contains(m.addonsSel), m.games.indices.contains(m.sel), let store = Addons(m.games[m.sel].id) else { return }
        m.addons[m.addonsSel].on.toggle()
        let a = m.addons[m.addonsSel]
        do { try store.save(m.addons); m.addonsNote = nil; sound("Pop"); log("\(a.kind == .mod ? "mod" : "cheat") \(a.key): \(a.on ? "on" : "off")") }
        catch { m.addons[m.addonsSel].on.toggle(); m.addonsNote = L("saveFailed"); log("saving \(a.key) failed: \(error)") }
    }

    // Turns the controller off by closing its Bluetooth connection: Xbox, PlayStation and Nintendo controllers go to sleep when the Mac lets them go.
    // The connected Bluetooth devices that are a joystick or gamepad (peripheral class 5, minor 1 or 2), or that carry a connected controller's name.
    // The first time, macOS asks to let Console use Bluetooth. A USB controller stays on (it has no connection to close).
    func turnOffController() {
        let names = GCController.controllers().compactMap { $0.vendorName?.lowercased() }.filter { !$0.isEmpty }
        quietUntil = Date().addingTimeInterval(6)
        for d in (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? [] where d.isConnected() {
            let name = (d.name ?? "").lowercased()
            let gamepad = d.deviceClassMajor == 0x05 && [1, 2].contains(Int(d.deviceClassMinor) & 0x0F)
            if gamepad || (!name.isEmpty && names.contains(where: { name.contains($0) || $0.contains(name) })) {
                log("turning off \(d.name ?? "?"): \(d.closeConnection() == kIOReturnSuccess ? "ok" : "failed")")
            }
        }
    }

    func toggleMenu() { guard !anyPanel else { return }; m.menuSel = 0; m.menuOpen.toggle() }

    func menuAction(_ i: Int) {
        switch i {
        case 0: m.menuOpen = false; openSettings()
        case 1: m.menuOpen = false; openAddons()
        case 2: m.menuOpen = false; openPlayers()
        case 3: if m.games.indices.contains(m.sel) { launch(m.games[m.sel], settings: true) }
        case 4: m.scan(); m.menuOpen = false
        case 5: UserDefaults.standard.set(!UserDefaults.standard.bool(forKey: "swapAB"), forKey: "swapAB"); m.menuOpen = false
        case 6: m.menuOpen = false; hide()
        case 7: m.menuOpen = false; turnOffController(); hide()
        case 8:
            m.menuOpen = false; turnOffController(); hide()
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset"); p.arguments = ["sleepnow"]; try? p.run()
        default: break
        }
    }
}

// --addons-toggle <bundle id> <mod folder or cheat name>: switches one on or off, as A does on the screen (for scripts)
if let i = CommandLine.arguments.firstIndex(of: "--addons-toggle"), i + 2 < CommandLine.arguments.count {
    if let st = Addons(CommandLine.arguments[i + 1]) {
        var l = st.load()
        if let k = l.firstIndex(where: { $0.key == CommandLine.arguments[i + 2] }) { l[k].on.toggle(); try? st.save(l); print("\(l[k].key): \(l[k].on ? "on" : "off")") }
        else { print("not found: \(CommandLine.arguments[i + 2])") }
    }
    exit(0)
}
// --addons-resave <bundle id>: reads the game's mods and cheats and writes them back unchanged (a check that saving keeps the files as they are)
if let i = CommandLine.arguments.firstIndex(of: "--addons-resave"), i + 1 < CommandLine.arguments.count {
    if let st = Addons(CommandLine.arguments[i + 1]) { let l = st.load(); try? st.save(l); print("\(l.filter { $0.on }.count) of \(l.count) on") }
    exit(0)
}
if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count { MainActor.assumeIsolated {
    let m = Model(); m.scan(); m.readBattery(); m.controller = "Xbox Wireless Controller"; m.sel = min(1, max(0, m.games.count - 1))
    if CommandLine.arguments.contains("--menu") { m.menuOpen = true; m.menuSel = 1 }
    if CommandLine.arguments.contains("--intro") { m.logo = true; m.logoIn = true }
    if let j = CommandLine.arguments.firstIndex(of: "--addons"), j + 1 < CommandLine.arguments.count,
       let k = m.games.firstIndex(where: { $0.id == CommandLine.arguments[j + 1] }) {
        m.sel = k; m.addons = Addons(m.games[k].id)?.load() ?? []; m.addonsSel = 1; m.addonsOpen = true
    }
    if let j = CommandLine.arguments.firstIndex(of: "--settings"), j + 1 < CommandLine.arguments.count,
       let k = m.games.firstIndex(where: { $0.id == CommandLine.arguments[j + 1] }) {
        m.sel = k; m.settings = GameSettings(m.games[k])?.load() ?? []; m.settingsSel = 0; m.settingsOpen = true
    }
    if CommandLine.arguments.contains("--players") { m.playersOpen = true; m.playersSel = 1 }
    m.padBattery = 80
    let r = ImageRenderer(content: HomeView(m: m, snapshot: true).frame(width: 1920, height: 1080).environment(\.colorScheme, .dark))
    r.scale = 1
    if let img = r.nsImage, let t = img.tiffRepresentation, let rep = NSBitmapImageRep(data: t), let png = rep.representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
    }
    exit(0)
} }

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
