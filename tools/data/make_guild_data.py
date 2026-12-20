# Einmaliger Startpunkt für Spielerabteilungen (Block D): Regeln, Rollen, Logo-Bausteine, Wortliste.
# Danach im Godot-Editor pflegen – dieses Skript NICHT erneut laufen lassen, es würde Änderungen überschreiben.
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_alltag_data import val, write  # noqa: E402


def strings(values):
    return "Array[String]([%s])" % ", ".join(val(v) for v in values)


def resource(script, fields):
    lines = ['[gd_resource type="Resource" script_class="%s" load_steps=2 format=3]' % script[0], "",
             '[ext_resource type="Script" path="%s" id="1_script"]' % script[1], "", "[resource]",
             'script = ExtResource("1_script")']
    for key, value in fields.items():
        lines.append("%s = %s" % (key, value if isinstance(value, str) and value.startswith(("Array", "{"))
                                  else val(value)))
    return "\n".join(lines) + "\n"


CONFIG = ("GuildConfig", "res://scripts/data_types/guild_config.gd")
ROLE = ("RoleData", "res://scripts/data_types/role_data.gd")
LOGO = ("LogoParts", "res://scripts/data_types/logo_parts.gd")
WORDS = ("WordList", "res://scripts/data_types/word_list.gd")

PLOTS = {"platz_fuchs": "Platz Fuchs", "platz_dachs": "Platz Dachs", "platz_reh": "Platz Reh",
         "platz_luchs": "Platz Luchs"}

write("data/balancing/guilds.tres", resource(CONFIG, {
    "found_after_chapter": 2, "max_members": 30, "name_min_length": 3, "name_max_length": 24,
    "description_max_length": 120,
    "plots": "{\n%s\n}" % ",\n".join("%s: %s" % (val(k), val(v)) for k, v in PLOTS.items()),
    "withdraw_daily_limit": 10, "log_max_entries": 200,
    "inactive_days": 30, "dormant_days": 90, "election_min_membership_days": 14, "vote_days": 3}))

ROLES = [
    # id, Name, Reihenfolge, Leitung, aufnehmen, entfernen, Rollen, Platz, Einstellungen, Lager, bauen, unbegrenzt
    ("abteilungsleitung", "Abteilungsleitung", 0, True, True, True, True, True, True, True, True, False),
    ("stufenleitung", "Stufenleitung", 1, True, True, False, False, True, False, True, True, False),
    ("gruppenleitung", "Gruppenleitung", 2, True, False, False, False, False, False, False, True, False),
    ("materialverantwortung", "Materialverantwortung", 3, False, False, False, False, False, False, False, True, True),
    ("mitglied", "Mitglied", 4, False, False, False, False, False, False, False, False, False),
]
for (rid, name, order, leader, accept, remove, assign, plot, settings, camp, build, unlimited) in ROLES:
    write("data/guilds/roles/%s.tres" % rid, resource(ROLE, {
        "id": rid, "display_name": name, "order": order, "is_leader": leader, "can_accept_members": accept,
        "can_remove_members": remove, "can_assign_roles": assign, "can_choose_plot": plot,
        "can_edit_settings": settings, "can_lead_camp": camp, "can_build": build, "unlimited_withdraw": unlimited,
        "can_dismantle": rid == "abteilungsleitung"}))

COLORS = ["stoff_rot", "stoff_blau", "stoff_gruen", "stoff_gelb", "stoff_weiss", "stoff_schwarz", "stoff_orange",
          "stoff_violett", "stoff_grau", "stoff_braun"]
write("data/guilds/logo_parts.tres", resource(LOGO, {
    "shapes": strings(["Rund", "Wappen", "Wimpel", "Raute"]),
    "patterns": strings(["Einfarbig", "Geteilt", "Gestreift", "Kreuz"]),
    "symbols": strings(["★", "▲", "◆", "●", "✚", "☼", "♣", "⚑"]),
    "colors": "Array[StringName]([%s])" % ", ".join('&"%s"' % c for c in COLORS),
    "description_snippets": strings([
        "Neue Pfadis sind herzlich willkommen!", "Wir bauen gern grosse Lagerbauten.",
        "Wir lieben Geländespiele.", "Wir kochen gern über dem Feuer.", "Wir planen regelmässig Lager.",
        "Wir sind oft am Abend unterwegs.", "Wir sind oft am Wochenende unterwegs.",
        "Bei uns hilft man einander."]),
    "focuses": strings(["Bauen", "Abenteuer", "Lager"])}))

write("data/moderation/blocked_words.tres", resource(WORDS, {
    "words": strings(["arsch", "idiot", "depp", "trottel", "tubel", "schlampe", "hure", "huere", "fotze",
                      "wichser", "missgeburt", "spast", "schwuchtel", "nazi", "hitler", "neger", "fick",
                      "scheiss", "bitch", "fuck", "shit", "vollpfosten", "sauhund", "penner"]),
    "allowed": strings(["marsch", "barsch", "harsch", "churer"])}))
print("Abteilungsdaten geschrieben")
