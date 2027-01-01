# Sammelt alle Texte, die Spielerinnen und Spieler sehen, in localization/texte.csv (Übersetzungstabelle).
# Darf jederzeit erneut laufen: Bestehende Übersetzungen bleiben erhalten, neue Texte kommen dazu,
# Texte, die es nicht mehr gibt, fallen weg.
#
#   python tools/i18n/extract_texts.py
#
# Quellsprache ist Deutsch: Der deutsche Text ist zugleich der Schlüssel (wie bei gettext). So bleibt der
# Code lesbar. Godot übersetzt Texte in Labels und Knöpfen automatisch; zusammengesetzte Texte stehen im
# Code als tr("… %s …") % wert. Leere Zellen = noch nicht übersetzt → das Spiel zeigt Deutsch.
import csv
import glob
import json
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
CSV_PATH = os.path.join(ROOT, "localization", "texte.csv")
# Foulard, Krawatte oder Schleifchen: Regeln von Hand, Ergebnis für scripts/ui/tie_words.gd
TIE_RULES = os.path.join(ROOT, "tools", "i18n", "tie_rules.json")
TIE_WORDS_PATH = os.path.join(ROOT, "localization", "tie_words.json")
TIE_WORDS = ["foulard", "krawatte", "schleifchen"]
LANGUAGES = ["de", "en", "fr", "it"]

# Felder in .tscn/.tres, die angezeigt werden
TEXT_FIELDS = ["display_name", "description", "reminder", "greeting", "title", "offer_text", "completion_text", "done_title", "done_text", "use_text", "find_text",
               "summary", "text", "captions", "targets", "message", "message_without_fire", "prompt_text", "label_text", "closed_text", "placeholder_text",
               "tooltip_text", "level_names", "rank_titles", "step_texts", "point_labels",
               "weekday_names", "slot_names", "body_names", "gender_names", "hair_names", "name_hint", "shapes", "patterns", "symbols", "focuses",
               "description_snippets", "activity", "say", "says", "pet_text", "work_text", "anchor_hint",
               "gait_names", "fact", "subgroup_terms", "event_titles",
               # Endlose Geschichte (data/story/endless/)
               "title_patterns", "keepsakes", "intro_patterns", "teaser_patterns", "finale_patterns",
               "offer_patterns", "completion_patterns", "description_patterns", "label_patterns",
               "wanderer_names", "wanderer_greetings", "reference_phrase",
               "stage_names",
               # Ladebild (data/balancing/loading.tres)
               "tips", "key_tips", "touch_text",
               # Wissensfragen (data/knowledge/)
               "question", "answers", "explanation", "place_text", "needs_text",
               # Kurse am Übungsposten (data/lessons/) und Tafel an der Grenze des Übungsgeländes
               "prompt", "exam_prompt", "options", "intro", "sign_text",
               # Einzelne Grafik-Einstellungen (data/balancing/graphics_options.tres)
               "group", "label", "hint", "choice_names",
               # Streiche (data/pranks/, data/balancing/pranks.tres)
               "make_good_text", "found_text", "notes", "lines_come_out", "lines_spotted", "lines_caught", "lines_lost", "lines_unseen"]
# Muster im Code, deren Text angezeigt wird
CODE_PATTERNS = [
    r'\b_?tr\(\s*"((?:[^"\\]|\\.)*)"',
    r'TranslationServer\.translate\(\s*"((?:[^"\\]|\\.)*)"',
    r'_(?:confirm_)?button\(\s*"((?:[^"\\]|\\.)*)"',
    r'_(?:line|number)\(\s*"\w+"\s*,[^"\n]*"((?:[^"\\]|\\.)*)"',
    r'\b_t\(\s*"((?:[^"\\]|\\.)*)"',
    r'\.text\s*=\s*"((?:[^"\\]|\\.)*)"',
    r'\.tooltip_text\s*=\s*"((?:[^"\\]|\\.)*)"',
    r'\.placeholder_text\s*=\s*"((?:[^"\\]|\\.)*)"',
    r'\b_tr\(\s*"((?:[^"\\]|\\.)*)"',
    r'const (?:NOT|WRONG|TAKEN)_\w+\s*:\s*String\s*=\s*"((?:[^"\\]|\\.)*)"',
    r'make_label\(\s*"((?:[^"\\]|\\.)*)"',
    r'_add_(?:group|swatches)\(\s*"((?:[^"\\]|\\.)*)"',
    r'_short_label\(\s*"((?:[^"\\]|\\.)*)"',
    r'set_title\(\s*"((?:[^"\\]|\\.)*)"',
    r'(?<!_)failure\(\s*"((?:[^"\\]|\\.)*)"',
    r'_fail\(\s*\w+\s*,\s*"((?:[^"\\]|\\.)*)"',
    r'_notify\(\s*\w+\s*,\s*"((?:[^"\\]|\\.)*)"',
    r'(?:message_requested|system_message)\.emit\(\s*"((?:[^"\\]|\\.)*)"',
    r'add_item\(\s*"((?:[^"\\]|\\.)*)"',
    r'@export(?:_multiline)? var (?:title|message|prompt_text|label_text|closed_text|text)\s*:\s*String\s*=\s*"((?:[^"\\]|\\.)*)"',
    r'^\s*\[\s*"([^"]+)"\s*,\s*\[&',  # Tabellen wie ControlsPanel.FIXED: ["Kamera zoomen", [&"camera_zoom_in" …]]
    r'&"\w+"\s*:\s*"([^"]+)"',  # Tabellen wie Controls.ACTIONS: &"jump": "Springen"
    r'\[\s*PAGE_\w+\s*,\s*"([^"]+)"\s*\]',  # Seiten-Reiter: [PAGE_LOG, "Protokoll"]
    r'\[\s*"([^"]+)"\s*,\s*(?:true|false)\s*\]',  # Knopf-Tabellen: ["Aufnehmen", true]
    r'\.text\s*=\s*"[^"]*"\s+if\s+.*\s+else\s+"((?:[^"\\]|\\.)*)"',  # x.text = "A" if … else "B"
    r'\b_switch\(\s*"\w+"\s*,\s*"((?:[^"\\]|\\.)*)"',
    # Startmenü, Anmeldung und Leistungstest: Bausteine der Seiten, Antworten des Servers mit Grund
    r'_(?:add_hint|add_label|add_button|add_field|add_password|start_page|do|say|set_busy|show_sign_in)\(\s*"((?:[^"\\]|\\.)*)"',
    r'_start_page\(\s*"[^"]*"\s+if\s+.*\s+else\s+"((?:[^"\\]|\\.)*)"',
    r'(?:\bdrop(?:\.call_deferred)?|_make_fixed_label|_reject|\b_fail)\(\s*(?:\w+\s*,\s*)?"((?:[^"\\]|\\.)*)"',
    r'^\s*return "" if .* else "((?:[^"\\]|\\.)*)"',
    r'disconnect_reason\s*=\s*"((?:[^"\\]|\\.)*)"',
    r'_add_button\(\s*"[^"]*"\s+if\s+.*?\s+else\s+"((?:[^"\\]|\\.)*)"',
    r'_add_field\(\s*"[^"]*"\s*,\s*"((?:[^"\\]|\\.)*)"',
    r'_(?:no|failure)\(\s*"\w+"\s*,\s*"((?:[^"\\]|\\.)*)"',
    r'(?:say_goodbye\(\s*\w+\s*,|\bproblem\s*=)\s*"((?:[^"\\ ]|\\.)+ (?:[^"\\]|\\.)*)"',
    r'\b_switch\(\s*"\w+"\s*,\s*"[^"]*"\s*,\s*"((?:[^"\\]|\\.)*)"',
]
SKIP_CODE = ["art_palette.gd", "art_standards.gd", "/debug/"]


def unescape(text):
    return (text.replace("\\n", "\n").replace("\\t", "\t").replace('\\"', '"').replace("\\\\", "\\"))


def from_code():
    found = []
    files = glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True) \
        + glob.glob(os.path.join(ROOT, "autoload", "*.gd"))
    for path in sorted(files):
        rel = os.path.relpath(path, ROOT).replace("\\", "/")
        if any(skip in "/" + rel for skip in SKIP_CODE):
            continue
        with open(path, encoding="utf-8") as handle:
            for line in handle:
                if re.search(r"print\(|push_warning|push_error|printerr", line):
                    continue
                for index, pattern in enumerate(CODE_PATTERNS):
                    for match in re.finditer(pattern, line):
                        # tr("…") ist immer gewollt – auch kurze Wörter wie «offen» (Kennzeichen «!»)
                        found.append((unescape(match.group(1)), ("!" if index < 2 else "") + rel))
    return found


def _string_values(raw):
    """Werte eines Feldes: "text" oder Array[String](["a", "b"])."""
    return [unescape(value) for value in re.findall(r'"((?:[^"\\]|\\.)*)"', raw)]


def from_resources():
    found = []
    files = glob.glob(os.path.join(ROOT, "data", "**", "*.tres"), recursive=True) \
        + glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True)
    field_pattern = re.compile(r'^(%s) = (.*)$' % "|".join(TEXT_FIELDS), re.MULTILINE)
    for path in sorted(files):
        rel = os.path.relpath(path, ROOT).replace("\\", "/")
        if rel.startswith(("data/art/", "data/testing/")):  # Testwelt: sieht nur, wer entwickelt
            continue
        with open(path, encoding="utf-8") as handle:
            content = handle.read()
        # Lagerplätze, Emotes und Arten der Rückmeldung: Die Texte sind die Werte des Wörterbuchs
        for table in re.findall(r'^(?:plots|emotes|kinds) = (?:Dictionary\[[^\n]*?\]\()?\{(.*?)\n\}', content, re.MULTILINE | re.DOTALL):
            for value in re.findall(r':\s*"((?:[^"\\]|\\.)*)"', table):
                found.append((unescape(value), "!" + rel))
        for match in field_pattern.finditer(content):
            raw = match.group(2)
            if "SubResource(" in raw:
                continue  # Liste von Bausteinen, keine Texte
            if raw.startswith('"') and not raw.rstrip().endswith('"'):
                # mehrzeiliger Text: bis zum schliessenden Anführungszeichen weiterlesen
                start = match.start(2)
                end = content.find('"\n', start + 1)
                raw = content[start:end + 1]
            for value in _string_values(raw):
                found.append((value, rel))
    return found


def from_camp_templates():
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "camps", "templates", "*.json"))):
        rel = os.path.relpath(path, ROOT).replace("\\", "/")
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle)
        for key in ("title", "motto", "location"):
            found.append((data.get(key, ""), rel))
        for category in data.get("categories", []):
            found.append((category.get("name", ""), rel))
        for activity in data.get("activities", []):
            found.append((activity.get("title", ""), rel))
        for item in data.get("materialItems", []):
            found.append((item.get("article", ""), rel))
    return found


def from_heim():
    """Pfadiheime und Eigenheime: Bauelemente, Räume, Bilderbücher und Baupläne (data/heim/)."""
    found = []

    def load(path):
        with open(path, encoding="utf-8") as handle:
            return json.load(handle), "!" + os.path.relpath(path, ROOT).replace("\\", "/")

    folder = os.path.join(ROOT, "data", "heim")
    for path in sorted(glob.glob(os.path.join(folder, "elements", "*.json"))):
        data, rel = load(path)
        found.append((data["category"], rel))
        for element in data["elements"]:
            found += [(element.get(key, ""), rel) for key in ("name", "text", "info")]
    for path in sorted(glob.glob(os.path.join(folder, "blueprints", "*.json"))):
        data, rel = load(path)
        found += [(data["name"], rel), (data["text"], rel)]
    data, rel = load(os.path.join(folder, "rooms.json"))
    found += [(name, rel) for name in data["tags"].values()]
    found += [(room[key], rel) for room in data["rooms"] for key in ("name", "text")]
    data, rel = load(os.path.join(folder, "books.json"))
    for book in data.values():
        found.append((book["title"], rel))
        found += [(page["text"], rel) for page in book["pages"]]
    # Gründe der Bauregeln und Namen der Geschosse stehen als einfache Texte im Code
    for path in sorted(glob.glob(os.path.join(ROOT, "scripts", "building", "home", "*.gd"))):
        with open(path, encoding="utf-8") as handle:
            code = handle.read()
        rel = os.path.relpath(path, ROOT).replace("\\", "/")
        found += [(unescape(text), rel) for text in re.findall(r'(?:return|problem = |else) ?"([^"%]* [^"%]*)"', code)]
        for names in re.findall(r'LEVEL_NAMES[^=]*= \{(.*?)\}', code, re.DOTALL):
            found += [(text, rel) for text in re.findall(r'"([^"]+)"', names)]
    return found


def from_ties():
    """Krawatteneditor: Aufteilungen und Symbole (tie_pattern.gd), Namen und Gruppen der Vorlagen."""
    found = []
    with open(os.path.join(ROOT, "scripts", "guilds", "tie_pattern.gd"), encoding="utf-8") as handle:
        for names in re.findall(r"^const (?:LAYOUTS|SYMBOLS): Array\[String\] = \[(.*)\]$", handle.read(), re.MULTILINE):
            found += [(value, "!scripts/guilds/tie_pattern.gd") for value in _string_values(names)]
    with open(os.path.join(ROOT, "data", "guilds", "tie_templates.json"), encoding="utf-8") as handle:
        for template in json.load(handle):
            found += [(template[key], "!data/guilds/tie_templates.json") for key in ("name", "group")]
    return found


def write_tie_words(texts):
    """Jeder Text über die Pfadikrawatte in drei Fassungen. Bricht ab, wenn eine Regel fehlt: Sonst stünde im Spiel ein anderes Wort."""
    with open(TIE_RULES, encoding="utf-8") as handle:
        rules = json.load(handle)
    word = re.compile(r"krawatte|halst[uü]ch|foulard|schleifchen", re.IGNORECASE)
    result, wrong = {}, []
    for text in sorted(texts):
        if text in rules["behalten"] or not word.search(text):
            continue
        pieces = [[text, None]]                                # [Stück, Fassungen]; fertige Stücke fasst keine weitere Regel an
        for rule in rules["regeln"]:
            new = []
            for piece, done in pieces:
                if done is not None:
                    new.append([piece, done])
                    continue
                for index, rest in enumerate(piece.split(rule[0])):
                    if index:
                        new.append([rule[0], rule[1:]])
                    new.append([rest, None])
            pieces = new
        versions = ["".join(piece if done is None else done[n] for piece, done in pieces) for n in range(3)]
        if any(done is None and word.search(piece) for piece, done in pieces):
            wrong.append(text)
        result[text] = dict(zip(TIE_WORDS, versions))
    if wrong:
        raise SystemExit("Regel fehlt in %s für:\n  %s" % (os.path.relpath(TIE_RULES, ROOT), "\n  ".join(wrong)))
    with open(TIE_WORDS_PATH, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(result, handle, ensure_ascii=False, indent=1)
        handle.write("\n")
    print("%d Texte über die Krawatte in drei Fassungen" % len(result))


def is_text(value):
    if not value.strip() or not re.search(r"[A-Za-zÄÖÜäöü]", value):
        return False
    if value.startswith(("res://", "user://", "uid://")):
        return False
    if re.fullmatch(r"[a-z0-9_:*./-]+", value):  # IDs wie «npc_eule», «knot:*»
        return False
    if re.fullmatch(r"[A-Z][a-z]+[A-Z][A-Za-z0-9]*", value):  # Klassennamen wie «MenuPanelFrame»
        return False
    return True


def main():
    texts = {}
    for value, source in from_code() + from_resources() + from_camp_templates() + from_heim() + from_ties():
        forced = source.startswith("!")
        if forced and value.strip() or is_text(value):
            texts.setdefault(value, source.lstrip("!"))
    old = {}
    if os.path.exists(CSV_PATH):
        with open(CSV_PATH, encoding="utf-8", newline="") as handle:
            reader = csv.DictReader(handle)
            for row in reader:
                old[row["keys"]] = row
    os.makedirs(os.path.dirname(CSV_PATH), exist_ok=True)
    with open(CSV_PATH, "w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, quoting=csv.QUOTE_ALL, lineterminator="\n")
        writer.writerow(["keys"] + LANGUAGES)
        for key in sorted(texts, key=lambda k: (texts[k], k)):
            row = old.get(key, {})
            values = [key if lang == "de" else row.get(lang, "") for lang in LANGUAGES]
            writer.writerow([key] + values)
    print("%d Texte in %s (%d neu, %d entfernt)" % (len(texts), os.path.relpath(CSV_PATH, ROOT),
                                                   len(set(texts) - set(old)), len(set(old) - set(texts))))
    write_tie_words(texts)
    update_project(old)


def update_project(rows):
    """Sprachen mit mindestens einer Übersetzung in project.godot eintragen (Godot lädt nur diese)."""
    used = ["de"] + [lang for lang in LANGUAGES[1:] if any(row.get(lang) for row in rows.values())]
    line = 'locale/translations=PackedStringArray(%s)' % ", ".join(
        '"res://localization/texte.%s.translation"' % lang for lang in used)
    project = os.path.join(ROOT, "project.godot")
    with open(project, encoding="utf-8") as handle:
        content = handle.read()
    content = re.sub(r"^locale/translations=.*$", line, content, flags=re.MULTILINE)
    with open(project, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(content)
    print("Sprachen im Spiel: %s" % ", ".join(used))


if __name__ == "__main__":
    main()
