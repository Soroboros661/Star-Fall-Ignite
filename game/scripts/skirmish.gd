extends RefCounted
## Simulation units are on the flat ground. Only the renderer foreshortens Y.
const Progress = preload("res://scripts/progress.gd")
const DEPTH := 0.63
const STEP := 1.0/60.0
const PACE := 245.0
const REACH := 125.0
const NOVA := 224.0
const COOLDOWNS := {"strike":0.54,"nova":3.8,"dash":1.45,"flask":4.0}
const ORIGIN := Vector2(640,378)
var supplies: Progress
var hero := Vector2(-246,55)
var friend := Vector2(-370,-72)
var face := Vector2.RIGHT
var friend_face := Vector2.RIGHT
var foes: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var drops: Array[Vector2] = []
var cooldown := {"strike":0.0,"nova":0.0,"dash":0.0,"flask":0.0}
var boss := false
var level := 0
var hp := 55
var max_hp := 55
var power := 9
var hp_friend := 45
var target := 0
var age := 0.0
var playing := false
var over := false
var winner := false
var chain := 0
var last_swing := -2.0
var strike_due := -1.0
var strike_dir := Vector2.RIGHT
var dash := 0.0
var dash_dir := Vector2.ZERO
var invulnerable := 0.0
var ally_clock := 0.0
var ally_target := -1
var ally_hit := -1.0
var pulse_clock := 2.7
var pulse_count := 0
var walking := false
var destination := Vector2.ZERO
var chasing := false
var locked := -1
var hits := 0
var evaded := 0
var collected := 0
var pending_strike := 0.0
var remainder := 0.0
signal cue(action: String, pos: Vector2, amount: int, unit: int)

static func project(p: Vector2) -> Vector2:
	return ORIGIN+Vector2(p.x,p.y*DEPTH)

static func ground(p: Vector2) -> Vector2:
	return Vector2(p.x-ORIGIN.x,(p.y-ORIGIN.y)/DEPTH)

static func limit(p: Vector2) -> Vector2:
	var pos := p.clamp(Vector2(-503,-233),Vector2(503,302))
	# Keep the player above the touch controls at both lower corners.
	pos.y = minf(pos.y,302.0-216.0*smoothstep(245,492,absf(pos.x)))
	return pos

func setup(data: Progress, guardian: bool, patrol := false) -> void:
	supplies = data
	boss = guardian
	level = supplies.party_level()-1
	power = 6+supplies.attack_bonus()+level
	max_hp = 55+level*3
	hp = max_hp
	if boss:
		spawn("Relay Guardian",Vector2(245,0),270,10,0.87)
	else:
		var extra := 8*level if patrol else 0
		spawn("Hunter",Vector2(174,51),90+extra,8+extra/12,0.8)
		spawn("Scout",Vector2(350,-85),68+extra,6+extra/12,1.7)

func spawn(title: String, at: Vector2, health: int, damage: int, ready: float) -> void:
	foes.append({"id":title,"pos":at,"hp":health,"max_hp":health,"damage":damage,
		"timer":ready,"face":Vector2.LEFT,"flash":0.0,"wind":0.0,"swing":0.0,"moving":false})

func alive(i: int) -> bool:
	return i >= 0 and i < foes.size() and foes[i].hp > 0

func nearest(at: Vector2) -> int:
	var best := -1
	var score := INF
	for i in foes.size():
		if not alive(i): continue
		var d := at.distance_squared_to(foes[i].pos)
		if d < score:
			score = d
			best = i
	return best

func move_to(at: Vector2) -> void:
	if over: return
	playing = true
	walking = true
	destination = limit(at)
	chasing = false
	locked = -1
	pending_strike = 0

func focus(index: int) -> void:
	if over or not alive(index): return
	playing = true
	walking = false
	chasing = true
	target = index
	locked = index

func command(action: String, direction := Vector2.ZERO) -> bool:
	if over or not cooldown.has(action): return false
	playing = true
	if action == "strike":
		pending_strike = 0.8
		return true
	if cooldown[action] > 0: return false
	match action:
		"flask":
			if hp == max_hp or not supplies.spend_flask(): return false
			var healing := mini(20,max_hp-hp)
			hp += healing
			cue.emit("heal",hero,healing,-1)
		"dash":
			var i := nearest(hero)
			var fallback := -face if i < 0 else hero.direction_to(foes[i].pos)*-1
			dash_dir = direction.normalized() if direction.length() > 0.16 else fallback
			if dash_dir == Vector2.ZERO: dash_dir = Vector2.RIGHT
			if limit(hero+dash_dir*160).distance_to(hero)<60:
				dash_dir = hero.direction_to(Vector2.ZERO)
			dash = 0.19
			invulnerable = 0.32
			walking = false
			chasing = false
			pending_strike = 0.0
			strike_due = -1.0
			cue.emit("dash",hero,0,-1)
		"nova":
			if dash > 0: return false
			cue.emit("nova",hero,0,-1)
			for i in foes.size():
				if alive(i) and hero.distance_to(foes[i].pos) <= NOVA:
					injure(i,power+11)
	cooldown[action] = COOLDOWNS[action]
	check_end()
	return true

func advance(delta: float, steering: Vector2, held: bool) -> void:
	if over: return
	if held or steering.length() > 0.16: playing = true
	if not playing: return
	remainder += clampf(delta,0.0,0.25)
	while remainder+0.00000001 >= STEP and not over:
		remainder -= STEP
		tick(steering,held)

func tick(steering: Vector2, held: bool) -> void:
	age += STEP
	for key in cooldown: cooldown[key] = maxf(0.0,cooldown[key]-STEP)
	invulnerable = maxf(0.0,invulnerable-STEP)
	pending_strike = maxf(0,pending_strike-STEP)
	if not alive(locked):
		locked = -1
		chasing = false
	target = locked if alive(locked) else nearest(hero)
	if target < 0:
		check_end()
		return
	if steering.length() > 0.16:
		walking = false
		chasing = false
		locked = -1
	var attacking := held or chasing or pending_strike > 0
	var enemy: Vector2 = foes[target].pos
	if dash > 0:
		hero = limit(hero+dash_dir*880.0*minf(STEP,dash))
		dash = maxf(0.0,dash-STEP)
	else:
		var move := Vector2.ZERO
		if steering.length() > 0.16:
			move = steering.limit_length()
		elif walking:
			move = hero.direction_to(destination)
			if hero.distance_to(destination)<PACE*STEP: walking = false
		elif attacking and hero.distance_to(enemy) > REACH-20:
			move = hero.direction_to(enemy)
		if not move.is_zero_approx():
			face = move.normalized()
			hero = limit(hero+move*PACE*STEP)
		if attacking and cooldown.strike <= 0 and hero.distance_to(enemy)<=REACH:
			face = hero.direction_to(enemy)
			if face.is_zero_approx(): face = Vector2.RIGHT
			strike_dir = face
			chain = chain%3+1 if age-last_swing < 1.04 else 1
			last_swing = age
			strike_due = age+0.115
			pending_strike = 0
			walking = false
			cooldown.strike = COOLDOWNS.strike
			cue.emit("swing",hero,chain,-1)
		if strike_due >= 0 and age >= strike_due:
			strike_due = -1.0
			cue.emit("slash",hero,chain,-1)
			for i in foes.size():
				if not alive(i): continue
				var relative: Vector2 = foes[i].pos-hero
				if relative.length() <= REACH+18 and (chain == 3 or strike_dir.dot(relative.normalized()) >= 0.1):
					injure(i,power+(5 if chain == 3 else 0))
	step_companion()
	check_end()
	if over: return
	for i in foes.size():
		if alive(i): step_foe(i)
	if boss:
		pulse_clock -= STEP
		if pulse_clock <= 0:
			pulse_count += 1
			telegraph(0,hero,164,1.15,19,"pulse")
			if foes[0].hp <= foes[0].max_hp/2:
				telegraph(0,limit(hero+Vector2(218,0)),117,1.38,11,"pulse")
				telegraph(0,limit(hero-Vector2(218,0)),117,1.38,11,"pulse")
			pulse_clock = 3.8
	for i in range(hazards.size()-1,-1,-1):
		var hit: Dictionary = hazards[i]
		hit.time -= STEP
		if hit.time > 0: continue
		hazards.remove_at(i)
		if not alive(hit.source): continue
		foes[hit.source].swing = 0.27
		cue.emit(hit.kind,hit.pos,0,hit.source)
		if hero.distance_to(hit.pos) <= hit.radius and invulnerable <= 0.0:
			var amount := mini(hp,hit.damage)
			hp -= amount
			cue.emit("hurt",hero,amount,-1)
		else:
			evaded += 1
			cue.emit("evade",hero,0,-1)
		if hp_friend > 0 and friend.distance_to(hit.pos) < hit.radius:
			hp_friend = maxi(0,hp_friend-hit.damage/2)
	for i in range(drops.size()-1,-1,-1):
		if hero.distance_to(drops[i]) <= 100:
			drops.remove_at(i)
			collected += 1
			cue.emit("shard",hero,1,-1)
	check_end()

func step_companion() -> void:
	if hp_friend <= 0: return
	ally_clock -= STEP
	var i := nearest(friend)
	if i < 0: return
	var at: Vector2 = foes[i].pos
	friend_face = friend.direction_to(at)
	if ally_hit >= 0 and age >= ally_hit:
		ally_hit = -1.0
		if alive(ally_target) and friend.distance_to(foes[ally_target].pos) <= 139:
			injure(ally_target,6+level)
	if ally_hit >= 0: return
	if hero.distance_to(friend)>340:
		friend = friend.move_toward(hero,260*STEP)
	elif friend.distance_to(at)>92 and hero.distance_to(at)<330:
		friend = friend.move_toward(at,204*STEP)
	elif friend.distance_to(at)<=104 and ally_clock <= 0:
		ally_target = i
		ally_clock = 1.65
		ally_hit = age+0.21
		cue.emit("ally",friend,0,-2)
	elif friend.distance_to(at)>104:
		friend = friend.move_toward(hero+Vector2(-88,-67),185*STEP)
	if friend.distance_to(hero)<78:
		friend = hero+(hero.direction_to(friend) if hero != friend else Vector2.UP)*78
	friend = limit(friend)

func step_foe(i: int) -> void:
	var foe: Dictionary = foes[i]
	foe.timer -= STEP
	foe.flash = maxf(0.0,foe.flash-STEP)
	foe.wind = maxf(0.0,foe.wind-STEP)
	foe.swing = maxf(0.0,foe.swing-STEP)
	foe.moving = false
	if foe.wind > 0 or foe.swing > 0: return
	var from: Vector2 = foe.pos
	var distance := from.distance_to(hero)
	var dir := from.direction_to(hero)
	if dir == Vector2.ZERO: dir = Vector2.LEFT
	foe.face = dir
	var scout: bool = foe.id == "Scout"
	var reach := 306.0 if scout else (136.0 if boss else 100.0)
	var movement := Vector2.ZERO
	if distance > reach: movement = dir
	elif distance < (160.0 if scout else 76.0): movement = -dir
	if scout and distance < reach: movement += dir.orthogonal()*0.35
	for j in foes.size():
		if i != j and alive(j) and from.distance_to(foes[j].pos)<98:
			movement -= from.direction_to(foes[j].pos)*1.4
	foe.pos = limit(from+movement.limit_length()*STEP*(105 if scout else 124))
	foe.moving = from.distance_to(foe.pos)>0.2
	if distance < 64 and dash <= 0:
		hero = limit(from+dir*64)
	if distance <= reach+4 and foe.timer <= 0 and (not boss or pulse_clock > 0.95):
		var wind := 0.95 if scout else 0.76
		foe.wind = wind
		foe.timer = wind+(1.62 if scout else 1.18)
		telegraph(i,hero,82 if scout else (117 if boss else 91),wind,foe.damage,"bolt" if scout else "claw")

func telegraph(i: int, at: Vector2, radius: float, wind: float, damage: int, kind: String) -> void:
	hazards.append({"source":i,"pos":at,"radius":radius,"time":wind,"duration":wind,"damage":damage,"kind":kind})
	cue.emit("warning",at,damage,i)

func injure(i: int, damage: int) -> void:
	var foe: Dictionary = foes[i]
	var actual := mini(foe.hp,damage)
	foe.hp -= actual
	foe.flash = 0.14
	hits += 1
	cue.emit("hit",foe.pos,actual,i)
	if foe.hp <= 0:
		drops.append(foe.pos)
		hazards = hazards.filter(func(mark): return mark.source != i)
		cue.emit("fall",foe.pos,0,i)

func check_end() -> void:
	if over: return
	if hp <= 0 or nearest(hero) < 0:
		winner = hp > 0
		over = true
		if winner:
			collected += drops.size()
			drops.clear()
		hazards.clear()
		cue.emit("victory" if winner else "defeat",hero,0,-1)
