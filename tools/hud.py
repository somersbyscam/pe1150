import json
import re


LABELS = {
    "bg_BG": ("Меню за отстраняване на грешки", "Показване на координатите"),
    "cs_CZ": ("Nabídka ladění", "Zobrazit souřadnice"),
    "da_DK": ("Fejlfindingsmenu", "Vis koordinater"),
    "de_DE": ("Debug-Menü", "Koordinaten anzeigen"),
    "el_GR": ("Μενού εντοπισμού σφαλμάτων", "Εμφάνιση συντεταγμένων"),
    "en_GB": ("Debug menu", "Show coordinates"),
    "en_US": ("Debug menu", "Show coordinates"),
    "es_ES": ("Menú de depuración", "Mostrar coordenadas"),
    "es_MX": ("Menú de depuración", "Mostrar coordenadas"),
    "fi_FI": ("Virheenkorjausvalikko", "Näytä koordinaatit"),
    "fr_CA": ("Menu de débogage", "Afficher les coordonnées"),
    "fr_FR": ("Menu de débogage", "Afficher les coordonnées"),
    "hu_HU": ("Hibakeresési menü", "Koordináták megjelenítése"),
    "id_ID": ("Menu debug", "Tampilkan koordinat"),
    "it_IT": ("Menu di debug", "Mostra coordinate"),
    "ja_JP": ("デバッグメニュー", "座標を表示"),
    "ko_KR": ("디버그 메뉴", "좌표 표시"),
    "nb_NO": ("Feilsøkingsmeny", "Vis koordinater"),
    "nl_NL": ("Debugmenu", "Coördinaten weergeven"),
    "pl_PL": ("Menu debugowania", "Pokaż współrzędne"),
    "pt_BR": ("Menu de depuração", "Mostrar coordenadas"),
    "pt_PT": ("Menu de depuração", "Mostrar coordenadas"),
    "ru_RU": ("Дебаг меню", "Показывать координаты"),
    "sk_SK": ("Ponuka ladenia", "Zobraziť súradnice"),
    "sv_SE": ("Felsökningsmeny", "Visa koordinater"),
    "tr_TR": ("Hata ayıklama menüsü", "Koordinatları göster"),
    "uk_UA": ("Меню налагодження", "Показувати координати"),
    "zh_CN": ("调试菜单", "显示坐标"),
    "zh_TW": ("偵錯選單", "顯示座標"),
}


def video_settings(source):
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
    for name, patch in (("settings_sections/general_section.json", video_settings), ("hud_screen.json", hud_layout)):
        path = pack / "ui" / name
        path.write_text(patch(path.read_text(encoding="utf-8-sig")), encoding="utf-8", newline="\n")
    for path in (pack / "texts").glob("*.lang"):
        debug, coords = LABELS.get(path.stem, LABELS["en_US"])
        with path.open("a", encoding="utf-8", newline="\n") as output:
            output.write(f"\noptions.debugMenu={debug}\noptions.showCoordinates={coords}\n")
