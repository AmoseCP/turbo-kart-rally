extends Control

var game
var portraits = []
var font := FontVariation.new()
const GOLD = Color("ffda39")
const NAVY = Color("0c1435ee")
const BLUE = Color("263d80")
const WHITE = Color.WHITE
var map := PackedVector2Array()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.8
	for ch in game.road.data.roster:
		portraits.append(load("res://assets/%s.png"%ch.id))
	for i in range(0,game.road.points.size(),10):
		map.append(map_point(game.road.points[i]))
	map.append(map[0])

func map_point(p):
	return Vector2(168-p.x*0.26,554-p.z*0.26)

func text(value,x,y,px=24,color=WHITE,center=false):
	var pos = Vector2(x,y)
	if center:
		pos.x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2
	draw_string_outline(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,NAVY)
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func panel(x,y,w,h,color=NAVY,active=false):
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(17)
	if active:
		style.set_border_width_all(4)
		style.border_color = GOLD
	draw_style_box(style,Rect2(x,y,w,h))

func _draw():
	var g = game
	var k = g.player
	if not k: return
	draw_set_transform((size-Vector2(1280,720))*0.5)
	var pad = g.pad>=0 or (g.handheld and not OS.has_feature("web"))
	match g.state:
		"title":
			panel(50,125,570,423)
			text("PALM COVE   /   CIRCUIT 01",94,186,21,Color.CYAN)
			text("TURBO",88,285,90,GOLD)
			text("KART RALLY",91,365,72)
			panel(94,414,476,78,BLUE,true)
			text("A   /   START" if pad else "ENTER   /   START",332,465,30,GOLD,true)
			var help = "Y   EXIT       VIEW   SOUND" if pad else "ESC   EXIT       M   SOUND       F11   FULLSCREEN"
			if OS.has_feature("web"):
				help = "VIEW   SOUND" if pad else "CLICK OR ENTER   START       M   SOUND"
			text(help,64,666,20)
		"select":
			panel(36,35,664,650)
			text("CHOOSE YOUR RACER",68,98,36,GOLD)
			for i in portraits.size():
				var x = 68+i%4*152
				var y = 120+floori(i/4.0)*151
				panel(x,y,141,141,BLUE if i==g.choice else NAVY,i==g.choice and g.field==0)
				draw_texture_rect(portraits[i],Rect2(x+26,y+9,89,89),false)
				text(g.cars[i].driver.name,x+70,y+125,20,GOLD if i==g.choice else WHITE,true)
			var stats = g.cars[g.choice].driver.stats
			text("SPD    %d       ACC    %d       TURN    %d       MASS    %d"%[stats.speed,stats.accel,stats.handling,stats.weight],76,452,20)
			for i in 3:
				var labels = ["CLASS   < %d cc >"%[50*(g.difficulty+1)],"LAPS   < %d >"%g.LAPS[g.lap_option],"RACE!"]
				panel(68+201*i,485,192,72,BLUE,g.field==i+1)
				text(labels[i],164+i*201,530,19,GOLD if g.field==i+1 else WHITE,true)
			text("A  CONFIRM      B  BACK      D-PAD  SELECT" if pad else "ENTER  CONFIRM       ESC  BACK       ARROWS  SELECT",69,605,18)
			text("RT  GAS      LT  BRAKE      RB  DRIFT      LB  ITEM" if pad else "W  GAS     S  BRAKE     SPACE  DRIFT     E  ITEM",69,649,19,Color.CYAN)
		"race","countdown":
			panel(30,25,275,85)
			text("#%d / 8"%(g.order.find(k)+1),50,81,35,GOLD)
			text("LAP %d/%d"%[clampi(1+floori(k.s/g.road.length),1,g.LAPS[g.lap_option]),g.LAPS[g.lap_option]],183,79,20)
			panel(937,25,315,85)
			text((k.item.replace("_"," ").to_upper()+"  x%d"%k.count) if k.count>0 else "NO ITEM",1094,77,23,GOLD,true)
			text("%02d:%05.2f"%[floori(g.elapsed/60),fmod(g.elapsed,60)],640,71,30,WHITE,true)
			panel(1010,593,238,92)
			text("%03d km/h"%roundi(absf(k.speed)*3.6),1129,651,34,WHITE,true)
			draw_polyline(map,NAVY,9,true)
			draw_polyline(map,WHITE,4,true)
			for car in g.cars:
				draw_circle(map_point(car.model.position),6,Color.hex((int(car.driver.color)<<8)|255))
			draw_circle(map_point(k.model.position),10,GOLD,false,4)
			if g.state=="countdown" or g.elapsed<0.85:
				text(str(ceili(g.timer)) if g.state=="countdown" else "GO!",640,300,120,GOLD,true)
			if k.charge>0:
				panel(484,649,312,26)
				draw_rect(Rect2(490,655,minf(300,k.charge*100),14),Color.CYAN if k.charge<1.9 else (Color.ORANGE if k.charge<3 else Color.MAGENTA))
			if k.star>0 or k.boost>0 or k.tiny>0:
				text("STAR" if k.star>0 else ("BOOST" if k.boost>0 else "SHRUNK"),640,632,28,GOLD,true)
		"pause","results":
			var result = g.state=="results"
			panel(370,45,540,630)
			text("FINISH   #%d"%(g.order.find(k)+1) if result else "PAUSED",640,124,46,GOLD,true)
			if result:
				for i in 8:
					var car = g.order[i]
					var label = "%.2f s"%car.finish if car.finish>=0 else "RACING"
					text("%d     %s"%[i+1,car.driver.name],440,173+i*39,24,GOLD if car==k else WHITE)
					text(label,705,173+i*39,22)
			else:
				text("START   RESUME     VIEW   SOUND" if pad else "ESC   RESUME      M   SOUND",640,232,22,WHITE,true)
			for i in range(1 if result else 0,3):
				panel(445,486+(i-1)*84,390,66,BLUE if not result else NAVY,g.field==i)
				text(["RESUME","RESTART","MAIN MENU"][i],640,530+(i-1)*84,26,GOLD if g.field==i else WHITE,true)
