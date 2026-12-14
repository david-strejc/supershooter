extends RefCounted

const GROUND = ["hound","borer","scuttle","weaver"]
const AIR = ["kitehawk","medusa","oracle","dirigible"]
const GUIDE = {
	"hound":["RED HOUND","Crouches, then leaps towards your last position. Dash beneath the jump."],
	"borer":["BORER","Drills into the deck and resurfaces under a marked spot. Move when the ring lights up."],
	"scuttle":["SCUTTLE","Closes its shell between volleys. Shock or a katana strike breaks its guard."],
	"weaver":["WEAVER","Lays two delayed clock mines on either side of your landing. Hold the centre."],
	"kitehawk":["KITEHAWK","Commits to a diving pass. Jump after its red sight locks."],
	"medusa":["MEDUSA","Discharges a ring of cold sparks. Slip through the rotating gaps."],
	"oracle":["ORACLE","Blinks to the other side of its perch and fires a jamming cross."],
	"dirigible":["NIGHT GAS","Leads your movement with a corrosive spread. Reverse to dodge."]
}

static func populate(g):
	# Stagger ground and air waves on opposite ends of a span.
	var group = 0
	for i in range(1,g.lane_count-1):
		var p = g.platforms[i]
		if p.y-p.x<9 or (g.scene.mesa and i in [1,5,7]) or (not g.scene.mesa and i%2==0):
			continue
		var x = p.x+3.3
		var kind = (group+g.level+g.sector)%4
		group += 1
		if x<g.position2.x or p.y>=g.finish-14:
			continue
		g.spawn(GROUND[kind],Vector2(x,p.z+0.68),p.x+0.7,p.y-0.7)
		var perch = p.y-3.1
		g.spawn(AIR[(kind+g.sector)%4],Vector2(perch,p.z+5.25),p.x,p.y)

# The pivots are in model space. Mesh coordinates in imported Sculta solids
# share an origin, so each moving part must rotate about its own attachment.
const MOTION = {
	"front":[-0.18,-0.06,0.42,9.0],"rear":[0.21,0,-0.42,9.0],"arms":[0,0,0.23,7.0],
	"wing":[0,0,-0.42,13.0],"farwing":[0,0,0.39,13.0],"primary":[-0.4,0.65,0.34,25.0],
	"secondary":[-0.4,0.52,0.24,25.0],"jaw":[-0.29,0.07,0.23,7.0],"tail":[0.14,0,0.21,6.0],
	"claw":[0,-0.2,0.35,7.0],"payload":[0,0.12,0.18,4.0],"rudder":[0,0,0.1,8.0],
	"prop":[0.775,0.086,1.0,28.0],"fins":[0,0,0.12,9.0],"pinch":[0,0,0.13,11.0],
	"gear":[0,0,1.0,1.75],"other":[0,0,-1.0,1.75],"ring":[0,0,1.0,1.1],
	"fist":[0.45,0.25,0.21,5.0],"chin":[0,0,0.1,6.0],"flame":[0,0,0.05,31.0]
}

static func guarded(e):
	return e.timer>0.55 and e.stun<=0 and not (e.effect==1 and e.remaining>0)

static func rig(e):
	e.joints = []
	for part in e.node.find_children("*","MeshInstance3D",true,false):
		var key = String(part.name).to_lower()
		if key=="shell" and e.type=="scuttle":
			e.shell = part
		if not MOTION.has(key) or key=="other" and e.type!="sorter":
			continue
		var motion = MOTION[key]
		var pivot = Vector3(motion[0],motion[1],0)
		var spin = absf(motion[2])==1
		if spin:
			pivot = part.get_aabb().get_center()
		e.joints.append([part,pivot,motion,spin,key=="prop"])

static func animate(e,time,dt):
	if e.type=="scuttle":
		var hinge = Vector3(0.48,0.02,0)
		var tilt = move_toward(e.shell.rotation.z,0.0 if guarded(e) else -0.5,dt*5)
		var lid = Basis(Vector3.BACK,tilt)
		e.shell.transform = Transform3D(lid,hinge-lid*hinge)
	if e.stun>0:
		return
	var phase = time+e.home.x
	for joint in e.joints:
		var pivot = joint[1]
		var motion = joint[2]
		var cycle = phase*motion[3]
		var angle = (cycle if joint[3] else sin(cycle))*motion[2]
		var basis = Basis(Vector3.RIGHT if joint[4] else Vector3.BACK,angle)
		joint[0].transform = Transform3D(basis,pivot-basis*pivot)

static func tick(g,e,center,dt):
	var wind = e.timer<0.55 and e.timer>0
	var air = e.type in AIR
	var t = g.clock*3.1+e.home.x
	if air and e.type!="oracle" and (e.type!="kitehawk" or e.lock==Vector2.ZERO):
		e.p = e.home+Vector2(sin(t*0.68)*1.57,cos(t)*0.63)
	var delta = center-e.p
	if delta.length()>11 and e.timer>0 and e.lock==Vector2.ZERO:
		e.timer = maxf(e.timer,0.65)
		return
	if e.timer>0.55:
		e.dir = 1 if delta.x>0 else -1
	if wind and e.lock==Vector2.ZERO:
		e.lock = e.p.direction_to(center)
		e.goal = Vector2(clampf(center.x,e.left,e.right),e.home.y)
		e.start = e.p
		if e.type=="kitehawk":
			e.goal = e.start+e.lock*minf(8,e.start.distance_to(center)+0.4)
	e.node.rotation.y = PI if e.dir>0 else 0
	e.node.rotation.z = sin(t)*0.12 if air else 0.0
	if e.type=="borer" and wind:
		e.p.y = e.home.y-0.71*sin(PI*(0.55-e.timer)/0.55)
		g.line(e.goal+Vector2(-0.67,-0.5),e.goal+Vector2(0.67,-0.5),g.RED,0.045,5)
	if e.type=="hound" and wind:
		e.p.y = e.home.y-0.15*sin(PI*e.timer/0.55)
	if e.timer>0:
		return
	match e.type:
		"hound","kitehawk":
			var u = minf(1,-e.timer/0.76)
			if air:
				var perch = e.home+Vector2(sin(t*0.68)*1.57,cos(t)*0.63)
				var path = e.start.lerp(perch,smoothstep(0.5,1.0,u))
				e.p = path.lerp(e.goal,sin(PI*u))
				e.node.rotation.z = sin(TAU*u)*0.79
			else:
				e.p = e.start.lerp(e.goal,u)+Vector2(0,sin(PI*u)*2.65)
			if u<1:
				return
		"borer":
			e.p = e.goal
			g.explode(e.p)
			for side in [-1,1]:
				g.shots.append([e.p,Vector2(side*6,0.4),1.2,""])
		"scuttle":
			e.stun = 0.45
			for i in [-1,1]:
				g.shots.append([e.p,e.lock.rotated(i*0.17)*8,1.5,""])
		"weaver":
			for side in [-1,1]:
				g.mines.append([e.goal.x+side*2.35,e.p,0.98])
		"medusa":
			for i in 8:
				g.shots.append([e.p,Vector2.from_angle(t+i*TAU/8)*5,1.75,"CHILL"])
		"oracle":
			g.burst(e.p,g.CYAN,8)
			e.pattern += 1
			e.p = e.home+Vector2(-2 if e.pattern%2 else 2,0)
			for i in 4:
				g.shots.append([e.p,e.p.direction_to(center).rotated(i*PI/2)*7.5,1.3,"JAM"])
		"dirigible":
			var lead = e.p.direction_to(center+g.speed*0.23)
			for i in [-1,0,1]:
				g.shots.append([e.p,lead.rotated(i*0.26)*7.1,1.75,"CORROSION"])
	g.sound.play_fx("enemy",-14,0.77 if air else 0.59)
	e.timer = 2.45
	e.lock = Vector2.ZERO
