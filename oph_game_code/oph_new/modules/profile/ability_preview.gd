extends RefCounted
# Preview tuning only. Never persist projections as match history or award progress.
const ROLE := {"修机位":"decode","辅助位":"assist","干扰位":"kite","救援位":"rescue","牵制位":"kite","Decoder":"decode","Support":"assist","Disruptor":"kite","Rescuer":"rescue","Kiter":"kite"}
const CONTACT := {"Naib":["rescue","kite"],"Qi":["kite","kite"],"Luca":["decode","kite"],"Lily":["assist","kite"]}
const AXES := ["Avg. Score","Escape Rate","Avg. Kite Time","Avg. Heals","Avg. Rescues","Avg. Decode"]
const LIMITS := [12000.0,100.0,120.0,5.0,4.0,300.0]
const UNITS := [" pts","%"," s","","","%"]

static func initial(position: String, member: String) -> Dictionary:
	var points := {"decode":4,"assist":4,"rescue":4,"kite":4}
	if ROLE.has(position): points[ROLE[position]] = 9
	for key in CONTACT.get(member,[]): points[key] += 1
	return points

static func projection(a: Dictionary) -> Array:
	var total := float(a.decode+a.assist+a.rescue+a.kite)
	return [3500+total*130,30+total,12+a.kite*7,0.3+a.assist*0.3,0.2+a.rescue*0.2,45+a.decode*18]
