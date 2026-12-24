extends RefCounted
## Indexed pixel art for the title crest and command icons. Built once, without
## loading battle scenes or a character sheet during startup.
const GEM := [
	"....####.....####....",
	"..##yyyo#...#oyyy##..",
	".#ywpppro#.#orpppwy#.",
	".#wprrrrro#orrrrrpw#.",
	"#ypwwwrrrrorrrrrrrpy#",
	"#ypwwrrrppppprrrrrro#",
	"#opwrrrpppwppprrrrro#",
	"#orrrrrprrwpprrrrrao#",
	".#orrrrrrywyrrrrrao#.",
	".#orrrrpwwwwwwprrao#.",
	"..#orrrrrywyrrrrao#..",
	"...#orrrrrwrrrrao#...",
	"....#oarrrwrrrao#....",
	".....#oaarrrrao#.....",
	"......#oaarrro#......",
	".......#oaara#.......",
	"........#oyo#........",
	".........#w#.........",
	"..........#..........",
]
const WING := [
	"##..................................",
	"#w###...............................",
	".#www####...........................",
	"..#ywwwww######.....................",
	"...#oywwwwwwwww########.............",
	"....##oyyyyywwwwwwwwwww######.......",
	"...#ww##oooyyyyyyyyywwwwwwwww###....",
	"....#wwwww####ooooyyyyyyyyyywwwy##..",
	".....#yywwwwww####ooooooyyyyyyywwy#.",
	"......##oyyywwwwwwwww####ooyyoyywwy#",
	"........###ooyyyyywwwwwww#ooyooyywy#",
	".........#ww####ooyyyyywwww#oyooyyy#",
	"..........#wwwyy###ooyyywwww#oyooyy#",
	"...........##yywwwy##ooyywwwy#oyooy#",
	".............##ooywwy##oyywwy#ooyoo#",
	"...............##oyywwy#oyywy#ooaoo#",
	".................##ooywy#oyyy#oaa##.",
	"...................##oyy#oyy#o###...",
	".....................##o#oy##.......",
	".......................####.........",
]
const COMMANDS := {
	"Play": [
		"....####.........", "...######...###..", "...######..#####.", "...######..#####.",
		"....####....###..", ".....##..........", "...........#####.", "..########..#####",
		".##########..####", "############.####", "############.####", "############.####",
	],
	"Settings": [
		"......####......", "..##..####..##..", ".##############.", ".##############.",
		"..############..", "..####....####..", "#####......#####", "#####......#####",
		"#####......#####", "#####......#####", "..####....####..", "..############..",
		".##############.", ".##############.", "..##..####..##..", "......####......",
	],
	"Credits": [
		"..####.....####..", ".######...######.", "#......#.#......#", "#......###......#",
		"#.####..#..####.#", "#.......#.......#", "#.####..#..####.#", "#.......#.......#",
		"#.###...#...###.#", "#.......#.......#", "#..###..#..###..#", "###...#####...###",
		".......###.......",
	],
	"Quit": [
		"##########......", "##########......", "##..####........", "##..####...#....",
		"##..####...##...", "##..####...###..", "##..####....###.", "##..##..########",
		"##..##..########", "##..####....###.", "##..####...###..", "##..####...##...",
		"##..####...#....", "##..####........", "##########......", "##########......",
	]
}
const PALETTE := {"#": Color("271527"), "w": Color("fff6d9"), "y": Color("ffc655"),
	"o": Color("b76a38"), "a": Color("871b40"), "r": Color("db334b"), "p": Color("ff8490")}
static var _cache := {}


static func sprite(id: String) -> Texture2D:
	if _cache.has(id): return _cache[id]
	var rows: Array = GEM if id == "gem" else WING if id == "wing" else COMMANDS[id]
	var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				image.set_pixel(x, y, Color.WHITE if COMMANDS.has(id) else PALETTE[key])
	var texture := ImageTexture.create_from_image(image)
	_cache[id] = texture
	return texture
