## Author-owned enemy tuning. Distances in metres, timings in seconds.
## Telegraph -> committed action -> recovery is mandatory for every attack.
extends RefCounted
class_name ScrapEnemyCatalog

const ACTORS: Dictionary = {
	"patrol": {
		"role":"observer","memory":7.0,"hearing":8.0,"patrol_radius":3.0,"patrol_speed":0.35,
		"name": "Surveyor · 08", "health": 30.0, "scrap": 8, "speed": 3.5,
		"radius": 0.44, "height": 1.15, "range": 22.0, "preferred": 5.6,
		"turn": 7.0, "cooldown": 1.55, "boss": false,
		"tone": Color("#64cacc"), "telegraph": Color("#86f4ec"),
		"attacks": [
			{"style":"pulse", "reach":9.5, "radius":1.05, "windup":0.82, "recover":0.72, "damage":7.0, "speed":0.0}
		]
	},
	"erased": {
		"role":"flanker","memory":9.0,"hearing":6.0,"patrol_radius":2.1,"patrol_speed":0.42,
		"name": "The Erased", "health": 46.0, "scrap": 12, "speed": 4.1,
		"radius": 0.35, "height": 1.86, "range": 21.0, "preferred": 1.3,
		"turn": 10.0, "cooldown": 0.95, "boss": false,
		"tone": Color("#bb88cc"), "telegraph": Color("#fac7ff"),
		"attacks": [
			{"style":"melee", "reach":2.35, "radius":1.40, "windup":0.62, "recover":0.69, "damage":9.0, "speed":0.0}
		]
	},
	"beast": {
		"role":"stalker","memory":10.0,"hearing":10.0,"patrol_radius":3.7,"patrol_speed":0.48,
		"name": "Scrap Hound", "health": 76.0, "scrap": 19, "speed": 3.85,
		"radius": 0.62, "height": 1.45, "range": 24.0, "preferred": 4.1,
		"turn": 7.7, "cooldown": 1.8, "boss": false,
		"tone": Color("#df753d"), "telegraph": Color("#ffc77d"),
		"attacks": [
			{"style":"charge", "reach":7.7, "radius":1.32, "windup":0.98, "recover":1.14, "damage":14.0, "speed":10.2, "active":0.52},
			{"style":"melee", "reach":2.7, "radius":1.60, "windup":0.67, "recover":0.94, "damage":12.0, "speed":0.0}
		]
	},
	"rust": {
		"name": "Rust · First Lock", "health": 305.0, "scrap": 52, "speed": 2.2,
		"radius": 0.83, "height": 2.8, "range": 35.0, "preferred": 2.8,
		"turn": 5.0, "cooldown": 1.70, "boss": true,
		"tone": Color("#a76c47"), "telegraph": Color("#ffb95d"),
		"attacks": [
			{"style":"shock", "reach":4.1, "radius":3.9, "windup":1.30, "recover":1.30, "damage":17.0, "speed":0.0},
			{"style":"charge", "reach":8.0, "radius":1.7, "windup":1.05, "recover":1.35, "damage":19.0, "speed":8.4, "active":0.65}
		]
	},
	"silence": {
		"name": "Silence · Memory Lock", "health": 322.0, "scrap": 58, "speed": 3.1,
		"radius": 0.72, "height": 2.5, "range": 35.0, "preferred": 6.3,
		"turn": 6.8, "cooldown": 1.65, "boss": true,
		"tone": Color("#688bac"), "telegraph": Color("#9fe3ff"),
		"attacks": [
			{"style":"pulse", "reach":13.0, "radius":1.65, "windup":1.13, "recover":1.05, "damage":15.0, "speed":0.0},
			{"style":"shock", "reach":4.8, "radius":4.25, "windup":1.33, "recover":1.30, "damage":16.0, "speed":0.0}
		]
	},
	"zero": {
		"name": "Attempt Zero", "health": 390.0, "scrap": 75, "speed": 3.45,
		"radius": 0.88, "height": 3.2, "range": 35.0, "preferred": 2.5,
		"turn": 7.3, "cooldown": 1.30, "boss": true,
		"tone": Color("#c07358"), "telegraph": Color("#ffd2b1"),
		"attacks": [
			{"style":"melee", "reach":3.3, "radius":1.85, "windup":0.91, "recover":1.12, "damage":18.0, "speed":0.0},
			{"style":"charge", "reach":9.0, "radius":1.75, "windup":1.12, "recover":1.3, "damage":20.0, "speed":10.0, "active":0.70}
		]
	},
	"captain": {
		"name": "The Captain", "health": 495.0, "scrap": 110, "speed": 2.8,
		"radius": 1.02, "height": 3.4, "range": 40.0, "preferred": 6.2,
		"turn": 6.2, "cooldown": 1.68, "boss": true,
		"tone": Color("#d6b66e"), "telegraph": Color("#ffe69e"),
		"attacks": [
			{"style":"pulse", "reach":15.0, "radius":1.9, "windup":1.2, "recover":1.3, "damage":20.0, "speed":0.0},
			{"style":"shock", "reach":5.1, "radius":4.6, "windup":1.42, "recover":1.40, "damage":24.0, "speed":0.0},
			{"style":"charge", "reach":9.0, "radius":1.9, "windup":1.18, "recover":1.42, "damage":22.0, "speed":9.8, "active":0.65}
		]
	},
	"witness": {
		"name":"The First Witness","health":575.0,"scrap":125,"speed":2.6,
		"radius":0.94,"height":3.25,"range":38.0,"preferred":5.5,
		"turn":5.8,"cooldown":1.85,"boss":true,
		"tone":Color("#9eb7c8"),"telegraph":Color("#d5ffec"),
		"attacks":[
			{"style":"pulse","reach":13.5,"radius":1.8,"windup":1.25,"recover":1.55,"damage":19.0,"speed":0.0},
			{"style":"shock","reach":5.3,"radius":4.85,"windup":1.48,"recover":1.65,"damage":23.0,"speed":0.0},
			{"style":"charge","reach":8.8,"radius":1.8,"windup":1.34,"recover":1.5,"damage":20.0,"speed":8.8,"active":0.64}
		]
	},
	"tidewarden": {
		"name":"Tide Warden","health":630.0,"scrap":150,"speed":2.7,
		"radius":1.23,"height":2.28,"range":44.0,"preferred":8.0,
		"turn":5.2,"cooldown":1.85,"boss":true,
		"tone":Color("#8dc2ad"),"telegraph":Color("#f5c88d"),
		"attacks":[
			{"style":"sweep","reach":15.5,"radius":0.68,"windup":1.48,"recover":1.70,"damage":22.0,"speed":0.0,"active":1.05},
			{"style":"pulse","reach":17.0,"radius":1.65,"windup":1.38,"recover":1.65,"damage":22.0,"speed":0.0},
			{"style":"shock","reach":5.4,"radius":4.8,"windup":1.51,"recover":1.70,"damage":25.0,"speed":0.0},
			{"style":"charge","reach":10.0,"radius":2.12,"windup":1.35,"recover":1.62,"damage":24.0,"speed":9.25,"active":0.65}
		]
	},
	"cartographer": {
		"name":"The Cartographer","health":680.0,"scrap":165,"speed":2.35,
		"radius":1.28,"height":3.75,"range":42.0,"preferred":8.3,
		"turn":4.5,"cooldown":1.8,"boss":true,
		"tone":Color("#d5c9ab"),"telegraph":Color("#e8aaf8"),
		"attacks":[
			{"style":"ringwave","reach":15.2,"radius":0.48,"windup":1.52,"recover":1.68,"damage":23.0,"speed":0.0,"active":1.75},
			{"style":"pulse","reach":18.0,"radius":1.65,"windup":1.40,"recover":1.68,"damage":21.0,"speed":0.0},
			{"style":"shock","reach":4.4,"radius":4.0,"windup":1.45,"recover":1.70,"damage":23.0,"speed":0.0}
		]
	},
	"gyrekeeper":{
		"name":"The Gyre Keeper","health":710.0,"scrap":175,"speed":2.60,
		"radius":1.35,"height":3.38,"range":43.0,"preferred":7.7,
		"turn":4.7,"cooldown":1.80,"boss":true,
		"tone":Color("#ad7949"),"telegraph":Color("#ffbe65"),
		"attacks":[
			{"style":"piston","reach":16.2,"radius":1.16,"windup":1.52,"recover":1.65,"damage":26.0,"speed":0.0},
			{"style":"charge","reach":10.5,"radius":1.92,"windup":1.40,"recover":1.78,"damage":25.0,"speed":8.6,"active":.69},
			{"style":"shock","reach":4.8,"radius":4.1,"windup":1.42,"recover":1.70,"damage":23.0,"speed":0.0}
		]
	},
	"palimpsest":{
		"name":"The Palimpsest","health":740.0,"scrap":185,"speed":2.65,
		"radius":1.20,"height":3.48,"range":42.0,"preferred":8.8,
		"turn":4.8,"cooldown":1.85,"boss":true,
		"tone":Color("#95cdbb"),"telegraph":Color("#e4b979"),
		"attacks":[
			{"style":"sweep","reach":16.0,"radius":.60,"windup":1.62,"recover":1.82,"damage":23.0,"speed":0.0,"active":1.25},
			{"style":"pulse","reach":17.5,"radius":1.42,"windup":1.45,"recover":1.75,"damage":22.0,"speed":0.0},
			{"style":"shock","reach":4.9,"radius":4.2,"windup":1.46,"recover":1.82,"damage":24.0,"speed":0.0}
		]
	},
	"orisonwarden":{
		"name":"The Listener","health":775.0,"scrap":195,"speed":2.4,
		"radius":1.20,"height":3.55,"range":43.0,"preferred":9.0,
		"turn":4.3,"cooldown":1.84,"boss":true,
		"tone":Color("#92d8d3"),"telegraph":Color("#e0b87a"),
		"attacks":[
			{"style":"ringwave","reach":18.0,"radius":.46,"windup":1.60,"recover":1.85,"damage":22.0,"speed":0.0,"active":2.0},
			{"style":"pulse","reach":16.5,"radius":1.8,"windup":1.52,"recover":1.74,"damage":23.0,"speed":0.0},
			{"style":"shock","reach":4.6,"radius":4.4,"windup":1.52,"recover":1.85,"damage":24.0,"speed":0.0}
		]
	}
}

static func get_profile(kind: String) -> Dictionary:
	var profile: Dictionary = ACTORS.get(kind, ACTORS["patrol"])
	# A fresh object per actor avoids changes leaking across encounters.
	return profile.duplicate(true)

static func valid_kind(kind: String) -> bool:
	return ACTORS.has(kind)
