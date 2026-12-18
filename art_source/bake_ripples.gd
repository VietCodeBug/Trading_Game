extends SceneTree
## godot --headless --script art_source/bake_ripples.gd
## Store two periodic derivatives and height. Sample as data, never as sRGB.
const SIZE := 512

func _initialize() -> void:
	var swell := FastNoiseLite.new()
	swell.seed = 3711
	swell.frequency = 0.038
	swell.fractal_octaves = 4
	swell.fractal_gain = 0.42
	var height := swell.get_seamless_image(SIZE, SIZE, false, false, 0.18)
	var waves := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for z in SIZE:
		for x in SIZE:
			var dx := height.get_pixel((x + 1) % SIZE, z).r - height.get_pixel(posmod(x - 1, SIZE), z).r
			var dz := height.get_pixel(x, (z + 1) % SIZE).r - height.get_pixel(x, posmod(z - 1, SIZE)).r
			waves.set_pixel(x, z, Color(.5 + 2.6 * dx, .5 + 2.6 * dz, height.get_pixel(x, z).r))
	quit(waves.save_png("res://game/assets/harbor/ripples.png"))
