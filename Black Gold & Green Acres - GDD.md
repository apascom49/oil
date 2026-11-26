# Black Gold & Green Acres
## Game Design Document

**Pitch.** Turn a dust-covered oil camp into an electrified river town that grows its own food. The player plans infrastructure in short portrait sessions and returns to a town that has continued working.

**Audience and platform.** Android and iOS, 9:16 baseline, short sessions of 2–5 minutes. One-thumb access to all essential actions, including zoom buttons as an alternative to pinch. Initial release design assumes a single-player local save and zero paid asset dependencies.

### Player loop and progression

| Phase | Decisions and unlocks | Visible payoff |
|---|---|---|
| First 5 minutes | Buy the adjacent starter plot, survey, select a bore depth, build a pumpjack, wire it to the seeded diesel hub and pipe it into a tank | Truck arrives, scaffolding rises, pump begins cycling |
| First 30 minutes | Sell oil at the loading depot, add refinery and fuel storage, build homes and a workshop, acquire a mineral plot | Streetlights, moving crews, better roads |
| First few hours | Place deep drill and fertilizer workshop, add solar, grow workforce and qualify for a river permit | Industrial district, denser streets, distinct day/night activity |
| Late game | Claim river frontage, build intake, irrigate, plant, reserve fuel and fertilizer, deliver harvest to market | Green bands spread along irrigation corridors and homes fill |
| End goal | Sustain three productive districts and complete the Green Basin milestone with a fully served town and food surplus for three in-game days | Town panorama and repeatable export contracts |

Tutorial uses highlighted sockets and short objectives. Seeded starter deposit, startup fuel and a small repeatable raw-oil export contract protect early progression. There is a limited emergency fuel purchase at the hub if all generation stops. Chapter contracts reward cash or land permits. Optional objectives reward stable reserve margins, mixed generation and recovery of idle industrial plots.

### Map and extraction

Fixed-seed basin with 32 m square claimable parcels, 2 m placement cells, a hub road, river terrace and protected river channel. Buy only edge-adjacent parcels. Terrain slopes restrict heavy foundations and river access requires a permit. Parcel records store ownership, surface type, deposit IDs and survey knowledge.

Explore opens a shallow-to-deep section with alluvium, layered sandstone/shale and fractured basement. Seismic scans indicate likely sealed porous formations and structural traps. Mineral surveys combine a geophysical anomaly with sample confirmation. Confidence broadens or narrows depth bands. Starter boring is guaranteed, and later incorrectly targeted bores spend a predictable fee with an explicit confirmation. Oil is stored in pore space, represented as reservoir capacity and pressure bands. Ore is represented as grade and remaining recoverable mass in localized veins. Candidate wells sharing a reservoir share depletion. Rig installs casing, then pumpjack operates the completed well. Deep drills recover ore into a local buffer. The inspect panel shows expected rate, depletion and why a machine is idle.

### Industry, city and farming

Oil goes from well to tank to refinery through directed, commodity-specific pipes. Pumpjacks have a small buffer and stop when it fills. Refinery consumes crude and electricity to make fuel. Fuel can go to the generator, tractor depot or export, with player-set reserves. Workshop upgrades machinery and turns minerals into fertilizer. Truck-served solids use timed routes and finite inventories. Raw and refined exports pay cash only on delivery. Houses supply population up to capacity. Filled homes provide workforce and the market consumes crop deliveries. Food coverage and powered housing govern arrival rate. Periodic taxes depend on occupied, served homes. Housing remains built during shortages, with gradual occupancy changes.

Overhead poles connect generator, consumer and junction sockets. Place poles along a preview path, then release to validate span, clearance, land ownership and cash. Beachhead generator has startup fuel. Solar output follows the deterministic game day. Power is allocated independently within each connected island, using rated capacity in kW and stable priority order. The default priorities are fuel-critical industry, water, housing, then discretionary industry. Consumers receive full demand or pause, and eligible smaller loads can still fit after a larger load is shed. The bar shows served demand versus currently available MW, with unmet demand and isolated islands in the detail view. Lines dim in inactive islands. A powerless building stops machinery and loses emissive lights. Pipe routing is a separate graph with per-edge throughput and distinct colors and patterns for each material.

River intake pumps require electricity and fill irrigation buffers. Water supports germination and growth. Fertilizer derived from minerals increases harvest yield. Tractor trips require refined fuel at planting and harvest. The first field crops are wheat and barley. Fields progress through tilled soil, green shoots, stem growth, golden grain heads and harvested stubble. Wheat feeds the town through the market, while barley can fill grain export contracts. A dry field pauses growth. Mature crops wait safely for harvest and storage. Straw and crop sales are optional exports after the town food reserve is filled. Farm expansion, residential tax and fuel sales compete for the same industrial capacity.

### Initial tuning targets

Illustrative values editable in content. Start with $1,300 and a hub with a 60 kW generator and 30 L reserve. Starter plot $200, survey $50, basic well cluster $400, starter tank $100. Construction takes 40–90 seconds for early buildings and minutes for major sites. Pumpjack produces 60 L/min at 12 kW. Refinery consumes 60 L/min and produces 45 L/min fuel at 35 kW. Generator consumes 6 L/min when enabled, giving baseline startup runway of five minutes. Starter tank holds 600 L. Raw crude sells for $1/L and surplus fuel for $3/L. First crop cycle targets 10 minutes with reliable water. Offline limit is 24 hours at the same simulated rates. Tune after playing the full progression and measuring time to first payout, outages and food surplus.

### Visual and audio direction

Real-world proportions with economical geometry, smooth normals on curved equipment, sharp seams where construction calls for them, and readable silhouettes at gameplay zoom. Arid palette uses dusty ochre, dry mud cracks, shallow puddles and faded rust. River infrastructure changes irrigated ground through damp bands, green rows, windbreaks and wet canal edges. Electrification adds window glow and working machinery. Retain the industrial district's rust and grit as the town grows.

Use Kenney City Kits and the Quaternius Ultimate Buildings selection for early homes, industrial shells and roads. Use the free Downtown City MegaKit Standard for a later urban center. Use Quaternius Farm Buildings for agricultural structures, Simple Nature for landscaping, and Public Transport for later bus and taxi routes. Local asset provenance and download limitations are recorded in [Asset Sources](Asset%20Sources/README.md). Use the matching Quaternius [Ultimate Modular Men Pack](https://quaternius.com/packs/ultimatemodularcharacters.html) and [Ultimate Modular Women Pack](https://quaternius.com/packs/ultimatemodularwomen.html) (CC0) for workers and residents. The character style is stylized low-poly. Review silhouettes at portrait gameplay zoom before committing to final art. Model original low-poly wheat and barley clumps with shared materials and stage-specific silhouettes, then instance them in rows across each field. Use ambientCG PBR maps (CC0). Build original derricks, pumpjacks, deep drills, tanks, refinery modules, poles and tractor geometry with Blender or Godot meshes. Assemble town blocks from modular pieces on the game map. Match meter scale, silhouette, texel density, muted palette and roughness across packs before production. Export GLB, keep a source and license manifest, and use small shared albedo, normal and roughness textures. Construction variants share pivots, sockets and material families. Industrial clanks, pumps, truck tires, wind and irrigation communicate activity with separate music and effects controls.

### People and vehicles

- **Workers.** Start with the male and female hard-hat workers and the farmer from the modular packs. Give construction crews hard hats and reflective vests, drill operators coveralls and hearing protection, and farm crews field clothing. Crews travel from the hub and perform their assigned work at the destination.
- **Residents.** Use the casual and business outfits from both modular packs. Recombine parts within each pack for additional residents. Vary clothing and colors. Occupied homes generate representative trips to the market and workplaces as the town grows.
- **Civilian vehicles.** Pick two everyday body styles from the [Quaternius Cars Pack](https://quaternius.com/packs/cars.html) (CC0), with shared materials and several paint colors.
- **Work vehicles.** Use the Quaternius [pickup](https://poly.pizza/m/qn4grQgHm8) and [delivery truck](https://poly.pizza/m/cXw6oiFtZ8) (CC0) for crews and materials. Build a tanker variant for depot exports, and add an original tractor and grain trailer for the river district.
- **Traffic.** Show work vehicles on scheduled routes, and generate visible civilian traffic from occupied homes. Reserve simulation capacity for actual deliveries. Reuse pooled road and sidewalk actors for the visible vehicles and pedestrians.

### Portrait and accessibility

Dark slate #182129 panels, industrial amber #F6B548 focus, off-white text. Top bar contains Cash, Oil, Minerals, Power MW and Crops. Bottom dock contains Drill/Explore, Build, Power Grid, Farm and Upgrades. Cards open as bottom sheets with a reachable primary action, unpowered/full/waiting labels, requirements and rate information. Touch areas target 48 logical units after scaling, with text or shapes alongside status colors. Reduced motion lowers dust, camera easing and animated UI transitions. Long numbers abbreviate in the bar and expand on inspection. Hub recovery, undo of an unconfirmed route and zoom controls remain reachable from the lower right, with a left-hand layout option.
