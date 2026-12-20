extends Node3D

const Museum = preload("res://scripts/museum.gd")
const Actor = preload("res://scripts/actor.gd")
const Hud = preload("res://scripts/hud.gd")
const ROOMS = ["Müze holü","Servis koridoru","Gözlem odası"]
# Position, reach, interaction, objective. Heights are the marker positions.
const ITEMS = {
	"card":[Museum.CARD,2.55,"Kartı incele","Dr. Suna’nın düşürdüğü kartı incele."],
	"service":[Vector3(9.15,1.5,-4.25),2.3,"Kartı okut","Kartı personel kapısında dene."],
	"out":[Vector3(-9.15,1.5,-4.25),2.3,"Müzeden çık","Kartı danışmaya bırak ve müzeden çık."],
	"back":[Vector3(Museum.DOOR_X,1.5,-4.25),2.3,"Hole dön","Nöbetçiye görünmeden hole dön."],
	"lab":[Vector3(8.62,1.5,-4.25),2.3,"LAB 01’e gir","Nöbetçiyi atlat. LAB 01’e gir."],
	"archive":[Vector3(-4.77,1.5,-4.25),1.8,"LAB 02’yi dinle",""],
	"locked":[Vector3(4.5,1.5,-4.25),1.8,"LAB 03’e bak",""],
	"return":[Vector3(Museum.DOOR_X,1.5,-4.25),2.3,"Koridora çık","İz bırakmadan koridora dön."],
	"stool":[Vector3(Museum.STOOL_X,0.88,-1.24),1.95,"Tabureyi cama çek","Tabureyi gözlem camının önüne çek."],
	"blind":[Vector3(Museum.ROPE_X,1.65,-2.38),1.95,"Perdeyi kaldır","Sağdaki ipi çekerek perdeyi kaldır."],
	"glass":[Vector3(Museum.WINDOW_X,1.8,-2.32),2.15,"Tabureye çık","Tabureye çıkıp Deney 07’yi izle."],
	"put":[Vector3(Museum.WINDOW_X,0.88,-1.24),1.95,"Tabureyi geri it","Tabureyi eski yerine it."],
	"lower":[Vector3(Museum.ROPE_X,1.65,-2.38),1.95,"Perdeyi indir","Perdeyi ilk bulduğun seviyeye indir."],
	"file":[Vector3(Museum.DESK_X,1.2,-2.44),2.0,"Dosyayı oku",""],
	"shut":[Vector3(Museum.DESK_X,1.2,-2.44),2.0,"Dosyayı kapat","Masadaki dosyayı kapat."]
}

@onready var player = $Deniz
@onready var museum = $Museum
@onready var sound = $Sound
var ui := Hud.new()
var suna := Actor.new()
var guard := Actor.new()
var echo := Actor.new()
var beam: SpotLight3D
var state := "play"
var has_card := false
var read_date := false
var moved := false
var opened := false
var file := false
var learned := false
var observed := false
var tapped := false
var caught := false
var confessed := false
var escorted := false
var suspicion := 0.0
var direction := -1.0
var spotted := 0
var countdown := -1.0
var scene_time := 0.0
var click_origin := Vector2.ZERO
var dragging := false
var dragged := false
var route: Array[Vector3]=[]
var walk_goal := ""
var next_action := ""

func _ready() -> void:
	add_child(ui)
	add_child(suna)
	suna.configure("suna")
	add_child(echo)
	echo.configure("deniz")
	echo.position=Vector3(1.95,1.58,-3.58)
	echo.hide()
	add_child(guard)
	guard.configure("guard")
	beam=SpotLight3D.new()
	guard.add_child(beam)
	beam.position=Vector3(0.2,1.37,0.36)
	beam.rotation=Vector3(-0.34,PI-0.43,0)
	beam.spot_range=6.2
	beam.spot_angle=32
	beam.light_color=Color("#ffdc8c")
	beam.light_energy=4.4
	var cone:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=0.055
	shape.bottom_radius=1.25
	shape.height=4.35
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color=Color(1,0.74,0.35,0.16)
	shape.material=material
	cone.mesh=shape
	beam.add_child(cone)
	cone.rotation.x=PI/2
	cone.position.z=-2.175
	ui.command.connect(command)
	ui.choice.connect(choose)
	player.step_taken.connect(func(quiet): sound.tone(124.0,0.105,-35 if quiet else -25))
	enter(0)

func enter(room: int, returning:=false) -> void:
	stop_walk()
	museum.load_room(room)
	echo.hide()
	suna.visible=room==0 and not has_card
	suna.position=Vector3(1.6,0,-0.93)
	suna.rotation.y=PI/2
	guard.visible=room==1
	guard.position=Vector3(0,0,2.29)
	direction=1.0 if returning else -1.0
	guard.rotation.y=direction*PI/2
	suspicion=0.0
	scene_time=0
	ui.location.text="GECE 01    /    "+ROOMS[room]
	if room==0 and not has_card:
		player.spawn(Vector3(-2.20,0.01,0.34),-1.31)
	elif room==0:
		player.spawn(Vector3(6.98,0.01,0.05),1.42)
	elif room==1:
		player.spawn(Vector3(7.02*direction,0.01,0.01),direction*PI/2)
		ui.message("İçgüdü   /   C ile eğil. Dolapların arkasında fener seni bulamaz.",5.5)
	else:
		player.spawn(Vector3(-6.95,0.01,0.15),-1.40)
		ui.message("Deniz   /   Cam çok yüksek. Şu tabureyi çeksem…")
	museum.update(0,has_card,moved,opened,file)
	refresh(0)

func goal() -> String:
	match museum.index:
		0: return "out" if observed else ("service" if has_card else "card")
		1: return "back" if observed else "lab"
	if not observed:
		if not moved:return "stool"
		if not opened:return "blind"
		return "glass"
	if file:return "shut"
	if opened:return "lower"
	if moved:return "put"
	return "return"

func distance_to_item(key: String) -> float:
	var delta: Vector3 = player.position-ITEMS[key][0]
	return Vector2(delta.x,delta.z).length()

func nearby() -> String:
	var target := goal()
	if distance_to_item(target)<=ITEMS[target][1]:return target
	var extras := []
	if museum.index==1:
		extras=["archive","locked","lab" if observed else "back"]
	elif museum.index==2:
		extras=["shut" if file else "file","return"]
		if opened:extras.append("lower")
		elif not observed:extras.append("blind")
		if moved:extras.append("put")
		elif not observed:extras.append("stool")
		if not observed:extras.append("glass")
	for key in extras:
		if distance_to_item(key)<=ITEMS[key][1]:return key
	return ""

func refresh(dt: float) -> void:
	var target:=goal()
	var item:=nearby()
	ui.mission.text=ITEMS[target][3]
	ui.sneak.text="C   Doğrul" if player.low else "C   Eğil"
	ui.action.text="E    "+ITEMS[item][2] if item else ("Dur" if player.destination!=null else "Hedefe yürü")
	ui.marker.visible=true
	ui.track(dt,player.camera,ITEMS[target][0],distance_to_item(target))
	if countdown>=0:
		ui.info("Dr. Suna   %02d sn" % ceili(countdown),Hud.DANGER if countdown<10 else Hud.WARM)
	elif museum.index==1 and suspicion>0.05:
		ui.info("Şüphe   %d%%" % int(suspicion*100),Hud.DANGER)
	elif museum.index==1 and player.low and museum.concealed(player.position):
		ui.info("Gizlendin",Hud.MINT)
	elif caught:ui.info("Dr. Suna gördü",Hud.DANGER)
	elif has_card:ui.info("Personel kartı",Hud.MINT)
	else:ui.info("")

func stop_walk() -> void:
	player.destination=null
	route.clear()
	walk_goal=""

func walk_to_goal() -> void:
	stop_walk()
	var key:=goal()
	if nearby()==key:
		interact(key)
		return
	var pos: Vector3=ITEMS[key][0]
	var start: Vector3=player.position
	# Use the clear aisle before approaching the back wall.
	if museum.index==1 and start.z>0.46:
		for gap in [-7.51,-2.86,1.75,6.56]:
			if absf(gap-start.x)<1.93:
				if start.z>1.80:route.append(Vector3(gap,0,2.25))
				route.append(Vector3(gap,0,0))
				break
	if absf(pos.x-start.x)>1.5:
		route.append(Vector3(route.back().x if route.size() else start.x,0,0))
		route.append(Vector3(pos.x,0,0))
	route.append(Vector3(pos.x,0,minf(0.08,pos.z+1.08)))
	player.destination=route.pop_front()
	walk_goal=key

func dialog(key: String, voice: String, heading: String, text: String, choices: Array) -> void:
	stop_walk()
	dragging=false
	state=key
	ui.tell(voice,heading,text,choices)

func resume() -> void:
	state="play"
	ui.close()
	refresh(0)

func interact(item: String) -> void:
	stop_walk()
	sound.tone(515.0,0.12)
	match item:
		"card":
			dialog("take","DENİZ   /   19.42","Düşen kart","Önlüğünden bir şey düştü. Dr. Suna kapıdan geçerken arkasına bile bakmadı. Kartın köşesinde benimkiyle aynı yıldız çıkartması var.",["Merak   /   Kartı çevir. Arkasında ne var?","Tedbir   /   Biri görmeden cebime koy."])
		"service":enter(1)
		"back":enter(0,true)
		"lab":
			if observed:ui.message("Deniz   /   Bir daha riske girmeyeyim. Çıkış solda.")
			else:enter(2)
		"archive":ui.message("LAB 02   /   Kilitli. İçeriden bir kalemin kâğıda sürtünme sesi geliyor.")
		"locked":ui.message("LAB 03   /   Camın arkasında boş bir sandalye. Sırtında benim montum.")
		"stool","put":
			moved=item=="stool"
			sound.tone(116,0.48)
		"blind","lower":
			opened=item=="blind"
			sound.tone(289,0.24)
		"glass":
			if moved and opened:
				state="watch"
				scene_time=0
				player.low=false
				player.spawn(Vector3(Museum.WINDOW_X,0.02,-1.24),0)
				ui.frame.hide()
			else:ui.message("Deniz   /   Tabureyi çekip perdeyi kaldırmam gerek.")
		"file":
			file=true
			learned=true
			dialog("file","DENEY 07   /   SAYFA 4","Kayıt dışı","“Gözlemci camdan ayrıldıktan sonra da yankısı odada kalıyor.” Son satır başka bir kalemle yazılmış. “Deniz’i bu kez içeri alma.”",["Sayfayı bırak."])
		"shut": file=false
		"return":
			if not observed:ui.message("Merak   /   Bu kadar yol geldim. İçeride ne var?")
			elif goal()!="return":ui.message("İçgüdü   /   Odayı bulduğun gibi bırak. "+ITEMS[goal()][3])
			elif escorted:enter(0,true)
			else:enter(1,true)
		"out":finish()
	if observed and not moved and not opened and not file and countdown>=0:
		countdown=-1.0
		ui.message("Deniz   /   Her şey yerli yerinde. Şimdi sessizce çıkabilirim.")
	if state=="play":refresh(0)

func finish() -> void:
	var result:="Kartı danışmaya bıraktım. "
	if confessed:result+="Suna’nın fısıltısı hâlâ kulağımda. “Yarın geldiğinde defterini de getir.”"
	elif caught:result+="Dr. Suna adımı biliyordu. Oysa ona hiç söylemedim."
	elif tapped:result+="Danışma masasının içinden iki tık sesi geldi. Bu kez cevap vermedim."
	else:result+="Camda yansımam bana el salladı. Benim iki elim de cebimdeydi."
	if learned:result+="\nDosyada benden söz ediliyordu. Neden?"
	if read_date:result+="\nKartta yazan tarih yarındı."
	result+="\n\nNöbetçiye yakalanma sayısı   %d" % spotted
	dialog("end","GECE 01   /   SON","Yarın yine burada",result,["Geceyi yeniden oyna."])

func choose(index: int) -> void:
	if not ui.overlay.visible or index<0 or index>=ui.buttons.size():return
	var old:=state
	sound.tone(693.0,0.16)
	resume()
	match old:
		"take":
			has_card=true
			read_date=index==0
			suna.hide()
			if read_date:
				dialog("date","MERAK   /   KARTIN ARKASI","Yarının tarihi","“Deniz, 19.42’de camın önünde ol.” Altındaki tarih yarın. Yazı benim. Baştaki D harfini hep böyle çizerim.",["Personel kapısına git."])
			else:ui.message("Tedbir   /   Kart cebimde. Kapının ışığı hâlâ yeşil.")
		"experiment":
			observed=true
			tapped=index==0
			if tapped:sound.tone(876,0.25)
			dialog("echo","DENEY 07   /   YANKI","İki saniye önce" if tapped else "Benden önce","Daha vuramadan camın öte yanında iki tık duydum. Elimi kaldırdığımda ışık çoktan sönmüştü." if tapped else "Hiç kıpırdamadım. İçerideki gölgem tabureden indi, kapıya gitti ve arkasına baktı.",["Ayak sesleri! Hemen aşağı in."])
		"echo":
			echo.hide()
			player.spawn(Vector3(Museum.WINDOW_X,0.01,-0.1),-1.14)
			countdown=45.0
			ui.message("İçgüdü   /   45 saniye. Perde, tabure… Dokunduğun her şeyi düzelt.",4.0)
		"seen":
			confessed=index==0
			escorted=confessed
			dialog("answer","DR. SUNA   /   GÖZLEM ODASI","Bir sır daha","“Ben de ilk seferinde korkmuştum. Odayı toparla, seni hole kadar götüreyim.”" if confessed else "“Gezinin bittiğini biliyorsun. Senden sonra biri daha gelecek. Her şeyi yerine koy ve çık.”",["Başımı salla."])
		"guard":enter(1,observed)
		"pause":
			if index==1:get_tree().reload_current_scene()
		"end":get_tree().reload_current_scene()
	if state=="play":refresh(0)

func notes() -> String:
	var text:="19.42   /   Herkes otobüse dönmüş olmalı."
	if has_card:text+="\n"+("Yarın için kendime bir not yazmışım." if read_date else "Dr. Suna’nın kartı bende.")
	if learned:text+="\nDosyadaki uyarıda benim adım vardı."
	if observed:text+="\n"+("Cam bana daha vurmadan cevap verdi." if tapped else "Gölgem benden önce hareket etti.")
	if caught:text+="\n"+("Dr. Suna’ya her şeyi anlattım." if confessed else "Kayboldum dedim. İnanmadı.")
	return text+"\n\nŞimdi   /   "+ITEMS[goal()][3]

func command(key: String) -> void:
	if key=="music":
		sound.toggle()
		ui.music.text="M   Kapat" if sound.active else "M   Ses aç"
		return
	if state!="play":
		if state in ["pause","notes"] and key in ["pause","notes"]:resume()
		return
	match key:
		"action":
			if nearby():interact(nearby())
			elif player.destination!=null:stop_walk()
			else:walk_to_goal()
		"target":walk_to_goal()
		"low":player.low=not player.low
		"recenter":player.recenter()
		"notes":dialog("notes","DENİZ   /   GECE 01","Defterim",notes(),["Defteri kapa."])
		"pause":dialog("pause","GECE ZİYARETÇİSİ   /   0.1","Oyun duraklatıldı","WASD veya yön tuşlarıyla yürü. Fareyi sürükleyerek bak. Mesafe işaretine tıklarsan Deniz oraya yürür.\n\nE   Etkileşim     C   Eğil     F   Kamerayı hizala\nN   Notlar          M   Ses     Esc   Duraklat",["Devam et.","Geceye baştan başla."])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.keycode
		if key==KEY_M:command("music")
		elif key==KEY_ESCAPE:command("pause")
		elif key==KEY_N:command("notes")
		elif ui.overlay.visible:
			if key==KEY_1 or key==KEY_2:choose(key-KEY_1)
			elif key==KEY_ENTER or key==KEY_E:choose(0)
		elif state=="play":
			match key:
				KEY_C,KEY_SPACE:command("low")
				KEY_F:command("recenter")
				KEY_E,KEY_ENTER:command("action")
				KEY_A,KEY_D,KEY_W,KEY_S,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:stop_walk()
	if state!="play":return
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				click_origin=event.position
				dragging=true
				dragged=false
			else:
				if dragging and not dragged and event.button_index==MOUSE_BUTTON_LEFT:
					stop_walk()
					player.walk_to_pixel(event.position)
				dragging=false
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			player.zoom=clampf(player.zoom+(-0.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.12),0.76,1.45)
	elif event is InputEventMouseMotion and dragging:
		if not event.button_mask:dragging=false
		elif dragged or event.position.distance_to(click_origin)>4:
			dragged=true
			player.orbit(event.relative)

func patrol(dt: float) -> void:
	if guard.position.x*direction>4.45:direction*=-1.0
	guard.position.x+=direction*dt*1.31
	guard.rotation.y=lerp_angle(guard.rotation.y,direction*PI/2,dt*8.0)
	guard.pose(dt,dt*1.31,false)
	var offset: Vector3=player.position-guard.position
	var forward: float=offset.x*direction
	var lit:=forward>=-0.15 and offset.length()<5.05 and absf(offset.z)<0.5+forward*0.78
	var hidden: bool=player.low and museum.concealed(player.position)
	var noticed: bool=not hidden and (lit or offset.length()<1.05)
	var old:=suspicion
	suspicion=clampf(suspicion+(dt*(0.40 if player.low else 0.87) if noticed else -dt*0.8),0,1)
	if old<0.15 and suspicion>=0.15:sound.tone(196.0,0.65)
	if suspicion>=1.0:
		spotted+=1
		dialog("guard","NÖBETÇİ   /   KORİDOR","“Hey, sen!”","Fener yüzüme çevrildi. Dolapları kendimle nöbetçinin arasında tutup eğilmeliydim. Işık uzaklaşınca aradan geçebilirim.",["Koridoru tekrar dene."])

func catch_up(dt: float) -> void:
	var offset:Vector3=player.position-suna.position
	offset.y=0
	var step:=minf(maxf(0,offset.length()-1.07),3.3*dt)
	suna.position+=offset.normalized()*step
	suna.rotation.y=atan2(offset.x,offset.z)
	if step>0.001:scene_time=0
	suna.pose(dt,step,false,minf(1.0,scene_time*2.3))
	player.actor.rotation.y=lerp_angle(player.actor.rotation.y,suna.rotation.y+PI,dt*4.0)
	player.actor.pose(dt,0,false)
	player.follow()
	if scene_time>0.92:
		dialog("seen","DR. SUNA   /   20.03","“Deniz, dur bakalım.”","Bir el omzuma konuyor. “Buraya nasıl girdiğini sonra konuşuruz. Söyle bakalım. Işık da seni gördü mü?”",["Dürüstlük   /   Ne gördüysem anlat.","Tedbir   /   Kayboldum. Çıkışı arıyordum."])

func _physics_process(dt: float) -> void:
	if ui.overlay.visible:return
	scene_time+=dt
	museum.update(dt,has_card,moved,opened,file)
	if state=="watch":
		var h:=smoothstep(0,0.72,scene_time)
		player.position.y=0.02+h*1.05
		echo.visible=scene_time>0.87
		echo.position.y=1.5+0.08*sin(scene_time*2)
		echo.rotation.y=-0.38
		echo.pose(dt,0,false,smoothstep(0.94,1.63,scene_time))
		player.zoom=1.0-0.22*h
		player.pitch=0.205-0.14*h
		player.actor.pose(dt,0,false,h*0.21)
		player.follow()
		if scene_time>=3.2:
			dialog("experiment","MERAK   /   DENEY 07","Camın öte yanı","Suna ışığa bakıyor. “Gözlemci henüz gelmedi,” diyor. Sonra ışığın içinde turuncu montlu bir çocuk beliriyor. Benim montum.",["Cama iki kez vur.","Kıpırdamadan izle."])
		return
	if state=="caught":
		catch_up(dt)
		return
	if suna.visible and museum.index==0:
		suna.position.x+=dt*1.7
		suna.position.z=-0.93-minf(2.9,maxf(0,suna.position.x-7.88)*2)
		suna.pose(dt,dt*1.7,false)
		if suna.position.x>9.2:suna.hide()
	elif suna.visible:suna.pose(dt,0,false)
	player.move_player(dt)
	if walk_goal:
		if nearby()==walk_goal:
			var delta_goal: Vector3=ITEMS[walk_goal][0]-player.position
			player.actor.rotation.y=atan2(delta_goal.x,delta_goal.z)
			stop_walk()
		elif player.destination==null:
			if route.size():player.destination=route.pop_front()
			else:stop_walk()
	if museum.index==1:patrol(dt)
	if countdown>=0:
		var previous:=ceili(countdown)
		countdown-=dt
		if countdown<=0:
			stop_walk()
			countdown=-1.0
			caught=true
			state="caught"
			scene_time=0
			suna.position=Vector3(Museum.DOOR_X,0,-1.48)
			suna.show()
			if suna.position.distance_to(player.position)<2.2:suna.position.x+=3.8
			player.yaw=-PI/2 if player.position.x<suna.position.x else PI/2
			player.low=false
			player.pitch=0.18
			player.zoom=1.14
			ui.frame.hide()
			sound.tone(130.81,1.1)
			return
		elif countdown<10 and previous!=ceili(countdown):sound.tone(440.0,0.21)
	if state=="play":refresh(dt)
