extends Control
## Camp logbook, achievements and forge share one transaction boundary with
## campaign saves. Only the current voyage seed, choices and wounds persist.
const Astral = preload("res://scripts/astral_ui.gd")
const Progress = preload("res://scripts/progress.gd")
const Wake = Progress.Wake
const Company = Progress.Company
const Gear = Progress.Armory
const Art = preload("res://scripts/relic_art.gd")
const Actors = preload("res://scripts/battle_actor.gd")
const SHORE = preload("res://art/company/meridian.png")
const Hero = preload("res://scripts/hero_view.gd")
const TABS := ["Night Ferry","Logbook","Achievements","Forge"]
const HINT := Color("#c4d2e5")
const ROSE := Color("#ffaeaa")
const ENDS := [
	"Nysera takes the knife. ‘You’ve done your shift, idiot.’ Taren hits the boards on his knees. For a horrible second neither of them moves. Then she punches him in the arm.\n\nOn the next tide, all thirteen passengers come back to work the ropes. The ship doesn’t need an anchor. It needs a crew.\n\nEvery fighter starts ferry battles with 12 extra barrier.",
	"‘Keep the cap,’ Nysera says. ‘You’re still coming home for breakfast.’ Taren takes command. The first thing he does is abolish the fare. The second is to put the Queen on the night shift.\n\nAt sunrise there are three cups on your table. For the first time in years, Nysera gets to complain about his coffee.\n\nTaren sends 5 extra shards after each victory over the admiral."
]
signal encounter(port: String)
signal closed
var data: Progress
var surface := Control.new()
var nav: Array[Button] = []
var tab := 0
var page := 0
var entry := 0
var hero := ""
var slot := 0
var rank := 1
var rule := "crossing"
var notice := ""
var pending := false
var selected := ""
var controls := {}
var balance: Label
var ticker: Label
var hover: TextureRect
var phase := 0.0

func frame(parent: Control, box: Rect2, shade := Color("#081529ed"), edge := Astral.LINE) -> Panel:
	var base := Panel.new()
	base.add_theme_stylebox_override("panel",Astral.frame(shade,edge))
	base.position = box.position
	base.size = box.size
	parent.add_child(base)
	return base

func words(parent: Control, value: String, box: Rect2, font := 20, tint := Color("#f6f2ee"), centered := false, fancy := false) -> Label:
	var t := Astral.heading(value) if fancy else Astral.label(value,font,tint)
	t.add_theme_font_size_override("font_size",font)
	t.add_theme_color_override("font_color",tint)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.position = box.position
	t.size = box.size
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered: t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(t)
	return t

func button(parent: Control, key: String, label: String, box: Rect2, act: Callable, tint := Astral.MINT, font := 20) -> Button:
	var b := Astral.action(parent,label,act,box.size.x,box.size.y)
	b.add_theme_font_size_override("font_size",font)
	b.position = box.position
	b.size = box.size
	Astral.accent(b,tint)
	if not key.is_empty(): controls[key] = b
	return b

func art(parent: Control, tex: Texture2D, box: Rect2) -> TextureRect:
	var img := TextureRect.new()
	img.texture = tex
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.position = box.position
	img.size = box.size
	img.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(img)
	return img

func begin(p: Progress, first: String) -> void:
	data = p
	hero = first if first in p.state.party else Company.active(p.state)[0]
	rank = mini(Wake.MAX_RANK,p.state.wake.best+1)
	entry = p.state.wake.passengers.size()
	size = Vector2(1280,720)
	var sky := art(self,SHORE,Rect2(Vector2.ZERO,size))
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.modulate = Color(0.8,0.84,0.92)
	var top := frame(self,Rect2(22,18,1236,82))
	for i in TABS.size():
		var b := button(top,"",TABS[i],Rect2([14,208,371,620][i],12,[183,152,238,140][i],58),show_tab.bind(i))
		nav.append(b)
	balance = words(top,"",Rect2(765,11,286,58),21,Astral.GOLD,true)
	button(top,"","Camp",Rect2(1052,12,168,58),closed.emit,Astral.GOLD)
	add_child(surface)
	surface.size = Vector2(1280,512)
	surface.position = Vector2(0,110)
	var box := frame(self,Rect2(22,631,1236,72))
	ticker = words(box,"",Rect2(21,2,1193,68),19,Astral.MINT,true)
	show_tab(0 if p.temporary or p.state.case_closed else 2)

func show_tab(index: int) -> void:
	pending = false
	tab = index
	notice = ""
	if tab==1: entry = data.state.wake.passengers.size()
	rebuild()
	Astral.reveal(surface)

func rebuild(focus := "") -> void:
	hover = null
	for child in surface.get_children():
		surface.remove_child(child)
		child.queue_free()
	controls.clear()
	for i in nav.size(): Astral.accent(nav[i],Astral.GOLD if tab==i else Astral.MINT)
	var available := Wake.ready(data.state)
	nav[2].text = TABS[2]+("   ◆ %d" % available if available else "")
	balance.text = "◆  %d shards" % data.state.wake.shards
	selected = ""
	match tab:
		0:
			if data.state.wake.voyage.is_empty(): draw_port()
			else: draw_deck()
		1: draw_log()
		2: draw_badges()
		3: draw_forge()
	if not notice.is_empty(): ticker.text = notice
	ticker.add_theme_font_size_override("font_size",17 if ticker.text.count("\n")>=2 else 19)
	if controls.has(focus) and not controls[focus].disabled: controls[focus].grab_focus()
	elif controls.has(selected) and not controls[selected].disabled: controls[selected].grab_focus()
	else: nav[tab].grab_focus()

func captain(name_: String) -> AtlasTexture:
	var box: Rect2 = {"Lamplighter":Rect2(1,228,442,655),"Diver":Rect2(445,135,546,748),"Admiral":Rect2(993,94,543,789)}[name_]
	return Astral.region(Actors.FERRY,box)

func draw_port() -> void:
	var s := data.state
	var w: Dictionary = s.wake
	var unlocked: bool = s.case_closed or data.temporary
	hover = art(surface,captain("Admiral"),Rect2(63,1,357,497))
	var mark := frame(surface,Rect2(30,427,421,81))
	words(mark,"THE ADMIRAL",Rect2(0,5,421,33),22,Astral.GOLD,true,true)
	words(mark,"%d / 13 rescued    ·    Best rank %d    ·    %d wins" % [w.passengers.size(),w.best,w.wins],Rect2(4,38,413,31),18,HINT,true)
	var book := frame(surface,Rect2(466,1,792,508))
	words(book,"The Night Ferry",Rect2(26,12,470,54),33,Astral.GOLD,false,true)
	words(book,"PRACTICE" if data.temporary else "AFTER CHAPTER I",Rect2(482,15,279,46),17,HINT,true)
	words(book,"Choose three ports. Defeat the admiral. Bring a passenger home. Wounds follow you across the decks, but you keep every prize.",Rect2(29,69,734,60),21)
	var limit := mini(Wake.MAX_RANK,w.best+1)
	button(book,"rank_down","−",Rect2(28,147,61,54),step_rank.bind(-1)).disabled = rank<=1
	words(book,"Rank  %d" % rank,Rect2(91,147,155,54),23,Astral.MINT,true)
	button(book,"rank_up","+",Rect2(249,147,61,54),step_rank.bind(1)).disabled = rank>=limit
	words(book,"Highest open rank   %d    /    %d" % [limit,Wake.MAX_RANK],Rect2(326,147,436,54),19,HINT,true)
	for i in Wake.CHARTERS.size():
		var id: String = Wake.CHARTERS.keys()[i]
		button(book,id,Wake.CHARTERS[id][0],Rect2(26+i*187,227,177,55),select_rule.bind(id),Astral.GOLD if id==rule else Astral.MINT,19)
	var info: Array = Wake.CHARTERS[rule]
	var price := 5+rank/3+int(info[2])+(5 if w.vow==1 else 0)
	words(book,info[1],Rect2(29,296,739,40),20,HINT)
	words(book,"Bridge reward     ◆ %d shards    ·    %d XP    ·    Relic and gem" % [price,60+3*rank],Rect2(29,338,740,43),20,Astral.GOLD)
	var crew_ok := rule!="duet" or Company.active(s).size()<=2
	var prompt := "Board    →" if unlocked else "Return the recorder to the courier first"
	if unlocked and not crew_ok: prompt = "Bench all but two fighters at Camp"
	button(book,"start",prompt,Rect2(28,416,735,64),sail,Astral.GOLD,23).disabled = not unlocked or not crew_ok
	selected = "start"
	ticker.text = "The first eight wins award a different legendary weapon each time. Find the passenger stories in Logbook."
	if not unlocked: ticker.text = "Finish Chapter I to sail. Claim achievement rewards and temper your equipment now."
	elif w.passengers.size()==13 and w.vow==-1: ticker.text = "Taren’s name is still lit. Open Logbook to decide his fate."
	elif w.wins>=8: ticker.text = "Your eight heirlooms are safe. Keep climbing for more shards, gems and XP."

func step_rank(change: int) -> void:
	rank = clampi(rank+change,1,mini(Wake.MAX_RANK,data.state.wake.best+1))
	notice = ""
	rebuild("rank_up" if change>0 else "rank_down")

func select_rule(id: String) -> void:
	rule = id
	notice = ""
	rebuild(rule)

func sail() -> void:
	notice = ""
	if not data.commit_change(Wake.start,[rank,rule,randi_range(1,100000000),data.temporary]):
		notice = "Could not start this voyage. Check your party and save slot."
	rebuild()

func draw_deck() -> void:
	var s := data.state
	var v: Dictionary = s.wake.voyage
	var crew := Wake.team(data)
	var viable := crew.any(func(unit): return unit.hp>0)
	var left := frame(surface,Rect2(22,1,410,508))
	words(left,"Deck %d of 4" % (v.path.size()+1),Rect2(24,14,365,48),31,Astral.GOLD,false,true)
	words(left,"Rank %d    /    %s" % [v.rank,Wake.CHARTERS[v.rule][0]],Rect2(26,64,365,40),22,Astral.MINT)
	for i in crew.size():
		var unit: Dictionary = crew[i]
		var y := 121+i*49
		art(left,Astral.region(Hero.ART[unit.id],Hero.FACES[unit.id]),Rect2(23,y,46,46))
		words(left,"%s   ·   Lv %d" % [unit.name,unit.level],Rect2(76,y,179,46),19,Company.tint(unit.id))
		words(left,"%d / %d" % [unit.hp,unit.max_hp],Rect2(251,y,138,46),20,HINT if unit.hp>0 else ROSE,true)
	if crew.is_empty():
		words(left,"Two tickets allows at most two fighters. Use Bench at Camp.",Rect2(20,264,365,112),18,ROSE,true)
	var boosts := PackedStringArray()
	if "keel" in v.path: boosts.append("+5 ATK")
	if "vault" in v.path: boosts.append("+12 barrier")
	words(left,"    /    ".join(boosts) if not boosts.is_empty() else "Camp to change your party",Rect2(14,372,382,47),19,HINT,true)
	button(left,"abandon","Confirm retreat" if pending else "Retreat",Rect2(24,429,361,56),retreat,ROSE)
	var choices := Wake.destinations(s)
	for i in choices.size():
		var id: String = choices[i]
		var enemy := Wake.enemy(s,id)
		var box := frame(surface,Rect2(450,1+i*261,808,247 if choices.size()==2 else 508))
		var h := int(box.size.y)
		var y := (h-247)/2
		art(box,captain(enemy.name),Rect2(8,9,180,h-18))
		words(box,Wake.PORTS[id][0],Rect2(190,14+y,590,45),26,Astral.GOLD,false,true)
		words(box,"%s    ·    %d HP    /    %d ATK    /    Pulse every %d rounds" % [enemy.name,enemy.hp,enemy.attack,enemy.period],Rect2(191,59+y,597,35),19,HINT)
		words(box,Wake.PORTS[id][2],Rect2(191,93+y,582,67),20)
		button(box,id,"Fight    →",Rect2(190,174+y,590,54),encounter.emit.bind(id),Astral.MINT).disabled = not viable
	if viable: selected = choices[0]
	ticker.text = "The route saves at every landing. Guard when the red pulse appears."
	if not viable: ticker.text = "Return to Camp and deploy a living fighter who can board under these rules."
	if pending: ticker.text = "Retreat ends this voyage. You keep all rewards earned so far. Press again to leave."

func retreat() -> void:
	notice = ""
	if pending:
		if not data.commit_change(Wake.abandon,[]): notice = "Could not save. Your voyage is still active."
		pending = false
	else: pending = true
	rebuild("abandon")

func landed(report: Dictionary, boss_win: bool) -> void:
	pending = false
	notice = report.get("message","Could not save this result. Your last landing is intact.")
	if boss_win and report.has("message"):
		entry = data.state.wake.passengers.size()
		rank = mini(Wake.MAX_RANK,data.state.wake.best+1)
		if data.state.wake.wins<=13: tab = 1
	rebuild()

func draw_log() -> void:
	var w: Dictionary = data.state.wake
	var count: int = w.passengers.size()
	var left := frame(surface,Rect2(22,1,418,508))
	words(left,"Manifest",Rect2(22,12,369,49),30,Astral.GOLD,false,true)
	words(left,"%d of 13 returned to Emberfall" % count,Rect2(23,63,373,40),20,Astral.MINT)
	for i in Wake.PASSENGERS.size():
		words(left,"%02d     %s" % [i+1,Wake.PASSENGERS[i] if i<count else "—"],Rect2(24+185*(i/7),115+(i%7)*46,174,44),20,Astral.GOLD if entry==i+1 else HINT)
	words(left,"14     Taren" if count==13 else "14     ? ? ?",Rect2(209,391,174,44),20,ROSE)
	words(left,"One name per victory, at any rank.",Rect2(21,448,391,41),18,HINT)
	var book := frame(surface,Rect2(459,1,799,508))
	var title := "The ticket" if entry==0 else "%02d   /   %s" % [entry,Wake.PASSENGERS[entry-1]]
	words(book,title,Rect2(28,16,441,57),30,Astral.GOLD,false,true)
	button(book,"prev","‹",Rect2(538,18,64,53),scroll_log.bind(-1)).disabled = entry==0
	words(book,"%d / %d" % [entry+1,count+1],Rect2(603,18,103,53),18,HINT,true)
	button(book,"next","›",Rect2(707,18,64,53),scroll_log.bind(1)).disabled = entry>=count
	var ending: bool = entry==13 and w.vow!=-1
	var passage: String = ENDS[w.vow] if ending else Wake.LOG[entry]
	words(book,passage,Rect2(32,89,729,390 if ending else 236),23 if ending else 26)
	if entry==13 and w.vow==-1:
		words(book,"Choose once. Taren has agreed to either life.",Rect2(30,312,733,41),20,ROSE)
		button(book,"home","Bring him home\n+12 starting barrier",Rect2(27,369,358,101),choose.bind(0),Astral.MINT)
		button(book,"captain","Make him captain\n+5 shards per admiral",Rect2(399,369,371,101),choose.bind(1),Astral.GOLD)
	elif not ending:
		button(book,"back","To the ferry    →",Rect2(32,392,729,68),show_tab.bind(0))
		selected = "back"
	ticker.text = "The logbook keeps each recovered story. Use the arrows to revisit earlier crossings."

func scroll_log(step: int) -> void:
	entry = clampi(entry+step,0,data.state.wake.passengers.size())
	notice = ""
	rebuild("prev" if step<0 else "next")

func choose(verdict: int) -> void:
	notice = "The pier goes quiet." if data.commit_change(Wake.choose,[verdict]) else "Could not record this choice."
	rebuild()

func draw_badges() -> void:
	var s := data.state
	var count := Wake.BADGES.size()
	var pages := ceili(count/8.0)
	var bar := frame(surface,Rect2(22,1,1236,71))
	words(bar,"Achievements",Rect2(22,5,391,61),26,Astral.GOLD,false,true)
	words(bar,"%d / %d claimed     ·     %d ready" % [s.wake.claimed.size(),count,Wake.ready(s)],Rect2(380,5,555,61),21,Astral.MINT,true)
	button(bar,"prev","‹",Rect2(983,10,60,51),flip.bind(-1)).disabled = page==0
	words(bar,"%d / %d" % [page+1,pages],Rect2(1047,11,107,50),19,HINT,true)
	button(bar,"next","›",Rect2(1158,10,60,51),flip.bind(1)).disabled = page==pages-1
	for i in 8:
		if page*8+i>=count: break
		var key: String = Wake.BADGES.keys()[page*8+i]
		var badge: Array = Wake.BADGES[key]
		var claimed: bool = key in s.wake.claimed
		var ready := not claimed and Wake.earned(s,key)
		var edge := Astral.GOLD if ready else (Astral.MINT if claimed else Color("#7084a0"))
		var box := frame(surface,Rect2(22+(i%2)*625,86+(i/2)*108,611,97),Color("#0b172af5"),edge)
		words(box,badge[0],Rect2(21,6,406,37),22,edge)
		words(box,badge[1],Rect2(21,42,426,48),18,HINT)
		var label := "Claimed" if claimed else ("Claim" if ready else "Locked")
		var b := button(box,key,label+"   ◆ %d" % badge[2],Rect2(450,18,146,60),claim.bind(key),edge,18)
		b.disabled = not ready
		if ready and selected=="": selected = key
	ticker.text = "Claim each reward once. Use shards at the forge or find more in the Hollow Choir and aboard the Night Ferry."

func flip(step: int) -> void:
	page = clampi(page+step,0,(Wake.BADGES.size()-1)/8)
	notice = ""
	rebuild()

func claim(key: String) -> void:
	if data.commit_change(Wake.claim,[key]):
		notice = "%s    /    +%d shards" % [Wake.BADGES[key][0],Wake.BADGES[key][2]]
		Astral.Score.fx("award")
	else: notice = "Could not claim. Check the achievement and your save."
	rebuild()

func draw_forge() -> void:
	var s := data.state
	var left := frame(surface,Rect2(22,1,430,507))
	var worn := Gear.loadout(s,hero)
	button(left,"prev","‹",Rect2(19,17,59,54),switch_hero.bind(-1))
	button(left,"next","›",Rect2(353,17,59,54),switch_hero.bind(1))
	words(left,Company.HEROES[hero].name,Rect2(81,13,269,55),27,Company.tint(hero),true,true)
	words(left,Wake.progress_line(s,hero),Rect2(21,78,390,40),21,Astral.GOLD,true)
	for i in Gear.TEMPER.size():
		var key: String = Gear.SLOTS[i]
		button(left,key,Gear.LABELS[i],Rect2(20+i%2*201,140+i/2*84,189,70),select_slot.bind(i),Astral.GOLD if slot==i else Astral.MINT)
	words(left,"Equip items in the Armory first.\nUpgrades stay with each item.",Rect2(18,401,395,78),20,HINT,true)
	var main := frame(surface,Rect2(470,1,788,507))
	var slot_key: String = Gear.SLOTS[slot]
	var item: String = worn.get(slot_key,"")
	words(main,"Temper equipment",Rect2(27,12,731,65),30,Astral.GOLD,false,true)
	art(main,Art.glyph(slot_key,item),Rect2(20,90,238,292)).modulate.a = 0.32 if item=="" else 1.0
	if item=="":
		words(main,"Empty slot\n\nChoose another piece or return to Camp and open Gear.",Rect2(271,116,475,218),23,HINT)
		selected = slot_key
	else:
		var fee := Wake.cost(s,item)
		var step := Gear.rank(s,item)
		var maxed := step==Wake.MAX_FORGE
		var spec: Dictionary = Gear.library()[item]
		words(main,Gear.display(s,item),Rect2(259,83,504,58),27,Color(Gear.COLORS[spec.tier]))
		words(main,"%s   ·   %s    /    +%d of %d" % [Gear.RARITY[spec.tier],spec.type.capitalize(),step,Wake.MAX_FORGE],Rect2(259,146,508,43),20,HINT)
		words(main,Gear.summary(Gear.attributes(s,item)),Rect2(259,190,495,109),20)
		var delta := "Fully tempered" if maxed else "Next upgrade    /    "+Gear.summary(Gear.temper_bonus(item,1))
		words(main,delta,Rect2(259,308,495,60),22,Astral.MINT)
		var title := "Maximum level" if maxed else "Temper     ◆ %d shards" % fee
		var b := button(main,"temper",title,Rect2(30,411,729,66),temper.bind(item),Astral.GOLD,23)
		b.disabled = maxed or fee>s.wake.shards
		selected = slot_key if b.disabled else "temper"
	ticker.text = "Temper up to +20. Sockets, set bonuses and rolled modifiers stay intact."

func switch_hero(step: int) -> void:
	var party: Array = data.state.party
	hero = party[posmod(party.find(hero)+step,party.size())]
	notice = ""
	rebuild("prev" if step<0 else "next")

func select_slot(index: int) -> void:
	slot = index
	notice = ""
	rebuild(Gear.SLOTS[slot])

func temper(key: String) -> void:
	if data.commit_change(Wake.temper,[key]):
		Astral.Score.fx("award")
		notice = Gear.display(data.state,key)+"    /    "+Gear.summary(Gear.attributes(data.state,key))
	else: notice = "Could not temper this item. Check the balance and your save."
	rebuild("temper")

func _process(delta: float) -> void:
	if not hover or not is_visible_in_tree() or Astral.reduced_motion: return
	phase += delta
	hover.position.y = 1+sin(phase*1.75)*5
