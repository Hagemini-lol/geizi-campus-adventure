extends ColorRect
# Offline Android turn planner. Shares the campaign deck and HP conversion.
const Encounter=preload("res://card_encounter.gd")
const NAMES:={"guard":"格挡","slash":"斩击","insight":"窥心","quickThrust":"突刺","charge":"蓄力","sidestep":"闪避","riposte":"反击","feint":"佯攻","windStep":"风步","shadowStep":"影步","holyHeal":"治疗","chainSlash":"连斩","moonBreak":"碎月","flameBlade":"炎刃","corona":"日冕","schoolFire":"火焰","schoolBolt":"雷电","schoolLight":"圣光","schoolFrost":"冰霜","thornNet":"荆棘"}
var table:Control
var hero:Dictionary
var enemy:Dictionary
var hand:Array=[]
var order:Array=[]
var ap:int
var row:HBoxContainer
var info:Label
var turn:=1

func start(owner_table:Control,data:Dictionary)->void:
	table=owner_table
	hero=data.player
	enemy=data.enemy
	color=Color(.025,.052,.086,.78)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var layout:=VBoxContainer.new()
	center.add_child(layout)
	layout.custom_minimum_size.x=1070
	layout.add_theme_constant_override("separation",28)
	info=Label.new()
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_override("font",table.game.ui_font)
	info.add_theme_font_size_override("font_size",32)
	info.modulate=Color("ffebbc")
	layout.add_child(info)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(1070,218)
	layout.add_child(scroll)
	row=HBoxContainer.new()
	scroll.add_child(row)
	var actions:=HBoxContainer.new()
	actions.alignment=BoxContainer.ALIGNMENT_CENTER
	layout.add_child(actions)
	button(actions,"撤离",leave)
	button(actions,"开始行动",resolve)
	button(actions,"整理手牌",sort_hand)
	ap=hero.ap
	draw_cards(hero.get("opening",6))
	refresh()

func button(parent:Control,title:String,fn:Callable)->Button:
	var b:=Button.new()
	parent.add_child(b)
	b.text=title
	b.custom_minimum_size=Vector2(170,78)
	b.add_theme_font_override("font",table.game.ui_font)
	b.add_theme_font_size_override("font_size",25)
	b.pressed.connect(fn)
	return b

func refresh()->void:
	info.text="%s    %d / %d HP       ·       第 %d 回合\n\n我方    %d / %d HP       %d AP"%[enemy.name,enemy.hp,enemy.maxHp,turn,hero.hp,hero.maxHp,ap-order.size()]
	for b in row.get_children():
		row.remove_child(b)
		b.queue_free()
	for i in range(hand.size()):
		var rank:=order.find(i)
		var b:=button(row,NAMES[hand[i]]+("\n\n◆ %d"%(rank+1) if rank>=0 else ""),choose.bind(i))
		b.custom_minimum_size.y=195
		b.modulate=Color("f7c37b") if rank>=0 else Color("cce5ec")

func draw_cards(n:int)->void:
	for i in range(mini(n,hero.deck.size())):hand.append(hero.deck.pop_at(randi()%hero.deck.size()))

func sort_hand()->void:
	if order.is_empty():
		hand.sort()
		refresh()

func choose(i:int)->void:
	if order.has(i):order.erase(i)
	elif order.size()<ap:order.append(i)
	refresh()

func play(side:Dictionary,other:Dictionary,cards:Array)->void:
	for card:String in cards:
		match card:
			"guard","riposte":side.block+=1
			"sidestep","windStep","shadowStep":side.evade+=.32
			"charge":side.power+=.65
			"insight":side.bonus+=1
			"holyHeal","schoolLight":side.hp=mini(side.maxHp,side.hp+roundi(side.maxHp*.24))
	for card:String in cards:
		if card in ["guard","riposte","sidestep","windStep","shadowStep","charge","insight","holyHeal","schoolLight"]:continue
		if randf()<minf(other.evade,.8):continue
		var magic:=card.begins_with("school") or card in ["flameBlade","corona","thornNet"]
		var resist:int=other.magicResist if magic else other.defense
		var factor:float={"quickThrust":1.12,"moonBreak":1.8,"chainSlash":1.54,"corona":2.,"feint":.9}.get(card,1.35 if magic else 1.)
		var amount:float=side.attack*side.power*factor*(1.-clampf((resist-side.penetration)*.01,0.,.85))
		if other.block>0:
			other.block-=1
			amount*=.23
			if "riposte" in other.cards:side.hp=maxi(0,side.hp-roundi(other.attack*.55))
		other.hp=maxi(0,other.hp-maxi(1,roundi(amount)))
		side.power=1.

func resolve()->void:
	if order.is_empty():return
	for side:Dictionary in [hero,enemy]:
		side.merge({"cards":[],"block":0,"evade":0.,"power":side.get("power",1.),"bonus":0},true)
	for i:int in order:hero.cards.append(hand[i])
	order.sort()
	order.reverse()
	for i:int in order:hero.deck.append(hand.pop_at(i))
	order.clear()
	enemy.deck.shuffle()
	enemy.cards=enemy.deck.slice(0,enemy.ap)
	# Prepare both sides' reactions before resolving attacks.
	for side:Dictionary in [hero,enemy]:
		var support:=actions_of(side,true)
		play(side,enemy if side==hero else hero,support)
	for side:Dictionary in ([hero,enemy] if hero.level>=enemy.level else [enemy,hero]):
		if side.hp>0:play(side,enemy if side==hero else hero,actions_of(side,false))
	if hero.hp<=0 or enemy.hp<=0:
		done("defeat" if hero.hp<=0 else "victory")
		return
	turn+=1
	ap=hero.ap+hero.bonus
	draw_cards(hero.get("draw",3))
	refresh()

func actions_of(side:Dictionary,reaction:bool)->Array:
	var support:=["guard","riposte","sidestep","windStep","shadowStep","charge","insight","holyHeal","schoolLight"]
	return side.cards.filter(func(c:String)->bool:return support.has(c)==reaction)

func leave()->void:done("escape")

func done(outcome:String)->void:
	var stats:Dictionary=table.game.combat_rules.hero
	stats.hp_current=Encounter.restore_hp(hero,stats.hp,stats.hp_current)
	table.monster.hp=Encounter.restore_hp(enemy,table.enemy.hp,table.enemy.hp_current)
	table.enemy.hp_current=table.monster.hp
	queue_free()
	table.finish(outcome)
