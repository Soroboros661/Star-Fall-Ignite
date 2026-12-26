extends RefCounted
## Shared resolution for class techniques and equipment. A hit always reports the
## HP actually removed, including lethal hits, so visuals and healing agree.
const Company = preload("res://scripts/company.gd")
const SUPPORT = preload("res://scripts/combat_motion.gd").SUPPORT
const AREA := ["sweep","chain","firestorm","rain","void","leaves","coins","nova"]

static func stat(unit: Dictionary, key: String) -> int:
	return int(unit.get("bonuses",{}).get(key,0))

static func known(user: Dictionary) -> Array:
	return Company.SPELLS.get(user.get("id",str(user.name).to_lower()),Company.SPELLS.traveler)

static func heal(fight, unit: Dictionary, amount: int, revive := false) -> void:
	if unit.hp <= 0 and not revive: return
	var restored := mini(amount,unit.max_hp-unit.hp)
	if restored <= 0: return
	unit.hp += restored
	fight.arena.recover(unit.name,restored)

static func shield(fight, unit: Dictionary, power: int) -> void:
	if unit.hp <= 0: return
	unit.barrier = maxi(unit.get("barrier",0),mini(35,unit.get("barrier",0)+power))
	fight.arena.protect(unit.name,unit.barrier)

static func damage(actor: Dictionary, enemy: Dictionary, kind: String, primary: bool) -> int:
	var power := int(actor.attack)
	match kind:
		"hook": return power+3
		"lance": return power+2
		"orbit","coins": return ceili(power*0.75)
		"foxfire": return power*2+(15 if enemy.get("expose",0)>0 else 0)
		"nova": return power+10+int(actor.get("barrier",0))/2
		"cut": return power+5
		"crash": return power*2+6
		"chain": return power+2 if primary else ceili(power*0.5)
		"flurry": return ceili(power*0.70)
		"firestorm","leaves": return ceili(power*0.75)
		"execute": return power*2+(12 if enemy.get("burn",0)>0 else 0)
		"rain": return power+1
		"expose": return ceili(power*0.5)
		"void": return power+9
		"venom": return maxi(power-1,1)
	return power

static func apply(fight, actor: Dictionary, kind: String, primary: int) -> void:
	var bonus := stat(actor,"mend")
	match kind:
		"bluff":
			actor.guard = true
			for enemy in fight.enemies:
				if enemy.hp>0: enemy.weak = maxi(8,enemy.get("weak",0))
		"dome":
			for unit in fight.party:
				shield(fight,unit,10)
				heal(fight,unit,5+bonus)
		"aegis":
			for unit in fight.party: shield(fight,unit,7)
		"fortify":
			actor.guard = true
			shield(fight,actor,14)
		"charge":
			heal(fight,actor,10+bonus)
			for unit in fight.party:
				if unit == actor or unit.hp <= 0: continue
				unit.focus = mini(2,unit.focus+1)
				fight.arena.bless(unit.name)
		"mend":
			var patient := actor
			for unit in fight.party:
				if unit.hp > 0 and unit.max_hp-unit.hp > patient.max_hp-patient.hp: patient = unit
			heal(fight,patient,22+bonus)
		"spring":
			for unit in fight.party: heal(fight,unit,16+bonus,true)
		_:
			for i in range(fight.enemies.size()):
				var enemy: Dictionary = fight.enemies[i]
				if enemy.hp <= 0 or (i != primary and kind not in AREA): continue
				var amount := damage(actor,enemy,kind,i == primary)
				fight.apply_jab(actor,i,"Skill",amount)
				match kind:
					"hook": enemy.expose = maxi(2,enemy.get("expose",0))
					"coins": heal(fight,actor,4)
					"lance": shield(fight,actor,9)
					"firestorm","burn","foxfire":
						enemy.burn = 2
						enemy.heat = 4 if kind in ["burn","foxfire"] else 3
					"venom": enemy.venom = 3
					"chill","void": enemy.weak = maxi(enemy.get("weak",0),6 if kind == "chill" else 4)
					"expose": enemy.expose = 3
			if kind == "leaves":
				for unit in fight.party: heal(fight,unit,4+bonus)
	fight.sync_health()

static func afflictions(fight, enemy: Dictionary) -> void:
	for kind in ["burn","venom"]:
		if enemy.hp <= 0 or enemy.get(kind,0) <= 0: continue
		enemy[kind] -= 1
		var harm := mini(enemy.hp,enemy.get("heat",4) if kind == "burn" else 4)
		enemy.hp -= harm
		fight.combat_event.emit("Embers" if kind == "burn" else "Poison",kind.capitalize(),enemy.name,harm)

static func incoming(unit: Dictionary, amount: int) -> int:
	amount -= roundi(amount*0.01*mini(60,stat(unit,"armor")))
	var shielded := mini(amount,unit.get("barrier",0))
	unit.barrier = unit.get("barrier",0)-shielded
	var hit := mini(unit.hp,maxi(0,amount-shielded))
	unit.hp -= hit
	return hit

static func condition(unit: Dictionary) -> String:
	if unit.hp <= 0: return ""
	var tags := PackedStringArray()
	for key in ["barrier","burn","venom","weak","expose"]:
		if unit.get(key,0)>0: tags.append(key.capitalize()+" "+str(unit[key]))
	return "  ·  ".join(tags)
