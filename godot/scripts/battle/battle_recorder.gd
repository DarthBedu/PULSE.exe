extends Node
class_name BattleRecorder

## Records the last seconds of the screen as small JPEG frames so a fight can be replayed in slow motion.
## It only runs while `enabled` is true (the TUNING panel switches it). Frames are kept in memory only.

const FPS: float = 10.0
const MAX_SECONDS: float = 60.0
const FRAME_W: int = 270            # stored width; height keeps the screen ratio
const JPG_QUALITY: float = 0.55

var enabled: bool = false
var frames: Array = []              # { "t": msec, "jpg": PackedByteArray }
var _accum: float = 0.0

func set_enabled(v: bool) -> void:
	enabled = v
	if not v:
		_accum = 0.0

func clear() -> void:
	frames.clear()

func _process(delta: float) -> void:
	if not enabled:
		return
	_accum += delta / maxf(Engine.time_scale, 0.05)   # real time, not slowed-down game time
	if _accum < 1.0 / FPS:
		return
	_accum = 0.0
	var img: Image = get_tree().root.get_texture().get_image()
	if img == null or img.is_empty():
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	var fh: int = int(round(float(FRAME_W) * float(h) / float(maxi(1, w))))
	img.resize(FRAME_W, fh, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	frames.append({"t": Time.get_ticks_msec(), "jpg": img.save_jpg_to_buffer(JPG_QUALITY)})
	var max_frames: int = int(MAX_SECONDS * FPS)
	while frames.size() > max_frames:
		frames.remove_at(0)

func frame_image(i: int) -> Image:
	if i < 0 or i >= frames.size():
		return null
	var img := Image.new()
	if img.load_jpg_from_buffer(frames[i]["jpg"]) != OK:
		return null
	return img

func duration_sec() -> float:
	if frames.size() < 2:
		return 0.0
	return float(int(frames[frames.size() - 1]["t"]) - int(frames[0]["t"])) / 1000.0

func approx_memory_kb() -> int:
	var n := 0
	for f in frames:
		n += (f["jpg"] as PackedByteArray).size()
	return n / 1024
