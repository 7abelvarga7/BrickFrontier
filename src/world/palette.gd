extends RefCounted

# Zero is air. GPU vertex colors are linear, UI swatches are sRGB.
enum { AIR, RED, ORANGE, GOLD, LIME, GREEN, AZURE, BLUE, VIOLET, WHITE, BLACK,
	GRASS, FERN, MOSS, PINE, SOIL, CLAY, SAND, STONE, SLATE, BARK, CREAM, CRIMSON }
const LABELS := ["", "Signal red", "Tangerine", "Sunflower", "Lime", "Leaf",
	"Lagoon", "Cobalt", "Violet", "Porcelain", "Graphite"]
const COLORS := [
	Color.TRANSPARENT, Color("e63331"), Color("ff761b"), Color("ffca22"), Color("a0d633"),
	Color("149756"), Color("17bfcf"), Color("1664cc"), Color("9158d0"), Color("f5f4e9"),
	Color("27314a"), Color("30b654"), Color("15984c"), Color("63c941"), Color("16735c"),
	Color("995732"), Color("bf7945"), Color("e7b86c"), Color("a7b4c3"), Color("63728b"),
	Color("76412d"), Color("ffe1a7"), Color("a92431")
]

static func linear() -> PackedColorArray:
	var colors := PackedColorArray()
	for color: Color in COLORS:
		colors.append(color.srgb_to_linear())
	return colors
