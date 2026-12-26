class_name GunModel
extends Resource
## The look of one gun: its parts as meshes, and the points the hands, sights and effects need.
## Made by the build scripts in weapons/models. See docs/GUNS.md.

@export var parts: Dictionary[StringName, Mesh] = {}
