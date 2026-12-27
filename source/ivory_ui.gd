extends Control
# One shared palette for modal windows, the overworld and dynamic story choices.
const GOLD:=Color("d2ae73")
const PAPER:=Color("fff0d1")
const INK:=Color("121722")
const MIST:=Color("93daca")
var game:Node2D
var fonts:FontVariation
var skin:Theme
var centered:=false
var previous:=""
var pressed:StyleBoxFlat
var default_button:StyleBoxFlat
var hover:StyleBoxFlat

static func frame(fill:Color=Color("131925ed"),line:Color=Color("997949"),margin:=12)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=line
	s.set_border_width_all(1)
	s.set_content_margin_all(margin)
	s.set_corner_radius_all(3)
	s.shadow_color=Color(0,0,0,.31)
	s.shadow_size=4
	return s

func install(g:Node2D)->void:
	game=g
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fonts=FontVariation.new()
	fonts.base_font=game.ui_font
	fonts.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.085,1),Vector2.ZERO)
	fonts.variation_embolden=.19
	skin=Theme.new()
	skin.default_font=fonts
	skin.default_font_size=17
	default_button=frame(Color("202837e8"),Color("93754b"),6)
	hover=frame(Color("344454f9"),Color("f8d697"),6)
	pressed=frame(Color("572c30"),Color("e7ba7c"),6)
	game.get_tree().node_added.connect(decorate)
	decorate_all(game)

func decorate_all(node:Node)->void:
	decorate(node)
	for child in node.get_children():decorate_all(child)

func decorate(node:Node)->void:
	if not node is Control or not game.is_ancestor_of(node):return
	if node.has_meta("custom_skin"):return
	if (node is Label or node is Button) and game.dialogue_view.is_ancestor_of(node):
		node.add_theme_font_override("font",game.dialogue_view.song)
		if node is Button:preload("res://glass_choice.gd").dress(node)
		return
	if node is Button or node is Label or node is LineEdit or node is TextEdit:
		node.add_theme_font_override("font",fonts)
	if node is Button and not node is CheckBox and not node is CheckButton:
		node.add_theme_color_override("font_color",PAPER)
		node.add_theme_color_override("font_hover_color",Color("ffe0a3"))
		node.add_theme_color_override("font_pressed_color",PAPER)
		node.add_theme_color_override("font_focus_color",PAPER)
		node.add_theme_color_override("font_disabled_color",Color("a7a19a"))
		for mode in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
			node.add_theme_stylebox_override(mode,hover if mode in ["hover","focus"] else (pressed if mode in ["pressed","hover_pressed"] else default_button))
	elif node is PanelContainer:
		if node.has_meta("custom_skin"):return
		node.add_theme_stylebox_override("panel",frame())
	elif node is Label:
		if not node.has_theme_color_override("font_color"):node.add_theme_color_override("font_color",PAPER)
	elif node is LineEdit or node is TextEdit:
		node.add_theme_stylebox_override("normal",frame(INK,GOLD,5))
		node.add_theme_color_override("font_color",PAPER)
	elif node is ProgressBar:
		node.add_theme_stylebox_override("background",frame(INK,Color("655640"),0))
		node.add_theme_stylebox_override("fill",frame(Color("7fb49a"),Color("bef3d3"),0))
	elif node is RichTextLabel:
		node.add_theme_font_override("normal_font",fonts)
		node.add_theme_color_override("default_color",PAPER)

func _process(_delta:float)->void:
	if game==null:return
	visible=game.game_started and not game.front_end.visible and not game.menu_view.visible and not game.map_view.visible and not game.paused and not game.dialogue_view.visible and not game.battle_view.visible and not game.phone.visible and not game.story_blocked()
	if not visible:return
	var active:bool=game.nearby.get("action")=="npc"
	if active!=centered or previous!=game.interaction_label.text:
		centered=active
		previous=game.interaction_label.text
		queue_redraw()

func gem(p:Vector2,r:float)->void:
	var a:=p+Vector2.UP*r
	var b:=p+Vector2.RIGHT*r*.72
	var c:=p+Vector2.DOWN*r
	var d:=p+Vector2.LEFT*r*.72
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),Color("1e525f"))
	draw_colored_polygon(PackedVector2Array([a,b,p,d]),MIST)
	draw_colored_polygon(PackedVector2Array([a,p,d]),Color("edfff6"))
	draw_polyline(PackedVector2Array([a,b,c,d,a]),GOLD,1.3,true)

func _draw()->void:
	if previous=="":return
	var p:=size*.5 if centered else Vector2(size.x*.5,size.y-96)
	var at:=p+Vector2(-250,6)
	draw_string_outline(fonts,at,previous,HORIZONTAL_ALIGNMENT_CENTER,500,16,3,Color("192334b0"))
	draw_string(fonts,at,previous,HORIZONTAL_ALIGNMENT_CENTER,500,16,Color("fff6e2ed"))

static func ornament(control:Control)->void:
	var w:=control.size.x
	var h:=control.size.y
	control.draw_rect(Rect2(0,0,w,h),Color("111622f5"))
	control.draw_rect(Rect2(6,6,w-12,h-12),Color("96744c"),false,1.)
	for x in [0.,w]:
		for y in [0.,h]:
			var p:=Vector2(x,y)
			var a:=Vector2(1 if x==0 else -1,0)
			var b:=Vector2(0,1 if y==0 else -1)
			control.draw_polyline(PackedVector2Array([p+a*98+b*11,p+a*31+b*11,p+a*11+b*31,p+a*11+b*80]),GOLD,1.3,true)
			control.draw_circle(p+(a+b)*16,4.2,MIST)
			control.draw_line(p+a*10,p+a*w*.45,GOLD,2)
