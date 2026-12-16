extends Node3D

var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var label := Label.new()
var parts: Array[MeshInstance3D] = []
var data: Dictionary
var yaw := 0.0
var pitch := 0.0
var speed_y := 0.0
var opened := false
var carrying := false
var mode := 0
var hour := 1
var gate: Vector3

var inside := -1
var overhead := false
var saved_pos := Vector3.ZERO

func nearby() -> int:
	if mode==1:
		for i in range(data.entry.size()):
			if dist(vec(data.entry[i]))<4.5:
				return i
	return -1

func visit(i: int):
	if carrying:
		return
	inside = i
	overhead = false
	mode = 1
	cam.position = Vector3(-float(data.plans[i][2])/2+1.1,1.68,0)
	yaw = PI/2
	pitch = -0.09
	speed_y = 0
	for j in range(parts.size()):
		parts[j].visible = j==4+i or j==10+i

func leave():
	var p := vec(data.entry[inside])
	var angle := float([-73,19,112][0 if inside<3 else (1 if inside<5 else 2)])
	inside = -1
	overhead = false
	view(1)
	cam.position = p
	cam.position.y = terrain(p)+1.8
	yaw = PI+deg_to_rad(angle)
	for j in range(parts.size()):
		parts[j].visible = j<3 or j==19

func interior(dt: float):
	var plan: Array = data.plans[inside]
	parts[10+inside].visible = not overhead
	var room := "Gang"
	if overhead:
		var ratio := get_viewport().get_visible_rect().size.aspect()
		cam.position = Vector3(0,3+maxf(float(plan[2])/ratio,float(plan[3])*1.45),0)
		cam.rotation = Vector3(-PI/2,0,0)
	else:
		var motion := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		motion = motion.normalized().rotated(Vector3.UP,-yaw)*dt*3.0
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var p := cam.position+axis*motion
			if not blocked(p):
				cam.position = p
		cam.rotation = Vector3(pitch,-yaw,0)
		for r in data.rooms:
			if r[0]==inside and abs(cam.position.x-r[2])<r[4]/2 and abs(cam.position.z-r[3])<r[5]/2:
				room = r[1]
	label.text = "%s   /   %s     P oversikt    E ut    %s" % [plan[0],room,"Q neste etasje" if inside!=5 else "20 boder"]

func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func terrain(p: Vector3) -> float:
	var axis: Array = data.gridAxis
	var grid: Array = data.heights
	var i := clampi(axis.bsearch(p.x)-1,0,axis.size()-2)
	var j := clampi(axis.bsearch(p.z)-1,0,axis.size()-2)
	var u := clampf((p.x-axis[i])/(axis[i+1]-axis[i]),0,1)
	var v := clampf((p.z-axis[j])/(axis[j+1]-axis[j]),0,1)
	var a: float = grid[j][i]
	var b: float = grid[j][i+1]
	var c: float = grid[j+1][i]
	var d: float = grid[j+1][i+1]
	if u+v<=1:
		return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1-u)+(b-d)*(1-v)

var riding := false
var mower := 0
var blades := false
var bird := false
var deck := 40
var pos := Vector2(-17.5,12.5)
var heading := 0.0
var velocity := 0.0
var cut := PackedByteArray()
var lawn_arrays: Array
var original_grass: Mesh
var score := 0
var route: Array[Vector2] = []

func reset_lawn():
	cut.resize(2288)
	cut.fill(95)
	score = 0
	pos = Vector2(-17.5,12.5)
	heading = 0
	velocity = 0
	route.clear()
	blades = false
	parts[19].mesh = original_grass
	lawn_arrays = original_grass.surface_get_arrays(0)

func mower_command(code: int):
	match code:
		KEY_G, KEY_E:
			for j in range(16,19):
				parts[j].visible = false
			riding = false
			velocity = 0
			route.clear()
			blades = false
			view(1)
			var q := pos.rotated(0.32)
			cam.position = Vector3(q.x,0,q.y)
			cam.position.y = terrain(cam.position)+1.8
		KEY_C:
			mower = (mower+1)%3
			route.clear()
			velocity = 0
		KEY_V: bird = not bird
		KEY_R: reset_lawn()
		KEY_SPACE:
			route.clear()
			blades = not blades
		KEY_Z:
			route.clear()
			deck = 60 if deck==40 else (30 if deck==60 else 40)
		KEY_J:
			if not route.is_empty():
				route.clear()
				velocity = 0
				blades = false
				return
			deck = 40
			blades = true
			var n := ceili(11.0/float(data.fleet[mower][1]))
			for i in range(n):
				var u := -18+11.0*(i+0.5)/n
				route.append(Vector2(u,12.38 if i%2==0 else -1.38))
				route.append(Vector2(u,-1.38 if i%2==0 else 12.38))

func drive(dt: float):
	var spec: Array = data.fleet[mower]
	var auto_mode := not route.is_empty()
	if auto_mode:
		var diff := route[0]-pos
		if diff.length()<0.025:
			pos = route.pop_front()
			velocity = 0
			if route.is_empty():
				blades = false
		else:
			heading = atan2(diff.x,-diff.y)
			velocity = minf(spec[2],diff.length()/maxf(dt,0.001))
	else:
		var throttle := float(Input.is_key_pressed(KEY_W))-0.58*float(Input.is_key_pressed(KEY_S))
		velocity = move_toward(velocity,throttle*float(spec[2]),dt*4)
		heading += (float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)))*dt*float(spec[3])*(-1 if velocity<0 else 1)
	var dir := Vector2(sin(heading),-cos(heading))
	pos += dir*dt*velocity
	pos.x = clampf(pos.x,-18.85,-6.28)
	pos.y = clampf(pos.y,-2.2,13.1)
	var q := pos.rotated(0.32)
	var base := Vector3(q.x,0,q.y)
	base.y = terrain(base)+0.096
	for j in range(16,19):
		parts[j].visible = j==16+mower
	parts[16+mower].position = base
	parts[16+mower].rotation.y = -heading-0.32
	var changed := false
	if blades:
		var colors: PackedColorArray = lawn_arrays[Mesh.ARRAY_COLOR]
		for j in range(maxi(0,floori((pos.y-0.2)*4)),mini(52,ceili((pos.y+2.2)*4))):
			for i in range(maxi(0,floori((pos.x+16.8)*4)),mini(44,ceili((pos.x+19.2)*4))):
				var offset := Vector2(-17.875+0.25*i,-0.875+0.25*j)-pos
				var k := j*44+i
				if absf(offset.cross(dir))>float(spec[1])/2+0.001 or absf(offset.dot(dir)-0.18)>0.27 or cut[k]<=deck:
					continue
				if cut[k]>45 and deck<=45:
					score += 1
				cut[k] = deck
				changed = true
				for a in range(6):
					colors[k*6+a] = Color("809336") if deck==60 else (Color("9cbe60") if dir.y<0 else Color("7aa64c"))
		if changed:
			lawn_arrays[Mesh.ARRAY_COLOR] = colors
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,lawn_arrays)
			parts[19].mesh = mesh
	if bird:
		var mid := Vector2(-12.5,5.5).rotated(0.32)
		cam.position = Vector3(mid.x,17,mid.y)
		cam.rotation = Vector3(-PI/2,-0.32,0)
	else:
		cam.position = base+Vector3(0,3.43,4.3).rotated(Vector3.UP,-heading-0.32)
		cam.rotation = Vector3(-0.52,-heading-0.32,0)
	label.text = "%s    %.0f cm   %s mm   %s   %s   %d %%   /   143 m²    Mål ≤ 45 mm" % [spec[0],100*float(spec[1]),deck,"På" if blades else "Av","Auto" if auto_mode else "Manuell",floori(100.0*score/2288)]
	label.text += "\nWASD kjør   C merke   Z høyde   Mellomrom klipp   J auto   V kamera   R ny plen   G av"

var haul := false
var make := 0
var tractor := Vector2(6,56)
var bearing := PI
var motion_speed := 0.0
var fork := 0.05
var balance := 25000
var stock := [0,0,0,0,0,0]
var paid := -1
var attached := false
var assist := false
var shop := false
var aerial := false

func distance_to_stop(home: bool) -> float:
	return tractor.distance_to(Vector2(6,56) if home else Vector2(-2,190))

func transfer():
	if absf(motion_speed)>0.4 or fork>0.23:
		return
	if attached and distance_to_stop(true)<5:
		stock[paid] += 1
		attached = false
		paid = -1
		assist = false
	elif paid>=0 and not attached and distance_to_stop(false)<5:
		attached = true

func logistics_key(code: int):
	if shop:
		if code in [KEY_ESCAPE,KEY_E]:
			shop = false
		var choice := code-int(KEY_1)
		if choice>=0 and choice<6 and paid<0 and balance>=data.goods[choice][1]:
			balance -= int(data.goods[choice][1])
			paid = choice
			shop = false
		return
	match code:
		KEY_L:
			haul = false
			assist = false
			motion_speed = 0
			view(1)
			cam.position = Vector3(tractor.x,0,tractor.y)
			cam.position.y = terrain(cam.position)+1.8
			for j in range(20,parts.size()):
				parts[j].visible = false
		KEY_E:
			if paid<0 and distance_to_stop(false)<5 and absf(motion_speed)<0.4:
				shop = true
		KEY_J:
			assist = not assist
			motion_speed = 0
		KEY_R:
			tractor = Vector2(6,56)
			bearing = PI
			assist = false
			motion_speed = 0
		KEY_SPACE:
			assist = false
			motion_speed = 0
		KEY_V: aerial = not aerial
		KEY_C:
			if not attached and absf(motion_speed)<0.4:
				make = (make+1)%3
		KEY_F: transfer()

func freight(dt: float):
	var spec: Array = data.tractors[make]
	var vmax := float(spec[2])*(0.72 if attached else 1.0)
	var dest := Vector2(6,56) if attached else Vector2(-2,190)
	if assist and not shop:
		motion_speed = 0
		if distance_to_stop(attached)<1.3:
			if paid<0:
				shop = true
			elif fork>0.12:
				fork = maxf(0.1,fork-dt*1.6)
			else:
				transfer()
		elif attached and fork<0.68:
			fork += dt*1.55
		else:
			var waypoint := dest
			for i in range(5):
				var p: Array = data.driveLine[4-i if attached else i]
				if (attached and p[1]<tractor.y-1) or (not attached and p[1]>tractor.y+1):
					waypoint = Vector2(p[0],p[1])
					break
			bearing = atan2(waypoint.x-tractor.x,tractor.y-waypoint.y)
			motion_speed = minf(vmax,distance_to_stop(attached)*1.6)
	elif not shop:
		var accel := float(Input.is_key_pressed(KEY_W))-0.55*float(Input.is_key_pressed(KEY_S))
		motion_speed = move_toward(motion_speed,accel*vmax*(0.22 if attached and fork<0.25 else 1.0),dt*5)
		bearing += (float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)))*dt*minf(1.1,absf(motion_speed)*0.45)*signf(motion_speed)
		fork = clampf(fork+1.5*dt*(float(Input.is_key_pressed(KEY_I))-float(Input.is_key_pressed(KEY_K))),0.05,2.8)
	else:
		motion_speed = 0
	var next := tractor+Vector2(sin(bearing),-cos(bearing))*motion_speed*dt
	var can_drive: bool = next.x>=data.gridAxis.front()+4 and next.x<=data.gridAxis.back()-4 and next.y>=data.gridAxis.front()+4 and next.y<=data.gridAxis.back()-4
	for along in [-1.55,0.0,1.55]:
		for across in [-0.9,0.0,0.9]:
			var sample_pos := next+Vector2(across,along).rotated(bearing)
			if blocked(Vector3(sample_pos.x,0,sample_pos.y)):
				can_drive = false
	if can_drive:
		tractor = next
	else:
		motion_speed = 0
		assist = false
	var base := Vector3(tractor.x,0,tractor.y)
	base.y = terrain(base)+0.14
	for j in range(20,parts.size()):
		parts[j].visible = j==20+make or (j>=23 and j<=25) or (paid>=0 and j==26+paid)
		parts[j].position = base
		parts[j].rotation = Vector3(0,-bearing,0)
	parts[23].position.y += fork
	var tilt := atan2(fork-1.04,2.31)
	for j in [24,25]:
		parts[j].position.y += 1.53
		parts[j].rotation.x = tilt
		parts[j].scale.z = 2.31/(2.36*cos(tilt))
	if paid>=0:
		if attached:
			parts[26+paid].position += Vector3(0,fork+0.08,-2.97).rotated(Vector3.UP,-bearing)
		else:
			var pickup := Vector3(-2,0,193)
			pickup.y = terrain(pickup)+0.155
			parts[26+paid].position = pickup
			parts[26+paid].rotation.y = PI
	cam.position = base+(Vector3(0,19,0) if aerial else Vector3(0,6.3,9).rotated(Vector3.UP,-bearing))
	cam.rotation = Vector3(-PI/2,0,0) if aerial else Vector3(-0.48,-bearing,0)
	var target := "Tunet" if attached else "Bygdehandel"
	label.text = "%s   %s kr    %s %.0f m    Gafler %.2f m    %s" % [spec[0],balance,target,distance_to_stop(attached),fork,"Auto" if assist else "Manuell"]
	label.text += "\nWASD kjør   I/K løft/senk   E butikk   F last/loss   J auto   V visning   C merke   R til tunet   L av   Mellomrom brems"
	if paid>=0:
		label.text += "\n%s %s" % ["På gaflene" if attached else "Klar til henting",data.goods[paid][0]]
	if shop:
		label.text += "\n\nBYGDEHANDEL   Velg med talltastene   Esc lukker"
		for i in range(6):
			label.text += "\n%s   %s   %s kr" % [i+1,data.goods[i][0],data.goods[i][1]]
	for i in range(6):
		if stock[i]>0:
			label.text += "\nPå gården   %s × %s" % [data.goods[i][0],stock[i]]

func _ready():
	data = JSON.parse_string(FileAccess.get_file_as_string("res://tun.json"))
	for raw in data.groups:
		var vertices := PackedVector3Array()
		var colors := PackedColorArray()
		for i in range(0,raw.size(),6):
			vertices.append(Vector3(raw[i],raw[i+1],raw[i+2]))
			colors.append(Color(raw[i+3],raw[i+4],raw[i+5]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		var asset := ArrayMesh.new()
		asset.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var obj := MeshInstance3D.new()
		obj.mesh = asset
		obj.material_override = mat
		add_child(obj)
		parts.append(obj)
	for j in range(3,parts.size()):
		parts[j].visible = false
	original_grass = parts[19].mesh
	parts[19].visible = true
	reset_lawn()
	gate = vec(data.door)
	parts[2].position = vec(data.crate)
	add_child(cam)
	cam.current = true
	add_child(label)
	label.position = Vector2(18,18)
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.add_theme_constant_override("shadow_offset_y",2)
	view(0)

func view(m: int):
	mode = m
	cam.position = [Vector3(0,77,105),Vector3(10,1.7,-0.8),Vector3(0,141,0)][m]
	yaw = [0.0,0.22,0.0][m]
	pitch = [-0.64,0.0,-1.569][m]
	speed_y = 0
	if mode==1:
		cam.position.y = terrain(cam.position)+1.8

func dist(p: Vector3) -> float:
	return Vector2(cam.position.x-p.x,cam.position.z-p.z).length()

func blocked(p: Vector3) -> bool:
	for a in data.walls:
		if (inside<0 and a[5]>=4) or (inside>=0 and a[5]!=inside+4):
			continue
		if opened and a[5] == 1:
			continue
		var q := Vector2(p.x-a[0],p.z-a[1]).rotated(-a[2])
		if abs(q.x)<a[3]*0.5+0.31 and abs(q.y)<a[4]*0.5+0.31:
			return true
	return false

func _input(e):
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		yaw += e.relative.x*0.005
		pitch = clampf(pitch-e.relative.y*0.005,-1.57,1.44)
	if e is InputEventKey and e.pressed and not e.echo:
		if haul:
			logistics_key(e.keycode)
			return
		if e.keycode==KEY_L and not riding and not carrying:
			if inside>=0:
				leave()
			haul = true
			return
		if riding:
			mower_command(e.keycode)
			return
		if e.keycode==KEY_G and not carrying:
			if inside>=0:
				leave()
			riding = true
			return
		if e.keycode in [KEY_5,KEY_6,KEY_7]:
			overhead = false
			visit([0,3,5][int(e.keycode)-int(KEY_5)])
			return
		if inside>=0:
			match e.keycode:
				KEY_E, KEY_V: leave()
				KEY_Q: visit([1,2,0,4,3,5][inside])
				KEY_P:
					overhead = not overhead
					if not overhead:
						cam.position = saved_pos
					else:
						saved_pos = cam.position
			return
		if e.keycode==KEY_E and nearby()>=0 and not carrying:
			visit(nearby())
			return
		match e.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				view(0)
				var angle := float(e.keycode-KEY_1)*PI*0.5
				cam.position = Vector3(sin(angle)*105,81,cos(angle)*105)
				yaw = -angle
				pitch = -0.65
			KEY_M: parts[3].visible = not parts[3].visible
			KEY_V: view((mode+1)%3)
			KEY_R:
				carrying = false
				opened = false
				parts[2].position = vec(data.crate)
				view(1)
			KEY_SPACE:
				if mode==1 and cam.position.y<terrain(cam.position)+1.81:
					speed_y = 4.6
			KEY_E:
				if mode==1 and dist(gate)<4 and (not opened or dist(gate)>1):
					opened = not opened
			KEY_F:
				if mode==1 and carrying:
					var p := cam.position + Vector3(sin(yaw),0,-cos(yaw))*1.25
					if not blocked(p):
						carrying = false
						p.y = terrain(p)+0.12
						parts[2].position = p
				elif mode==1 and dist(parts[2].position)<2.6:
					carrying = true

func _process(delta):
	if haul:
		freight(minf(delta,0.05))
		return
	if riding:
		drive(minf(delta,0.05))
		return
	if inside>=0:
		interior(minf(delta,0.05))
		return
	var standing := cam.position.y<=terrain(cam.position)+1.801
	var dt := minf(delta,0.05)
	var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var speed := 6.0 if Input.is_key_pressed(KEY_SHIFT) else 3.1
	move = move.normalized().rotated(Vector3.UP,-yaw)*dt*(speed if mode==1 else 30.0)
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var p := cam.position+move*axis
		if mode!=1 or not blocked(p):
			cam.position = p
	cam.rotation = Vector3(pitch,-yaw,0)
	if mode==1:
		speed_y -= 11*dt
		var foot := terrain(cam.position)+1.8
		if standing:
			cam.position.y = foot
		cam.position.y = maxf(foot,cam.position.y+speed_y*dt)
		if cam.position.y<=foot+0.001:
			speed_y = 0
		if carrying:
			parts[2].position = cam.position+Vector3(sin(yaw)*1.18,-1.05,-cos(yaw)*1.18)
	parts[2].visible = not carrying or mode==1
	parts[1].visible = not opened
	var q := Vector2(parts[2].position.x-129*22.0/130,parts[2].position.z+22).rotated(-deg_to_rad(15))
	var task := "Hent kassen og bær den inn gjennom midtporten i nordbygget."
	if not carrying and abs(q.x)<18 and abs(q.y)<7.6:
		task = "Levert!"
	label.text = "NYHUS   /   0.5   M grenser   V visning     WASD gå     Dra for å se     Shift løp     Mellomrom hopp     E port     F kasse     R start     %s FPS\n%s" % [Engine.get_frames_per_second(),task]

	label.text += "\nAnslått terrenghøyde %.1f moh." % (terrain(cam.position)+222.0)

	label.text += "\n5 Våningshus     6 Kårhus     7 Minilager øst     G gressklipper   L traktor og butikk"
