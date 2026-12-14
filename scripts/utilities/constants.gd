extends Node
# Central game configuration. Every tunable value from the master specification
# lives here so gameplay can be adjusted in one place.

# --- Player body -------------------------------------------------------------
const PLAYER_RADIUS := 0.32
const PLAYER_HEIGHT := 1.35
const PLAYER_CAMERA_HEIGHT := 1.40
const CROUCH_HEIGHT := 0.85
const CROUCH_CAMERA_HEIGHT := 0.95

# --- Hands -------------------------------------------------------------------
const HAND_RADIUS := 0.12
const ARM_MAX_REACH := 1.65
const ARM_MIN_REACH := 0.35
const HAND_MOVE_SPEED := 3.5
const HAND_SMOOTHING := 18.0          # interpolation speed of the visual hand
const HAND_SHOULDER_OFFSET := Vector3(0.30, -0.22, -0.05)  # right shoulder, local to head
const GRIP_REPLANT_COOLDOWN := 0.16

# --- Movement ----------------------------------------------------------------
const GRAVITY := 22.0
const MAX_SPEED := 9.5
const MAX_UPWARD_SPEED := 8.0
const MOVEMENT_DAMPING := 0.7
const AIR_STEERING := 0.15
const HAND_PULL_INFLUENCE := 0.85
const WALL_PUSH_GAIN := 1.0
const JUMP_VELOCITY := 5.5
const JUMP_CONTACT_COOLDOWN := 0.35
const FALL_RESPAWN_Y := -25.0
const STEP_CLIMB_ASSIST := 0.0

# --- Camera ------------------------------------------------------------------
const MOUSE_SENSITIVITY := 0.0025
const PITCH_LIMIT_DEG := 85.0
const CAMERA_SMOOTHING := 22.0

# --- Networking --------------------------------------------------------------
const DEFAULT_PORT := 7777
const MAX_PLAYERS := 10
const SNAPSHOT_HZ := 20.0
const INTERP_BUFFER_MS := 100
const MAX_CLIENT_SPEED := MAX_SPEED * 1.6
const MAX_PLAYER_NAME := 16

# --- Collision layers (bit values) -------------------------------------------
const LAYER_WORLD := 1
const LAYER_PLAYERS := 2
const LAYER_HANDS := 4
const LAYER_TRIGGERS := 8

# --- Game modes --------------------------------------------------------------
const MODE_CASUAL := "casual"
const MODE_INFECTION := "infection"
const MODE_TAG := "infection_tag"
const MODE_NAMES := {
	"casual": "Casual",
	"infection": "Infection",
	"infection_tag": "Infection Tag",
}

const MAP_FOREST := "forest"
const MAP_CAVES := "caves"
const MAP_CITY := "city"
const MAP_NAMES := {"forest": "Forest", "caves": "Caves", "city": "City"}
const MAP_SCENES := {
	"forest": "res://scenes/maps/Forest.tscn",
	"caves": "res://scenes/maps/Caves.tscn",
	"city": "res://scenes/maps/City.tscn",
}

const ROUND_PREP_TIME := 5.0
const ROUND_TIME_TAG := 180.0
const INFECTION_TOUCH_RANGE := 0.95
const INFECTION_TICK := 0.1

# --- Graphics / audio defaults ----------------------------------------------
const RESOLUTIONS := [
	Vector2(800, 600), Vector2(1024, 768), Vector2(1280, 720), Vector2(1920, 1080),
]
const QUALITY_LEVELS := ["Very Low", "Low", "Medium", "High"]
const SHADOW_LEVELS := ["Off", "Low", "Medium"]
const VIEW_DISTANCES := ["Near", "Medium", "Far"]
const FPS_LIMITS := [30, 60, 90, 120, 0]
const DISPLAY_MODES := ["Windowed", "Borderless", "Fullscreen"]

const COLORS := [
	Color(0.35, 0.62, 0.95), Color(0.92, 0.34, 0.34), Color(0.42, 0.82, 0.45),
	Color(0.95, 0.78, 0.30), Color(0.72, 0.44, 0.92), Color(0.30, 0.85, 0.85),
	Color(0.95, 0.55, 0.25), Color(0.85, 0.85, 0.88), Color(0.35, 0.35, 0.40),
	Color(0.95, 0.55, 0.75), Color(0.55, 0.85, 0.25), Color(0.62, 0.45, 0.28),
]

const INFECTED_COLOR := Color(0.85, 0.12, 0.12)
const DEFAULT_PLAYER_COLOR := 0

# Settings object shared with scripts; overwritten by SaveManager on boot.
var player_name := "Player"
var player_color := DEFAULT_PLAYER_COLOR
var mouse_sensitivity := MOUSE_SENSITIVITY
var smooth_camera := false
var graphics_quality := "Low"
var shadow_level := "Low"
var view_distance := "Medium"
var resolution_index := 2
var display_mode := "Windowed"
var vsync := true
var fps_limit := 60
var audio_volume := {"Master": 0.9, "Music": 0.6, "SFX": 0.9, "Environment": 0.7}
var last_map := MAP_FOREST
var last_mode := MODE_CASUAL
