class_name JHKillStyle
extends Resource
## How one monster kills the player: the data core JHKillSequence plays (like Phasmophobia: the player is
## frozen, the view is pulled round to the monster and it does what it does to them).
##
## `steps` is a list of small Dictionaries, played in order. Only {"do": "wait"} takes time; every other step
## starts and runs alongside what follows. The steps (keys in brackets, all optional):
##   wait (t)                          hold for t seconds
##   turn (t)                          turn the view to its face over t seconds; the view then keeps on it
##   track (on)                        keep the view on its face (true) or let it be (false)
##   approach (to, t, ease)            its face comes to `to` metres from the eyes (ease: in|out|inout|lin)
##   offset (y, t, ease)               raise/lower it (y metres; below 0 it is partly under the floor)
##   eye_level (t, extra)              it lowers/raises itself until its head is at the eyes (+ extra metres)
##   clip (names, speed, seek, wait, blend, else)   play the first clip it has from `names` (its
##                                     JHCreatureAnimator or its AnimationPlayer) then hold `wait` seconds;
##                                     when it has none of them, the steps in `else` run instead (pose steps)
##   rest ()                           stop its own animation and stand it in its rest pose (for pose steps)
##   pose (turns, t, ease)             bend bones (JHBonePose turns, degrees in its own space). Keys are bone
##                                     names or aliases: @hips @spine @chest @neck @head @arm_l @arm_r
##                                     @forearm_l @forearm_r @hand_l @hand_r (any skeleton: vinrax, Katcho,
##                                     The Wrapped, Mixamo)
##   stretch (bones, t)                make bones longer (key -> length factor)
##   shake (amount, t)                 shake the view (metres at the start, fading out)
##   fov (by, t, back)                 narrow (by < 0) or widen the view; back = seconds to return (0 = stay)
##   tilt (deg, t)                     roll the view sideways
##   knock (back, down, t, ease)       the head is knocked back (metres) and down
##   fall (t, height, roll)            the player drops to the floor (eyes at `height`), the view rolling
##   flash (color, t)                  a full-screen flash that fades over t
##   tint (color, t)                   tint the screen (stays until the end)
##   black (t)                         fade to black
##   sound (stream, db, pitch, at, cut, keep)  play a sound (at: "ui" or "monster"); cut = fade out after
##                                     seconds; keep = a "ui" sound rings on after the kill is released
##   jumpscare (sounds, db, strength)  core JHJumpscare.hit (layered sounds, flash, punch, shake)
##   lights_out (radius, interval, t, player, sound, db)  the lights nearby die one by one, the farthest
##                                     first, `interval` apart or all within `t` seconds
##                                     (player: the player's own lights too, last; sound: a pop at each)
##   light (energy, t, color)          the dim light at the lens that shows its face
##   hide (), show ()                  it is gone / it is there again
##   cue (name)                        tell the game (the on_cue callback): a door, a lantern

## Where it is when the view reaches it: "keep" (where it is: the view is pulled to it), "front" (in front of
## the view), "behind" (behind the player: the view is turned round to it).
@export_enum("keep", "front", "behind") var place: String = "keep"
## How far it stands at the start: "front"/"behind": its face from the eyes; "keep": feet to feet, never further away
## than it is.
@export var start_distance: float = 1.2
## Its face height above its feet, used when no head bone is found.
@export var face_height: float = 1.6
## The view aims this far from its head bone (world metres).
@export var look_offset: Vector3 = Vector3.ZERO
## Its head never comes closer to the lens than this, so the view never ends up inside it.
@export var min_gap: float = 0.32
## A dim light at the lens so its face reads even in the dark (0 = none), and its colour.
@export var face_light: float = 0.0
@export var face_light_color: Color = Color(0.82, 0.86, 1.0)
@export var face_light_range: float = 2.4
## How tightly the view keeps on its face once turned (higher = tighter).
@export var track_speed: float = 9.0
## What happens, in order (see the list above).
@export var steps: Array[Dictionary] = []
