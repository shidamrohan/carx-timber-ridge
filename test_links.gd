extends SceneTree

func _initialize():
	var failures := 0
	for file in ["res://upgrade/routes.gd","res://routes.gd"]:
		var roads=load(file).new()
		for id in range(8,roads.lines.size()):
			var line: PackedVector2Array=roads.lines[id]
			if line[0].distance_to(line[-1])<1: continue
			for p in [line[0],line[-1]]:
				var nearest := INF
				var dest := Vector2.ZERO
				var title := ""
				for other in roads.lines.size():
					if other==id: continue
					var path: PackedVector2Array=roads.lines[other]
					for i in range(1,path.size()):
						if p.distance_squared_to(path[i])>minf(near_or_limit(nearest),1000000.): continue
						var q := Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
						var d: float=p.distance_to(q)
						if d<nearest:
							nearest=d
							dest=q
							title=roads.NAMES[other]
				if nearest>6:
					failures+=1
					print(file," ",roads.NAMES[id]," ",p," to ",title," ",dest," gap ",nearest)
		print("Checked ",roads.lines.size())
	quit(failures)

func near_or_limit(d: float) -> float:
	return (d+50.)*(d+50.)
