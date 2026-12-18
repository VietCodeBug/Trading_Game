extends SceneTree
## Offline optical lookup texture for the sky shader.
## godot --headless --script art_source/bake_clouds.gd -- /path/kloofendal_48d_partly_cloudy_puresky_4k.hdr
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or FileAccess.get_md5(args[0])!="816340c969d2e60d659051d13ac3c4dc":
		push_error("Expected Poly Haven Kloofendal 48d Partly Cloudy (Pure Sky) 4k HDR.")
		quit(1)
		return
	var hdri := Image.load_from_file(args[0])
	hdri.convert(Image.FORMAT_RGBF)
	var w := hdri.get_width()
	var h := hdri.get_height()/2
	var cloud := Image.create(w,h,false,Image.FORMAT_RGB8)
	for y in h:
		var v := float(y)/h
		for x in w:
			var u := float(x)/w
			var p := hdri.get_pixel(x,y)
			# The clear atmosphere has much more blue than red. Account for haze
			# and remove the original sun so the world light can travel independently.
			var haze := smoothstep(.65,1.,v)
			var radius := Vector2((u-.593)*2.,v-.469).length()
			var ratio := p.r/maxf(p.b,.001)
			var alpha := smoothstep(.354+haze*.174,.585+haze*.132,ratio)
			alpha *= smoothstep(.075,.16,radius) * (1.-smoothstep(.913,.962,v))
			var scattering := smoothstep(.16,.94,p.r-.16*haze)
			var rim := smoothstep(.6,1.64,p.r)
			cloud.set_pixel(x,y,Color(alpha,scattering,rim))
	var error := cloud.save_png("res://game/assets/harbor/cumulus.png")
	quit(error)
