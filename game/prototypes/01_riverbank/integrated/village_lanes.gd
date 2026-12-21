extends RefCounted

const WORK := .414
const WORK_OFFSET := 5.16
# The order of these lanes is also the save order for households.
const FIRST := 9
enum Craft { MILL, SALT, CLAY, TEA }
const PLACES := [
	{"key":"WINDMILL","craft":Craft.MILL,"paint":Color("a24933"),"goods":&"SeedRafts",
	"lane":[Vector2(-241,-72),Vector2(-253,-80),Vector2(-264,-95),Vector2(-284,-101),Vector2(-299,-113),Vector2(-313,-109),Vector2(-334,-91),Vector2(-355,-94)]},
	{"key":"SALT_COVE","craft":Craft.SALT,"paint":Color("357678"),"goods":&"SilkBands",
	"lane":[Vector2(-274,258),Vector2(-282,247),Vector2(-286,231),Vector2(-302,217),Vector2(-317,213),Vector2(-336,221),Vector2(-351,216),Vector2(-363,202)]},
	{"key":"POTTERS","craft":Craft.CLAY,"paint":Color("b26743"),"goods":&"ClayBottles",
	"lane":[Vector2(224,-101),Vector2(237,-97),Vector2(246,-79),Vector2(270,-67),Vector2(285,-48),Vector2(306,-41),Vector2(327,-50),Vector2(345,-47)]},
	{"key":"TEA_HILL","craft":Craft.TEA,"paint":Color("54765d"),"goods":&"BarkFans",
	"lane":[Vector2(249,136),Vector2(259,123),Vector2(264,106),Vector2(281,94),Vector2(298,95),Vector2(320,82),Vector2(343,86),Vector2(356,99)]}
]
const CONNECTIONS := [
	[5,.88,9,.12,[Vector2(-94,-56),Vector2(-112,-66),Vector2(-124,-71),Vector2(-148,-81),Vector2(-164,-98),Vector2(-191,-106),Vector2(-216,-89),Vector2(-233,-83)]],
	[0,.86,9,.47,[Vector2(-118,24),Vector2(-141,16),Vector2(-161,21),Vector2(-185,11),Vector2(-216,4),Vector2(-237,-11),Vector2(-262,-22),Vector2(-278,-44),Vector2(-270,-66),Vector2(-281,-88)]],
	[9,.82,10,.73,[Vector2(-340,-68),Vector2(-333,-40),Vector2(-301,-15),Vector2(-293,14),Vector2(-305,42),Vector2(-303,70),Vector2(-322,99),Vector2(-324,125),Vector2(-310,150),Vector2(-314,181),Vector2(-333,200)]],
	[7,.94,10,.43,[Vector2(-118,81),Vector2(-138,98),Vector2(-162,107),Vector2(-190,132),Vector2(-226,140),Vector2(-240,154),Vector2(-269,161),Vector2(-290,187)]],
	[2,.62,10,.23,[Vector2(-133,257),Vector2(-148,272),Vector2(-169,268),Vector2(-179,246),Vector2(-197,225),Vector2(-211,211),Vector2(-235,201),Vector2(-255,204),Vector2(-270,220)]],
	[1,.84,11,.21,[Vector2(117,7),Vector2(147,-5),Vector2(166,-26),Vector2(190,-28),Vector2(216,-44),Vector2(226,-68)]],
	[6,.89,11,.06,[Vector2(144,-214),Vector2(172,-221),Vector2(191,-203),Vector2(196,-181),Vector2(221,-165),Vector2(233,-139)]],
	[11,.77,12,.58,[Vector2(308,-21),Vector2(291,-6),Vector2(286,17),Vector2(302,36),Vector2(311,62)]],
	[8,.91,12,.1,[Vector2(119,146),Vector2(131,120),Vector2(158,105),Vector2(188,112),Vector2(207,104),Vector2(233,121)]],
	[4,.46,12,.33,[Vector2(117,239),Vector2(139,221),Vector2(164,216),Vector2(183,202),Vector2(190,179),Vector2(222,173),Vector2(242,162),Vector2(239,148),Vector2(249,132)]]
]


static func inside(point: Vector2,margin: float) -> bool:
	if absf(point.x)<201.: return false
	for place: Dictionary in PLACES:
		var knots: Array = place.lane
		for i in knots.size()-1:
			var a: Vector2 = knots[i]
			if absf(a.y-point.y)>48.: continue
			if Geometry2D.get_closest_point_to_segment(point,a,knots[i+1]).distance_to(point)<13.+margin: return true
	return false
