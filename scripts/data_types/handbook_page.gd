# Eine Seite im Pfadibüchlein (HandbookPanel): Theorie zum Nachlesen. Dateien: data/handbook/*.tres, geschrieben von
# tools/data/make_handbook.py. Heisst die Seite wie ein Kurs (LessonData.id), steht sie dort vor den Aufgaben.
class_name HandbookPage
extends Resource

@export var id: String = ""
## Kapitel in der Liste links, z. B. «Erste Hilfe».
@export var topic: String = ""
@export var title: String = ""
## Platz im ganzen Büchlein (1 = zuvorderst).
@export var order_index: int = 1
## Fett geht mit [b]…[/b].
@export_multiline var text: String = ""
## Zeichnungen unter dem Text, z. B. «weg:pfeil» (LessonPicture), und ihre Legenden.
@export var pictures: Array[String] = []
@export var captions: Array[String] = []
## Karte zum Drucken, z. B. «morsebaum» (PrintSheet.SHEETS). Leer = keine.
@export var sheet: String = ""
## Wissensfragen (KnowledgeData.id), die man mit dieser Seite beantworten kann.
@export var questions: Array[String] = []
