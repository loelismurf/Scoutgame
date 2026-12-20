# Ein Thema der endlosen Geschichte: worum sich eine ganze Geschichte (3 Episoden) dreht.
# Dateien: data/story/endless/themes/*.tres. Der Geschichtenweber wählt pro Geschichte ein Thema, eine
# auslösende Figur, eine wandernde Figur und ein Fundstück – so hängen die Episoden zusammen.
#
# Platzhalter in allen Texten: {giver} {wanderer} {fund} {Fund} {ort} {Ort} {richtung} {thema}
# Dativ: {zum_ort} («zur alten Mauer am …»), {beim_ort}/{Beim_ort} («beim alten Biwak …»), {ort_dativ},
# {fund_dativ}. Regel: {fund} und {ort} nur dort, wo «die/das …» passt (Nominativ oder Akkusativ), sonst die
# Dativformen. Deshalb beginnen alle Fundstücke und Ortsnamen mit «die» oder «das».
class_name StoryThemeData
extends Resource

## Eindeutiger Schlüssel, z. B. «verlorene_wimpel».
@export var id: String = ""
## Titel der Geschichte; einer wird gewählt.
@export var title_patterns: Array[String] = []
## Fundstücke, um die sich die Geschichte dreht (mit Artikel «die»/«das»).
@export var keepsakes: Array[String] = []
## Anfang der Geschichte (vor dem Text der ersten Episode).
@export var intro_patterns: Array[String] = []
## Überleitung am Ende einer Episode, wenn es weitergeht.
@export var teaser_patterns: Array[String] = []
## Auflösung am Ende des Finales.
@export var finale_patterns: Array[String] = []
## Fähigkeiten, auf die sich die Erfahrung verteilt (SkillData.id).
@export var reward_skills: Array[String] = []
