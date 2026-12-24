# Ein Laden (Konzept 8.6). Dateien: data/shops/*.tres. Preise stehen beim Gegenstand (ItemData.buy_price,
# ItemData.sell_price) – so kostet Brot überall gleich viel.
class_name ShopData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Figur hinter der Theke (NpcData.id). Man muss bei ihr stehen, um zu kaufen oder zu verkaufen.
@export var npc_id: String = ""
## Was der Laden verkauft.
@export var items_for_sale: Array[ItemData] = []
## Kleider im Sortiment. Preis: GarmentData.price.
@export var garments_for_sale: Array[GarmentData] = []
## Welche Arten von Gegenständen der Laden ankauft (ItemData.category). Nur mit sell_price > 0.
@export var buys_categories: Array[String] = []


func sells(item_id: String) -> bool:
	for item: ItemData in items_for_sale:
		if item.id == item_id:
			return true
	return false


func buys(item: ItemData) -> bool:
	return item != null and item.sell_price > 0 and item.category in buys_categories
