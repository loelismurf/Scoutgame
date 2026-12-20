# Eine Menge eines Gegenstands, z. B. «2 × Holz». Wird für Rezepte, Baukosten und Belohnungen benutzt.
# Im Inspektor wählt man die ItemData-Datei direkt aus – so sind Tippfehler bei IDs ausgeschlossen.
class_name ItemAmount
extends Resource

@export var item: ItemData
@export_range(1, 9999) var amount: int = 1


## Kurzer Anzeigetext, z. B. «2 × Holz».
func describe() -> String:
	return tr("%d × %s") % [amount, item.display_name if item != null else "?"]
