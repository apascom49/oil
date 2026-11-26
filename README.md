# Black Gold & Green Acres

Open project.godot in Godot 4.7.2 and press F6 from game/main.tscn or press F5 from the editor. On this Windows machine, Play Black Gold and Green Acres.bat opens the game with the supplied engine. The game interface is Arabic, laid out right-to-left and rendered in the bundled Cairo font. On a fresh checkout, open the project once in the editor to import the GLB models.

The first playable build has a portrait 3D basin, 550 parcels, staged construction, exploration, basic power and oil routing, sales, upgrades, farming and local offline progression.

- Explore (استكشاف). The selected starter parcel is beside the supply depot. Claim it and run a survey.
- Build (بناء). Build a pumpjack there. Claim a second adjacent parcel and build an oil tank.
- Grid (الشبكة). Select the depot, choose Set source, select the pumpjack and tap Wire. Reset the source, select the pumpjack as source, then select the tank and tap Pipe. Toggle the drag tool between wire and pipe, then drag from one building to another to connect them directly.
- Explore (استكشاف). Sell oil after production begins. The depot can buy reserve fuel in Upgrades.
- Farm (زراعة). Claim riverside parcels for a powered water intake and wheat field. Connect the intake to available power.

Drag to pan, tap a parcel to select, and pinch with two fingers to zoom on mobile (mouse wheel on desktop). Progress saves locally.

The architecture and GDD describe the full game. This first build uses a compact simulation and prototype industrial geometry. Character models in the downloaded GLBs have no authored animations. Crew and residents move along rendered paths. The full geological and logistics simulation, city traffic, finished art, device performance testing and mobile export are production work.

The river now divides two buildable banks. Two extracted suspension bridges carry the roads between them. Claim adjacent north-bank parcels near a bridge to unlock matching south-bank parcels. Saves from the original 12-parcel layout retain their plot IDs and receive the extra parcels.

The urban grid supports apartment buildings, parks and markets alongside the starter houses. Apartments hold 12 residents when powered.

The player can build roads, schools, hospitals, farms and industrial buildings on claimed free-build plots. The extraction area is fenced and reserved for drills, pumpjacks and their roads. A powered market offers crop and ore exports and fuel imports.

Use Play River Town.bat to open the playable riverfront design with its own save. The regular launcher opens the original free-build game.

## Automatic district planning

Buy an adjacent dark parcel, open Build, choose Residential, Industrial, Agricultural or Future Exploration, and drag across owned land. The plan is free and only covers purchased parcels. Housing, factories, fields and the tunnel entrance build gradually while funds are available. Houses earn income and upgrade. In Agriculture, plant a prepared field and harvest when it matures. In Management, pause or remove a building and resume construction on a cleared plot when ready. Existing oil infrastructure stays present, but the exploration brush only reserves land.

The world has 550 logical land positions with a visible grid in construction, farming, and utilities modes. The starter district is unlocked. Buy a highlighted adjacent 5×5 district for $160 to open its land and expose new expansion options. Zones use drag-to-select rectangles. Roads use a right-angle path. Both show a snapped grid preview before confirmation. Electricity and pipe connections also preview before confirmation. A zone must face the starter street or a connecting player-built road. Demand and services limit how many occupied lots can grow.

## Lighting and power assets

- [Street Light by Quaternius](https://poly.pizza/m/0lxF8Dl1jU), CC0.
- [Power Plant by Grab3D](https://grab3d.com/models/buildings/power-plant/), CC0, light GLB.
