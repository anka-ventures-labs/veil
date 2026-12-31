extends RefCounted
## One place to return to a lesson. Everything that looks like a binding
## goes through Ink so that new keys and controller symbols follow the player.
const Library := preload("res://game/fieldbook.gd")
const Controls := preload("res://game/controls.gd")
const Icons := preload("res://ui/icons.gd")
const STAMPS := ["ribbon","key","bolt","sword","timber","heart"]
var b: Control
var notes: RefCounted
var section := 0
var rows: Array
var query := ""
var typing := false
var tabs: Array[Rect2]
var find_box := Rect2()
var action := Rect2()
var used_bottom := 0.0
var clipped := false


func _init(book: Control) -> void:
	b = book


func open() -> void:
	notes = b.game.lessons.notes
	typing = false
	query = ""
	var focus: Dictionary = notes.by[notes.focus()]
	section = Library.GROUPS.find(focus.group)
	_refresh()
	b.at = maxi(0, rows.find(focus))


func _refresh() -> void:
	rows = notes.chapters(section, query)
	if not query.strip_edges().is_empty():
		var ask := query.strip_edges().to_lower()
		for r: Dictionary in notes.all:
			if r in rows: continue
			var body := " ".join([r.lead, r.tip, " ".join(r.lines)])
			if ask in Controls.expand(Controls.instructions(body)).to_lower(): rows.append(r)
	b.at = 0
	b.top = 0
	b._boxes.clear()
	action = Rect2()
	if not rows.is_empty(): notes.last = rows[0].id


func select(n: int) -> void:
	if n >= Library.GROUPS.size(): return
	section = posmod(n, Library.GROUPS.size())
	query = ""
	typing = false
	_refresh()
	b.game.cues.play("paper")


func search(on: bool) -> void:
	typing = on
	query = ""
	if notes != null: _refresh()


func cancel() -> bool:
	if not typing and query == "": return false
	search(false)
	return true


func key(e: InputEventKey) -> bool:
	var code := e.physical_keycode if e.physical_keycode else e.keycode
	if not typing:
		if code in [KEY_SLASH, KEY_F]:
			search(true)
			return true
		return false
	match code:
		KEY_ESCAPE: search(false)
		KEY_ENTER, KEY_KP_ENTER:
			typing = false
			b.game.cues.play("choose")
		KEY_UP, KEY_DOWN:
			b.move(Vector2i(0, 1 if code == KEY_DOWN else -1))
		KEY_BACKSPACE:
			query = query.left(-1)
			_refresh()
		_:
			if e.unicode >= 32 and query.length() < 28:
				query += char(e.unicode)
				_refresh()
	return true


func click(p: Vector2) -> void:
	for i in tabs.size():
		if tabs[i].has_point(p):
			select(i)
			return
	if find_box.has_point(p):
		search(not typing)
		return
	typing = false
	if action.has_point(p):
		choose()
		return
	for i in b._boxes.size():
		if b._boxes[i].has_point(p):
			b.at = b.top + i
			b.game.cues.play("focus")
			return


func available(r: Dictionary) -> bool:
	return not b.game.sparring and b.game.missions.doing(r.mission) and not notes.learning_book()


func choose() -> void:
	if rows.is_empty(): return
	var r: Dictionary = rows[b.at]
	notes.last = r.id
	b.game.state.facts["read." + r.id] = true
	if available(r):
		b._track(r.mission)
		b.game.guide.look()
		b.game.open("")


func _name(i: int) -> String:
	return "%d   %s" % [i+1,Library.GROUPS[i]]


func draw(f: Rect2) -> void:
	var x := f.position.x + 36.
	var touch: bool = b.phone_hub()
	var y := f.position.y + (110. if touch else 97.)
	var w := f.size.x - 72.
	tabs.clear()
	action = Rect2()
	b._boxes.clear()
	var nav := minf(212., (w - 310.) / 6.)
	var tab_h := 94. if touch else 50.
	var tab_y := y
	y += tab_h + 24.
	if rows.is_empty():
		_draw_nav(x, tab_y, w, nav, tab_h, touch)
		b.txt(Vector2(x,y+22),"No matching lesson. Try a key name, a teacher or an action.",17,b.PAPER)
		return
	b.at = clampi(b.at,0,rows.size()-1)
	var end := f.end.y - (20 if touch else 64)
	var left := minf(438. if touch else 368.,w * .327)
	var h := 98. if touch else maxf(50.,b.pt(18)+26.)
	var fits := maxi(1,int((end-y-25.) / h))
	b.top = clampi(b.top,maxi(0,b.at-fits+1),b.at)
	for i in range(b.top,mini(b.top+fits,rows.size())):
		var line: Dictionary = rows[i]
		var slot := Rect2(x,y+(i-b.top)*h,left,h-4.)
		b._boxes.append(slot)
		var chosen: bool = i == b.at
		var colour: Color = b.INK if chosen else b.PAPER
		b.draw_rect(slot,b.GOLD if chosen else Color("162228"))
		var dy := slot.get_center().y
		b.diamond(Vector2(x+18.,dy),4.,colour if chosen else b.GOLD,notes.rank(line) in ["Learned","In progress"])
		var pt := 18.
		while b.width(line.title,pt,b.BOLD) > left - 44. and pt>10.: pt -= 1.
		b.txt(Vector2(x+34.,dy+b.pt(pt)*.35),b.fit_label(line.title,left-44.,pt),pt,colour,b.BOLD)
	b.txt(Vector2(x+2.,minf(end,y+mini(rows.size(),fits)*h+17.)),"%d / %d     %s" % [b.at+1,rows.size(),"Search results" if query!="" else Library.GROUPS[section]],13,b.MUTE,b.BOLD)
	b.draw_line(Vector2(x+left+23.,y),Vector2(x+left+23.,end),Color("334246"),1.)
	var r: Dictionary = rows[b.at]
	notes.last = r.id
	_card(r,Vector2(x+left+51.,y),w-left-51.,end)
	_draw_nav(x, tab_y, w, nav, tab_h, touch)


func _draw_nav(x: float, y: float, w: float, nav: float, tab_h: float, touch: bool) -> void:
	for i in Library.GROUPS.size():
		var q := Rect2(x + nav * i,y,nav - 5.,tab_h)
		tabs.append(q)
		var active := i == section and query == ""
		b.draw_rect(q, Color("3c3630") if active else Color("182329"))
		if active: b.draw_rect(Rect2(q.position.x,q.end.y-2.,q.size.x,2.),b.GOLD)
		var label := _name(i) if not Controls.pad and not touch else str(Library.GROUPS[i])
		b.txt(Vector2(q.get_center().x,y+tab_h*.5+8),label,17 if b.width(label,17,b.BOLD)+8 < nav else 14,b.GOLD if active else b.PAPER,b.BOLD,1)
	find_box = Rect2(x+nav*6.+7.,y,w-nav*6.-7.,tab_h)
	b.draw_rect(find_box,Color("10191f"))
	b.draw_rect(find_box,b.GOLD if typing or query!="" else Color("465055"),false,1.)
	var search_text := (query + ("|" if typing else "")) if typing or query!="" else ("Find a lesson" if Controls.touch else ("X   Find a lesson" if Controls.pad else "/   Find a lesson"))
	while b.width(search_text,17) > find_box.size.x - 18. and search_text.length() > 1: search_text=search_text.substr(1)
	b.txt(find_box.position+Vector2(10,tab_h*.5+8),search_text,17,b.PAPER if typing else b.MUTE)


func _card(r: Dictionary, o: Vector2, w: float, end: float) -> void:
	var u: Color = b.GOLD
	var group := Library.GROUPS.find(r.group)
	var x := o.x
	var y: float = b.detail_start(r.id, o)
	var status: String = notes.rank(r)
	var hue: Color = b.JADE if status in ["Learned","In progress"] else b.GOLD
	Icons.draw(b,STAMPS[group],Vector2(x+14.,y+11.),12.,hue)
	b.txt(Vector2(x+42.,y+16.),r.where,14,b.GOLD,b.BOLD)
	b.txt(Vector2(x+w,y+16.),status.to_upper(),13,hue,b.BOLD,2)
	y+=71.
	var pt := 38.
	while b.width(r.title,pt,b.SERIF)>w and pt>21.: pt-=1.
	b.txt(Vector2(x,y),r.title,pt,b.PAPER,b.SERIF)
	y+=18.
	var can := available(r)
	var font := 23.
	while font > 15. and not b.phone_hub():
		var height: float = b.rich_high(r.lead,w,font)+b.rich_high(r.tip,w-36.,font-2.)+108.+(60. if can else 0.)
		for line: String in r.lines: height+=b.rich_high(line,w-55.,font)
		if y+height<=end: break
		font-=.5
	y+=b.rich(Vector2(x,y),r.lead,w,font,Color("d4dfda"))+23.
	for i in r.lines.size():
		var row := Vector2(x+15.,y+b.pt(font)*.76)
		b.draw_circle(row,13.,Color("443b2e"))
		b.draw_circle(row,13.,Color("9c8762"),false,1.,true)
		b.txt(row+Vector2(0.,b.pt(13)*.35),str(i+1),13,u,b.BOLD,1)
		y+=b.rich(Vector2(x+45.,y),r.lines[i],w-55.,font,b.PAPER)+16.
	var high: float = b.rich_high(r.tip,w-36.,font-2.)+20.
	b.draw_rect(Rect2(x,y+3.,w,high),Color("172b2b"))
	b.draw_rect(Rect2(x,y+3.,3.,high),b.JADE)
	b.rich(Vector2(x+18.,y+13.),r.tip,w-36.,font-2.,Color("cae7de"))
	y+=high+8.
	if can:
		var label: String = ("A" if Controls.pad else ("Tap" if Controls.touch else "Enter")) + "    Follow " + b.game.missions.row(r.mission).title
		action=Rect2(x,y+5.,minf(w,b.width(label,16,b.BOLD)+32.),94. if b.phone_hub() else 48.)
		b.draw_rect(action,Color("433829"))
		b.txt(action.position+Vector2(16.,action.size.y*.5+8),b.fit_label(label,w-32.,16.),16,b.GOLD,b.BOLD)
		y=action.end.y
	used_bottom=y
	b.detail_end(y, end)
	if b._detail_top > 0.:
		b.draw_rect(Rect2(o.x - 10.,f.position.y+84.,w+16.,o.y-f.position.y-86.),Color("101d23"))
	clipped=y>end+1. and b._detail_max == 0.
