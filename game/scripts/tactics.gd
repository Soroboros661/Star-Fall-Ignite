extends RefCounted
const Techniques = preload("res://scripts/techniques.gd")
## Auto uses the same turn rules as the command buttons. Never spends supplies.
static func choose(fight) -> Array:
	var actor: Dictionary = fight.party[fight.cursor]
	if fight.pulse_due(): return ["Guard",0]
	var focus := int(actor.focus)
	var next := -1
	var count := 0
	for i in fight.enemies.size():
		var enemy: Dictionary = fight.enemies[i]
		if enemy.hp<=0: continue
		if next<0 or enemy.hp<fight.enemies[next].hp: next = i
		count += 1
	if next<0: return ["Attack",0]
	fight.choose_target(next)
	var victim: Dictionary = fight.enemies[next]
	if focus<1 or victim.hp<=actor.attack: return ["Attack",0]
	match actor.get("id",""):
		"luma":
			if focus==2 and (victim.get("echo",0)>0 or victim.hp<=2*actor.attack): return ["Skill",3]
			if fight.party.any(func(ally): return ally.hp>0 and ally.hp<ally.max_hp*0.4 and ally.barrier<8): return ["Skill",2]
			if victim.get("echo",0)>0: return ["Attack",0]
			if count>1: return ["Skill",1]
		"kesh":
			if focus==2 and (Techniques.marked(victim) or count==1): return ["Skill",3]
			if fight.round_number%3==1 and fight.party.any(func(ally): return ally.hp>0 and ally.hp<ally.max_hp*0.3 and ally.barrier<6): return ["Skill",2]
			if count>1: return ["Skill",1]
			if Techniques.marked(victim): return ["Attack",0]
		"pip":
			if victim.get("charge",false): return ["Skill",3] if focus==2 else ["Attack",0]
			if count>1: return ["Skill",1]
			if fight.round_number%2==1 and fight.party.any(func(ally): return ally.hp>0 and ally.hp<ally.max_hp*0.3 and ally.focus==0): return ["Skill",2]
		"rue":
			if focus==2: return ["Skill",3]
			if actor.hp<actor.max_hp*0.55: return ["Skill",0]
			if count>1: return ["Skill",1]
			if fight.round_number%3==1 and fight.party.any(func(ally): return ally.hp>0 and ally.hp<ally.max_hp*0.66): return ["Skill",2]
			if actor.hp==actor.max_hp: return ["Attack",0]
		"branna":
			if actor.hp>actor.max_hp*0.5 and fight.party.any(func(ally): return ally.hp>0 and ally.hp<ally.max_hp*0.25):
				return ["Skill",2]
			if focus==2: return ["Skill",3]
			if count>1: return ["Skill",1]
			if victim.get("burn",0)>0: return ["Attack",0]
		"veyra":
			if focus==2: return ["Skill",3]
			if count>1 and actor.hp<actor.max_hp: return ["Skill",1]
			if victim.get("expose",0)>0: return ["Attack",0]
		"oriel":
			if focus==2 and (count>1 or actor.get("barrier",0)>actor.attack): return ["Skill",3]
			if fight.party.any(func(ally): return ally.hp>0 and ally.hp<ally.max_hp*0.35 and ally.barrier<8) and fight.round_number%3==1:
				return ["Skill",1]
			if actor.get("barrier",0)>=9 or victim.hp<=actor.attack*1.5: return ["Skill",2]
		"liora":
			var fallen := false
			var wounded := 0
			for ally in fight.party:
				if ally.hp==0: fallen = true
				elif ally.hp<=ally.max_hp*0.55: wounded += 1
			if focus==2 and (fallen or wounded>1): return ["Skill",3]
			if fallen: return ["Attack",0]
			if wounded>0 and fight.round_number%2!=0: return ["Skill",2]
			if count>1: return ["Skill",1]
			if victim.get("venom",0)==0: return ["Skill",0]
		"kaia":
			if focus==2 and victim.get("burn",0): return ["Skill",3]
			if count>1: return ["Skill",1]
			if victim.get("burn",0): return ["Attack",0]
		"selene":
			if focus==2: return ["Skill",3]
			if count>1: return ["Skill",1]
			if victim.hp>actor.attack*3 and victim.get("expose",0)==0 and fight.party.size()>1: return ["Skill",2]
		"nysera","traveler":
			if focus==2: return ["Skill",3]
			if count>1: return ["Skill",1]
	return ["Skill",0]
