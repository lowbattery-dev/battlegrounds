extends RefCounted
## Where things are on the Kestrel, in gun space: x right, y up, -z towards the muzzle, in metres.
## The build tool and the animation both read this, so hands and parts meet.

const SIGHT_HEIGHT := 0.11
const BORE_HEIGHT := 0.044
const REAR_SIGHT_Z := 0.05
const FRONT_SIGHT_Z := -0.455
const MUZZLE := Vector3(0.0, BORE_HEIGHT, -0.632)
const PORT := Vector3(0.024, 0.056, -0.045)
const CHARGING_HANDLE := Vector3(-0.031, 0.056, -0.118)
const BOLT_TRAVEL := 0.048
const TRIGGER_PIVOT := Vector3(0.0, -0.004, -0.016)
const INDEX_KNUCKLE := Vector3(0.029, -0.02, 0.036)

## Where each hand shape's wrist is when it is touching what it was made for.
const RIGHT_WRIST := Vector3(0.036, -0.07, 0.112)
const LEFT_WRIST_GRIP := Vector3(-0.05, -0.034, -0.215)
const LEFT_WRIST_MAG := Vector3(-0.058, -0.19, -0.07)
const LEFT_WRIST_HOOK := Vector3(-0.092, 0.012, -0.03)
const LEFT_WRIST_FLAT := Vector3.ZERO
