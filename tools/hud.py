import json
import re


LABELS = {
    "bg_BG": ("Меню за отстраняване на грешки", "Показване на координатите", "Най-много кадри в секунда", "Автоматично спринтиране"),
    "cs_CZ": ("Nabídka ladění", "Zobrazit souřadnice", "Limit FPS", "Automatický sprint"),
    "da_DK": ("Fejlfindingsmenu", "Vis koordinater", "Højeste framerate", "Automatisk spurt"),
    "de_DE": ("Debug-Menü", "Koordinaten anzeigen", "Max. Bildrate", "Automatisches Sprinten"),
    "el_GR": ("Μενού εντοπισμού σφαλμάτων", "Εμφάνιση συντεταγμένων", "Μέγιστη απόδοση", "Αυτόματο σπριντ"),
    "en_GB": ("Debug menu", "Show coordinates", "Framerate", "Auto Sprint"),
    "en_US": ("Debug menu", "Show coordinates", "Framerate", "Auto Sprint"),
    "es_ES": ("Menú de depuración", "Mostrar coordenadas", "FPS máximos", "Correr automáticamente"),
    "es_MX": ("Menú de depuración", "Mostrar coordenadas", "FPS máximos", "Carrera automática"),
    "fi_FI": ("Virheenkorjausvalikko", "Näytä koordinaatit", "Maksimikuvataajuus", "Automaattinen juokseminen"),
    "fr_CA": ("Menu de débogage", "Afficher les coordonnées", "FPS maximum", "Sprint automatique"),
    "fr_FR": ("Menu de débogage", "Afficher les coordonnées", "FPS max", "Sprint auto"),
    "hu_HU": ("Hibakeresési menü", "Koordináták megjelenítése", "Max FPS", "Automatikus futás"),
    "id_ID": ("Menu debug", "Tampilkan koordinat", "Tkt Bingkai Mks", "Lari Cepat Otomatis"),
    "it_IT": ("Menu di debug", "Mostra coordinate", "FPS massimi", "Corsa automatica"),
    "ja_JP": ("デバッグメニュー", "座標を表示", "最大フレームレート", "オート ダッシュ"),
    "ko_KR": ("디버그 메뉴", "좌표 표시", "최대 프레임률", "자동 달리기"),
    "nb_NO": ("Feilsøkingsmeny", "Vis koordinater", "Maksimal bildefrekvens", "Automatisk sprint"),
    "nl_NL": ("Debugmenu", "Coördinaten weergeven", "Max. framerate", "Automatisch sprinten"),
    "pl_PL": ("Menu debugowania", "Pokaż współrzędne", "Maksymalne FPS", "Automatyczny sprint"),
    "pt_BR": ("Menu de depuração", "Mostrar coordenadas", "Limite de quadros", "Corrida Automática"),
    "pt_PT": ("Menu de depuração", "Mostrar coordenadas", "Taxa de FPS máxima", "Corrida Automática"),
    "ru_RU": ("Дебаг меню", "Показывать координаты", "Частота кадров", "Автобег"),
    "sk_SK": ("Ponuka ladenia", "Zobraziť súradnice", "Limit FPS", "Automatický beh"),
    "sv_SE": ("Felsökningsmeny", "Visa koordinater", "Max. bildfrekvens", "Spring automatiskt"),
    "tr_TR": ("Hata ayıklama menüsü", "Koordinatları göster", "Maks. Kare hızı", "Otomatik Koşma"),
    "uk_UA": ("Меню налагодження", "Показувати координати", "Частота кадрів", "Автобіг"),
    "zh_CN": ("调试菜单", "显示坐标", "最大帧率", "自动疾跑"),
    "zh_TW": ("偵錯選單", "顯示座標", "最大 FPS", "自動跑步"),
}


def controls_settings(source):
    toggles = {}
    for match in re.finditer(r'\{\s*"[^"]+@settings_common\.option_toggle"\s*:\s*\{[^{}]*"options\.autojump"', source):
        toggle, end = json.JSONDecoder().raw_decode(source, match.start())
        control = next(iter(toggle.values()))
        name = control["$toggle_name"].removesuffix("_autojump") + "_autosprint"
        control.update({"$option_label": "options.autosprint", "$toggle_name": name,
                        "$option_binding_name": "#" + name, "$option_enabled_binding_name": "#" + name + "_enabled"})
        toggles[end] = {name + "@settings_common.option_toggle": control}
    if {next(iter(t)).split("@")[0] for t in toggles.values()} != {
            "keyboard_mouse_autosprint", "controller_autosprint", "touch_autosprint"}:
        raise ValueError("Missing input settings in the APK")
    for end, toggle in reversed(toggles.items()):
        source = source[:end] + ",\n" + json.dumps(toggle) + source[end:]
    return source


def video_settings(source):
    sliders = {}
    for match in re.finditer(r'\{\s*"[^"]+@settings_common\.option_slider"\s*:', source):
        slider, end = json.JSONDecoder().raw_decode(source, match.start())
        control = next(iter(slider.values()))
        sliders[control.get("$slider_name")] = (match.start(), end, slider)
    start, end, slider = sliders["max_framerate"]
    after_fov = sliders["field_of_view"][1]
    next(iter(slider.values())).pop("ignored", None)
    if after_fov >= start or not source[end:].lstrip().startswith(","):
        raise ValueError("Unexpected video slider order in the APK")
    source = source[:start] + source[source.index(",", end) + 1:]
    source = source[:after_fov] + ",\n" + json.dumps(slider) + source[after_fov:]

    anchor = re.search(r'\{\s*"option_toggle@settings_common\.option_toggle"\s*:\s*\{[^{}]*"options\.hidegui"', source)
    if not anchor:
        raise ValueError("Missing video settings in the APK")
    controls = []
    for key, binding in (("debugMenu", "debug_menu"), ("showCoordinates", "show_coordinates")):
        controls.append({binding + "@settings_common.option_toggle": {
            "$option_label": "options." + key,
            "$option_binding_name": "#" + binding,
            "$option_enabled_binding_name": "#" + binding + "_enabled",
            "$toggle_name": binding,
        }})
    return source[:anchor.start()] + json.dumps(controls)[1:-1] + ",\n" + source[anchor.start():]


def hud_layout(source):
    anchor = re.search(r'\{\s*"player_position_text"\s*:\s*', source)
    if not anchor:
        raise ValueError("Missing coordinate label in the APK")
    label, end = json.JSONDecoder().raw_decode(source, anchor.end())
    label.pop("ignored", None)
    bindings = label["bindings"]
    label.update(font_size="hud", shadow=True, layer=1, bindings=[b for b in bindings if b["binding_name"] == "#player_position_text"])
    panel = {
        "type": "image",
        "size": ["100%c + 6px", "100%c + 2px"],
        "texture": "textures/gui/newgui/Black",
        "keep_ratio": False,
        "alpha": 0.5,
        "controls": [{"player_position_text": label}],
        "bindings": [b for b in bindings if b["binding_name"] == "#player_position_visible"],
    }
    tail = re.match(r"\s*\},", source[end:])
    if not tail:
        raise ValueError("Unexpected coordinate layout in the APK")
    source = source[:anchor.start()] + source[end + tail.end():]
    # keep pocket hearts above the coordinates
    debug = {
        "layer": 40,
        "bindings": [{
            "binding_name": "#debug_menu_visible",
            "binding_name_override": "#visible",
            "binding_condition": "always",
            "binding_type": "global",
        }],
    }
    chat = re.search(r'\{\s*"chat_panel@hud\.chat_panel"', source)
    if not chat:
        raise ValueError("Missing chat panel in the APK")
    source = source[:chat.start()] + json.dumps({"player_position": panel}) + ",\n" + source[chat.start():]
    source, count = re.subn(r'("debug_overlay_rend@debug_overlay_renderer"\s*:\s*)\{\s*\}',
                            lambda match: match[1] + json.dumps(debug), source)
    if count != 1:
        raise ValueError("Missing debug renderer in the APK")
    return source


def install_hud(pack):
    for name, patch in (("settings_sections/controls_section.json", controls_settings),
                        ("settings_sections/general_section.json", video_settings),
                        ("hud_screen.json", hud_layout)):
        path = pack / "ui" / name
        path.write_text(patch(path.read_text(encoding="utf-8-sig")), encoding="utf-8", newline="\n")
    for path in (pack / "texts").glob("*.lang"):
        debug, coords, framerate, sprint = LABELS.get(path.stem, LABELS["en_US"])
        with path.open("a", encoding="utf-8", newline="\n") as output:
            output.write(f"\noptions.debugMenu={debug}\noptions.showCoordinates={coords}\noptions.framerate={framerate}\noptions.autosprint={sprint}\n")
