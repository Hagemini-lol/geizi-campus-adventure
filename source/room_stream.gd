extends RefCounted
# Workers use per-job snapshots. Only the main thread creates scene nodes or GPU resources.
class Job:
	var ticket:=-1
	var input:Dictionary
	var output:Dictionary
	func build()->void:
		var school:=preload("res://school_3d.gd").new()
		school.room_plan(input)
		var dimensions:Vector2=input.dimensions/24.
		output={"books":school.books,"parts":school.parts,"width":dimensions.x,"depth":dimensions.y,"style":input.style}
		input={}

var jobs:Dictionary={}
var retired:Array=[]
var completed:=0

func request(id:String,room:Node2D,spec:Dictionary)->void:
	var job:=Job.new()
	var style:String=room.life_layout
	if style.is_empty():style="lab" if room.state.building=="B02" else ("office" if room.is_office else "class")
	job.input={"spec":spec.duplicate(true),"dimensions":room.dimensions,"is_office":room.is_office,"style":style,"furniture_footprints":room.furniture_footprints.duplicate()}
	jobs[id]=job
	job.ticket=WorkerThreadPool.add_task(job.build,false,"Room "+id)

func poll(id:String)->Dictionary:
	var job:Job=jobs[id]
	if not WorkerThreadPool.is_task_completed(job.ticket):return {}
	WorkerThreadPool.wait_for_task_completion(job.ticket)
	jobs.erase(id)
	completed+=1
	return job.output

func discard(id:String)->void:
	if jobs.has(id):
		retired.append(jobs[id])
		jobs.erase(id)

func reap()->void:
	for i in range(retired.size()-1,-1,-1):
		if WorkerThreadPool.is_task_completed(retired[i].ticket):
			WorkerThreadPool.wait_for_task_completion(retired[i].ticket)
			retired.remove_at(i)

func shutdown()->void:
	for job:Job in retired+jobs.values():WorkerThreadPool.wait_for_task_completion(job.ticket)
	retired.clear()
	jobs.clear()
