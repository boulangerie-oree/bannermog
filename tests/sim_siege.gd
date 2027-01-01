extends SceneTree
func _init():
	for s in 6:
		for n in [[20,14],[26,20]]:
			var b := Battle.new([{"army":"valbrume","count":n[0],"site":{"place":"fort"}},{"army":"bandits","count":n[1]}],s+1)
			var down := -1.0; var t0=Time.get_ticks_msec()
			while b.winner()<0 and b.time<300:
				b.step({},1/60.0)
				if down<0 and not b.fort.shut(): down=b.time; print("   porte %.0f  %d/%d"%[down,b.active_count(0),b.active_count(1)])
			print("%s gagnant %d en %.0f s  reste %d/%d  %.2f ms/pas"%[n,b.winner(),b.time,b.active_count(0),b.active_count(1),(Time.get_ticks_msec()-t0)/(b.time*60)])
	quit()
