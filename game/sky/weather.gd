class_name SkyWeather
extends RefCounted
## The weather over one map: how much cloud, how high and thick, which way it blows, and the
## colours of the sky, the clouds and the haze. A map picks one before adding its atmosphere:
##   atmosphere.weather = SkyWeather.dawn()
## Colours are what you would pick in a paint program (sRGB); "power" numbers say how much
## brighter than white a thing is, so that the film tone curve can roll it off.

## Share of the sky that has cloud in it, 0 to 1.
var cover := 0.46
## Height of the cloud base and how tall the biggest heaps grow, in metres.
var base := 900.0
var thickness := 640.0
## How thick the water is: light lost per metre.
var density := 0.018
## Metres a second, over the ground (x, z).
var wind := Vector2(14.0, 6.0)
## Where the cloud pattern starts, so that a map opens on a chosen piece of sky.
var start := Vector2.ZERO
## How much darker the ground gets under a cloud, 0 to 1.
var shade := 0.34
## Steps walked through the cloud layer: thick weather needs more, or it turns grainy.
var steps := 40
## Thin high streaks, 0 to 1.
var cirrus := 0.4

var zenith := Color("5079b0")
var horizon := Color("b9c6d2")
## The horizon on the sun's side.
var sun_side := Color("f2cf9c")
## The sun on the clouds, the lit sides in the shade, and the undersides.
var cloud_sun := Color("ffd4a0")
var cloud_sun_power := 1.25
var cloud_light := Color("aebace")
var cloud_dark := Color("525e78")
var sky_power := 1.0
## The glow round the sun, and the disc itself.
var glow := Color("ffd298")
var glow_power := 1.0
var disc_power := 14.0
## Distance haze for the ground (the map's fog).
var fog := Color("b7bcc0")
## Strength of the beams from the sun, and of the streak across the lens.
var rays := 1.0
var streak := 1.0


## The range: fair broken cloud with a late sun.
static func fair() -> SkyWeather:
	var w := SkyWeather.new()
	# Opens in sunshine; the first cloud shadow comes across after three quarters of a minute.
	w.start = Vector2(8100.0, 4950.0)
	return w


## Drydock: a burning dawn behind the cranes.
static func dawn() -> SkyWeather:
	var w := SkyWeather.new()
	w.cover = 0.5
	w.base = 1100.0
	w.thickness = 550.0
	w.wind = Vector2(10.0, -4.0)
	w.shade = 0.3
	w.cirrus = 0.85
	w.zenith = Color("415a8c")
	w.horizon = Color("d99a78")
	w.sun_side = Color("ff9a48")
	w.cloud_sun = Color("ff9648")
	w.cloud_sun_power = 1.7
	w.cloud_light = Color("9c8ca6")
	w.cloud_dark = Color("4a4766")
	w.glow = Color("ff8a3c")
	w.glow_power = 1.5
	w.fog = Color("b69083")
	w.rays = 1.25
	return w


## Relay: heavy snow cloud at blue dusk.
static func snow() -> SkyWeather:
	var w := SkyWeather.new()
	w.cover = 0.98
	w.base = 600.0
	w.thickness = 550.0
	w.density = 0.014
	w.wind = Vector2(9.0, 9.0)
	w.shade = 0.18
	w.cirrus = 0.0
	w.zenith = Color("5a6e94")
	w.horizon = Color("93a6c4")
	w.sun_side = Color("c4b2c0")
	w.cloud_sun = Color("d8c2c8")
	w.cloud_sun_power = 0.8
	w.cloud_light = Color("93a3c0")
	w.cloud_dark = Color("4c5c7e")
	w.glow = Color("c8b4c4")
	w.glow_power = 0.5
	w.disc_power = 4.0
	w.fog = Color("8fa0bc")
	w.rays = 0.4
	w.streak = 0.7
	return w


## Breakwater: a storm coming in.
static func storm() -> SkyWeather:
	var w := SkyWeather.new()
	w.cover = 0.82
	w.base = 700.0
	w.thickness = 900.0
	w.density = 0.017
	w.steps = 72
	w.wind = Vector2(26.0, 12.0)
	w.shade = 0.4
	w.cirrus = 0.0
	w.zenith = Color("3c4a5e")
	w.horizon = Color("8a949c")
	w.sun_side = Color("c9c0a8")
	w.cloud_sun = Color("e6dcc4")
	w.cloud_sun_power = 1.0
	w.cloud_light = Color("7c8794")
	w.cloud_dark = Color("2e3642")
	w.glow = Color("d8ceb0")
	w.glow_power = 0.6
	w.disc_power = 6.0
	w.fog = Color("6f7a84")
	w.rays = 1.1
	w.streak = 0.6
	return w
