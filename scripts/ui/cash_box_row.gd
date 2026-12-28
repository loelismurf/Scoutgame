# Zeile «Vereinskasse»: Stand der Kasse, eigener Beitrag und «Einzahlen». Für das Abteilungs- und das Heim-Fenster.
class_name CashBoxRow
extends HBoxContainer

## Mit so vielen Batzen beginnt das Feld (höchstens, was man hat).
const FIRST_AMOUNT: int = 10

var _amount: SpinBox


func _init(department: Department, own_batzen: int) -> void:
	name = "CashBoxRow"
	add_theme_constant_override("separation", 10)
	var text := Label.new()
	text.text = TranslationServer.translate("Vereinskasse: %d Batzen · du hast %d Batzen") % [department.cash, own_batzen]
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(text)
	_amount = SpinBox.new()
	_amount.min_value = 1
	_amount.max_value = maxi(own_batzen, 1)
	_amount.value = mini(FIRST_AMOUNT, own_batzen)
	_amount.editable = own_batzen > 0
	add_child(_amount)
	var pay := Button.new()
	pay.name = "Pay"
	pay.text = "Einzahlen"
	pay.disabled = own_batzen <= 0
	pay.pressed.connect(func() -> void: Client.guild("donate", [int(_amount.value)]))
	add_child(pay)


func set_amount(amount: int) -> void:
	_amount.value = amount
