extends Control
const Glass=preload("res://glass_choice.gd")
const PAGE_SIZE:=5
var campaign:Node2D
var choices:Array
var page:=0
var buttons:Array[Button]=[]
var indicator:=Label.new()
var caption:=Label.new()
var pager:=HBoxContainer.new()
var done:=false

func setup(owner_campaign:Node2D,title:String,options:Array)->void:
	campaign=owner_campaign
	choices=options
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame:=PanelContainer.new()
	frame.set_meta("custom_skin",true)
	frame.add_theme_stylebox_override("panel",preload("res://ivory_ui.gd").frame(Color("101827d5"),Color("ccab71cb"),16))
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	frame.grow_vertical=Control.GROW_DIRECTION_BEGIN
	frame.offset_left=-502
	frame.offset_right=-38
	frame.offset_bottom=-40
	frame.offset_top=-40
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",7)
	frame.add_child(column)
	caption.text=title
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",22)
	caption.add_theme_color_override("font_color",Color("ffdf9e"))
	column.add_child(caption)
	for i in range(mini(PAGE_SIZE,choices.size())):
		var b:=Button.new()
		b.custom_minimum_size.y=49
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		Glass.dress(b)
		column.add_child(b)
		buttons.append(b)
		b.pressed.connect(activate.bind(i))
	column.add_child(pager)
	pager.alignment=BoxContainer.ALIGNMENT_CENTER
	pager.add_theme_constant_override("separation",14)
	pager.visible=choices.size()>PAGE_SIZE
	for sign in [-1,1]:
		var arrow:=Button.new()
		arrow.custom_minimum_size=Vector2(136,38)
		arrow.text="上一页" if sign<0 else "下一页"
		Glass.dress(arrow)
		arrow.pressed.connect(flip.bind(sign))
		pager.add_child(arrow)
		if sign<0:pager.add_child(indicator)
	flip(0)
	frame.modulate.a=0
	create_tween().tween_property(frame,"modulate:a",1.,.24)

func flip(step:int)->void:
	var pages:=ceili(choices.size()/float(PAGE_SIZE))
	page=posmod(page+step,pages)
	indicator.text="%d  /  %d"%[page+1,pages]
	for i in range(buttons.size()):
		var index:=page*PAGE_SIZE+i
		var b:=buttons[i]
		b.visible=index<choices.size()
		if b.visible:
			b.set_meta("campaign_option",choices[index][0])
			b.text=choices[index][1]
		else:b.remove_meta("campaign_option")
	buttons[0].grab_focus()

func activate(i:int)->void:
	if done:return
	var id:=str(choices[page*PAGE_SIZE+i][0])
	campaign.game.play_ui_click()
	if id=="affinity":
		var record:Dictionary=campaign.game.relationships.target
		var bonds:RefCounted=campaign.game.relationships
		caption.text="%s   ·   好感度  %d"%[record.name,bonds.bond(bonds.identity(record))]
		return
	done=true
	campaign.selected.emit(id)

func _input(event:InputEvent)->void:
	if done or not is_visible_in_tree():return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		flip(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT,KEY_PAGEUP:flip(-1)
			KEY_RIGHT,KEY_PAGEDOWN:flip(1)
			KEY_ESCAPE:
				var exits:=choices.filter(func(pair:Array):return pair[0] in ["close","cancel","no"])
				if exits.is_empty():return
				done=true
				campaign.selected.emit(str(exits[0][0]))
			_:return
	else:return
	get_viewport().set_input_as_handled()
