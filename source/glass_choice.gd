extends RefCounted

static func ribbon(active:bool,pressed:=false)->StyleBoxTexture:
	var strip:=GradientTexture2D.new()
	strip.width=384
	strip.height=8
	strip.fill_from=Vector2(0,.5)
	strip.fill_to=Vector2(1,.5)
	strip.gradient=Gradient.new()
	strip.gradient.offsets=PackedFloat32Array([0,.11,.48,.89,1])
	var base:=Color("101829ce")
	var edge:=Color("10182920")
	var center:=Color("23334bea")
	if active:
		base=Color("a47a43cd")
		center=Color("81562af0" if pressed else "c69a55ee")
		edge=Color("fedb8c33")
	strip.gradient.colors=PackedColorArray([edge,base,center,base,edge])
	var style:=StyleBoxTexture.new()
	style.texture=strip
	style.set_content_margin_all(5)
	return style

static func dress(button:Button,large:=false)->void:
	button.set_meta("custom_skin",true)
	button.add_theme_font_size_override("font_size",26 if large else 20)
	button.add_theme_color_override("font_color",Color("fff2d8"))
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_focus_color",Color.WHITE)
	button.add_theme_color_override("font_shadow_color",Color("150f09df"))
	button.add_theme_constant_override("shadow_offset_y",2)
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,ribbon(state not in ["normal","disabled"],state=="pressed"))
	button.mouse_entered.connect(func():button.grab_focus())
	button.draw.connect(func():
		var w:=button.size.x
		var h:=button.size.y
		var lit:=button.has_focus() or button.is_hovered()
		var line:=Color("ffdf9d" if lit else "e5c99194")
		for y in [1.0,h-1]:
			button.draw_line(Vector2(w*.07,y),Vector2(w*.93,y),line,1)
		for x in [w*.065,w*.935]:
			var p:=Vector2(x,h*.5)
			button.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5,p+Vector2.RIGHT*3,p+Vector2.DOWN*5,p+Vector2.LEFT*3]),line)
	)
