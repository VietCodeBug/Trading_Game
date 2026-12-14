extends SceneTree
# End effector, elbow hint, outgoing and incoming Bezier handles in stage pixels.
const POSES = {
 "wave":[365,372,419,541,42,-77,68,42],
 "invite":[286,433,391,517,8,-89,93,-8],
 "pointUp":[383,383,407,533,42,-68,56,38],
 "cheer":[352,388,399,530,29,-73,69,42],
 "giggle":[559,377,450,548,-24,-64,-64,28],
 "heart":[536,460,405,538,-12,-60,-42,-4],
 "chin":[553,400,464,555,-12,-78,-58,12],
 "hair":[434,325,385,506,28,-78,57,43],
 "hip":[503,513,363,482,-4,-49,-30,-23],
 "back":[566,522,425,505,-24,-41,-76,-39],
 "point":[467,544,383,511,6,-26,-12,-20],
 "tap":[433,569,343,539,-1,-3,-1,-3]
}
func _init():
 var data = {}
 for key in POSES:
  var a = POSES[key]
  var wrist = Curve2D.new()
  wrist.bake_interval = 0.5
  wrist.add_point(Vector2(433,570),Vector2.ZERO,Vector2(a[4],a[5]))
  wrist.add_point(Vector2(a[0],a[1]),Vector2(a[6],a[7]))
  var track = []
  var shoulder = Vector2(551,389)
  var home = Vector2(343,539)
  var end = Vector2(a[2],a[3])
  var small = key in ["tap","point"]
  for i in range(25):
   var t = i/24.0
   var w = wrist.sample_baked(t*wrist.get_baked_length(),true)
   var weight = sin(PI*t)
   var elbow = home.lerp(end,t)+Vector2(-15,-5)*weight
   if small: elbow = home.lerp(end,t)
   # Soft two-bone distance projection. Preserve foreshortening at either end.
   var upper = lerpf(home.distance_to(shoulder),end.distance_to(shoulder),t)
   var fore = lerpf(95.0,Vector2(a[0],a[1]).distance_to(end),t)
   if not small:
    for k in range(6):
     elbow = elbow.lerp(w+(elbow-w).normalized()*fore,0.24*weight)
     elbow = elbow.lerp(shoulder+(elbow-shoulder).normalized()*upper,0.18*weight)
   for v in [elbow.x,elbow.y,w.x,w.y]:
    track.append(roundi(v*10))
  data[key] = track
 var f = FileAccess.open("res://tracks.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(data))
 f.close()
 quit()
