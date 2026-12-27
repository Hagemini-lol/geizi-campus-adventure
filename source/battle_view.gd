extends Control


const Encounter=preload("res://card_encounter.gd")
var game: Node2D
var enemy: Dictionary={}
var monster: Dictionary={}
var zone: String
var result:=""
var busy:=false
var history: Array[String]=[]
var npc_target: Dictionary={}
var lethal_npc:=false
var hostile_npc:=false
var session: String
var pid:=-1
var poll:=0.0
var verify:=""

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func start(record: Dictionary,key: String) -> bool:
	if visible or game.transition_busy:return false
	var host: String=game.package_root.path_join("卡牌战斗/host/Table.exe")
	if not game.package_root.begins_with("res://") and not FileAccess.file_exists(host):
		game.show_notice("未找到卡牌战斗组件")
		return false
	monster=record["monster"];zone=key
	npc_target=record.get("npc_target",{}).duplicate();lethal_npc=record.get("lethal",false)
	hostile_npc=record.get("hostile",false)
	if npc_target.is_empty():game.record_game_event("monster_seen/"+str(monster["id"]))
	enemy=game.combat_rules.monster_stats(monster["id"],int(monster["level"]))
	enemy["hp_current"]=monster["hp"]
	if str(enemy["id"]).begins_with("gou_ga"):
		monster["relationship_relief"]=monster.get("relationship_relief",game.relationships.final_relief())
		if not game.relationships.alive("gou_ga"):enemy["name"]="勾尬的门底残响"
	result="";history.clear();busy=true
	game.pending_npc_talk="";game.pending_monster="";game.player.path.clear();game.player.velocity=Vector2.ZERO
	game.gameplay_hud.hide();show();game.refresh_player_freeze();game.update_time_display()
	# Let the story finish applying its initial phase HP before taking the snapshot.
	_launch.call_deferred(host)
	return true

func _launch(host: String) -> void:
	if game.package_root.begins_with("res://"):
		var mobile:=preload("res://pocket_table.gd").new()
		add_child(mobile)
		mobile.start(self,Encounter.context(game,enemy,monster))
		return
	session=OS.get_cache_dir().path_join("geizi-table-%s-%s"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(session)!=OK:
		_abort("无法创建战斗临时目录")
		return
	var data:=Encounter.context(game,enemy,monster)
	if not game.interior_state.is_empty():
		data.location.room=game.campus_view.layout
	data.enemy.model=npc_target.get("character",enemy.id)
	if data.enemy.model in ["fei_yan","lao_ao"] and FileAccess.file_exists(game.package_root.path_join("model/local/"+data.enemy.model+".rig")):data.localRig=true
	if not verify.is_empty():data["verify"]=verify
	var file:=FileAccess.open(session.path_join("context.json"),FileAccess.WRITE)
	if file==null:
		_abort("无法保存战斗快照")
		return
	file.store_string(JSON.stringify(data));file.close()
	var handle:=DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	pid=OS.create_process(host,[session,str(handle)])
	if pid<0:_abort("无法启动卡牌战斗组件")

func _process(delta: float) -> void:
	if not visible or pid<0:return
	poll+=delta
	if poll<0.12:return
	poll=0
	if OS.is_process_running(pid):return
	pid=-1
	var path:=session.path_join("result.json")
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not data is Dictionary or data.get("outcome","") not in ["victory","defeat","surrender","draw"] or str(data.get("id",""))!=str(monster["uid"]):
		_abort("战斗中断，未结算。")
		return
	var hero: Dictionary=game.combat_rules.hero
	hero["hp_current"]=Encounter.restore_hp(data["player"],hero["hp"],hero["hp_current"])
	monster["hp"]=Encounter.restore_hp(data["enemy"],enemy["hp"],enemy["hp_current"])
	enemy["hp_current"]=monster["hp"]
	finish({"victory":"victory","defeat":"defeat","draw":"defeat","surrender":"escape"}[data["outcome"]])

func _abort(reason: String) -> void:
	busy=false
	result="escape"
	close()
	game.show_notice(reason)

func _exit_tree() -> void:
	if pid>0 and OS.is_process_running(pid):OS.kill(pid)

func _cleanup() -> void:
	if session.is_empty() or not verify.is_empty():return
	for part in ["floor.jpg","context.json","result.json","result.json.tmp","error.txt"]:
		var path:=session.path_join(part)
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(session)
	session=""

func append_log(value: String) -> void:
	history.append(value)


func finish(outcome: String) -> void:
	if not result.is_empty():return
	game.sounds.play("victory" if outcome=="victory" else "defeat" if outcome=="defeat" else "escape")
	busy=false;result=outcome
	if outcome=="victory" and not npc_target.is_empty():
		if lethal_npc:
			game.relationships.kill(npc_target)
			append_log(str(npc_target["name"])+"死亡。幸存队友好感大幅下降；死亡已写入当前冒险状态。")
		else:
			if not hostile_npc:game.relationships.once(game.relationships.identity(npc_target),"duel",1)
			game.relationships.social.remember(game.relationships.identity(npc_target),"spared")
			append_log(str(npc_target["name"])+"："+game.relationships.social.say(npc_target,"defeat")+"\n"+("拦截被击退。没有角色死亡，也不获得好感、经验或物资。" if hostile_npc else "切磋结束，双方收手。没有角色死亡。"))
	elif outcome=="victory":
		game.record_game_event("monsters_defeated")
		game.record_game_event("monster_defeated/"+str(enemy["id"]))
		var rarity: String=game.combat_rules.data["monsters"][enemy["id"]].get("rarity","normal")
		var loot: Dictionary=game.economy.award_loot(rarity)
		for id: String in loot:
			append_log("获得物资：%s ×%d" % [game.economy.catalog[id]["name"],loot[id]])
			game.record_game_event("item_received/"+id,int(loot[id]))
		game.monster_world.remove(zone,str(monster["uid"]))
		var awarded: Dictionary=game.combat_rules.grant_kill_experience(int(enemy["hp"]))
		if game.campaign!=null and game.campaign.active():game.campaign.change_san(0)
		append_log("胜利！获得 %d 经验。%s" % [awarded["gained"],"升至 %d 级！" % [awarded["level"]] if int(awarded["levels"])>0 else ""])
	elif outcome=="defeat":append_log((str(npc_target["name"])+"："+game.relationships.social.say(npc_target,"victory")+"\n" if not npc_target.is_empty() else "")+"战斗失败。结束后恢复状态。")
	else:append_log((str(npc_target["name"])+"："+game.relationships.social.say(npc_target,"escape")+"\n" if not npc_target.is_empty() else "")+"已撤离。保留剩余血量。")
	close()

func close() -> void:
	if result.is_empty() or busy:return
	var outcome:=result
	var story_battle: bool=game.campaign!=null and game.campaign.is_story_battle()
	var remaining: Dictionary=monster.duplicate(true)
	var npc_encounter: bool=not npc_target.is_empty()
	var npc_death: bool=npc_encounter and lethal_npc and outcome=="victory"
	var hostile: bool=hostile_npc
	hide()
	_cleanup()
	monster={};enemy={}
	npc_target={};lethal_npc=false;hostile_npc=false
	if npc_encounter:game.combat_rules.data["monsters"].erase(str(remaining["id"]))
	game.gameplay_hud.show();game.refresh_player_freeze();game.interaction_delay=1.0
	if npc_encounter:
		if hostile:game.relationships.social.reset(45)
		if outcome=="defeat":game.combat_rules.refill_hero()
		game.sync_classroom_period()
		if npc_death:
			game.dialogue_view.begin_script([game.relationships.grievances[-1]])
		elif hostile and outcome=="defeat":game.reset_player()
		return
	game.sync_monsters()
	if game.campaign!=null and game.campaign.active() and game.campaign.san()<=0:game.campaign.present_ending("BE-2")
	elif story_battle:game.campaign.battle_closed(outcome,remaining)
	elif outcome=="defeat":
		game.combat_rules.refill_hero()
		if game.campaign!=null and game.campaign.active():game.campaign.change_san(0)
		game.reset_player()
	else:
		if outcome=="victory" and game.campaign!=null and game.campaign.active():game.campaign.world_victory(remaining.get("id",""))
		if outcome=="victory" and game.monster_world.zone_rule(game.interior_state).get("farming",false):game.advance_world_period()
		game.show_notice("  ".join(history) if not history.is_empty() else "战斗结束")
