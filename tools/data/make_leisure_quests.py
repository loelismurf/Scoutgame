# Schreibt die drei Freizeit-Aufgaben (Angeln, Bogen, Musik). Danach im Godot-Editor pflegen oder hier ändern und neu ausführen.
# Ausführen: python tools/data/make_leisure_quests.py
from quest_writer import write_quest

write_quest("side", "side_erster_fang", "Der erste Fang", [
    ("collect", "Besorg dir eine Angelrute (Werkbank oder Dorfladen)", "angelrute", 1),
    ("minigame", "Fang zwei Fische", "fish:*", 2),
    ("talk", "Zeig dem Bootsverleiher, was du gelernt hast", "npc_boat_renter")],
    description="Mit einer Rute und Geduld kann man am Birkensee Fische fangen.", giver="npc_boat_renter",
    offer="Du schaust so aufs Wasser, als wolltest du angeln. Dann brauchst du eine Rute. Stell dich ans tiefe Wasser und warte, bis der Schwimmer untergeht. Und merk dir: Kleine Fische kommen zurück.",
    completion="Zwei Stück, und die Schnur ist noch ganz! Beim Einholen immer wieder nachgeben, das ist das ganze Geheimnis.",
    xp=50, skills=("natur",), batzen=15, items=[("kraeuter", 3)])
write_quest("side", "side_ruhige_hand", "Ruhige Hand", [
    ("minigame", "Schiess auf der Spielwiese eine Runde mit dem Bogen", "archery:round", 1),
    ("minigame", "Schaff eine Runde mit 36 Punkten", "archery:good", 1),
    ("talk", "Erzähl es Luca", "npc_luca")],
    description="Auf der Spielwiese am See stehen zwei Zielscheiben. Leihbogen und Pfeile liegen bereit.", giver="npc_luca",
    offer="Warst du schon bei den Zielscheiben auf der Spielwiese? Bogen liegen dort. Spann ganz, atme aus, lass los – aber nicht zu lange halten, sonst zittert die Hand.",
    completion="36 Punkte! Das schaffe ich nur an guten Tagen. Zeigst du es mir beim nächsten Mal?",
    xp=50, skills=("ueberleben",), batzen=10)
write_quest("side", "side_lagerlied", "Ein Lied fürs Feuer", [
    ("minigame", "Spiel am Feuer beim Falkennest «Funken»", "song:funken", 1,
        {"reminder": '"Ich sitze schon da und höre zu. Nimm die Leihgitarre und fang mit «Funken» an."'}),
    ("minigame", "Spiel «Am Tannbach»", "song:tannbach", 1,
        {"reminder": '"Das klingt schon richtig gut! Jetzt noch «Am Tannbach», das passt zum Feuer."'}),
    ("talk", "Frag Ayla, wie es geklungen hat", "npc_ayla")],
    description="Beim Feuer vor dem Falkennest steht eine Leihgitarre.", giver="npc_ayla",
    offer="Ein Lagerfeuer ohne Musik ist nur ein Feuer. Beim Falkennest steht die alte Heimgitarre. Fang mit «Funken» an, das sind nur leere Saiten. Geh schon vor, ich setze mich zu dir.",
    completion="Beim zweiten Lied hat sogar der Wind Pause gemacht. Von dir höre ich gerne mehr!",
    xp=50, skills=("kreativitaet",), batzen=10)
