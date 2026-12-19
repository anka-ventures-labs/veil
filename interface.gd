extends Control
const serif=preload("res://fonts/NotoSerifDisplay-Regular.ttf")
const sans=preload("res://fonts/NotoSans-Regular.ttf")
const bold=preload("res://fonts/NotoSans-Bold.ttf")
const seal=preload("res://seal.svg")
const PAPER=Color("fff1d2")
const GOLD=Color("f4c676")
const JADE=Color("84dfbe")
const RED=Color("ff7861")
const BLACK=Color("0e161c")
const MUTE=Color("acb8b9")
const COURT=preload("res://population.gd").COURT
var game
var w=1440.
var h=810.
var center=Vector2(720,405)
var buttons=[]
var shade=GradientTexture1D.new()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color("0b141b"),Color("0b141b00")])

func txt(x:float,y:float,s:String,pt:=16,c:=PAPER,font:Font=sans,align:=0,shadow:=false):
	var p=Vector2(x-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align*.5,y)
	if shadow: draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color(0,0,0,.61))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func paragraph(x,y,s,width,pt:=16,c:=MUTE):
	draw_multiline_string(sans,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,pt,-1,c)

func rect(x,y,a,b,c):
	draw_rect(Rect2(x,y,a,b),c)

func line(x,y,a,b,c,width:=1.):
	draw_line(Vector2(x,y),Vector2(a,b),c,width,true)

func diamond(x,y,r,c,fill:=false):
	var points=PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y),Vector2(x,y-r)])
	if fill: draw_colored_polygon(points,c)
	else: draw_polyline(points,c,1.6,true)

func fade(x,y,a,b,angle,opacity):
	draw_set_transform(Vector2(x,y),angle)
	draw_texture_rect(shade,Rect2(0,0,a,b),false,Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO,0.)

func hit(point):
	for i in buttons.size():
		if buttons[i].has_point(point): return i
	return -1

func row(i,x,y,width,height,title,price:="",dark:=false):
	var focus=i==game.selected
	buttons.append(Rect2(x,y,width,height))
	if focus:
		rect(x,y,width,height,Color("ecc47f"))
		rect(x-6,y,3,height,Color("da553a"))
	elif not dark: rect(x,y,width,height,Color(1,1,1,.045))
	var ink=BLACK if focus else PAPER
	diamond(x+23,y+height*.5,5,ink,focus)
	txt(x+44,y+height*.5+6,title,17,ink,bold)
	if price!="": txt(x+width-17,y+height*.5+5,price,14,BLACK if focus else GOLD,bold,2)
	elif focus: txt(x+width-18,y+height*.5+7,"→",23,BLACK,sans,2)

func _draw():
	w=size.x
	h=size.y
	center=size*.5
	buttons.clear()
	match game.page:
		"title": title()
		"": hud()
		"book": book()
		_: panel()
	if game.notice_time>0 and game.page!="title":
		var s=game.notice
		var span=bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+54
		var y=93 if game.page=="" else 750
		rect(center.x-span/2,y,span,41,Color("131c22ed"))
		rect(center.x-span/2,y,3,41,GOLD)
		txt(center.x,y+26,s,16,PAPER,bold,1)

func title():
	fade(0,0,w*.73,h,0,.97)
	fade(0,h,232,w,-PI/2,.87)
	var x=w*.073
	draw_texture_rect(seal,Rect2(x,124,39,39),false)
	txt(x+56,150,"A   D E L T A   O P E R A T O R     /     L O S T   I N   T I M E",13,GOLD,bold)
	txt(x-5,285,"VEIL",133,PAPER,serif)
	txt(x,354,"OF THE MANDATE",43,PAPER,serif)
	line(x,385,x+175,385,GOLD)
	diamond(x+189,385,6,GOLD,true)
	line(x+203,385,x+382,385,GOLD)
	txt(x,434,"One rifle. A city under imperial rule.",19,PAPER,sans)
	txt(x,463,"Decide who holds power when the sun sets.",19,PAPER,sans)
	var opts=game.options()
	for i in opts.size(): row(i,x,519+i*55,310,48,opts[i],"",true)
	txt(x,752,"↑ ↓    SELECT       /       ENTER    CONFIRM       /       F11    FULLSCREEN",13,MUTE,bold)
	txt(w-48,750,"L I N G Z H O U     •     T H E   J A D E   D Y N A S T Y",14,PAPER,bold,2,true)

func inventory(x,y):
	var s="%d   TIMBER      %d   SALVAGE      %d   COIN" % [game.timber,game.scrap,game.coins]
	txt(x,y,s,16,GOLD,bold)
	txt(x,y+32,"%d   HP       %d   ROUNDS       %d   CHARGES" % [game.health,game.rounds+game.reserve,game.charges],15,PAPER,bold)

func panel():
	rect(0,0,w,h,Color("070e1699"))
	var x=center.x-490
	rect(x,102,980,599,Color("0e171df9"))
	rect(x,102,980,2,GOLD)
	draw_texture_rect(seal,Rect2(x+47,152,37,37),false)
	txt(x+103,183,{"talk":"Voices of Lingzhou","shop":"Caravan trade","base":"Hideout","craft":"Field kit","pause":"Campaign paused"}[game.page],39,PAPER,serif)
	line(x+48,220,x+930,220,Color("48504e"))
	var options=game.options()
	for i in options.size():
		var cost=""
		if game.page=="talk" and i==1: cost="3 coin"
		if (game.page in ["shop","craft"] and i<options.size()-1) or (game.page=="base" and i==0 and game.tier<2):
			var parts=[]
			var r=game.recipe(i)
			for j in 3:
				if r[j]!=0 and (r[j]>0 or j==2):
					parts.append(("+" if r[j]<0 else "")+str(abs(r[j]))+" "+["timber","salvage","coin"][j])
			cost="   ".join(parts)
		row(i,x+48,260+i*65,462,55,options[i],cost)
	var a=x+553
	if game.page=="pause":
		txt(a,277,"F I E L D   M A N U A L",15,GOLD,bold)
		var keys=["WASD   /   Shift","C   /   Space","F   /   Hold RMB","Wheel   /   LMB","R   /   G","E   /   B","Tab   /   F5","F11"]
		var tips=["Move   /   Run","Crouch   /   Jump","Rifle   /   Scope","Zoom   /   Fire","Reload   /   Charge","Interact   /   Craft","Dossier   /   Save","Fullscreen"]
		for i in keys.size():
			txt(a,318+i*35,keys[i],16,PAPER,bold)
			txt(a+377,318+i*35,tips[i],16,MUTE,sans,2)
	elif game.page=="talk":
		txt(a,277,"W O R D   O N   T H E   S T R E E T",14,GOLD,bold)
		paragraph(a,327,game.rumor,363,20,PAPER)
		txt(a,556,"TRUST    %d / 3        •        %d COIN"%[game.favor,game.coins],16,JADE,bold)
	else:
		txt(a,277,"I N V E N T O R Y",15,GOLD,bold)
		inventory(a,326)
		var desc={"shop":"Chests marked with gold contain salvage, timber and coin. The fortunes of the tax office and salt guild affect prices.","craft":"Use recovered supplies anywhere. A fortified bunker halves the salvage cost of ammunition while you are concealed inside.","base":"Choose one of three sites. Holster your rifle here to hide. A bunker extends cover and improves ammunition crafting. Rest while clear of the watch."}
		paragraph(a,424,desc[game.page],363,17)
	line(x+48,615,x+930,615,Color("48504e"))
	txt(x+48,663,"↑ ↓    SELECT        /        ENTER    CONFIRM        /        ESC    CLOSE",14,MUTE,bold)

func book():
	rect(0,0,w,h,Color("070e16d4"))
	var x=center.x-577
	rect(x,37,1154,736,BLACK)
	rect(x,37,1154,2,GOLD)
	txt(x+36,101,"The city & the court",39,PAPER,serif)
	txt(x+1117,95,"L I N G Z H O U    /    F I E L D   N O T E S",14,GOLD,bold,2)
	var a=x+37
	var b=139
	var span=508
	rect(a,b,span,span,Color("243436"))
	for r in game.city.solids:
		var q=r.position*2.35+Vector2(a+254,b+254)
		draw_rect(Rect2(q,r.size*2.35),Color("505954"))
	for i in range(-3,4):
		var k=254+i*75.2
		line(a+k,b,a+k,b+span,Color("354849"),16.)
		line(a,b+k,a+span,b+k,Color("354849"),16.)
	var origin=Vector2(a+254,b+254)
	for p in game.city.towers:
		var q=origin+Vector2(p.x,p.z)*2.35
		draw_rect(Rect2(q-Vector2.ONE*5,Vector2.ONE*10),PAPER,false,1.8)
	for p in game.city.hideouts:
		if game.tier and game.city.hideouts[game.camp_index]!=p: continue
		var q=origin+Vector2(p.x,p.z)*2.35
		diamond(q.x,q.y,8,JADE,true)
	for c in game.city.caches:
		if c.until<=0: draw_circle(origin+Vector2(c.pos.x,c.pos.z)*2.35,2.3,GOLD)
	for i in 7:
		var p=game.crowd.people[i].node.position if i<6 else game.city.trader
		if i<6 and game.vacant[i]: continue
		var q=origin+Vector2(p.x,p.z)*2.35
		draw_circle(q,12,Color("ab3927") if i<6 else Color("27735b"))
		if game.selected==i: draw_arc(q,16,0,TAU,32,GOLD,2,true)
		txt(q.x,q.y+5,str(i+1),14,PAPER,bold,1)
	var pos=game.player.position
	var me=origin+Vector2(pos.x,pos.z)*2.35
	draw_set_transform(me,-game.yaw)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(9,10),Vector2(0,6),Vector2(-9,10)]),Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	txt(a+15,b+27,"N",15,PAPER,bold)
	txt(a,691,"◆   Hideout",15,JADE,bold)
	txt(a+129,691,"□   Lookout",15,PAPER,bold)
	txt(a+260,691,"•   Supplies",15,GOLD,bold)
	txt(a+392,691,"7   Trader",15,JADE,bold)
	txt(a,738,"ENTER    TRACK        /        TAB    CLOSE",14,MUTE,bold)
	var opts=game.options()
	for i in opts.size():
		var info=""
		if i<6: info="VACANT" if game.vacant[i] else COURT[i][2]
		row(i,x+583,b+i*45,531,40,(str(i+1)+"   " if i<8 else "")+opts[i],info)
	var idx=game.selected
	var tag="SURVIVAL"
	var copy="Return to the streets. No assignment is compulsory."
	if idx<6:
		tag=COURT[idx][3].to_upper()
		copy=COURT[idx][5] if game.vacant[idx] else COURT[idx][4]
	if idx==6: copy="Trade timber for coin, salvage and rounds. Lose the watch or blend in before you approach."
	if idx==7: copy="Track the nearest building site or your established hideout. You need 7 timber and 4 salvage to build."
	txt(x+585,586,tag,15,GOLD,bold)
	paragraph(x+585,622,copy,500,17,PAPER)
	txt(x+585,735,"PUBLIC TRUST    %d / 3          VACANT OFFICES    %d / 6"%[game.favor,game.vacant.count(true)],14,MUTE,bold)

func hud():
	if game.scoped: scope()
	else:
		fade(0,h,180,w,-PI/2,.83)
		fade(w,0,127,w,PI/2,.62)
		compass()
		var dest=game.destination()
		if dest!=null:
			var p=dest
			if not game.camera.is_position_behind(p):
				var screen=game.camera.unproject_position(p)
				if screen.y>90 and screen.y<666 and screen.x>50 and screen.x<w-50:
					var range_m=int(game.player.position.distance_to(dest))
					diamond(screen.x,screen.y,10,BLACK)
					diamond(screen.x,screen.y,8,GOLD)
					diamond(screen.x,screen.y,3,GOLD,true)
					txt(screen.x,screen.y-18,str(range_m)+" m",15,PAPER,bold,1,true)
		if game.armed:
			for i in 4:
				var v=Vector2.RIGHT.rotated(i*PI*.5)
				draw_line(center+v*5,center+v*12,PAPER,1.4,true)
		else: draw_circle(center,2,Color(1,1,1,.7))
		if game.near_item:
			var s=game.near_item.label
			var span=bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+86
			var left=center.x-span/2
			rect(left,616,span,45,Color("141e25ea"))
			rect(left+12,626,26,25,GOLD)
			txt(left+25,644,"E",16,BLACK,bold,1)
			txt(left+53,645,s,16,PAPER,bold)
		if game.hint_time>0 and not game.crowd.alert:
			txt(center.x,775,"WASD   Move      /      F   Rifle      /      RMB   Scope      /      B   Craft      /      Esc   Controls",15,PAPER,bold,1,true)
	var crowd=game.crowd
	for n in crowd.people:
		if n.alive and n.windup and n.role=="guard":
			var d=n.node.position-game.player.position
			var a=atan2(d.z,d.x)+game.yaw
			draw_arc(center,85,a-.15,a+.15,12,RED,5,true)
	if game.damage_flash>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,.07,.01,game.damage_flash*.26))
	txt(43,50,game.district(),29,PAPER,serif,0,true)
	txt(44,78,"TAB    CITY & COURT",14,GOLD,bold,0,true)
	var status="UNSEEN"
	var shade_color=JADE
	if game.crouched: status="CROUCHED"
	if game.blended: status="BLENDING IN"
	if game.safe(): status="CONCEALED"
	if crowd.alert and not game.safe() and not game.blended:
		status="SPOTTED" if crowd.spotted else "IN HIDING"
		shade_color=RED if crowd.spotted else GOLD
	txt(44,716,status,15,shade_color,bold,0,true)
	rect(44,731,183,6,Color("202629"))
	rect(44,731,1.83*game.health,6,RED if game.health<36 else PAPER)
	txt(238,740,str(game.health),16,PAPER,bold,0,true)
	txt(44,772,"%d  COIN     /     %d  TIMBER     /     %d  SALVAGE"%[game.coins,game.timber,game.scrap],13,GOLD,bold,0,true)
	for i in 5:
		diamond(w-190+i*32,38,9,RED if i<crowd.alert else Color("eedec7bb"),i<crowd.alert)
	var condition="WATCH   /   CLEAR"
	if crowd.alert: condition="IN PURSUIT" if crowd.spotted else ("SEARCH    %d s"%ceili(crowd.alarm_time))
	txt(w-46,77,condition,14,RED if crowd.alert else PAPER,bold,2,true)
	var ammo="RELOADING" if game.reload_time>0 else ("R   RELOAD" if game.rounds==0 else ("RIFLE" if game.armed else "HOLSTERED"))
	txt(w-48,701,ammo,14,GOLD,bold,2,true)
	txt(w-48,743,"%02d  /  %02d"%[game.rounds,game.reserve],33,PAPER,bold,2,true)
	txt(w-48,773,"G    THUNDER CHARGE     × %d"%game.charges,14,GOLD,bold,2,true)

func compass():
	var mid=center.x
	var base=rad_to_deg(-game.yaw)
	for i in range(roundi(base/5.)-10,roundi(base/5.)+11):
		var x=mid+(i*5.-base)*4.8
		var col=Color(PAPER,1.-abs(x-mid)/281.)
		if i%9==0:
			txt(x,47,["N","NE","E","SE","S","SW","W","NW"][posmod(i/9,8)],16,col,bold,1,true)
		else: line(x,37,x,44,col,1.3)
	diamond(mid,59,4,GOLD,true)
	var dest=game.destination()
	if dest!=null:
		var d=dest-game.player.position
		var delta=wrapf(atan2(d.x,-d.z)+game.yaw,-PI,PI)
		diamond(mid+clampf(rad_to_deg(delta)*4.8,-244,244),22,7,GOLD,true)

func scope():
	var x=center.x
	var y=center.y
	var r=369.
	var ink=Color("080d10")
	for i in 160:
		var v=Vector2.from_angle(TAU*i/160.)
		var u=Vector2.from_angle(TAU*(i+1)/160.)
		draw_colored_polygon(PackedVector2Array([center+v*r,center+u*r,center+u*w,center+v*w]),ink)
	draw_arc(center,r-6,0,TAU,172,Color("050b10aa"),15,true)
	draw_arc(center,r-20,0,TAU,172,Color("050b1033"),19,true)
	for i in 4:
		var v=Vector2.from_angle(i*PI*.5)
		draw_line(center+v*4,center+v*r,ink,1.52,true)
		draw_line(center+v*181,center+v*r,ink,4.,true)
		var u=Vector2(-v.y,v.x)
		for j in range(1,9):
			var t=10. if j%4==0 else 4.
			draw_line(center+v*j*20+u*t,center+v*j*20-u*t,ink,1.5,true)
	draw_circle(center,2.9,Color("e63412"))
	var dist="—" if not game.aim else str(roundi(game.camera.position.distance_to(game.aim.position)))+" m"
	txt(x+45,y+66,"%d×     %s"%[game.zoom,dist],15,PAPER,bold,0,true)
	var n=game.actor_at_crosshair()
	if n and n.alive:
		txt(x,y+235,game.crowd.name_of(n),21,GOLD,bold,1,true)
		if n.index>=0: txt(x,y+262,COURT[n.index][2],16,PAPER,bold,1,true)
	txt(x,798,"WHEEL   4× / 8×        •        RELEASE RMB   LOWER SCOPE",13,MUTE,bold,1)
