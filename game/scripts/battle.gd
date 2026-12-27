extends Control
const Motion = preload("res://scripts/combat_motion.gd")
const Tactics = preload("res://scripts/tactics.gd")
var auto := false
var auto_button: Button
var delay := 0.0
const Arena = preload("res://scripts/arena.gd")
var arena: Arena
var banner: Label
var turn_title: Label
var last_cursor := -1
signal finished(victory: bool)
signal action_performed(actor_name: String, action: String)
signal combat_event(actor_name: String, action: String, target_name: String, damage: int)
const Combo = preload("res://scripts/nysera_combo.gd")
const Company = preload("res://scripts/company.gd")
const Techniques = preload("res://scripts/techniques.gd")
const SkillPanel = preload("res://scripts/skill_panel.gd")
const MAX_PARTY := Company.CAPACITY
var book: SkillPanel
var encounter := "Broken Horizon"
var combo_busy := false
const Astral = preload("res://scripts/astral_ui.gd")
var gauges: Array[ProgressBar] = []
var gauge_tweens: Dictionary = {}
var party: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var log_label: Label
var actions: HBoxContainer
var cursor := 0
var active := false
var current_action := ""
var round_number := 1
var selected := 0
var targets: HBoxContainer
var inventory: Progress
var flask: Button
const Progress = preload("res://scripts/progress.gd")

func choose_target(index: int) -> void:
	if not active or combo_busy or index < 0 or index >= enemies.size() or enemies[index].hp <= 0: return
	selected = index
	refresh("Targeting " + str(enemies[index].name))

func live_target() -> int:
	if selected < 0 or enemies[selected].hp <= 0: selected = living(enemies)
	return selected

func sync_targets() -> void:
	var target := live_target()
	arena.select(str(enemies[target].name) if active and target >= 0 else "")
	targets.visible = active and enemies.size() > 1
	for i in range(enemies.size()):
		var button := targets.get_child(i) as Button
		button.disabled = enemies[i].hp <= 0
		button.text = ("◆ " if target == i else "") + str(enemies[i].name) + ("  ·  %d" % enemies[i].hp if enemies[i].hp > 0 else "  ×")
		Astral.accent(button,Color("#ffd587" if target == i else "#92ded9"))


func pulse_due() -> bool:
	return enemies[0].get("guardian",false) and round_number%int(enemies[0].get("period",2)) == 0
func begin(members: Array[Dictionary], opponents: Array[Dictionary], supplies: Progress = null) -> void:
	inventory = supplies
	round_number = 1
	party = members.slice(0, MAX_PARTY).duplicate(true)
	enemies = opponents.duplicate(true)
	for member in party:
		member.focus = mini(2,1+Techniques.stat(member,"focus"))
		member.barrier = Techniques.stat(member,"ward")
	cursor = maxi(0,living(party))
	active = true
	size = Vector2(1280,720)
	arena = Arena.new()
	arena.formation_size = party.size()
	add_child(arena)
	arena.enemy_selected.connect(choose_target)
	combat_event.connect(arena.impact)
	combat_event.connect(show_hit)
	targets = HBoxContainer.new()
	targets.position = Vector2(875,24)
	add_child(targets)
	for i in range(enemies.size()):
		var pick := Button.new()
		pick.add_theme_font_size_override("font_size",18)
		pick.custom_minimum_size = Vector2(184,60)
		targets.add_child(pick)
		Astral.wire_button(pick)
		pick.pressed.connect(choose_target.bind(i))
	Astral.stagger(targets)
	var header := PanelContainer.new()
	header.position = Vector2(32,24)
	add_child(header)
	banner = Astral.heading("")
	header.add_child(banner)
	auto_button = Astral.action(self,"Auto   ·   Off",toggle_auto,162,55)
	auto_button.position = Vector2(695,26)
	auto_button.add_theme_font_size_override("font_size",20)
	Astral.accent(auto_button,Astral.MINT)
	var panel := PanelContainer.new()
	panel.position = Vector2(32,582)
	panel.custom_minimum_size = Vector2(1216,112)
	add_child(panel)
	var layout := HBoxContainer.new()
	panel.add_child(layout)
	for unit in party + enemies:
		var bar := ProgressBar.new()
		bar.max_value = float(unit["max_hp"])
		bar.value = float(unit["hp"])
		bar.custom_minimum_size = Vector2(480,18)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background",Astral.frame(Color("#111a29"),Color("#47536a")))
		bar.add_theme_stylebox_override("fill",Astral.frame(Color("#398b81") if gauges.size() < party.size() else Color("#b65d62"),Color("#c4b49a")))
		var ally := gauges.size() < party.size()
		for style in ["background","fill"]:
			bar.get_theme_stylebox(style).set_content_margin_all(0)
		arena.add_unit(unit,ally,gauges.size() if ally else gauges.size()-party.size(),bar)
		gauges.append(bar)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 510
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation",5)
	layout.add_child(info)
	turn_title = Astral.heading("")
	turn_title.add_theme_font_size_override("font_size",23)
	info.add_child(turn_title)
	log_label = Label.new()
	log_label.custom_minimum_size = Vector2(500,28)
	log_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	log_label.add_theme_font_size_override("font_size",19)
	info.add_child(log_label)
	actions = HBoxContainer.new()
	layout.add_child(actions)
	for action in ["Attack","Skill","Guard"]:
		var b := Button.new()
		var tags := {"Attack":"+1 Focus","Skill":"−1 Focus","Guard":"+1 Focus"}
		b.text = action.to_upper()+"\n"+tags[action]
		b.add_theme_font_size_override("font_size",18)
		Astral.accent(b,Color({"Attack":"#91ebdc","Skill":"#ffcf83","Guard":"#afcfff"}[action]))
		b.custom_minimum_size = Vector2(209,80)
		actions.add_child(b)
		Astral.wire_button(b)
		if action == "Skill": b.pressed.connect(open_book)
		else: b.pressed.connect(take_turn.bind(action))
	if inventory and inventory.state.inventory.get("flask",0) > 0 and not enemies[0].get("dry",false):
		for button in actions.get_children(): button.custom_minimum_size.x = 153
		flask = Astral.action(actions,"",take_turn.bind("Flask"),153,80)
		flask.add_theme_font_size_override("font_size",18)
		Astral.accent(flask,Color("#ffac93"))
	actions.get_child(0).grab_focus()
	Astral.reveal(panel)
	var greeting := "The hunters block your escape."
	if encounter=="Practice": greeting = "No rewards or saves in practice."
	if enemies[0].get("guardian",false): greeting = "The relay awakens."
	if enemies[0].get("choir",false): greeting = "Wounds carry over. Guard to build Focus."
	match enemies[0].name:
		"Lamplighter": greeting = "He hunts the weakest. Pulse every third round."
		"Diver": greeting = "His shell blocks %d damage from basic hits." % enemies[0].shell
		"Admiral": greeting = "At half HP, she hunts the weakest for 50% more."
	refresh(greeting)
func toggle_auto() -> void:
	if not active: return
	if is_instance_valid(book): close_book()
	auto = not auto
	auto_button.text = "Auto   ·   On" if auto else "Auto   ·   Off"
	Astral.accent(auto_button,Astral.GOLD if auto else Astral.MINT)
	delay = 0.34
	if auto:
		log_label.text = "Auto fights without using flasks. Tap to stop."
		auto_button.grab_focus()
	else:
		log_label.text = "Manual control."
		actions.get_child(0).grab_focus()

func _process(delta: float) -> void:
	if not auto or not active or combo_busy or is_instance_valid(book) or not is_visible_in_tree(): return
	delay -= delta
	if delay>0.0: return
	delay = 0.32 if Astral.reduced_motion else 0.24
	var command := Tactics.choose(self)
	take_turn(command[0],command[1])

func show_hit(_actor: String, action: String, _target: String, _damage: int) -> void:
	if combo_busy and cursor >= party.size():
		sync_health()
	elif combo_busy:
		refresh(current_action + "  •  " + action if action.ends_with("Jab") else current_action)

func living(group: Array[Dictionary]) -> int:
	for i in range(group.size()):
		if int(group[i]["hp"]) > 0:
			return i
	return -1
func refresh(message: String) -> void:
	sync_targets()
	var danger := active and pulse_due()
	if enemies[0].get("guardian",false): arena.drawings[enemies[0].name].charged = danger
	banner.text = ("RED PULSE    /    Guard your party!" if danger else "%s    /    ROUND %02d" % [encounter.to_upper(),round_number])
	if danger and enemies[0].get("bell",false): banner.text = "DEATH KNELL    /    Guard your party!"
	if not danger and active and enraged(enemies[0]): banner.text = "Blood tide    /    Weakest targeted"
	banner.modulate = Color("#ff9980") if danger or enraged(enemies[0]) else Color.WHITE
	sync_health()
	log_label.text = message
	if active:
		var focus := int(party[cursor]["focus"])
		actions.modulate.a = 0.6 if combo_busy else 1.0
		actions.get_child(1).disabled = focus == 0
		if flask:
			flask.text = "FLASK   ×%d\n+%d HP" % [inventory.state.inventory.flask,20+Techniques.stat(party[cursor],"mend")]
			flask.disabled = inventory.state.inventory.flask <= 0 or party[cursor].hp >= party[cursor].max_hp
		var power := int(party[cursor].attack)
		actions.get_child(0).text = "ATTACK   %d\n+1 Focus" % power
		actions.get_child(1).text = "SPELLS\n1–2 Focus"
		turn_title.text = "%s     /     %s   FOCUS" % [str(party[cursor].name).to_upper(),["◇ ◇","◆ ◇","◆ ◆"][focus]]
		if cursor != last_cursor:
			last_cursor = cursor
			Astral.stagger(actions)
	else:
		turn_title.text = "ENCOUNTER COMPLETE" if living(enemies) < 0 else "REGROUP"
func sync_health() -> void:
	for unit in party+enemies:
		arena.sync(unit,active and cursor < party.size() and unit == party[cursor])
	var units := party + enemies
	for i in range(gauges.size()):
		if gauge_tweens.has(i):
			var previous: Tween = gauge_tweens[i]
			if previous.is_valid(): previous.kill()
			gauge_tweens.erase(i)
		if Astral.reduced_motion:
			gauges[i].value = float(units[i]["hp"])
		else:
			var tween := gauges[i].create_tween()
			gauge_tweens[i] = tween
			tween.tween_property(gauges[i],"value",float(units[i]["hp"]),0.25)
func beat(seconds: float) -> Signal:
	# A child timer stops with its battle when a trial is paused or replaced.
	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(timer.queue_free)
	timer.start(seconds)
	return timer.timeout

func open_book() -> void:
	if not active or combo_busy or is_instance_valid(book) or party[cursor].focus < 1: return
	if auto: toggle_auto()
	var actor := party[cursor]
	var id := str(actor.name).to_lower()
	book = SkillPanel.new()
	add_child(book)
	book.begin(id if Company.HEROES.has(id) else "traveler",actor.focus)
	book.cancelled.connect(close_book)
	book.selected.connect(cast)

func close_book() -> void:
	if not is_instance_valid(book): return
	book.hide()
	book.queue_free()
	book = null
	actions.get_child(1).grab_focus()

func cast(index: int) -> void:
	if not active or combo_busy or index not in range(4): return
	take_turn("Skill",index)

func take_turn(action: String, index := 0) -> void:
	if not active or combo_busy: return
	var target := live_target()
	if target < 0: return
	var actor := party[cursor]
	if action not in ["Attack","Skill","Guard","Flask"]: return
	if index < 0 or index >= 4: return
	if action == "Flask":
		if not flask or actor.hp >= actor.max_hp or not inventory.spend_flask(): return
	var spell: Array = Techniques.known(actor)[index]
	var kind: String = spell[2] if action == "Skill" else ""
	if action == "Skill" and actor.focus < spell[1]: return
	close_book()
	var double_jab: bool = actor.name == "Nysera" and action == "Attack" and actor.get("weapon","fists") == "fists"
	var timed: bool = not Astral.reduced_motion and not double_jab
	combo_busy = not Astral.reduced_motion
	if action != "Flask": actor["focus"] = mini(2,int(actor["focus"]) + (-int(spell[1]) if action == "Skill" else 1))
	var message := str(actor["name"]) + " uses " + (str(spell[0]) if action == "Skill" else action)
	current_action = message
	if combo_busy: refresh(message)
	if action != "Flask": arena.strike(actor.name,action,enemies[target].name,kind)
	action_performed.emit(str(actor["name"]),action)
	if action == "Flask":
		var restored := mini(20+Techniques.stat(actor,"mend"),actor.max_hp-actor.hp)
		actor.hp += restored
		arena.recover(actor.name,restored)
		message = "%s recovered %d HP." % [actor.name,restored]
		refresh(message)
	elif action == "Guard":
		actor["guard"] = true
		combat_event.emit(str(actor["name"]),action,str(actor["name"]),0)
	else:
		var damage := int(actor["attack"])
		if double_jab:
			combo_busy = true
			var portions := Combo.split_damage(damage)
			if not Astral.reduced_motion: await beat(Combo.RIGHT_HIT)
			apply_jab(actor,target,"Right Jab",portions.x)
			var next := live_target()
			arena.follow_up(enemies[next if next >= 0 else target].name)
			if not Astral.reduced_motion: await beat(Combo.LEFT_HIT-Combo.RIGHT_HIT)
			target = next
			if target >= 0: apply_jab(actor,target,"Left Jab",portions.y)
			if not Astral.reduced_motion: await beat(Combo.DURATION-Combo.LEFT_HIT)
			combo_busy = false
		else:
			if timed: await beat(Motion.CONTACT)
			if kind in ["flurry","orbit"]:
				for i in (3 if kind=="flurry" else 2):
					target = live_target()
					if target < 0: break
					if i>0 and timed:
						if kind=="orbit": arena.orbit_follow(actor.name,enemies[target].name)
						else: arena.flurry_follow(actor.name,enemies[target].name,i)
						await beat(Motion.REPEAT)
					Techniques.apply(self,actor,kind,target)
				if kind=="flurry": arena.flurry_recover(actor.name)
			elif kind != "":
				Techniques.apply(self,actor,kind,target)
			else:
				apply_jab(actor,target,action,damage)
		if kind not in Techniques.SUPPORT: Techniques.heal(self,actor,Techniques.stat(actor,"leech"))
	if timed:
		await beat(Motion.RECOVER)
		combo_busy = false
	if living(enemies) < 0:
		end_battle(true)
		return
	cursor += 1
	while cursor < party.size() and int(party[cursor]["hp"]) <= 0:
		cursor += 1
	if cursor >= party.size():
		combo_busy = true
		actions.modulate.a = 0.5
		turn_title.text = "ENEMY TURN"
		for enemy in enemies:
			if int(enemy["hp"]) <= 0: continue
			Techniques.afflictions(self,enemy)
			if enemy.hp <= 0: continue
			var weakness := int(enemy.get("weak",0))
			enemy.weak = 0
			log_label.text = str(enemy.name)+" prepares to strike"
			if pulse_due():
				arena.pulse(enemy.name)
				if not Astral.reduced_motion: await beat(0.12)
				for unit in party:
					if unit.hp <= 0: continue
					var hit := Techniques.incoming(unit,maxi(1,(int(enemy.get("guard_hit",4)) if unit.get("guard",false) else int(enemy.get("pulse",23)))-weakness))
					combat_event.emit(enemy.name,"Red Pulse",unit.name,hit)
					reflect(enemy,unit,hit)
				continue
			var victim := living(party)
			if victim < 0: break
			if enemy.get("sing",false) or enraged(enemy):
				for i in party.size():
					if party[i].hp > 0 and party[i].hp < party[victim].hp: victim = i
			var counter := false
			for i in party.size():
				if party[i].hp>0 and party[i].get("intercept",false):
					victim = i
					party[i].intercept = false
					counter = true
					break
			arena.strike(enemy.name,"Attack",party[victim].name)
			if not Astral.reduced_motion: await beat(Motion.CONTACT)
			var power := int(enemy.attack)
			if enraged(enemy): power += power/2
			var damage := maxi(1,power-weakness)
			if party[victim].get("guard",false): damage = maxi(1,damage/2)
			var actual_damage := Techniques.incoming(party[victim],damage)
			combat_event.emit(str(enemy["name"]),"Attack",str(party[victim]["name"]),actual_damage)
			reflect(enemy,party[victim],actual_damage)
			if not Astral.reduced_motion: await beat(Motion.RECOVER)
			if counter and party[victim].hp>0 and enemy.hp>0:
				var dancer := party[victim]
				arena.strike(dancer.name,"Attack",enemy.name,"spark")
				if not Astral.reduced_motion: await beat(Motion.CONTACT)
				apply_jab(dancer,enemies.find(enemy),"Counter",dancer.attack)
				if not Astral.reduced_motion: await beat(Motion.RECOVER)
		combo_busy = false
		if living(enemies) < 0:
			end_battle(true)
			return
		round_number += 1
		for unit in party:
			unit["guard"] = false
			unit.erase("intercept")
			Techniques.heal(self,unit,Techniques.stat(unit,"regen"))
		cursor = living(party)
		if cursor < 0:
			end_battle(false)
			return
		message += " | Enemy retaliation."
	refresh(message)
func enraged(enemy: Dictionary) -> bool:
	return enemy.name=="Admiral" and enemy.hp>0 and enemy.hp*2<=enemy.max_hp

func end_battle(victory: bool) -> void:
	if not active: return
	close_book()
	active = false
	auto = false
	auto_button.hide()
	if victory: Astral.Score.fx("award")
	var result := "Route lost. You keep all previous finds." if enemies[0].get("choir",false) or enemies[0].get("tide",false) else "Defeat. You can retry."
	refresh("Victory!" if victory else result)
	actions.modulate = Color.WHITE
	for b in actions.get_children(): b.hide()
	var close := Button.new()
	close.text = "Continue    →"
	close.custom_minimum_size = Vector2(630,76)
	Astral.accent(close,Color("#ffd388"))
	Astral.wire_button(close)
	actions.add_child(close)
	close.pressed.connect(func(): finished.emit(victory); queue_free(), CONNECT_ONE_SHOT)
	close.grab_focus()

func reflect(enemy: Dictionary, unit: Dictionary, hit: int) -> void:
	var dealt := mini(enemy.hp,Techniques.stat(unit,"thorns"))
	if hit > 0 and dealt > 0 and unit.hp > 0:
		enemy.hp -= dealt
		combat_event.emit(unit.name,"Thorns",enemy.name,dealt)

func apply_jab(actor: Dictionary, target: int, action: String, damage: int) -> void:
	if action == "Skill": damage += Techniques.stat(actor,"spell")
	if actor.has("chorus"):
		damage += actor.chorus
		actor.erase("chorus")
	var crit := mini(75,Techniques.stat(actor,"crit"))
	if crit > 0 and randi_range(1,100) <= crit:
		damage += ceili(damage*0.5)
		arena.show_number("CRITICAL",arena.positions[enemies[target].name]+Vector2(-64,-295),Color("#ff9252"))
	if enemies[target].get("expose",0) > 0:
		damage += 5
		enemies[target].expose -= 1
	if action!="Skill" and enemies[target].get("shell",0)>0:
		damage = maxi(1,damage-enemies[target].shell)
	var actual_damage := mini(maxi(0,damage),int(enemies[target]["hp"]))
	enemies[target]["hp"] = maxi(0,int(enemies[target]["hp"])-actual_damage)
	combat_event.emit(str(actor["name"]),action,str(enemies[target]["name"]),actual_damage)
	if actual_damage>0: Techniques.spend_echo(self,actor,enemies[target])
