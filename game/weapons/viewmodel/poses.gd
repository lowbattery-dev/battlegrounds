extends Object
## Where each kind of gun is held in front of the eye: [position, pitch yaw roll in degrees]
## of the gun's origin, in view space.

const G := WeaponData.Group


## Low at the right, ready to fire from the hip.
static func hip(group: WeaponData.Group) -> Array[Vector3]:
	match group:
		G.PISTOL: return [Vector3(0.078, -0.105, -0.42), Vector3(1.5, 5.0, -3.0)]
		G.SMG: return [Vector3(0.115, -0.127, -0.375), Vector3(1.5, 8.0, -2.0)]
		G.LMG: return [Vector3(0.132, -0.165, -0.355), Vector3(1.5, 8.0, -3.5)]
		G.SNIPER: return [Vector3(0.135, -0.172, -0.37), Vector3(1.5, 7.5, -2.0)]
		G.LAUNCHER: return [Vector3(0.152, -0.096, -0.32), Vector3(3.0, 5.0, -5.0)]
		G.SPECIAL: return [Vector3(0.1, -0.128, -0.38), Vector3(2.0, 6.0, -3.0)]
	return [Vector3(0.125, -0.142, -0.37), Vector3(1.5, 8.0, -2.0)]


## Carried while running.
static func sprint(group: WeaponData.Group) -> Array[Vector3]:
	match group:
		G.PISTOL: return [Vector3(0.13, -0.112, -0.38), Vector3(48.0, 30.0, 16.0)]
		G.SMG: return [Vector3(0.09, -0.12, -0.37), Vector3(16.0, 44.0, 20.0)]
		G.LMG: return [Vector3(0.09, -0.155, -0.37), Vector3(10.0, 46.0, 24.0)]
		G.LAUNCHER: return [Vector3(0.18, -0.16, -0.33), Vector3(14.0, 30.0, 18.0)]
		G.SPECIAL: return [Vector3(0.13, -0.14, -0.36), Vector3(24.0, 30.0, 18.0)]
	return [Vector3(0.085, -0.118, -0.38), Vector3(19.0, 48.0, 22.0)]


## Added to the hip pose while sliding.
static func slide(group: WeaponData.Group) -> Array[Vector3]:
	if group == G.PISTOL:
		return [Vector3(0.012, 0.004, 0.01), Vector3(1.0, 3.0, 12.0)]
	return [Vector3(0.012, 0.002, 0.012), Vector3(1.0, 4.0, 15.0)]


## Out of sight below, when being drawn or put away.
static func lowered(group: WeaponData.Group) -> Array[Vector3]:
	match group:
		G.PISTOL: return [Vector3(0.08, -0.34, -0.34), Vector3(-52.0, 4.0, 14.0)]
		G.LMG: return [Vector3(0.14, -0.46, -0.3), Vector3(-46.0, 16.0, 32.0)]
		G.LAUNCHER: return [Vector3(0.24, -0.46, -0.28), Vector3(-28.0, 26.0, 44.0)]
	return [Vector3(0.1, -0.4, -0.3), Vector3(-42.0, 8.0, 22.0)]
