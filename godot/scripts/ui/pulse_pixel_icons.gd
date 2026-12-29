extends RefCounted
class_name PulsePixelIcons

## Procedural crisp 16x16 Warm Dusk pixel icons for TopNavBar and BottomDock.
## Replaces OS-dependent Unicode glyphs so every device renders sharp, identical pixel art.

static var _cache: Dictionary = {}

const GLYPHS: Dictionary = {
	"pet": [
		"..############..",
		".#FFFFFFFFFFFF#.",
		".#F##########F#.",
		".#F#SSSSSSSS#F#.",
		".#F#SH####HS#F#.",
		".#F#S######S#F#.",
		".#F#SS####SS#F#.",
		".#F#SSSSSSSS#F#.",
		".#F##########F#.",
		".#FFHHFFFFHHFF#.",
		".#FFFFFFFFFFFF#.",
		"..#SS##FF##SS#..",
		"...##..##..##...",
		"................",
		"................",
		"................",
	],
	"arena": [
		".###........###.",
		"#HHF#......#FHH#",
		"#HFF#......#FFH#",
		".#FF#......#FF#.",
		"..#FF#....#FF#..",
		"...#FF#..#FF#...",
		"....#FF##FF#....",
		".....#FFFF#.....",
		"....#FF##FF#....",
		"..###S#..#S###..",
		".#FFS#....#SFF#.",
		".#F##......##F#.",
		"..#S#......#S#..",
		"..##........##..",
		"................",
		"................",
	],
	"net": [
		"......####......",
		".....#HHHH#.....",
		"......#FF#......",
		".......##.......",
		"..####.##.####..",
		".#HFF#.##.#FFH#.",
		".#F##FFFFFF##F#.",
		"..##.#FHHF#.##..",
		"..##.#FFFF#.##..",
		".#S##SSSSSS##S#.",
		".#SSF#.##.#FSS#.",
		"..####.##.####..",
		".......##.......",
		"......#SS#......",
		".....#SSSS#.....",
		"......####......",
	],
	"talk": [
		"................",
		".##############.",
		"#HHHHHHHHHHHHHH#",
		"#FFFFFFFFFFFFFF#",
		"#FFF##F##F##FFF#",
		"#FFF##F##F##FFF#",
		"#FFFFFFFFFFFFFF#",
		"#SSSSSSSSSSSSSS#",
		".#####SSSS#####.",
		"...#SSS#........",
		"...#SS#.........",
		"...#S#..........",
		"...##...........",
		"................",
		"................",
		"................",
	],
	"agent": [
		".....######.....",
		"...##HHHHHH##...",
		"..#HFFFFFFFFH#..",
		"..#F########F#..",
		"..#F#HHHHHH#F#..",
		"..#F#FFFFFF#F#..",
		"..#F########F#..",
		"...#SSSSSSSS#...",
		"....###SS###....",
		"..##FFFFFFFF##..",
		".#HHFFFFFFFFHH#.",
		".#FFFFFFFFFFFF#.",
		".#SS########SS#.",
		"..##........##..",
		"................",
		"................",
	],
	"settings": [
		"......####......",
		"......#HH#......",
		"..##.##FF##.##..",
		".#HH#FFFFFF#HH#.",
		".#FFFFFFFFFFFF#.",
		"..#FF######FF#..",
		"###F##SSSS##F###",
		"#HFF##S##S##FFH#",
		"#SSS##S##S##SSS#",
		"###S##SSSS##S###",
		"..#SS######SS#..",
		".#SSSSSSSSSSSS#.",
		".#SS#SSSSSS#SS#.",
		"..##.##SS##.##..",
		"......#SS#......",
		"......####......",
	],
	"token": [
		".......##.......",
		"......#HH#......",
		".....#HHHH#.....",
		"....#HHFFHH#....",
		"...#HFFFFFFH#...",
		"..#HFF####FFH#..",
		".#HFF#HHHH#FFH#.",
		"#HHFF#HFFH#FFHH#",
		"#SSFF#FFFF#FFSS#",
		".#SSF#SSSS#FSS#.",
		"..#SS######SS#..",
		"...#SSSSSSSS#...",
		"....#SSSSSS#....",
		".....#SSSS#.....",
		"......#SS#......",
		".......##.......",
	],
}


static func get_icon(icon_id: String, fill_col: Color, outline_col: Color = Color(0.106, 0.118, 0.212, 1.0)) -> ImageTexture:
	var key: String = "%s_%s_%s" % [icon_id, fill_col.to_html(false), outline_col.to_html(false)]
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var rows: Array = GLYPHS.get(icon_id, GLYPHS["token"]) as Array
	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var hi_col: Color = fill_col.lightened(0.28)
	hi_col.a = fill_col.a
	var sh_col: Color = fill_col.darkened(0.26)
	sh_col.a = fill_col.a

	for y in range(mini(16, rows.size())):
		var line: String = str(rows[y])
		for x in range(mini(16, line.length())):
			var ch: String = line[x]
			match ch:
				"#":
					img.set_pixel(x, y, outline_col)
				"F":
					img.set_pixel(x, y, fill_col)
				"H":
					img.set_pixel(x, y, hi_col)
				"S":
					img.set_pixel(x, y, sh_col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
