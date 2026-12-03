extends RefCounted
const WAKING := {"Lily":"Hey, you're awake! Worn out, huh? (She smiles.) Want to sleep a little longer?", "Qi":"There's still time. Here, another blanket. I'll wake you when training starts.", "Luca":"Tired? Rest is essential! Between us, how about another nap? The captain won't notice!", "Naib":"You look tired. Rest will help your game. Want a little longer? ...Sorry. I didn't mean to sound like I'm ordering you back to work."}

static func line(who:String,words:String,target:String)->Dictionary:
	return {"speaker":who,"text":words,"next":target,"background":"gate"}

static func rest_choice(node:Dictionary)->Dictionary:
	node.options=[{"text":"Yes, rest (+3 Health)","next":"sleep"},{"text":"No, back to base","next":"exit"}]
	return node

static func dorm()->Dictionary:
	return {"start":rest_choice(line("narrator","Would you like to rest?","")), "wake":{}, "last":line("Naib","Training starts soon. I know it's tough. Hang in there a little longer.","exit")}

static func cafe(index:int)->Dictionary:
	var aunt:=[["narrator","Shiyi usually cooks, but everyone is busy preparing for the season. Today you and Luca head to the cafeteria to order lunch."],["player","Hello! Could we order six lunch boxes? How much do we owe you?"],["Cafeteria Aunt","Oh, you're with OPH! I haven't seen you before. The new kid? You're looking a little thin. Here, let me give you an extra scoop."],["Luca","I'm still a student! I'm growing too!"],["Luca","(Quietly) She cooks for the base. Back when things were rough, she'd pay for ingredients herself so we could eat well."]]
	var dinner:=[["narrator","Before you joined, Shiyi was the only Chinese player on the team. Meals got a lot better when she arrived. Lately she's been out visiting an old friend."],["Luca","I miss Shiyi. I miss her cooking. We just finished practice and I'm starving..."],["Lily","Same. When she's away, it feels like there's something missing in my stomach."],["Naib","...I could cook."],["Lily, Luca & You","You can?!"],["narrator","Nobody ever explained exactly what happened that evening. When Shiyi came home, the kitchen was an absolute disaster."]]
	var script:Array=[aunt,dinner][index]
	var nodes:Dictionary={}
	for i in script.size():
		nodes["start" if i==0 else str(i)]=line(script[i][0],script[i][1],"drop" if i==script.size()-1 else str(i+1))
	nodes.drop=line("narrator","You take a moment to enjoy the meal.","exit")
	return nodes

