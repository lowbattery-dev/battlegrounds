class_name GunModel
extends Resource
## The look of one gun: its parts as meshes, and the points the hands, sights and effects need.
## Made by the Blender scripts in art/guns. How to make one: docs/GUNS.md.
##
## Gun space: x right, y up, -z towards the muzzle, in metres at true size.
## The origin is where the trigger finger rests.

## What the left hand does while nothing else is going on.
enum Hold {
	GUARD,     ## under a handguard
	FOREGRIP,  ## round an upright front grip
	PUMP,      ## on a sliding fore-end, and moves with it
	PISTOL,    ## wrapped round the right hand
	MAGAZINE,  ## round the magazine or its well
	TUBE,      ## steadying a launcher on the shoulder
	NONE,      ## one-handed
}
## How it is loaded.
enum Feed {
	BOX,       ## magazine in front of the trigger, or behind the grip
	GRIP,      ## magazine up through the pistol grip
	SHELLS,    ## one at a time into a tube underneath
	BREAK,     ## barrels tip open
	BELT,      ## cover up, new belt in, cover down
	CYLINDER,  ## revolver
	MUZZLE,    ## rocket pushed in at the front
	SWAP,      ## the whole used tube is swapped for a new one
	STRING,    ## bow drawn, bolt laid in
	BLADE,     ## new blade pushed in at the front
}
## The last thing the hands do after loading from empty.
enum Chamber { NONE, HANDLE_LEFT, HANDLE_RIGHT, HANDLE_TOP, CATCH, SLIDE, BOLT, PUMP, THUMB }

## "body" is needed. Others are drawn and moved when present: magazine, bolt (goes back with each
## shot: carrier or slide), handle, trigger, hammer, pump, cylinder, cover, belt, barrels,
## round (one loose cartridge or shell, modelled at the origin, nose to -z) and projectile (a rocket,
## blade or crossbow bolt, modelled loaded in the gun). All but round are modelled in place, in gun space.
@export var parts: Dictionary[StringName, Mesh] = {}
## The photo-textured surface. Without one the parts are drawn in their vertex colours.
@export var skin: Material

var _world_skin: Material

# What attachments add, filled in by weapons/attachments/attach_models.gd on a copy of the gun's model.
## Each is {part: the gun part it rides, mesh, model: whose skin it wears, at: where}.
var mounted: Array[Dictionary] = []
## The window of a sight with a lit mark: {kind, at, size, round}. Empty without one.
var optic := {}
## A front grip on a pump slides with it.
var ride_pump: bool = false
## One of these in each hand.
var twin: bool = false
## The model this copy was made from, whose meshes other soldiers already carry cut down.
var plain: GunModel

@export_group("Sights")
## Height of the sight line over the origin, and where the two sights are along the gun.
@export var sight_height: float = 0.11
@export var rear_sight_z: float = 0.05
@export var front_sight_z: float = -0.455
## From the eye to the rear sight when aiming.
@export var eye_relief: float = 0.17

@export_group("Front and side")
@export var muzzle := Vector3(0.0, 0.044, -0.632)
## Where empties fly out. Leave at INF for guns that keep them.
@export var port := Vector3(0.024, 0.056, -0.045)
## Size of the flash compared with a rifle's. 0 for none.
@export var flash: float = 1.0
## 0 rifle case, 1 pistol case, 2 shotgun shell.
@export var brass: int = 0
## The open rear end of a launcher tube, where the back-blast comes out. INF for none.
@export var breech := Vector3(INF, INF, INF)

@export_group("Hands")
@export var hold: Hold = Hold.GUARD
## Where the trigger turns.
@export var trigger_pivot := Vector3(0.0, -0.004, -0.016)

## The middle of the pistol grip or stock wrist, and how many degrees its bottom leans back.
@export var grip := Vector3(0.0, -0.05, 0.045)
@export var grip_lean: float = 16.0
## The underside of the fore-end where the left palm rests (or the middle of a front grip), and its half width.
@export var support := Vector3(0.0, 0.016, -0.275)
@export var guard_half: float = 0.026

## Hands fitted to this very gun: hold name to {wrist: Transform3D in gun space, angles: finger joints}.
## Names: trigger, trigger_pulled, hold, magazine. Made by art/hands/fit.py.
@export var fits: Dictionary = {}

@export_group("Loading")
@export var feed: Feed = Feed.BOX
@export var chamber: Chamber = Chamber.HANDLE_LEFT
## Where the left hand takes the magazine (or loads a round), and which way it comes out.
@export var load_point := Vector3(0.0, -0.1, -0.09)
@export var load_way := Vector3(0.0, -1.0, 0.0)
## Degrees the magazine rocks as it comes free.
@export var load_rock: float = 0.0
## The charging handle, slide or bolt knob, and how far it is pulled.
@export var handle := Vector3(-0.031, 0.056, -0.118)
@export var handle_pull := Vector3(0.0, 0.0, 0.07)
## Degrees the handle turns while it is worked, about hinges.lever: the G11's cocking dial.
@export var handle_turn := Vector3.ZERO
## The left hand works a handle on the right side by reaching across, not the right hand.
@export var handle_by_left: bool = false
## Degrees a turn-bolt's knob lifts before it is drawn back.
@export var bolt_lift: float = 60.0
## How far the bolt or slide goes back with each shot, and how far a pump slides.
@export var bolt_travel: float = 0.048
@export var pump_travel: float = 0.09
## The bolt or slide stays back when the gun is empty.
@export var locks_open: bool = true
## From one barrel to the other on a gun that breaks open.
@export var barrel_gap := Vector3(0.024, 0.0, 0.0)
## Pivots and places, by name: barrels, cover, crane, cylinder, hammer, lever, bolt, magazine, tray,
## nock, nock_rest, limb_tip. See docs/GUNS.md.
@export var hinges: Dictionary[StringName, Vector3] = {}

@export_group("On screen")
## Added to the usual hip pose for its group.
@export var hip_offset := Vector3.ZERO
@export var hip_turn := Vector3.ZERO


## The same surface for a gun, rocket or grenade out in the world, lit like everything else there.
func world_skin() -> Material:
	if _world_skin == null and skin is ShaderMaterial:
		var made := ORMMaterial3D.new()
		made.albedo_texture = (skin as ShaderMaterial).get_shader_parameter(&"colour_map")
		made.orm_texture = (skin as ShaderMaterial).get_shader_parameter(&"orm_map")
		made.normal_enabled = true
		made.normal_texture = (skin as ShaderMaterial).get_shader_parameter(&"normal_map")
		_world_skin = made
	return _world_skin
