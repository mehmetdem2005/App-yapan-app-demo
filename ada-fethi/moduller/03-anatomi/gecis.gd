extends RefCounted
## Spread the steep vertical segment over the lead-in. The original trajectory,
## contact weights and event clock are retained from sample 45 onward.
const START := 34
const END := 45

static func height(clip: Array, frame: float) -> float:
	var u := inverse_lerp(START,END,frame)
	var first: float = clip[START][1]
	var final_y: float = clip[END][1]
	var start_rate: float = (first-clip[START-1][1])*(END-START)
	var end_rate: float = (clip[END+1][1]-final_y)*(END-START)
	return lerpf(first,final_y,smoothstep(0.0,1.0,u))+u*(1.0-u)*lerpf(start_rate,-end_rate,u)
