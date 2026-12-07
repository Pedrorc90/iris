extends SceneTree
## Genera scenes/player/iris_animations.tres (AnimationLibrary) desde la tabla de poses de abajo.
## Uso: godot --headless --path . --script res://tools/build_iris_animations.gd
## Para ajustar una pose, cambia la tabla y vuelve a ejecutarlo; no edites el .tres a mano.
##
## Ángulos en grados sobre la pose de reposo del rig; positivo = sentido horario en pantalla
## (con Iris mirando a la derecha: brazos y piernas hacia atrás). «hips_y» sube (−) o baja (+) la cadera, en px del rig.
## «fork» es el ángulo del diapasón tal como se ve (0 = púas arriba, 90 = al frente, 180 = púas abajo; si falta, el
## de reposo, 160), no el del hueso: el generador le resta el de reposo y el giro del brazo y la mano.
## Las animaciones van a saltos (claves sin interpolar), como dibujo hecho a mano.

const OUT := "res://scenes/player/iris_animations.tres"
const IRIS_SCRIPT := "res://scripts/player/iris.gd"
## Ruta del Skeleton2D desde Iris, que es la raíz del AnimationPlayer.
const SKELETON := "Body/Rig/Skeleton/"
const BONE_PATHS := {
	"hips": "Hips",
	"torso": "Hips/Torso",
	"head": "Hips/Torso/Head",
	"cloak": "Hips/Torso/Cloak",
	"arm_back_upper": "Hips/Torso/ArmBackUpper",
	"arm_back_lower": "Hips/Torso/ArmBackUpper/ArmBackLower",
	"hand_back": "Hips/Torso/ArmBackUpper/ArmBackLower/HandBack",
	"arm_front_upper": "Hips/Torso/ArmFrontUpper",
	"arm_front_lower": "Hips/Torso/ArmFrontUpper/ArmFrontLower",
	"hand_front": "Hips/Torso/ArmFrontUpper/ArmFrontLower/HandFront",
	"fork": "Hips/Torso/ArmFrontUpper/ArmFrontLower/HandFront/Fork",
	"leg_back_thigh": "Hips/LegBackThigh",
	"leg_back_shin": "Hips/LegBackThigh/LegBackShin",
	"leg_front_thigh": "Hips/LegFrontThigh",
	"leg_front_shin": "Hips/LegFrontThigh/LegFrontShin",
}
const HIPS_REST := Vector2(0, -110.7)
## Ángulo tal como se ve del diapasón en reposo: fork.svg lo dibuja girado 160° (abajo y adelante).
const FORK_REST := 160.0
## Fotogramas por segundo de todas las animaciones salvo el reposo.
const FPS := 12.0

# --- Poses sueltas ----------------------------------------------------------------------------------

const REST := {}
const NOTE := { "torso": -4, "arm_front_upper": -45, "arm_front_lower": -10, "fork": 25,
	"leg_front_thigh": -12, "leg_back_thigh": 10, "cloak": 6 }
const JUMP_UP := { "torso": 8, "head": 4, "leg_front_thigh": -60, "leg_front_shin": 75, "leg_back_thigh": -30,
	"leg_back_shin": 65, "arm_back_upper": -35, "arm_back_lower": -20, "cloak": -6, "hips_y": 0 }
const FALL := { "torso": -2, "leg_front_thigh": -10, "leg_front_shin": 10, "leg_back_thigh": 12,
	"leg_back_shin": 15, "arm_back_upper": -95, "arm_back_lower": -20, "arm_front_upper": -15, "cloak": 35 }
const WRAPPED := { "head": 12, "torso": 6, "cloak": -45, "arm_back_upper": -50, "arm_back_lower": -40,
	"arm_front_upper": -10, "leg_front_thigh": -6, "leg_front_shin": 12, "leg_back_shin": 10, "hips_y": 6 }

# Golpes: anticipación, activo y primer fotograma de recuperación. La recuperación vuelve al reposo.
const ATTACKS := {
	"attack_1": [
		{ "torso": -5, "arm_front_upper": -60, "arm_front_lower": -20, "fork": -40, "cloak": 4 },
		{ "torso": 8, "arm_front_upper": -20, "arm_front_lower": 10, "fork": 100, "leg_front_thigh": -15, "cloak": 12 },
		{ "torso": 5, "arm_front_upper": -25, "arm_front_lower": 5, "fork": 70, "leg_front_thigh": -10, "cloak": 8 },
	],
	"attack_2": [
		{ "torso": -8, "arm_front_upper": -80, "arm_front_lower": -25, "fork": -60, "leg_back_thigh": 10, "cloak": 6 },
		{ "torso": 10, "arm_front_upper": 0, "arm_front_lower": 15, "fork": 115, "leg_front_thigh": -20, "leg_back_thigh": 15, "cloak": 15 },
		{ "torso": 6, "arm_front_upper": -15, "arm_front_lower": 8, "fork": 80, "leg_front_thigh": -12, "cloak": 10 },
	],
	"attack_3": [
		{ "torso": -12, "arm_front_upper": -100, "arm_front_lower": -30, "fork": -80, "leg_back_thigh": 15, "hips_y": -6, "cloak": 10 },
		{ "torso": 14, "arm_front_upper": 10, "arm_front_lower": 20, "fork": 125, "leg_front_thigh": -28, "leg_front_shin": 20,
			"leg_back_thigh": 22, "hips_y": 8, "cloak": 22 },
		{ "torso": 9, "arm_front_upper": -5, "arm_front_lower": 12, "fork": 95, "leg_front_thigh": -18, "leg_front_shin": 12,
			"leg_back_thigh": 14, "hips_y": 5, "cloak": 14 },
	],
	"down_attack": [
		{ "torso": -6, "arm_front_upper": -70, "arm_front_lower": -20, "fork": 140, "leg_front_thigh": -40, "leg_front_shin": 50,
			"leg_back_thigh": -20, "leg_back_shin": 45, "cloak": -10 },
		{ "torso": 6, "arm_front_upper": 10, "arm_front_lower": 0, "fork": 180, "leg_front_thigh": -45, "leg_front_shin": 60,
			"leg_back_thigh": -25, "leg_back_shin": 55, "cloak": 25 },
		{ "torso": 4, "arm_front_upper": 0, "arm_front_lower": 0, "fork": 160, "leg_front_thigh": -35, "leg_front_shin": 45,
			"leg_back_thigh": -15, "leg_back_shin": 40, "cloak": 15 },
	],
	"finisher": [
		{ "torso": -15, "head": -8, "arm_front_upper": -120, "arm_front_lower": -35, "fork": -86, "leg_back_thigh": 18, "hips_y": -8, "cloak": 12 },
		{ "torso": 18, "arm_front_upper": 15, "arm_front_lower": 25, "fork": 130, "leg_front_thigh": -32, "leg_front_shin": 25,
			"leg_back_thigh": 26, "hips_y": 10, "cloak": 28 },
		{ "torso": 12, "arm_front_upper": 0, "arm_front_lower": 15, "fork": 105, "leg_front_thigh": -22, "leg_front_shin": 15,
			"leg_back_thigh": 18, "hips_y": 7, "cloak": 18 },
	],
}

# --- Ciclos -----------------------------------------------------------------------------------------

## Respiración: 6 fotogramas a 8 fps.
const IDLE := [
	{ "hips_y": 0 }, { "hips_y": -1, "torso": -1 }, { "hips_y": -2, "torso": -2, "head": -1, "cloak": -1 },
	{ "hips_y": -2, "torso": -2, "head": -1, "cloak": -1 }, { "hips_y": -1, "torso": -1 }, { "hips_y": 0 },
]
const RUN_FRONT_THIGH := [-45, -28, 0, 25, 40, 25, 0, -28]
const RUN_FRONT_SHIN := [10, 35, 60, 45, 20, 5, 0, 5]
const RUN_HIPS := [0, -4, -6, -4, 0, -4, -6, -4]
const RUN_CAPE := [4, 7, 5, 8, 4, 7, 5, 8]
const STUN := [
	{ "head": 20, "torso": 10, "arm_front_upper": 15, "arm_back_upper": 10, "hips_y": 6, "cloak": 4 },
	{ "head": 24, "torso": 12, "arm_front_upper": 18, "arm_back_upper": 12, "hips_y": 7, "cloak": 2 },
	{ "head": 20, "torso": 10, "arm_front_upper": 15, "arm_back_upper": 10, "hips_y": 6, "cloak": 4 },
	{ "head": 16, "torso": 8, "arm_front_upper": 12, "arm_back_upper": 8, "hips_y": 5, "cloak": 6 },
]
const HURT := [
	{ "torso": -15, "head": -10, "arm_front_upper": 20, "arm_back_upper": 25, "hips_y": -6, "cloak": 15 },
	{ "torso": -10, "head": -6, "arm_front_upper": 12, "arm_back_upper": 15, "hips_y": -3, "cloak": 10 },
	{ "torso": -4, "head": -2, "arm_front_upper": 4, "arm_back_upper": 5, "hips_y": -1, "cloak": 4 },
]


func _init() -> void:
	var iris: Node = load(IRIS_SCRIPT).new()
	var attack_frames := [iris.attack_windup_frames, iris.attack_active_frames, iris.attack_recovery_frames]
	var down_frames := [iris.attack_windup_frames, iris.down_attack_active_frames, iris.attack_recovery_frames]
	var finisher_frames := [iris.finisher_windup_frames, iris.finisher_active_frames, iris.finisher_recovery_frames]
	var wrap_frames := maxi(roundi(iris.wrap_time * FPS), 1)
	iris.free()

	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _make(IDLE, 8.0, true))
	lib.add_animation("run", _make(_run_frames(), FPS, true))
	lib.add_animation("jump_up", _make([JUMP_UP], FPS, true))
	lib.add_animation("fall", _make([FALL], FPS, true))
	lib.add_animation("note", _make([NOTE], FPS, true))
	lib.add_animation("wrap", _make(_ease_to(REST, WRAPPED, wrap_frames), FPS, false))
	lib.add_animation("hurt", _make(HURT, FPS, false))
	lib.add_animation("stun", _make(STUN, 8.0, true))
	for anim_name: String in ATTACKS:
		var frames := attack_frames
		if anim_name == "down_attack":
			frames = down_frames
		elif anim_name == "finisher":
			frames = finisher_frames
		lib.add_animation(anim_name, _make(_attack_frames(ATTACKS[anim_name], frames), FPS, false))
	var err := ResourceSaver.save(lib, OUT)
	print("iris_animations: %d animaciones en %s (%s)" % [lib.get_animation_list().size(), OUT, error_string(err)])
	quit(0 if err == OK else 1)


## Golpe: la anticipación llega a su pose, el activo la mantiene y la recuperación vuelve al reposo.
func _attack_frames(poses: Array, counts: Array) -> Array:
	var out: Array = []
	out.append_array(_ease_to(REST, poses[0], counts[0]))
	for i in counts[1]:
		out.append(poses[1])
	out.append(poses[2])
	if counts[2] > 1:
		out.append_array(_ease_to(poses[2], REST, counts[2] - 1))
	return out


## n fotogramas que van de a a b; el último es b.
func _ease_to(a: Dictionary, b: Dictionary, n: int) -> Array:
	var out: Array = []
	for i in n:
		var t := float(i + 1) / n
		var pose := {}
		for key in _keys(a, b):
			pose[key] = lerpf(_val(a, key), _val(b, key), t)
		out.append(pose)
	return out


func _run_frames() -> Array:
	var out: Array = []
	var n := RUN_FRONT_THIGH.size()
	for i in n:
		var j := (i + n / 2) % n  # la pierna de atrás, medio ciclo desfasada
		out.append({
			# Torso inclinado y cabeza que lo compensa: la cara queda nivelada, mirando adonde va.
			"torso": 13, "head": -11,
			"leg_front_thigh": RUN_FRONT_THIGH[i], "leg_front_shin": RUN_FRONT_SHIN[i],
			"leg_back_thigh": RUN_FRONT_THIGH[j], "leg_back_shin": RUN_FRONT_SHIN[j],
			"arm_back_upper": -RUN_FRONT_THIGH[i] * 0.9, "arm_back_lower": -35,
			# El diapasón va adelantado, como una lanza, no colgando: es su herramienta.
			"arm_front_upper": -40 + RUN_FRONT_THIGH[i] * 0.1, "arm_front_lower": -30, "fork": 35,
			"hips_y": RUN_HIPS[i], "cloak": RUN_CAPE[i],
		})
	return out


## Animación a saltos: una clave por fotograma en cada hueso, sin interpolar.
func _make(frames: Array, fps: float, loop: bool) -> Animation:
	var anim := Animation.new()
	anim.length = frames.size() / fps
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim.step = 1.0 / fps
	for bone: String in BONE_PATHS:
		var track := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track, NodePath(SKELETON + BONE_PATHS[bone] + ":rotation"))
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_NEAREST)
		anim.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
		for i in frames.size():
			var deg := _val(frames[i], bone)
			if bone == "fork":
				deg -= FORK_REST + _val(frames[i], "arm_front_upper") + _val(frames[i], "arm_front_lower") 					+ _val(frames[i], "hand_front")
			anim.track_insert_key(track, i / fps, deg_to_rad(deg))
	var hips := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(hips, NodePath(SKELETON + "Hips:position"))
	anim.track_set_interpolation_type(hips, Animation.INTERPOLATION_NEAREST)
	anim.value_track_set_update_mode(hips, Animation.UPDATE_DISCRETE)
	for i in frames.size():
		anim.track_insert_key(hips, i / fps, HIPS_REST + Vector2(0, frames[i].get("hips_y", 0.0)))
	return anim


## Valor de una clave de pose; el diapasón, si falta, en su ángulo de reposo.
func _val(pose: Dictionary, key: String) -> float:
	return pose.get(key, FORK_REST if key == "fork" else 0.0)


func _keys(a: Dictionary, b: Dictionary) -> Array:
	var keys := a.keys()
	for k in b.keys():
		if not k in keys:
			keys.append(k)
	return keys
