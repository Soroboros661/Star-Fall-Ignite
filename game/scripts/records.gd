extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const Progress = preload("res://scripts/progress.gd")
const Chapter = preload("res://scripts/chapter.gd")

signal chosen(index: int)
signal closed
var paths: Array[String] = []
var records: Array = []
var slots: Array[Button] = []
var current := 0
var code := TextEdit.new()
var note := Astral.label("",21,Astral.MINT)
var read := Astral.label("",20)
var start: Button
var copy: Button
var paste: Button
var restore: Button
var valid := false

func begin(files: Array[String], index: int) -> void:
	paths = files
	position = Vector2(81,54)
	custom_minimum_size = Vector2(1118,612)
	var body := VBoxContainer.new()
	add_child(body)
	Astral.heading_row(body,"Journey records",closed.emit)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation",35)
	body.add_child(split)
	var choices := VBoxContainer.new()
	choices.custom_minimum_size.x = 458
	split.add_child(choices)
	choices.add_child(Astral.label("Choose a slot",22,Astral.GOLD))
	for i in range(paths.size()):
		var slot := Astral.action(choices,"",select.bind(i),450,94)
		slot.add_theme_font_size_override("font_size",21)
		slots.append(slot)
		records.append(null)
		reload_slot(i)
	start = Astral.action(choices,"",func(): chosen.emit(current),443,70)
	Astral.accent(start,Astral.GOLD)
	var transfer := VBoxContainer.new()
	transfer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(transfer)
	transfer.add_child(Astral.label("Transfer a save",22,Astral.GOLD))
	read.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	read.custom_minimum_size = Vector2(528,87)
	transfer.add_child(read)
	code.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	code.custom_minimum_size = Vector2(530,168)
	code.placeholder_text = "Paste a code beginning with SFI1."
	code.add_theme_font_size_override("font_size",17)
	code.add_theme_stylebox_override("normal",Astral.frame(Color("#070f1b"),Color("#547685")))
	code.add_theme_stylebox_override("focus",Astral.frame(Color("#0b1726"),Astral.GOLD))
	code.text_changed.connect(validate)
	transfer.add_child(code)
	var actions := HBoxContainer.new()
	transfer.add_child(actions)
	copy = Astral.action(actions,"Copy code",copy_code,200,62)
	paste = Astral.action(actions,"Paste",paste_code,142,62)
	restore = Astral.action(actions,"Import save",import_code,172,62)
	Astral.accent(restore,Astral.GOLD)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.y = 53
	body.add_child(note)
	select(index)
	slots[index].grab_focus()
	Astral.stagger(choices)

func reload_slot(index: int) -> void:
	var record := Progress.new()
	record.save_path = paths[index]
	var exists := FileAccess.file_exists(paths[index])
	var ok := record.load_game()
	records[index] = record if ok else null
	var title := "Slot %02d" % (index+1)
	if ok:
		var step: Array = Chapter.STEPS[Chapter.stage(record.state)]
		title += "    ·    Lv %d    /    Day %d\n%s" % [record.party_level(),record.state.day,step[0]]
	else:
		title += "     /     Unreadable" if exists else "     /     Empty"
	slots[index].text = title

func select(index: int) -> void:
	current = index
	for i in range(slots.size()):
		Astral.accent(slots[i],Astral.GOLD if i == index else Astral.MINT)
	var record: Progress = records[current]
	var exists := FileAccess.file_exists(paths[current])
	start.disabled = exists and record == null
	start.text = "Continue" if exists else "Begin Chapter I"
	read.text = "Copy this code to a safe place outside the app. On another installation, select an empty slot and paste the code." if record else "Paste a saved code to import a journey here. Importing works only in an empty slot."
	copy.visible = record != null
	paste.visible = not exists
	restore.visible = not exists
	code.editable = not exists
	code.text = record.transfer_code() if record else ""
	validate()

func validate() -> void:
	valid = false
	restore.disabled = true
	if FileAccess.file_exists(paths[current]):
		if records[current] == null: note.text = "This file could not be read. It has been left intact. Select a different slot."
		else: note.text = "Slot %02d is saved on this device. Keep a copy of its code before uninstalling." % (current+1)
	elif code.text.strip_edges().is_empty():
		note.text = "Choose Begin Chapter I for a new adventure, or paste an existing save."
	else:
		var parsed := Progress.read_code(code.text)
		valid = not parsed.is_empty()
		restore.disabled = not valid
		if valid:
			note.text = "Ready to import day %d, %d XP and %d credits to slot %02d." % [parsed.day,parsed.xp,parsed.credits,current+1]
		else: note.text = "This code is incomplete or invalid. No save has been changed."

func copy_code() -> void:
	if records[current] == null: return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code.text)
		note.text = "Code copied. Paste it into your notes before uninstalling."
	else:
		code.select_all()
		note.text = "Select and copy the full code to your notes."

func paste_code() -> void:
	if not code.editable: return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		code.text = DisplayServer.clipboard_get().left(Progress.LIMIT+1)
	else: code.grab_focus()
	validate()

func import_code() -> void:
	if not valid: return
	var record := Progress.new()
	record.save_path = paths[current]
	if not record.import_empty(code.text):
		note.text = "Could not write this slot. No existing journey was replaced."
		return
	reload_slot(current)
	select(current)
	note.text = "Journey restored in slot %02d. Choose Continue to play." % (current+1)
	start.grab_focus()
