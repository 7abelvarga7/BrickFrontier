extends RefCounted

# Small assemblies share the parcel brick batch. Dimensions in decimetres:
# [width, height, depth, finish, optional x, bottom, z]. Omitted bottom stacks.
const IRON:="334452"
const SILVER:="a8b7b7"
const INK:="192431"
const WHITE:="f5ebce"
const RED:="c63830"
const GOLD:="f8b92d"
const BLUE:="2066a1"
const AQUA:="69d8dc"
const PINE:="196349"
const LEAF:="65a535"
const WOOD:="945332"
const SAND:="dca869"
const ROSE:="db5174"
const ORANGE:="f87524"
const INOX:="69818b"
const MODELS:={
	# Street services
	"litter_basket":[[9,2,9,IRON],[11,10,11,PINE],[10,1,10,INK],[2,4,10,PINE,-5],[2,4,10,PINE,5,13],[13,2,13,PINE]],
	"recycling_pair":[[21,2,10,IRON],[9,12,9,BLUE,-5],[9,12,9,PINE,5,2],[8,2,7,GOLD,-5,14],[8,2,7,WHITE,5,14],[6,2,1,INK,5,10,5]],
	"post_box":[[10,2,9,IRON],[5,7,5,IRON],[12,10,9,RED],[13,2,11,RED],[9,1,1,INK,0,16,5],[5,3,1,WHITE,0,11,5]],
	"fire_plug":[[8,2,8,IRON],[6,10,6,RED],[8,1,8,WHITE],[5,2,5,RED],[12,4,4,RED,0,6],[3,3,3,SILVER,0,7,4]],
	"ticket_meter":[[6,1,6,IRON],[3,13,3,INOX],[7,8,5,BLUE],[5,3,1,AQUA,0,18,3],[3,1,1,GOLD,0,15,3]],
	"district_clock":[[9,2,9,IRON],[4,21,4,PINE],[13,13,4,PINE],[11,11,1,WHITE,0,24,2.5],[1,5,1,INK,0,29,3.5],[4,1,1,INK,2,29,3.5],[3,2,3,GOLD,0,36]],
	"wayfinder":[[6,2,6,IRON],[2,26,2,IRON],[15,4,2,BLUE,-5,22,2],[3,2,2,WHITE,-13,23,2],[17,4,2,PINE,6,17,2],[3,2,2,WHITE,15,18,2]],
	"notice_case":[[2,22,4,WOOD,-9],[2,22,4,WOOD,9,0],[20,12,3,WOOD,0,10],[23,2,6,PINE],[8,8,1,WHITE,-4,12,2],[5,6,1,GOLD,4,14,2]],
	"public_phone":[[13,2,12,IRON],[12,21,3,BLUE,0,2,-4],[14,2,13,BLUE],[8,10,5,IRON,0,10],[2,8,2,RED,-3,11,3],[4,3,1,SILVER,1,12,3]],
	"drinking_tap":[[10,2,10,SILVER],[6,9,6,INOX],[13,2,10,SILVER],[9,1,7,AQUA],[2,5,2,IRON,-5,13],[4,1,2,IRON,-4,18]],
	# Utilities
	"transformer":[[19,2,12,IRON],[17,14,11,INOX],[18,1,12,SILVER],[2,5,2,INK,-5],[2,5,2,INK,0,17],[2,5,2,INK,5,17],[6,4,1,GOLD,0,6,6]],
	"gas_main":[[4,11,4,GOLD,-6],[4,11,4,GOLD,6,0],[16,4,4,GOLD,0,11],[3,3,3,IRON],[8,1,6,RED]],
	"ev_charger":[[11,2,9,IRON],[8,17,6,WHITE],[8,3,6,PINE],[6,4,1,INK,0,13,3.5],[2,13,2,INK,6,4],[4,2,2,INK,5,16],[4,2,2,INK,5,3]],
	"street_sweeper_cart":[[3,5,5,INK,-6],[3,5,5,INK,6,0],[11,10,10,PINE,0,3],[13,2,11,IRON],[2,20,2,WOOD,5,4,-4],[6,5,3,SAND,5,21,-4]],
	"salt_chest":[[19,8,11,GOLD],[21,2,13,INK],[6,2,2,IRON,0,7,6],[16,1,1,WHITE,0,4,6]],
	"substation":[[17,2,10,INOX],[14,18,8,PINE],[16,2,10,IRON],[10,1,1,INK,0,16,4.5],[10,1,1,INK,0,14,4.5],[2,3,1,SILVER,4,7,4.5]],
	"hose_reel":[[12,2,8,IRON],[3,11,4,IRON],[14,13,3,RED,0,5],[11,10,4,INK,0,6,3],[4,4,2,RED,0,9,6],[2,6,2,INK,5,2,3]],
	"emergency_beacon":[[7,3,7,INK],[4,16,4,ORANGE],[7,2,7,INK],[5,4,5,AQUA],[3,2,3,WHITE],[4,4,2,RED,0,12,3]],
	"vent_cowl":[[14,2,12,SILVER],[10,9,8,IRON],[10,6,13,INOX,0,11,2],[8,4,1,INK,0,12,9],[8,1,1,SILVER,0,14,10]],
	"service_locker":[[22,2,10,IRON],[21,19,9,BLUE],[23,2,10,WHITE],[9,16,1,AQUA,-5,3,5],[9,7,1,GOLD,5,12,5],[9,8,1,WHITE,5,3,5],[4,1,1,INK,5,16,6]],
	# Gardens and recreation
	"bird_table":[[8,2,8,WOOD],[3,12,3,WOOD],[13,2,9,SAND],[2,6,2,WOOD,-4],[2,6,2,WOOD,4,16],[15,2,10,RED],[9,2,10,RED]],
	"bird_bath":[[10,2,10,SILVER],[5,8,5,SILVER],[10,2,10,SILVER],[15,2,15,WHITE],[12,1,12,AQUA],[3,3,3,BLUE,6,14]],
	"sundial":[[12,2,12,WHITE],[8,9,8,SAND],[16,2,14,WHITE],[2,5,8,GOLD],[2,3,4,GOLD,0,18,-2]],
	"chess_table":[[9,2,9,IRON],[4,7,4,PINE],[16,2,16,WOOD],[12,1,12,WHITE],[6,1,6,INK,3,12,3],[6,1,6,INK,-3,12,-3],[2,4,2,RED,3,13,3]],
	"reading_exchange":[[8,2,8,WOOD],[4,9,4,WOOD],[13,10,7,BLUE],[16,2,10,RED],[11,7,1,INK,0,12,4],[3,5,1,GOLD,-3,12,5],[2,6,1,WHITE,0,12,5],[2,4,1,ROSE,3,12,5]],
	"dog_bowl":[[11,2,9,RED],[9,1,7,AQUA],[3,10,3,IRON,7,0],[6,3,4,SILVER,6,10]],
	"picnic_hamper":[[14,7,9,SAND],[15,1,10,WOOD],[2,5,2,WOOD,-5],[2,5,2,WOOD,5,8],[12,2,2,WOOD],[5,5,1,RED,2,3,5]],
	"garden_cart":[[4,6,6,INK,-6],[3,5,3,WOOD,5,0],[17,4,10,PINE,0,5],[20,2,12,PINE],[9,2,2,WOOD,11,6,3],[9,2,2,WOOD,11,6,-3],[13,2,8,WOOD,0,11]],
	"watering_can":[[9,8,7,PINE],[6,2,6,PINE],[3,4,3,PINE,5,4],[3,4,3,PINE,7,7],[5,2,4,GOLD,8,11],[2,6,2,IRON,-5,2]],
	"beehive":[[11,3,10,WOOD],[13,5,11,GOLD],[13,5,11,WHITE],[13,5,11,GOLD],[15,2,13,WOOD],[7,1,1,INK,0,5,6]],
	# Botanical silhouettes
	"fan_palm":[[10,7,10,WOOD],[12,2,12,SAND],[3,12,3,WOOD],[17,3,5,PINE],[5,3,17,LEAF,0,21],[9,4,9,LEAF,0,24]],
	"barrel_cactus":[[9,5,9,ORANGE],[12,2,12,WOOD],[7,8,7,PINE],[9,5,5,LEAF,0,9],[5,2,5,LEAF,0,15],[3,2,3,ROSE]],
	"prickly_pear":[[11,7,10,SAND],[6,9,4,PINE],[4,7,4,LEAF,-4,12],[4,6,3,PINE,4,9],[3,6,3,LEAF,6,13],[2,2,2,RED,6,19]],
	"bamboo":[[16,6,9,IRON],[2,21,2,LEAF,-5],[2,25,2,PINE,0,6],[2,16,2,LEAF,5,6],[7,3,4,PINE,-6,21],[8,3,5,LEAF,2,26],[6,4,4,PINE,6,16]],
	"sunflowers":[[18,6,8,WOOD],[2,14,2,PINE,-5],[2,10,2,PINE,4,6],[8,8,3,GOLD,-5,18],[6,6,3,GOLD,4,15],[4,4,2,WOOD,-5,20,2],[3,3,2,WOOD,4,16,2]],
	"trailing_ivy":[[5,12,5,WHITE],[14,5,11,WOOD],[17,4,14,PINE],[4,9,3,LEAF,-5,10,6],[3,6,3,PINE,4,13,6],[10,3,9,LEAF,0,21]],
	"box_spiral":[[9,6,9,WHITE],[3,18,3,WOOD],[12,5,10,PINE,0,7],[9,5,9,LEAF,2,13],[8,4,7,PINE,-1,19],[5,4,5,LEAF,0,23]],
	"lavender":[[18,5,8,INOX],[17,4,9,PINE],[3,6,3,"8557ad",-6],[3,9,3,"a767cb",-2,9],[3,5,3,"8557ad",2,9],[3,7,3,"a767cb",6,9]],
	"citrus_tree":[[10,7,10,WOOD],[4,10,4,WOOD],[13,10,11,PINE],[9,4,9,LEAF],[3,3,3,ORANGE,-4,19,6],[3,3,3,ORANGE,3,23,6],[3,3,3,GOLD,6,18,-2]],
	"rose_trellis":[[21,5,7,SAND],[2,18,2,WOOD,-8],[2,18,2,WOOD,8,5],[21,2,4,WOOD],[18,4,5,LEAF,0,10],[18,4,5,PINE,0,18],[5,4,4,ROSE,-5,18,3],[4,4,4,RED,4,10,3]],
	# Shop displays
	"tailor_dummy":[[9,1,7,IRON],[2,9,2,IRON],[8,8,5,ROSE],[12,3,5,ROSE],[3,3,3,SAND],[8,1,6,GOLD,0,12]],
	"book_cart":[[3,4,4,INK,-7],[3,4,4,INK,7,0],[20,10,8,WOOD,0,4],[22,1,10,SAND],[5,5,7,RED,-6],[4,7,7,BLUE,-1,15],[5,4,7,PINE,5,15]],
	"cobbler_boot":[[14,7,10,IRON],[19,2,10,WHITE],[16,2,7,INK],[9,9,7,WOOD,-4],[7,4,7,WOOD,4,11],[10,2,8,SAND,-4,20]],
	"record_crate":[[15,9,10,WOOD],[12,8,2,INK,0,9,-3],[11,7,2,BLUE,0,9],[10,5,2,RED,0,9,3],[4,4,1,WHITE,0,10,4.5]],
	"barber_post":[[9,3,9,IRON],[6,5,6,WHITE],[6,4,6,RED],[6,4,6,WHITE],[6,4,6,BLUE],[8,2,8,IRON],[6,5,6,WHITE]],
	"fruit_steps":[[16,7,12,WOOD],[16,6,6,SAND,0,7,-3],[14,3,5,LEAF,0,13,-3],[6,3,5,RED,-4,7,3],[7,3,5,ORANGE,3,7,3]],
	"gallery_easel":[[2,19,4,WOOD,-5],[2,19,4,WOOD,5,0],[17,2,7,SAND,0,7],[15,12,2,WHITE,0,9,3],[12,5,1,AQUA,0,14,4.5],[10,3,1,PINE,0,11,4.5],[3,3,1,GOLD,3,16,5.5]],
	"awning_board":[[17,2,9,INK],[12,16,4,WOOD],[11,12,1,PINE,0,4,2.5],[8,1,1,WHITE,0,13,3.5],[5,1,1,WHITE,-1,10,3.5],[16,2,8,RED,0,18]],
	"camera_display":[[10,9,10,BLUE],[16,2,10,INK],[13,7,6,IRON],[6,3,5,INK,-2],[6,6,3,INK,1,11,4],[4,4,1,AQUA,1,12,6]],
	"flower_cones":[[16,3,10,WOOD],[6,8,7,INOX,-4],[6,11,7,SILVER,4,3],[7,5,8,PINE,-4,11],[8,4,8,LEAF,4,14],[7,4,6,ROSE,-4,16],[6,3,6,WHITE,4,18]],
	# Food and drink
	"espresso_bar":[[19,10,10,WOOD],[21,2,12,WHITE],[12,7,6,RED,-3],[10,3,2,INK,-3,13,3],[3,4,3,WHITE,6,12],[5,1,4,IRON,6,16]],
	"lemonade_stand":[[20,10,10,GOLD],[22,2,11,SAND],[2,10,2,WOOD,-9],[2,10,2,WOOD,9,12],[25,2,12,GOLD],[6,6,5,AQUA,2,12],[7,1,6,WHITE,2,18]],
	"bakery_tray":[[13,10,8,WOOD],[19,3,12,SAND],[4,9,4,GOLD,-6],[4,12,4,SAND,-1,13],[4,7,4,GOLD,4,13],[18,1,1,WHITE,0,10,6.5]],
	"gelato_freezer":[[18,2,10,IRON],[20,10,12,ROSE],[19,2,11,WHITE],[5,2,7,PINE,-6],[5,2,7,SAND,0,14],[5,2,7,ROSE,6,14],[20,1,12,AQUA,0,16]],
	"grill":[[3,9,7,IRON,-6],[3,9,7,IRON,6,0],[18,4,10,RED,0,9],[17,1,9,INK],[3,2,7,WOOD,-4],[3,2,7,WOOD,2,14],[18,6,2,IRON,0,13,-5]],
	"popcorn_machine":[[11,8,9,RED],[11,10,9,AQUA],[13,2,11,RED],[9,3,1,GOLD,0,9,5],[6,3,1,IRON,0,15,5],[9,2,8,WHITE,0,20]],
	"hotdog_trolley":[[4,6,6,INK,-7],[3,5,4,IRON,7,0],[21,6,10,RED,0,5],[23,2,11,SILVER],[2,12,2,IRON,-8,13,-4],[24,2,13,RED,0,25],[4,4,3,GOLD,5,13],[4,5,3,RED,0,13]],
	"bistro_stool":[[7,1,7,IRON],[2,8,2,IRON],[8,2,8,RED],[7,6,1,RED,0,11,-4],[6,1,4,SILVER,0,4,2]],
	"teapot_sign":[[14,10,11,BLUE],[19,2,12,WOOD],[11,8,8,WHITE],[7,2,6,BLUE],[3,2,3,WHITE],[5,3,4,WHITE,-7,16],[3,4,4,WHITE,-9,18],[3,6,3,BLUE,6,13]],
	"ramen_counter":[[20,11,9,RED],[22,1,10,INK],[9,4,8,WHITE,-3],[10,1,9,SAND,-3,16],[1,8,1,WOOD,-5,17],[1,7,1,WOOD,-3,17],[4,6,4,IRON,6,12]],
	# Freight and maintenance
	"oil_drum":[[10,2,10,IRON],[9,12,9,BLUE],[10,2,10,IRON],[10,1,10,WHITE,0,7],[3,1,3,SILVER,2,16,2]],
	"pallet_stack":[[18,2,12,WOOD],[4,2,12,SAND,-6],[4,2,12,SAND,6,2],[18,2,12,SAND],[18,2,10,WOOD],[10,6,8,SAND,3],[2,7,9,IRON,3,8]],
	"cable_spool":[[16,2,16,WOOD],[10,10,10,INK],[16,2,16,SAND],[4,1,4,WOOD],[12,2,11,IRON,0,6]],
	"fork_barrier":[[6,2,9,INK,-9],[6,2,9,INK,9,0],[2,12,3,IRON,-9,2],[2,12,3,IRON,9,2],[24,4,3,WHITE,0,9,3],[5,4,1,RED,-6,9,5],[5,4,1,RED,6,9,5]],
	"mixer":[[16,2,9,IRON],[5,9,6,GOLD],[13,10,9,ORANGE],[7,7,2,INK,0,13,5],[3,6,8,IRON,8,11],[4,5,5,INK,-7,0]],
	"welding_bottles":[[14,2,8,IRON],[6,15,6,RED,-4],[6,18,6,BLUE,4,2],[2,3,2,GOLD,4,20],[2,3,2,IRON,-4,17],[15,2,7,INK,0,9]],
	"yard_skip":[[19,3,10,IRON],[23,9,14,ORANGE],[25,2,16,ORANGE],[21,1,12,INK],[7,3,7,SILVER,-5],[6,5,5,WOOD,3,15]],
	"chain_hoist":[[16,2,9,IRON],[4,22,5,GOLD,-5],[18,3,5,GOLD,2,24],[1,11,1,INK,8,13],[4,2,2,IRON,7,11],[2,3,2,IRON,5,12]],
	"work_light":[[13,2,8,INK],[3,16,3,GOLD],[17,2,3,IRON],[7,6,4,INK,-5],[7,6,4,INK,5,20],[6,4,1,WHITE,-5,21,2.5],[6,4,1,WHITE,5,21,2.5]],
	"tool_drawers":[[15,2,8,IRON],[16,11,9,RED],[18,2,10,INK],[13,1,1,SILVER,0,10,5],[13,1,1,SILVER,0,7,5],[13,1,1,SILVER,0,4,5]],
	# Domestic
	"mail_flag":[[4,12,4,WOOD],[11,6,6,BLUE],[8,2,6,BLUE],[2,7,1,RED,3,15,3.5],[4,2,1,RED,2,22,3.5]],
	"wood_pile":[[17,2,10,IRON],[5,4,9,WOOD,-6],[5,4,9,SAND,0,2],[5,4,9,WOOD,6,2],[5,4,9,WOOD,3,6],[5,4,9,SAND,-3,6],[5,4,9,WOOD,0,10]],
	"rain_barrel":[[11,14,11,BLUE],[13,2,13,INK],[2,3,4,GOLD,0,4,7],[3,8,3,IRON,4,16,-4],[7,3,3,IRON,2,24,-4]],
	"picket_gate":[[3,13,3,WHITE,-10],[3,13,3,WHITE,10,0],[18,3,2,SAND,0,4],[18,2,2,SAND,0,9],[3,11,2,WHITE,-5,1,2],[3,11,2,WHITE,0,1,2],[3,11,2,WHITE,5,1,2]],
	"kennel":[[15,11,12,WOOD],[18,2,14,RED],[12,2,14,RED],[7,2,14,RED],[7,8,1,INK,0,0,6.5],[4,2,1,WHITE,0,9,6.5]],
	"laundry_line":[[2,20,2,IRON,-11],[2,20,2,IRON,11,0],[21,1,1,IRON,0,18],[8,11,1,AQUA,-5,7],[6,8,1,WHITE,4,10],[3,4,1,ROSE,8,14,1]],
	"tricycle":[[5,5,3,INK,-5,0,-4],[5,5,3,INK,-5,0,4],[7,7,3,INK,6,0],[14,2,6,RED,0,5],[6,2,6,INK,-4,7],[2,7,2,RED,6,7],[2,2,8,SILVER,6,14]],
	"rocking_horse":[[19,2,7,WOOD],[4,4,5,SAND,-5],[4,4,5,SAND,5,2],[14,5,6,WOOD,0,6],[4,7,5,WOOD,5,10],[8,4,5,SAND,7,15],[6,2,7,RED,-2,11]],
	"compost_bin":[[14,3,12,WOOD],[13,10,11,PINE],[15,2,13,WOOD],[5,1,2,INK],[9,4,1,IRON,0,3,6]],
	"bird_house":[[5,20,5,WOOD],[10,10,9,SAND],[13,2,11,PINE],[8,2,11,PINE],[4,4,1,INK,0,24,5],[2,1,4,WOOD,0,22,6]],
	# Transit
	"bike_rack":[[22,1,7,IRON],[2,9,2,INOX,-9],[2,9,2,INOX,0,1],[2,9,2,INOX,9,1],[20,2,2,SILVER,0,10]],
	"bus_flag":[[7,2,7,IRON],[2,25,2,IRON],[11,8,2,GOLD],[8,4,1,INK,0,29,1.5],[6,8,1,WHITE,0,13,1.5]],
	"taxi_call":[[8,2,8,INK],[5,15,5,GOLD],[13,5,5,GOLD],[3,3,1,INK,-4,18,3],[3,3,1,INK,4,18,3],[3,3,1,RED,0,12,3]],
	"route_map":[[16,2,6,INK],[6,7,3,IRON],[18,16,3,BLUE],[15,13,1,WHITE,0,10,2],[2,10,1,PINE,-5,12,3],[11,2,1,RED,1,15,3],[3,3,1,GOLD,4,15,4]],
	"scooter":[[5,5,3,INK,-6],[5,5,3,INK,6,0],[14,2,4,AQUA,0,4],[2,11,2,IRON,6,6],[3,2,9,INK,6,17]],
	"luggage_trolley":[[3,4,4,INK,-7],[3,4,4,INK,7,0],[19,2,9,SILVER,0,4],[2,13,2,IRON,-8,6],[3,2,9,INK,-8,19],[13,5,8,WOOD,1,6],[9,5,7,RED,2,11]],
	"fare_gate":[[8,14,9,INOX,-6],[9,2,10,BLUE,-6,14],[12,2,2,IRON,4,10],[3,4,1,LEAF,-6,9,5]],
	"signal_box":[[6,2,6,IRON],[3,17,3,IRON],[7,13,6,INK],[4,4,1,RED,0,27,3.5],[4,4,1,PINE,0,21,3.5],[8,1,8,IRON,0,32]],
	"platform_scale":[[17,2,12,SILVER],[3,14,3,BLUE,-6,2,-4],[9,7,4,BLUE,-6,16,-4],[7,5,1,WHITE,-6,17,-1.5],[1,3,1,INK,-6,18,-0.5]],
	"timetable":[[2,23,2,BLUE,-6],[2,23,2,BLUE,6,0],[14,15,2,WHITE,0,8,2],[15,3,3,BLUE,0,23,2],[10,1,1,RED,0,19,3.5],[10,1,1,IRON,0,15,3.5],[10,1,1,IRON,0,11,3.5]],
	# Spaceport instruments
	"telescope":[[12,2,9,IRON],[4,12,4,INOX],[14,6,6,WHITE],[4,8,8,BLUE,8,13],[1,5,5,AQUA,10.5,15],[5,3,3,INK,-9,15]],
	"windsock":[[7,2,7,IRON],[2,27,2,INOX],[5,7,7,RED,2,27],[5,5,5,WHITE,7,28],[5,3,3,RED,12,29]],
	"rover":[[5,6,12,INK,-6],[5,6,12,INK,6,0],[17,6,9,WHITE,0,5],[3,8,3,IRON],[9,4,5,WHITE],[3,3,1,AQUA,-2,19,3],[3,3,1,INK,2,19,3]],
	"test_rocket":[[14,2,12,IRON],[7,5,7,INK],[9,14,9,WHITE],[7,4,7,RED],[4,4,4,RED],[15,6,4,BLUE,0,4],[4,4,1,AQUA,0,15,5]],
	"radar":[[12,3,9,BLUE],[4,11,4,INOX],[19,3,9,WHITE],[3,4,9,WHITE,-8],[3,4,9,WHITE,8,17],[2,6,2,IRON,0,17],[4,3,4,RED]],
	"solar_bank":[[15,2,9,IRON],[5,8,4,SILVER],[23,2,13,INOX],[10,1,11,BLUE,-5.5],[10,1,11,BLUE,5.5,12],[22,1,1,AQUA,0,13]],
	"sampling_probe":[[9,4,9,GOLD],[6,10,6,WHITE],[4,5,4,INK],[2,9,2,SILVER],[5,3,5,RED],[13,3,4,BLUE,0,9]],
	"cryostat":[[14,2,11,INOX],[10,17,9,AQUA],[12,3,11,WHITE],[5,3,5,SILVER],[12,2,11,IRON,0,9],[4,6,2,BLUE,0,11,5]],
	"relay_mast":[[11,4,10,WHITE],[3,26,3,IRON],[2,6,2,RED],[14,2,4,WHITE,0,23],[3,8,3,WHITE,-6,20],[3,8,3,WHITE,6,20],[9,2,3,RED,0,14]],
	"lander":[[5,3,7,INK,-8],[5,3,7,INK,8,0],[2,7,3,SILVER,-8,3],[2,7,3,SILVER,8,3],[19,3,8,GOLD,0,10],[12,8,9,WHITE],[7,3,7,INK],[6,4,1,AQUA,0,15,5]]
}

# District palettes select compatible uses. Pair public services and local displays.
const PALETTES:=[
	[0,8,4,5,1,3],[4,5,0,8,2,3],[7,2,3,4,5,0],[3,7,2,1,0,8],
	[6,1,8,0,6,5],[],[],[9,1,8,0,9,3]]
const BAYS:=[23,29,36,43,49,71,77,84,91,97]

static func build(p:RefCounted)->void:
	if p.lod!=0 or p.meta.use!="lot" or p.index.y==6: return
	if p.index in [p.Plan.MAIN_SQUARE,p.Plan.OCTAN_HQ]: return
	var families:Array=PALETTES[p.district]
	var names:=MODELS.keys()
	var seed_id:int=p.index.x*37+p.index.y*71
	for side:int in [-1,1]:
		var narrow:bool=p.district in [0,1,2]
		var rot:=Basis(Vector3.UP,(PI if side<0 else 0.0) if narrow else side*PI/2)
		for j in BAYS.size():
			var base:=Vector3(60+side*44.6,0.04,BAYS[j])
			var radius:=Vector3(1.2,0,1.8)
			if narrow:
				base=Vector3([16,21,26,37,51,66,79,85,91,104][j],0.04,60+side*44.6)
				radius=Vector3(1.8,0,1.2)
			var space:=AABB(base-radius,radius*2+Vector3.UP*4)
			if not p.nav.clear(space):continue
			var slot:=j+(10 if side>0 else 0)
			var family:int=families[(seed_id+slot)%families.size()]
			var item:String=names[family*10+posmod(seed_id/6+slot*7+slot/6,10)]
			p.nav.reserve("street_detail",space)
			p.tag("street/%s/%d"%[item,slot],"solid")
			_assemble(p,item,base,rot)
	p.tag("")

static func _assemble(p:RefCounted,item:String,base:Vector3,rot:Basis)->void:
	var top:=0.0
	for part:Array in MODELS[item]:
		var size:=Vector3(part[0],part[1],part[2])*0.1
		var bottom:float=part[5]*0.1 if part.size()>5 else top
		var center:=Vector3(part[4] if part.size()>4 else 0,0,part[6] if part.size()>6 else 0)*0.1
		center.y=bottom+size.y*0.5
		top=bottom+size.y
		var kind:="solid" if bottom==0 or size.x*size.z>=0.5 else "trim"
		p.slope(Transform3D(rot.scaled_local(size),base+rot*center),part[3],kind)
