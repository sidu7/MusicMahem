class_name GameConstants
extends RefCounted

const VIEWPORT_SIZE: Vector2 = Vector2(1280.0, 720.0)

# Gameplay layout (world coordinates, not screen-relative).
const HIT_ZONE_X: float = 280.0
const HIT_ZONE_Y: float = 360.0
const HIT_ZONE_POSITION: Vector2 = Vector2(HIT_ZONE_X, HIT_ZONE_Y)
const NOTE_SPAWN_X: float = 1100.0
const NOTE_LANE_Y: float = 360.0
const NOTE_SPEED: float = 420.0

# Timing windows in milliseconds.
const PERFECT_WINDOW_MS: float = 45.0
const GOOD_WINDOW_MS: float = 120.0
const MISS_WINDOW_MS: float = 180.0

# Score values.
const PERFECT_SCORE: int = 300
const GOOD_SCORE: int = 100

# Song start grace period before the first note can be judged.
const SONG_START_DELAY_MS: float = 1000.0
