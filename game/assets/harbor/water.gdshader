shader_type spatial;
render_mode unshaded, cull_back;

// The quay is a shallow, sheltered anchorage. Derivatives are precomputed so
// ripples only take three filtered reads even in Compatibility mode.
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D cumulus : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir;
uniform float wind_phase;
uniform float daylight;
uniform float dusk;
uniform float weather_dim;
uniform vec2 mooring;
varying vec3 point;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec2 p = point.xz;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - point);
	mat2 turn = mat2(vec2(.8,.6),vec2(-.6,.8));
	// Integer numbers of tiles per wind cycle keep the wrap continuous.
	vec3 a = texture(ripples, p*vec2(.062,.13)+wind_phase*vec2(70.,-181.)).rgb-.5;
	vec3 b = texture(ripples, turn*p*vec2(.17,.31)+wind_phase*vec2(-111.,278.)).rgb-.5;
	vec3 c = texture(ripples, p*vec2(.41,.92)+wind_phase*vec2(10.,461.)).rgb-.5;
	vec2 slope = (a.xy*.32 + b.xy*turn*.21 + c.xy*.14)*(1.45-.45*weather_dim);
	vec3 n = normalize(vec3(slope.x,1.,slope.y*1.28));
	vec3 ray = reflect(-eye,n);
	float elevation = max(.0,ray.y);
	float lon = atan(ray.x,ray.z+.000001)/TAU;
	float v = 1.-asin(min(elevation,1.))*2./PI;
	// The same two banks as the sky. Extra blur represents surface roughness.
	float high = textureLod(cumulus, vec2(lon+.186+wind_phase*2.,v*.73+.207),4.).r;
	float low = textureLod(cumulus, vec2(lon+.846+wind_phase*5.,v*.956-.003),3.).r;
	float cloud = mix(high*.75,1.,low)*smoothstep(.035,.14,elevation);
	float facing = clamp(dot(ray,sun_dir),0.,1.);
	vec3 horizon = mix(vec3(.74,.85,.96),vec3(1.,.73,.49),dusk*facing);
	vec3 sky = mix(horizon,vec3(.24,.52,.81),smoothstep(.0,.63,elevation));
	sky = mix(sky,vec3(.97,.94,.89),cloud*.85);
	sky = mix(vec3(.09,.16,.26),sky*mix(.68,1.,weather_dim),daylight);
	vec3 base = mix(vec3(.01,.52,.52),vec3(.016,.21,.32),
			smoothstep(1.,24.,point.z-44.+3.*a.b));
	base *= (1.+a.b*.38+b.b*.22)*(.28+.72*daylight)*(.72+.28*weather_dim);
	float fresnel = .065+.82*pow(1.-clamp(dot(eye,n),0.,1.),4.);
	vec3 sea = mix(base,sky,fresnel);
	float glitter = .24*pow(facing,38.)+1.7*pow(facing,480.)+4.5*pow(facing,2100.);
	sea += mix(vec3(1.,.94,.77),vec3(1.,.67,.31),dusk)*glitter*weather_dim*weather_dim*daylight;
	// Contact darkening under the stationary launch.
	vec2 offset = p-mooring;
	float d = length(vec2(dot(offset,vec2(.958,.286))*.42,dot(offset,vec2(-.286,.958))));
	sea *= .43+.57*smoothstep(.72,1.54,d+.18*b.b);
	// Project the fixed lighthouse and the moored hull onto broken ripples.
	vec2 delta = p-CAMERA_POSITION_WORLD.xz;
	float az = delta.x/max(delta.y,.01) + .18*slope.x;
	float tower = (59.-CAMERA_POSITION_WORLD.x)/max(96.-CAMERA_POSITION_WORLD.z,.1);
	float streak = abs(az-tower);
	float along = (96.-CAMERA_POSITION_WORLD.z)/max(delta.y,.01);
	float projected_y = (along-1.)*(CAMERA_POSITION_WORLD.y-point.y)+slope.y*23.;
	float mask = smoothstep(1.,1.3,along)*smoothstep(-.2,1.,projected_y);
	sea = mix(sea,sky*.35,.52*mask*(1.-smoothstep(.024,.076,streak))*(1.-smoothstep(11.,16.,projected_y)));
	sea += vec3(1.,.66,.24)*(1.-daylight)*mask*(1.-smoothstep(.004,.035,streak))*(1.-smoothstep(1.,8.,abs(projected_y-13.85)));
	float ratio = (mooring.y-CAMERA_POSITION_WORLD.z)/max(delta.y,.01);
	float h = (ratio-1.)*(CAMERA_POSITION_WORLD.y-point.y)+slope.y*2.5;
	float x = abs(CAMERA_POSITION_WORLD.x+delta.x*ratio-mooring.x+slope.x*2.);
	float hull = (1.-smoothstep(1.9,2.5,x))*(1.-smoothstep(.3,.85,h));
	float cabin = (1.-smoothstep(.7,1.3,x))*(1.-smoothstep(1.3,2.,h));
	vec3 mirror = mix(vec3(.02,.09,.12),sky*.62,smoothstep(.4,1.,h));
	sea = mix(sea,mirror,.56*max(hull,cabin)*smoothstep(1.,1.1,ratio));
	ALBEDO = OUTPUT_IS_SRGB ? sea : pow(max(sea,vec3(.0)),vec3(2.2));
}
