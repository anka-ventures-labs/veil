extends SceneTree
## Exercise the full introduction on the same timeline as a new campaign.
## The command line entry and title replay both protect every save slot.
var game:Node3D
var passed:=0
var failed:=0
## Of Eli's fall: how far a finger is from an open hand, how far he leaps in the
## picture at the flash, how low any of him gets, how fast, and the names.
var claw:=-INF
var jump:=.0
var held:=Vector3.ZERO
var low:=INF
var quick:=.0
var way:Dictionary={}
var called:Dictionary={}
var early:=-INF
var seen:Dictionary
var heard:Dictionary
var cards:=0
var oldest:=.0
var longest:=.0
var grips:=.0
var turns:=0
var pulse_frames:=0
var pulse_gap:=0.
var driver_gone:=true
var closed:=false
var prompt:=false
var traces:Dictionary
## Every close view that was on the screen, and those whose thing was not in it.
var views:Dictionary
var missed:Dictionary
const Cutaways:=preload("res://game/sets/cutaways.gd")

func _initialize()->void:
	call_deferred("play")


func check(ok:bool,label:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",label)


func choose(label:String) -> bool:
	var sheet:Control=game.ui.page
	for i in sheet.rows.size():
		if sheet.rows[i].label==label:
			sheet.at=i
			sheet.choose()
			return true
	return false


func _takes(c:Node) -> void:
	var rows:Dictionary=c.book
	var perf:Dictionary=game.story.read("performances")
	var opening_text:=""
	for id in ["storm","found","wake"]:
		for s:Dictionary in rows[id].shots:
			check(s.time>1.,"no flash cuts "+s.beat)
			if s.has("voice"):
				check(s.says.size()==1,"speaker "+s.beat)
				var line_text:String=s.says[0][1]
				opening_text+=line_text.to_lower()+"\n"
				var track:Array=perf[s.voice]
				var path:String="res://game/sets/lines/%s.ogg"%str(s.voice)
				if ResourceLoader.exists(path):
					var clip:AudioStream=load(path)
					# The last sound of the banter may hang over the cut by a few pictures.
					check(absf(track[0]-clip.get_length())<.04 and s.lead+track[-1].off<=s.time+.09,"complete recording "+s.voice)
				else:
					check(not FileAccess.file_exists(path),"no synthetic speech file "+s.voice)
					check(track[0]>=1.59 and s.lead+track[0]<=s.time+.005,"readable silent timing "+s.voice)
					check(line_text.length()/float(track[0])<=17.5,"comfortable reading speed "+s.voice)
				check(absf(track[1].size()/60.-track[0])<.04 and range(2,6).all(func(i):return track[i].size()==track[1].size()),"animation tracks "+s.voice)
			if s.has("insert"):check(s.insert.at>.2 and s.insert.at<s.time-.2,"valid insert "+s.beat)
			var parts:=Cutaways.parts(id,s,s.time)
			for i in parts.size():
				# What a cut leaves over is a picture too.
				var long:float=parts[i][1]-parts[i][0]
				check(long>.5 or i>0 and _same(id,s,parts[i-1],parts[i]) or i<parts.size()-1 and _same(id,s,parts[i],parts[i+1]),"no flash inside %s %s"%[s.beat,parts[i]])
			for effect:Array in s.get("sound",[]):
				check(effect[0]<s.time and ResourceLoader.exists("res://game/sets/lines/%s.ogg"%effect[1]),"sound effect "+s.beat)
	for id:String in Cutaways.VIEWS:
		for beat:String in Cutaways.VIEWS[id]:
			var of:Array=rows[id].shots.filter(func(s:Dictionary) -> bool:return s.beat==beat)
			check(of.size()==1,"close view of a shot there is "+beat)
			var till:=0.
			for cut:Array in Cutaways.VIEWS[id][beat].get("cuts",[]):
				var when:=Cutaways.span(id,of[0],cut[0],of[0].time)
				check(when.x>=till-.001 and when.y<=of[0].time+.001 and when.y-when.x>.95,"long enough to be seen %s %s"%[cut[0],when])
				till=when.y
	for banned:String in ["army boots","deserter","kitchen door","on the door","hammer","orange thread","borrow your knife","caught your belt","millet","carabiner","the watch is coming","tell the neighbo","if the guards come"]:
		check(not opening_text.contains(banned),"opening free of old beat: "+banned)
	for required:String in ["key clip","castle","owens? doc? pike? captain dolan?","rice","hemp","light on his wrist","handcart","wife's nephew","two long. one short"]:
		check(opening_text.contains(required),"opening contains new beat: "+required)


func _same(id:String,s:Dictionary,a:Array,b:Array) -> bool:
	return Cutaways.at(id,s,a[0]+.01,s.time).cam==Cutaways.at(id,s,b[0]+.01,s.time).cam


func _sample(c:Node) -> void:
	var a:Node=c._prologue
	var s:Dictionary=c.book[c.id].shots[c._shot]
	var mark:String=c.id+str(c._shot)
	if not seen.has(mark):
		seen[mark]=true
		check(a!=null and a._role==s.beat and c._camera.current,"shooting "+mark)
		check(c._camera.near<.02 and c._camera.far<999.,"lens "+mark)
		if c._shot==0:
			check(c._cast.size()==c.book[c.id].cast.size(),"everyone present "+mark)
			if c.id=="wake":check(c._cast.me.person.outfit=="townsman","borrowed clothes")
		if c._shot>0:check(c._time<.07,"clock reset "+mark)
	if c._time<.11:return
	if not s.get("title",false):
		oldest=maxf(oldest,c._camera.global_position.distance_to(c._look))
		longest=maxf(longest,absf(c._camera.global_basis.z.dot(c._camera.global_position.direction_to(c._look))+1.))
	var part:Dictionary=Cutaways.at(c.id,s,c._time,c._length(s))
	if part.cam.has("on"):
		var to:Vector3=c._camera.to_local(a.thing(part.cam.on))
		var shown:String=c.id+" "+str(part.cam.on)
		views[shown]=true
		if to.z>-.1 or to.length()>1. or Vector2(to.x,to.y).length()>-to.z*tan(deg_to_rad(c._camera.fov*.5)):missed[shown]=to
	var speaker:String=a.speech.speaker()
	if speaker!="" and s.has("voice") and a.speech.now.age>(maxf(.05,a.speech.now.on) if s.get("sentences",false) else .05):
		if not heard.has(s.voice):
			check(speaker==s.says[0][0] and (c.words==s.says[0][1] or s.get("sentences",false) and c.words!="" and s.says[0][1].begins_with(c.words)),"line "+s.voice)
			var voice_path:String="res://game/sets/lines/%s.ogg"%str(s.voice)
			if not ResourceLoader.exists(voice_path) and not FileAccess.file_exists(voice_path):
				check(not a.speech.now.sounding,"silent speech "+s.voice)
			heard[s.voice]=true
		var face:MeshInstance3D=c._cast[speaker].person._v25_face
		if face and face.get_blend_shape_value(2)>.14:traces[speaker]=true
	if c.id in ["storm","wake"] and c._time>.2:
		for x in a.contact.values():grips=maxf(grips,float(x))
		if a.contact.size()==2: turns+=1
	if s.beat=="feel" and c._time>1.52 and a.contact.has("pulse"):
		pulse_gap=maxf(pulse_gap,float(a.contact.pulse))
		pulse_frames+=1
	if s.beat=="vanish" and c._time>2.:prompt=true
	if c.id=="storm" and not a.car.visible:driver_gone=driver_gone and a.contact.is_empty()
	if s.beat=="danny":closed=not a.car.visible
	if a._drop and s.beat in a.FALLEN:_fallen(c,a,s)


## Eli from the flash on: an open hand, one unbroken way down, nothing of him in the
## sand, and each name below the picture only once he has begun to say it.
func _fallen(c:Node,a:Node,s:Dictionary) -> void:
	var p:Node3D=c._cast.me.person
	var bones:Skeleton3D=p._bones
	var here:=func(bone:String)->Vector3:return c._frame.affine_inverse()*(p._world()*bones.get_bone_global_pose(bones.find_bone(bone)).origin)
	if s.beat=="vanish" or s.beat=="drop" and c._time<a._drop.HELD-.02:
		# Each joint is raised a little from the modelled hand, and hardly more than the
		# same joint of the next finger: that is what a claw does not do.
		var fold:Vector3=a.Hands._fold(p,"L")
		for j in 3:
			var last:=INF
			for f in 4:
				var q:=bones.get_bone_pose_rotation(bones.find_bone("L Finger%d"%(f+1))+j)
				var bend:=rad_to_deg(2.*atan2(Vector3(q.x,q.y,q.z).dot(fold),q.w))
				claw=maxf(claw,maxf(bend-15.,[-30.,-18.,-5.][j]-bend))
				if last<INF:claw=maxf(claw,absf(bend-last)-15.)
				last=bend
		var seat:Vector3=here.call("Pelvis")-c._frame.affine_inverse()*c._camera.global_position
		if s.beat=="drop":jump=maxf(jump,(seat-held).length())
		held=seat
	if s.beat=="vanish":return
	for bone:String in ["Pelvis","Spine2","Head","L Forearm","R Forearm","L Hand","R Hand","L Calf","R Calf","L Foot","R Foot"]:
		var at:Vector3=here.call(bone)
		low=minf(low,at.y)
		if way.has(bone):quick=maxf(quick,at.distance_to(way[bone])*60.)
		way[bone]=at
	if s.beat!="danny":return
	for i in a._calls.size():
		var due:float=a._calls[i]-a._drop.when("danny",0.)
		if c.words==["Owens?","Doc?","Pike?","Captain Dolan?"][i]:
			called[i]=true
			early=maxf(early,due-c._time)


func _skip_rest() -> void:
	for i in 80:
		await physics_frame
		if game.page=="scene":
			var before:String=game.cinema.id
			game.cinema.skip()
			check(game.cinema.asks() and game.cinema.id==before,"one Escape keeps "+before)
			game.cinema.skip()
		elif game.page=="tale":game.turn_tale()
		elif game.page=="title":return
	check(false,"returned to title")


func play() -> void:
	if not OS.get_environment("HOME").contains("veil-test") and not OS.get_user_data_dir().contains("veil-test"):
		printerr("Use Check.sh with an isolated profile.")
		quit(1)
		return
	var saves=load("res://game/saves.gd")
	saves.apart="reel_%d_"%Time.get_ticks_usec()
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	var cli:bool="--opening" in OS.get_cmdline_user_args()
	if not cli:check(choose("Replay opening"),"title replay available")
	check(game.replaying and not game.sparring,"direct replay")
	var saved:String=saves.apart
	var c:Node=game.cinema
	var old_camera:Camera3D=c._camera
	_takes(c)
	var start:=Engine.get_physics_frames()
	for i in 18000:
		await physics_frame
		if game.page=="title" and i>4:break
		if game.page=="scene":
			_sample(c)
		elif game.page=="tale":
			if cards==0:check(game.telling.id=="act_1" and seen.size()>=58,"the act card follows the rescue and breakfast")
			cards+=1
		if i in [48,4500,8992,11005]:
			game.autosave()
			check(not game.save("1"),"read-only at "+str(i))
	var length:float=(Engine.get_physics_frames()-start)/60.
	check(cards>=269 and cards<=274 and length>242. and length<268., "unattended act card and runtime %d %.1f"%[cards,length])
	check(seen.size()>=58 and heard.size()>=46 and prompt and closed,"full opening")
	check(longest<.001 and oldest<672.,"camera follows marks")
	check(driver_gone,"steering ends at the flash")
	check(claw<=.0,"the hand he looks at is open: no joint folds, and the four go together (%.1f)"%claw)
	check(jump<.03,"he is where he was, without the truck %.3f m"%jump)
	check(low>.04 and quick<9.,"he falls onto the sand and not into it %.3f m, %.1f m/s"%[low,quick])
	check(called.size()==4 and early<.1,"each name below only when he calls it %s %.2f s"%[called.keys(),early])
	check(views.size()==9 and missed.is_empty(),"close views show their thing "+str(views.keys())+str(missed))
	check(pulse_gap<.01 and pulse_frames>40,"rescue through breathing %.1f mm / %s frames"%[pulse_gap*1000.,pulse_frames])
	check(turns>7000 and grips<.01,"steering wheel and bowl %.1f mm"%(grips*1000.))
	var speakers := ["me", "owens", "dolan", "pike"]
	if not preload("res://people/v32/manifest.gd").packs.is_empty():
		var cast := preload("res://people/v32/cast.gd")
		speakers.append_array(["vega", "lan", "tian", "zhou"].filter(func(id): return cast.PRINCIPALS[id] in cast.Index.packs))
	check(traces.size() == speakers.size() and speakers.all(func(id): return traces.has(id)),
		"speech shapes on every fitted speaker")
	check(game.page=="title" and not game.replaying and game.player.gone and saves.apart==saved,"title restored")
	for i in 3:await process_frame
	check(not is_instance_valid(old_camera) and game.view.current,"replay set removed")
	check(choose("Replay opening"),"second run")
	for i in 30:await physics_frame
	check(not game.world.visible and game.world.process_mode==Node.PROCESS_MODE_DISABLED,"storm hides the city")
	game.view.make_current()
	await process_frame
	await process_frame
	check(game.world.visible and game.world.process_mode!=Node.PROCESS_MODE_DISABLED,"losing the film camera restores the city")
	game.cinema._camera.make_current()
	game.cinema.hurry()
	check(game.cinema._shot==1 and game.cinema._time<.04,"advance one cut")
	await _skip_rest()
	check(game.world.visible and game.world.process_mode!=Node.PROCESS_MODE_DISABLED,"skip restores the city")
	for slot:String in saves.SLOTS:
		check(not FileAccess.file_exists(saves.file(slot)),"slot left alone "+slot)
	check(is_equal_approx(Engine.time_scale,1.),"clock restored")
	print("ROOM opening -> ",seen.size()," shots / ",heard.size()," recordings / %.2f s / max hand error %.2f mm / "%[length,grips*1000.],turns," contact frames / ",traces.keys()," speech / ",cards," act card frames / ",oldest," m / ",longest," drift")
	print("%d held, %d did not"%[passed,failed])
	game.queue_free()
	for i in 6:await process_frame
	quit(1 if failed else 0)
