# Black Gold & Green Acres
## Godot 4 technical architecture

Target the supplied Windows executable for project validation and Android/iOS for device profiling. GDScript owns the deterministic simulation. Rendering and UI rebuild from snapshots and changes emitted after simulation commits.

### Scene tree

```text
/root
  ContentCatalog (Node autoload, read-only definitions)
  SaveService (Node autoload, snapshot IO and migrations)
  Game (Node, game.tscn)
    Session (Node, commands, foreground clock and resume orchestration)
    World (Node3D)
      WorldEnvironment
      Sun (DirectionalLight3D)
      CameraRig (Node3D)
        Pivot (Node3D)
          Camera3D
      Terrain (Node3D)
        Chunk_* (Node3D)
          Surface (MeshInstance3D)
          Ground (StaticBody3D)
            CollisionShape3D
          Detail_* (MultiMeshInstance3D)
      Parcels (Node3D, claim borders and survey overlays)
      Roads (Node3D, visuals from route graph)
      Buildings (Node3D)
        Building_* (Node3D, reusable PackedScene)
          SitePicker (Area3D)
            CollisionShape3D
          RoadEntrance (Marker3D)
          Ports (Node3D)
            Socket_* (Marker3D)
          StageVisuals (Node3D)
          ActiveVisuals (Node3D)
          AnimationPlayer
      Infrastructure (Node3D)
        Power (Node3D, pole MultiMeshes and wire meshes by chunk)
        Pipes (Node3D, merged segment meshes by chunk/material)
        Irrigation (Node3D)
      Traffic (Node3D, pooled actors)
        Worker_* (Node3D)
          Rig (Skeleton3D)
          AnimationPlayer
          AnimationTree
        Resident_* (Node3D, pooled pedestrian with shared rig)
        Vehicle_* (Node3D)
          Body (MeshInstance3D)
          AnimationPlayer
      Farms (Node3D, crop batches by chunk/type/stage)
      Interaction (Node3D)
        PlacementGhost (MeshInstance3D)
        RoutePreview (MeshInstance3D)
        SelectionMarker (Node3D)
    TouchRouter (Node, world gestures after UI consumption)
    HUD (CanvasLayer)
      Root (Control, full rect, Theme)
        SafeArea (MarginContainer)
          Layout (VBoxContainer)
            ResourceBar (HBoxContainer)
            WorldGap (Control, expands, ignores pointer)
            QuickTools (HBoxContainer)
            SheetHost (PanelContainer)
            Dock (HBoxContainer)
        ModalHost (Control, offline report and confirmations)
    Sound (Node)
      Music (AudioStreamPlayer)
      Ambience (AudioStreamPlayer)
```

Simulation is a RefCounted object owned by Session, composed of plain data, topology and economy services. Build commands carry stable entity IDs and recheck ownership, currency, collisions and graph constraints before commit. Road graph uses AStar3D or discrete A* over road/track cells. Simulation stores routes and durations. Traffic actors interpolate distance along road polylines from logical progress. Visuals can be pooled or culled as the camera moves. Derive civilian pedestrian and car trips from occupied housing and connected destinations. Keep the civilian visuals separate from persisted cargo and crew trips so ambient traffic never delays offline deliveries.

### Content and runtime model

| Definition Resource | Fields |
|---|---|
| CommodityDef | stable ID, quantity unit, precision, icon, transport category |
| AmountDef | commodity ID, nonnegative fixed-point amount |
| RecipeDef | ID, batch period, input/output AmountDef arrays, load kW, workforce, priority |
| BuildingDef | ID, cost array, footprint, stage plan, recipes, generation profile, storage caps, unlock, PackedScene, ports |
| StageDef | stage key, integer seconds, crew/material demand and visual key |
| PortDef | ID, local transform, kind, allowed commodities, direction, capacity |
| DepositDef | strata range, material, depth/grade bands, total quantity, extraction profile |
| CropDef | stage durations, water requirements, harvest yield, fertilizer modifier and tractor fuel |
| EconomyRules | tick length, prices, tax period, priority defaults, day duration, offline cap |

Use one .tres per building, crop and recipe. Use stable catalog IDs in saves. A refinery asset references its recipe .tres and stage resources. Example external-resource format follows.

```ini
[gd_resource type="Resource" script_class="RecipeDef" load_steps=2 format=3]

[ext_resource type="Script" path="res://data/recipe_def.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"refine_crude"
period_s = 60
inputs = {&"oil": 60000}
outputs = {&"fuel": 45000}
power_kw = 35
```

For this compact version, define inputs and outputs as Dictionary[StringName, int] exported fields on RecipeDef, or migrate the sample to the AmountDef array representation above. Amounts are integer milli-units, cash uses cents and power uses kW. Represent water, crops and minerals in milli-units of their display unit. Store quantity remainders for per-second flows. Persist schema and content revision, seed, logical tick, UTC checkpoint, parcel/deposit state, stock by entity, reservations, routes, job/worker assignments, production progress and population counters. Initialize old fields via schema migrations and validate referenced catalog IDs.

### Construction state machine

| State | Entry visuals and work | Transition |
|---|---|---|
| Queued | Stake footprint and reserve materials | Free crew, delivery capacity and valid hub route |
| En Route | Spawn or move crew and truck along route | Crew and required freight arrive |
| Clearing | Excavator and worker motions, remove debris | Clearing timer finishes |
| Foundation | Slab mesh, concrete delivery and work | Foundation timer finishes |
| Scaffolding | Reveal scaffold, lift materials | Scaffold timer finishes |
| Walls & Roof | Attach walls, then roof, with assembly motions | Final assembly timer finishes |
| Complete | Crew returns to hub, clear scaffolding, enable ports | Building becomes operational if supplied |
| Paused | Keep current shell and report blocker | Resume previous state when route or supply recovers |

Purchase commits debit and footprint reservation together. Assign a stable crew and persist stage, remaining duration, previous state and path progress. Timers advance in the simulation and animation follows fractional progress. Cancel before activation with a predictable refund only for unconsumed materials. Return trips occupy crew until arrival. Completion unlocks ports once. Worksite commissioning uses delivered supplies, and normal production begins on the next tick after completion.

### Shared simulation and offline contract

At each logical second, snapshot stocks, progress routes and jobs, and compute the game-day solar profile. Rebuild dirty power components from active ports and edges. Reserve generator fuel from opening stock before declaring supply, with lossless sharing inside each connected island in the first version. Sort loads by priority then stable ID. Transfer network goods with per-edge quotas and stable route order. Each move debits source and edge quota and reserves destination space. Intermediate pipe junctions carry flow and have no free inventory. Each recipe reserves inputs and output capacity before it advances, consumes and produces atomically at batch completion, and releases reservations when canceled. Prevent a producer's new output from feeding another recipe in the same tick with an opening-stock ledger. Apply growth, exports and taxes in stable entity order, then publish a single committed state delta. Power supply, recipe and transport states are calculated identically online and offline.

Offline replay calls the exact same one-second step on a private working snapshot. Disable world actions during resume. Yield between batches so loading remains responsive. Persist the resulting snapshot and its new UTC checkpoint together before publishing it. Keep alternating save slots with generation numbers, checksums and a last valid copy. Recovery selects the newest valid generation. A crash before commit replays from the old snapshot. A crash after commit loads the new one. Credit the town's inventories directly and display a net summary. Use monotonic elapsed time for live stepping. A backward device clock grants zero offline time until recovered. A forward jump is bounded by the 24-hour cap. Device UTC is a local-save convenience and does not enforce a trusted clock.

### Touch, layout and rendering

Set handheld portrait orientation, base window 360 × 640 and canvas_items stretch with expand. Convert DisplayServer.get_display_safe_area() from display coordinates to the HUD's scaled coordinates. Size the UI against available space, keep the bottom dock above the gesture inset and allow resource labels to shrink or abbreviate. Use a tilted perspective camera with zoom by arm length and ray intersections with the ground plane for pan. UI receives input first. In world input, single press within movement threshold completes a tap. Movement beyond threshold pans unless a valid connection socket captured the pointer in a network tool. The second finger cancels pending tap or path preview and enters pinch. Connection feedback snaps sockets and validates on release. Tap start then tap end also works. Expanded hit targets use ray picking against dedicated collision layers.

Render in Mobile on supported devices and evaluate Compatibility on low-end hardware. Use chunked MultiMeshInstance3D for crops, poles, rocks and static repeaters. Batch wire meshes by chunk, sampling each span with 6–12 points as an adjustable sag curve. Match endpoints exactly to pole sockets, use light strips or shallow tubes, and fade fine wires at distant zoom. Rebuild changed chunks only. Use shared texture atlases, compressed mipmapped textures and opaque materials, with one shadow-casting sun and baked window emissives. Stage animations and pooled workers are visible in the camera's near range. Start with a budget of 150 draw calls, 250k visible triangles and 24 animated actors in the representative city view. Validate the 16.7 ms 60 FPS frame budget on physical target devices with maximum-density saves, 15-minute thermal runs and a lower render-scale option. These are production targets.

### Milestones and acceptance

1. Vertical slice. Starter plot, confirmed survey, visible truck/crew, staged pumpjack, diesel pole network, tank and cash-out in a 9:16 build.
2. Industry and housing. Refinery, drill, logistics, solar, occupancy and power isolation. Cutting a line kills lights and production immediately at the next tick. Restoring supply resumes work and keeps inventory consistent.
3. River district. Pump, water routing, crop stages, tractors, fertilizer and market deliveries. Starving any required input produces the documented visible consequence.
4. Offline and mobile. Compare foreground and resumed snapshots after identical elapsed ticks, including construction completion, sunrise, reserve exhaustion and full storage. Exercise save interruption, capped and negative time, touch arbitration and tall/notched displays. Profile dense city, overview zoom and farm animation on devices before tuning visuals.

Reference: https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html
Reference: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html
