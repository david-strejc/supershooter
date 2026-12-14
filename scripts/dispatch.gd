# The dead-letter archive is also the field guide. Keep entries in encounter order.
const RECORDS = [
	["THE LAST ADDRESS","Forty years ago the Red Mesa aquifer failed. Nine towns built the High Line to share water, news and power. Every resident, human or machine, had a brass address plate. The postal charter gave anyone with a plate a vote in where the next train went."],
	["THE WHITEOUT","A dust storm took down the wires for eleven days. Dispatch chief Mara Vale handed the network to an emergency sorter called the Postmaster. It kept the water moving by sending trains only to stations that answered. Eight silent towns disappeared from its map."],
	["THE DEAD LETTER OFFICE","The wires came back. The addresses did not. The Postmaster had filed every appeal as undeliverable, because the people who sent them officially lived nowhere. Mara hid the paper register inside a little sorting robot called Pip. Then she vanished on the night train."],
	["KITE   /   COURIER 09","You learned the route from Mara. She taught you how to cross a broken span and how to hear a train through the soles of your boots. Her last envelope surfaced in your locker this morning. It is addressed to Pip, with a heart pressed into the wax."],
	["01   /   RED MESA","The quarry crews still tap messages into the water pipes. Their last transmission says the Sorter swallowed the original stamp for Station Nine. Break its hold and use the orange relay to print the first transfer."],
	["02   /   SWITCHYARD","Express once hauled medicine through the foundry. It now hunts people who travel without electronic tickets. The workers left blue walkways above the furnace line. Look there for supplies, and keep moving when Express banks."],
	["03   /   NIGHT SHIFT","The last relay stands below the storm tower. The Postmaster has been counting eight missing towns as eight successful evacuations. A signed receipt from an unlisted address will force it to read the paper register again."],
	["THE SEAL","The heart was the first stamp Pip ever carved. Mara used it on every letter she wrote home. When you reach the last box, wait for the click. A receipt printed in duplicate is the only thing the network cannot quietly erase."],
]
const LETTERS = [
	["FROM THE WELL","Kite, our pump stopped at noon. Children came down with spoons and tapped their names on the pipe. Someone upstream tapped every name back. Tell them we heard.   — Lio, Red Mesa"],
	["BRASS RUBBING","We put paper over the old plates and rubbed them with charcoal. Nine streets fit inside a lunch tin. Please do not fold the corner with the bakery on it. That is where I live.   — Venn"],
	["CONDUCTOR'S LOG","Every empty train comes back with wet footprints on the roof. I have decided a roof is not part of my carriage and therefore none of my business.   — Conductor Ise"],
	["THE SPARE BELL","I hid a bell in the furnace vent. When the yard goes quiet, pull twice. The people under the platform will know the next train is theirs.   — Sol, night mechanic"],
	["RETURN RECEIPT","I taught Pip to stamp both sides. One for the network, one for the sender. When the signal died he kept stamping the backs of his own hands so he would remember.   — Mara"],
	["NO FORWARDING ADDRESS","Kite, I am on the water train. I will be wherever it stops first. Leave the letter with Pip. He has been saving a seat for every name in the register.   — M."],
]
const FIELD = {
	"bulwark":["BULWARK","Kite deals 2.25x damage through the shield. Guns deal 35%. Watch for the charge, cross over its head, then strike while it turns."],
	"kestrel":["KESTREL","Rook deals 2.25x damage to the flight core. The katana deals 35%. Dodge the three-way burst once the red sight line locks."],
	"wheel":["RATCHET","Old rail inspectors patrol a fixed span. Jump over them or dash through the hub. They cannot follow you over a gap."],
	"wasp":["HORNET","These winged couriers carry expired warrants. A warning mark precedes each shot. Change height as it fires."],
	"bastion":["BASTION","Armored mail carts guard the route. Frontal hits lose 70% damage. Needle pierces the plate. Volt disables it while the cart is stunned."],
	"hopper":["COILTOAD","A scrapyard compactor on a spring. It leaps above the tracks every 1.6 seconds. Run under the arc or catch it with Buckshot at landing."],
	"jammer":["STATIC","An old signal dish fires a violet fan. A hit jams your weapon for three seconds. Swap guns to clear the interference instantly."],
	"etcher":["ETCHER","This crab once stripped ink from envelopes. Green rounds corrode your armor for four seconds. The next hit costs two cells. A supply crate purges it."],
	"medic":["PATCH","Field repair drones restore nearby damaged machines. Break the green beam by destroying Patch first. Volt jumps between clustered targets."],
	"frost":["RIME","A refrigeration drone that fires ice shards. Chill doubles dash recovery for four seconds. Jump to dodge or pick up a crate to thaw."],
	"lancer":["NIGHT BAT","A red sight line locks onto your last position. Move off the line before the high-speed shot is released."],
	"bomber":["BALLAST","Salvage balloons drop explosive cargo on your path. Keep away from the orange landing ring. Dash through the detonation."],
	"sorter":["THE SORTER","Once the quarry clock. The Sorter bobs above the deck, alternating direct salvos and a three-way spread. Stay outside its gears."],
	"express":["EXPRESS","Listen for the alarm and jump as this former medical train dives. Turn back and fire during its climb."],
	"warden":["POSTMASTER","At the tower, the network's last guardian fills the air with rings of fourteen shots. Dash through a ring, then change weapons to earn the next dash."],
}
static var BOOK = FIELD.merged(preload("patrol.gd").GUIDE)
const POWER = ["OVERDRIVE","RUSH","BARRIER","SIPHON"]
const EFFECTS = {
	"OVERDRIVE":"Deal 40% more damage for 8 seconds.",
	"RUSH":"Fire twice as fast for 8 seconds.",
	"BARRIER":"Ignore damage for 5 seconds.",
	"SIPHON":"Recover a health cell per kill for 9 seconds.",
	"JAM":"Fire more slowly. Swap to clear.",
	"CHILL":"Dash recovery takes twice as long.",
	"CORROSION":"Next hit costs two cells."
}
const TINT = {
	"OVERDRIVE":Color("ff7856"),"RUSH":Color("ffe356"),"BARRIER":Color("46ecff"),"SIPHON":Color("ff63cb"),
	"JAM":Color("e778ff"),"CHILL":Color("76cfff"),"CORROSION":Color("adf834"),"":Color("ff3053")
}
const GROUND = ["wheel","hopper","bastion","etcher","jammer"]
const AIR = ["wasp","frost","lancer","medic","bomber"]
const FRAGMENTS = [[28,129],[61,237],[113,276]]
const QUOTES = [
	"Eight towns went silent. I can still hear them in the pipes.",
	"Mara rode this line. Someone saved her ticket.",
	"One last address. Pip, keep the light on."
]
const MESSAGES = [
	"The quarry stamp is ours. The first train is moving.",
	"Eight names just lit up on the departure board.",
	"Pip signs twice. Eight towns return to the map."
]
