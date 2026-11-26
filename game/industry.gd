extends RefCounted

const SILO_CAPACITY := 120
const FACTORY_CAPACITY := 24
const MINE_TRUCK_CAPACITY := 28
const CITY_TANKER_CAPACITY := 48
const OIL_TANK_CAPACITY := 600
const TRUCK_SPEED := 2.65
const PRODUCT_CAPACITY := 250
const CRUDE_PIPE_REACH := 21.0
const FUEL_STATION_CAPACITY := 180
const CITY_FUEL_TRUCK_CAPACITY := 48
const CITY_FUEL_TRUCK_MIN_LOAD := 12
const FUEL_STATION_REORDER := 96
const PETROLEUM_CAPACITY := 200
const REFINERY_BATCH_SECONDS := 6
const CRUDE_BATCH_SIZE := 13
const CITY_DIESEL_RESERVE := 60
const PETROLEUM_PRODUCTS := {
	"gasoline": "بنزين", "diesel": "ديزل", "lpg": "غاز مسال", "kerosene": "كيروسين",
	"lubricants": "زيوت تشحيم", "bitumen": "أسفلت", "naphtha": "نافثا",
}
const PETROLEUM_YIELD := {"gasoline": 4, "diesel": 4, "lpg": 1, "kerosene": 1,
	"lubricants": 1, "bitumen": 1, "naphtha": 1}
const PETROLEUM_SALE := {"gasoline": 5, "diesel": 5, "lpg": 7, "kerosene": 6,
	"lubricants": 9, "bitumen": 6, "naphtha": 8}
const SILOS := {"silo_iron": "iron", "silo_copper": "copper", "silo_gold": "gold", "silo_coal": "coal"}
const TINTS := {"iron": Color("#c4c8c8"), "copper": Color("#d39265"), "gold": Color("#d9bb63"), "coal": Color("#777d84")}
const RECIPES := {
	"steel": {"name": "فولاذ", "raw": {"iron": 4, "coal": 2}, "oil": 2, "seconds": 8, "output": 2, "sale": 18},
	"wire": {"name": "أسلاك نحاس", "raw": {"copper": 3}, "oil": 1, "seconds": 6, "output": 2, "sale": 14},
	"steel_pipes": {"name": "أنابيب فولاذ", "raw": {"iron": 3, "coal": 1}, "oil": 3, "seconds": 8, "output": 2, "sale": 22},
	"parts": {"name": "قطع غيار", "raw": {"iron": 3, "copper": 1}, "oil": 2, "seconds": 9, "output": 2, "sale": 24},
	"fertilizer": {"name": "سماد عضوي", "raw": {}, "residue": 2, "oil": 0, "seconds": 6, "output": 2, "sale": 12},
	"filters": {"name": "فلاتر صناعية", "raw": {"coal": 3, "iron": 1}, "oil": 2, "seconds": 8, "output": 2, "sale": 16},
	"cells": {"name": "بطاريات", "raw": {"copper": 2, "coal": 2, "iron": 1}, "oil": 3, "seconds": 10, "output": 1, "sale": 43},
	"circuits": {"name": "لوحات إلكترونية", "raw": {"copper": 2, "gold": 1}, "oil": 3, "seconds": 12, "output": 1, "sale": 65},
	"solar_panels": {"name": "ألواح شمسية", "raw": {"copper": 3, "gold": 1, "iron": 1}, "oil": 3, "seconds": 14, "output": 1, "sale": 70},
	"gold_bars": {"name": "سبائك ذهب", "raw": {"gold": 4, "coal": 1}, "oil": 2, "seconds": 11, "output": 1, "sale": 80},
}

const CONSTRUCTION := {
	"house": {"steel": 2, "wire": 1},
	"apartments": {"steel": 6, "wire": 4, "steel_pipes": 2},
	"school": {"steel": 4, "wire": 2, "circuits": 1},
	"hospital": {"steel": 5, "wire": 3, "filters": 2},
	"market": {"steel": 3, "wire": 1},
	"park": {"steel": 1},
	"intake": {"steel": 2, "steel_pipes": 2},
	"water_tank": {"steel": 2, "steel_pipes": 2},
	"grain_silo": {"steel": 3, "parts": 1},
	"refinery": {"steel": 4, "steel_pipes": 3, "parts": 2},
	"solar": {"solar_panels": 1, "wire": 2},
	"wind_turbine": {"steel": 4, "parts": 2, "wire": 1},
	"battery": {"cells": 2, "wire": 2},
	"tunnel": {"steel": 4, "parts": 2},
}
