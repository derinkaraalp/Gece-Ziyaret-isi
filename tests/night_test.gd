extends SceneTree
# godot --headless --fixed-fps 60 --script res://tests/night_test.gd
var game
var failed:=false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> bool:
	if not ok:
		failed=true
		printerr("FAIL  ",description,"  state=",game.state,"  at=",game.player.position,"  goal=",game.goal())
		quit(1)
	else: print("PASS  ",description)
	return ok

func walk(key: String) -> bool:
	if not check(game.goal()==key,"Next objective "+key):return false
	if game.nearby()!=key:
		game.command("target")
		for tick in 1100:
			await physics_frame
			if game.state!="play" or game.walk_goal=="":break
	if not check(game.nearby()==key and game.state=="play","Reached "+key):return false
	game.command("action")
	return true

func run() -> void:
	game=load("res://scenes/night.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	if not await walk("card"):return
	game.choose(0)
	game.choose(0)
	if not check(game.has_card and game.read_date,"Read tomorrow's date"):return
	if not await walk("service"):return
	game.player.position=Vector3(-1.75,0,2.29)
	for t in 105:
		await physics_frame
	if not check(game.state=="guard" and game.spotted==1,"Guard spots player in open"):return
	game.choose(0)
	game.command("low")
	if not await walk("lab"):return
	if not await walk("stool"):return
	if not await walk("blind"):return
	if not await walk("glass"):return
	for t in 210:await physics_frame
	if not check(game.state=="experiment" and game.echo.visible,"Watch echo"):return
	game.choose(1)
	game.choose(0)
	game.command("notes")
	for t in 60:await physics_frame
	if not check(game.countdown==45 and not game.tapped,"Notes pause countdown"):return
	game.command("notes")
	game.interact("file")
	game.choose(0)
	game.interact("return")
	if not check(game.museum.index==2 and game.goal()=="shut","Can't leave with traces"):return
	if not await walk("shut"):return
	if not await walk("lower"):return
	if not await walk("put"):return
	if not check(game.countdown<0 and not game.caught,"Clean room in time"):return
	if not await walk("return"):return
	game.command("low")
	if not await walk("back"):return
	if not await walk("out"):return
	if not check(game.state=="end","Get home"):return
	game.resume()
	game.enter(2)
	game.moved=true
	game.opened=true
	game.interact("glass")
	for t in 210:await physics_frame
	game.choose(0)
	game.choose(0)
	game.countdown=0.05
	for t in 300:await physics_frame
	if not check(game.state=="seen" and game.caught and game.tapped,"Suna arrives when time runs out"):return
	game.choose(0)
	game.choose(0)
	if not await walk("lower"):return
	if not await walk("put"):return
	if not await walk("return"):return
	if not check(game.museum.index==0 and game.escorted,"Confession unlocks escort"):return
	if not await walk("out"):return
	if not check(game.state=="end","Get home with Suna"):return
	quit(1 if failed else 0)
