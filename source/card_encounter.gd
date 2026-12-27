extends RefCounted

# The campus keeps its original growth and save format. Translate to table units
# once at entry, then convert remaining HP by ratio on return.
static func fighter(stats: Dictionary, current: int, player: bool, relief: int = 0) -> Dictionary:
	var level := int(stats["level"])
	var rarity := str(stats.get("rarity","normal"))
	var unit := maxf(100.0,100.0*(level+1))
	var scale_hp := float(stats["hp"])/unit
	var boss := rarity=="boss"
	var base_hp := 136 if player else (218 if boss else (155 if rarity=="elite" else 94))
	var vitality := clampf(scale_hp,0.6,4.0)
	var max_hp := roundi(base_hp*(1.0+0.09*(vitality-1.0)))
	if player:
		max_hp=roundi(136*clampf(float(stats["hp"])/(1000+120*pow(level,1.2)),0.5,3.0))
	var attack := roundi((25 if player else 18)*float(stats.get("attack",unit))/unit)
	attack=roundi(attack*(1.0-clampf(relief/100.0,0,0.5)))
	var data := {
		"name":"赵慕gei" if player else str(stats["name"]),
		"id":"hero" if player else str(stats["id"]),
		"level":level+1, "maxHp":max_hp,
		"hp":clampi(ceili(float(current)*max_hp/maxi(1,int(stats["hp"]))),1,max_hp),
		"attack":clampi(attack,5,120),
		"defense":clampi(int(stats["defense"]),0,120),
		"magicResist":clampi(int(stats["magic_resistance"]),0,120),
		"penetration":clampi(int(stats.get("penetration",0)),0,100),
		"ap":clampi(int(stats.get("initial_ap",3)),1,12) if player else (3 if rarity!="normal" else 2),
		"art":false
	}
	if not player:
		var deck := ["slash","guard","quickThrust","sidestep","charge","slash","feint","guard","windStep","slash","holyHeal","riposte","chainSlash","slash","guard","slash","quickThrust","charge","sidestep","chainSlash"]
		if str(stats["id"]).begins_with("npc/"):
			deck[0]="quickThrust"
			deck[3]="shadowStep"
		elif stats["id"] in ["ink_slime","book_eater","book_eater_queen","gate_entity"]:
			deck[0]="flameBlade"
			deck[8]="thornNet"
		if rarity in ["elite","boss"]:
			deck[2]="moonBreak"
			deck[6]="flameBlade"
		if boss:
			deck.append_array(["shadowStep","moonBreak","corona","guard","chainSlash"])
			data["draw"]=4
		data["deck"]=deck
		data["opening"]=5
	return data

static func restore_hp(side: Dictionary, original_max: int, original_hp: int) -> int:
	var maximum := maxi(1,int(side["maxHp"]))
	var value := clampi(int(side["hp"]),0,maximum)
	if value==ceili(float(original_hp)*maximum/maxi(1,original_max)):return original_hp
	return clampi(roundi(float(value)*original_max/maximum),1,original_max) if value>0 else 0

# The original spell schools unlock action cards. Higher spell tiers add
# advanced techniques without erasing the introductory spells.
static func school_deck(skills:Array) -> Array:
	var learned:Array=[]
	var schools:={"fire":"schoolFire","lightning":"schoolBolt","light":"schoolLight","frost":"schoolFrost"}
	var advanced:Array=[]
	for key:String in schools:
		if key+"_low" in skills:learned.append(schools[key])
		if key+"_medium" in skills:advanced.append("flameBlade")
		if key+"_high" in skills:advanced.append("moonBreak")
		if key+"_super" in skills:advanced.append("corona")
	var deck:Array=["slash","guard","insight"]
	deck.append_array(learned)
	deck.append_array(["quickThrust","charge","sidestep","guard","slash","riposte","feint","slash","guard","quickThrust","charge"])
	deck.append_array(learned)
	deck.append_array(advanced)
	var technique:={"barrier":"guard","steady_guard":"guard","wind_step":"windStep","second_wind":"holyHeal","short_combo":"chainSlash","resonance_break":"moonBreak","focus":"charge","clarity":"insight","brace_guard":"riposte","shoulder_check":"quickThrust","mana_cycle":"schoolLight"}
	for key:String in technique:
		if key in skills:deck.append(technique[key])
	return deck

static func context(game: Node, enemy: Dictionary, monster: Dictionary) -> Dictionary:
	var hero: Dictionary=game.combat_rules.hero
	var player:=fighter(hero,int(hero["hp_current"]),true)
	var opponent:=fighter(enemy,int(enemy["hp_current"]),false,int(monster.get("relationship_relief",0)))
	var equipment: Array=[]
	for key: String in hero["equipment"].values():
		var item: Dictionary=game.combat_rules.data.get("equipment",{}).get(key,{})
		if not item.is_empty():equipment.append(str(item.get("name",key)))
	player["equipment"]=equipment
	player.deck=school_deck(hero.skills)
	if monster.has("campaign"):
		var support:String=game.campaign.support_id
		if game.campaign.support_available(support):
			player.ap+=1
			player.draw=4
			player.opening=8
			player.equipment.append("协同 · "+str(game.npc_catalog.characters[support].display_name))
			if support=="lao_shuo":opponent.attack=maxi(1,roundi(opponent.attack*.8))
			elif support=="fei_yan":player.attack=roundi(player.attack*1.2)
		var barrier:float=game.campaign.battle_reduction(enemy.id)
		opponent.attack=maxi(1,roundi(opponent.attack*(1.0-barrier)))
	return {"id":str(monster["uid"]),"location":{"id":"campus","art":false, "x":game.player.position.x/24.0, "z":game.player.position.y/24.0},"player":player,"enemy":opponent}
