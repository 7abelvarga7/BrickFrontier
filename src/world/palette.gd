extends RefCounted

# Zero is air. GPU vertex colors are linear, UI swatches are sRGB.
enum { AIR, RED, ORANGE, GOLD, LIME, GREEN, AZURE, BLUE, VIOLET, WHITE, BLACK,
	GRASS, FERN, MOSS, PINE, SOIL, CLAY, SAND, STONE, SLATE, BARK, CREAM, CRIMSON }
const LABELS := ["", "Signal red", "Tangerine", "Sunflower", "Lime", "Leaf",
	"Lagoon", "Cobalt", "Violet", "Porcelain", "Graphite"]
const COLORS := [
	Color.TRANSPARENT, Color("df2025"), Color("ff7210"), Color("ffd029"), Color("a9d62e"),
	Color("009b48"), Color("20c4dc"), Color("095dcd"), Color("8844c6"), Color("faf9f2"),
	Color("222733"), Color("47b447"), Color("159643"), Color("80c63a"), Color("08674e"),
	Color("91522e"), Color("c87744"), Color("f3cb84"), Color("b2bbc8"), Color("626f84"),
	Color("6e3a23"), Color("ffe1a7"), Color("a92431")
]

static func linear() -> PackedColorArray:
	var colors := PackedColorArray()
	for color: Color in COLORS:
		colors.append(color.srgb_to_linear())
	return colors
