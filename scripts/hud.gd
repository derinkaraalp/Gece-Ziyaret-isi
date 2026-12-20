extends CanvasLayer

const TITLE = preload("res://assets/fonts/Jersey.ttf")
const BODY = preload("res://assets/fonts/Nunito.ttf")
const INK = Color("#0b1728")
const GLASS = Color("#081524f2")
const LINE = Color("#446378")
const WARM = Color("#ffd278")
const MINT = Color("#79f1d6")
const WHITE = Color("#f4f7f9")
const MUTED = Color("#b7cfdf")
const DANGER = Color("#ff9880")
signal command(action: String)
signal choice(index: int)

var body_font := FontVariation.new()
var frame := Control.new()
var overlay := ColorRect.new()
var location: Label
var mission: Label
var status: Label
var toast: Label
var hint: Label
var action: Button
var marker: Button
var book: Button
var music: Button
var sneak: Button
var menu: Button
var options := VBoxContainer.new()
var popup := PanelContainer.new()
var speaker: Label
var title: Label
var narrative: Label
var remaining := 0.0
var clock := 0.0
var buttons: Array[Button]=[]

func style(bg: Color, border: Color, stroke := 1, radius := 9) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(radius)
	s.border_color=border
	s.set_border_width_all(stroke)
	return s

func font_for(node: Control, size: int, color: Color, display: bool) -> void:
	node.add_theme_font_override("font",TITLE if display else body_font)
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",color)
	node.add_theme_color_override("font_hover_color",WHITE)
	node.add_theme_color_override("font_pressed_color",MINT)

func label(parent: Control, size: int, color: Color, display := false) -> Label:
	var l:=Label.new()
	parent.add_child(l)
	font_for(l,size,color,display)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func button(parent: Control, caption: String, event: Callable, bright := false) -> Button:
	var b:=Button.new()
	parent.add_child(b)
	b.text=caption
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(event)
	b.add_theme_stylebox_override("normal",style(WARM if bright else GLASS,WARM if bright else LINE))
	b.add_theme_stylebox_override("hover",style(Color("#21445a"),WARM))
	b.add_theme_stylebox_override("pressed",style(INK,MINT))
	font_for(b,20,INK if bright else WHITE,false)
	return b

func anchor(n: Control, x: float, y: float, rect: Rect2) -> void:
	n.anchor_left=x
	n.anchor_right=x
	n.anchor_top=y
	n.anchor_bottom=y
	n.offset_left=rect.position.x
	n.offset_right=rect.end.x
	n.offset_top=rect.position.y
	n.offset_bottom=rect.end.y

func _ready() -> void:
	body_font.base_font=BODY
	body_font.variation_opentype={ "weight": 650.0 }
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var card:=Panel.new()
	frame.add_child(card)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	anchor(card,0,0,Rect2(26,24,472,107))
	card.add_theme_stylebox_override("panel",style(GLASS,LINE))
	var stripe:=ColorRect.new()
	card.add_child(stripe)
	stripe.color=MINT
	stripe.position=Vector2(0,16)
	stripe.size=Vector2(4,75)
	location=label(card,31,MINT,true)
	anchor(location,0,0,Rect2(22,9,434,36))
	mission=label(card,21,WHITE)
	anchor(mission,0,0,Rect2(22,41,435,59))
	mission.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	book=button(frame,"N   Notlar",command.emit.bind("notes"))
	anchor(book,1,0,Rect2(-338,24,128,49))
	music=button(frame,"M   Ses aç",command.emit.bind("music"))
	anchor(music,1,0,Rect2(-200,24,122,49))
	menu=button(frame,"II",command.emit.bind("pause"))
	anchor(menu,1,0,Rect2(-68,24,44,49))
	status=label(frame,23,WARM)
	anchor(status,0.5,0,Rect2(-131,24,262,51))
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_stylebox_override("normal",style(GLASS,LINE))
	toast=label(frame,21,WHITE)
	anchor(toast,0.5,1,Rect2(-369,-166,738,66))
	toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	toast.add_theme_stylebox_override("normal",style(GLASS,LINE))
	toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast.hide()
	hint=label(frame,18,MUTED)
	hint.add_theme_stylebox_override("normal",style(GLASS,LINE))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.text="WASD  Yürü      Sürükle / Q R  Bak      F  Hizala      Tekerlek  Zoom"
	anchor(hint,0,1,Rect2(26,-81,628,55))
	sneak=button(frame,"C   Eğil",command.emit.bind("low"))
	anchor(sneak,0,1,Rect2(664,-81,143,55))
	action=button(frame,"",command.emit.bind("action"),true)
	anchor(action,1,1,Rect2(-438,-83,412,59))
	font_for(action,22,INK,false)
	marker=button(frame,"",command.emit.bind("target"))
	marker.add_theme_stylebox_override("normal",style(GLASS,WARM,2,18))
	font_for(marker,19,WARM,false)
	marker.size=Vector2(77,38)
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color=Color("#040c1c86")
	var middle:=CenterContainer.new()
	overlay.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.add_child(popup)
	popup.custom_minimum_size.x=680
	var box:=style(Color("#0b192afc"),LINE,2,15)
	box.set_content_margin_all(32)
	popup.add_theme_stylebox_override("panel",box)
	var layout:=VBoxContainer.new()
	popup.add_child(layout)
	layout.add_theme_constant_override("separation",10)
	speaker=label(layout,18,MINT)
	title=label(layout,49,WARM,true)
	narrative=label(layout,23,WHITE)
	narrative.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	narrative.add_theme_constant_override("line_spacing",3)
	var spacer:=Control.new()
	spacer.custom_minimum_size.y=4
	layout.add_child(spacer)
	layout.add_child(options)
	options.add_theme_constant_override("separation",9)
	overlay.hide()

func tell(who: String, heading: String, body: String, choices: Array) -> void:
	frame.hide()
	overlay.show()
	speaker.text=who
	title.text=heading
	narrative.text=body
	for b in buttons:
		options.remove_child(b)
		b.queue_free()
	buttons.clear()
	for i in choices.size():
		var b:=button(options,"   %d     %s" % [i+1,choices[i]],choice.emit.bind(i),i==0)
		b.custom_minimum_size.y=56
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		buttons.append(b)

func close() -> void:
	overlay.hide()
	frame.show()
	remaining=0
	toast.hide()

func message(words: String, seconds := 3.7) -> void:
	toast.text=words
	toast.show()
	remaining=seconds

func track(dt: float, camera: Camera3D, at: Vector3, distance: float) -> void:
	clock+=dt
	remaining-=dt
	toast.visible=remaining>0
	var p:=camera.unproject_position(at)
	var width:=frame.size.x
	var left:=camera.to_local(at).x<0
	if camera.is_position_behind(at):
		p=Vector2(0 if left else width,frame.size.y*0.50)
	var dx:=clampf(p.x,65,width-65)
	var dy:=clampf(p.y-26,162,frame.size.y-198)
	marker.position=Vector2(dx-38,dy-19+sin(clock*3.3)*3.0)
	var suffix:=" m"
	var prefix:=""
	if p.x<65:prefix="< "
	if p.x>width-65:suffix=" m >"
	marker.text=prefix+str(maxi(1,roundi(distance)))+suffix

func info(words: String, color := WARM) -> void:
	status.visible=not words.is_empty()
	status.text=words
	status.add_theme_color_override("font_color",color)
