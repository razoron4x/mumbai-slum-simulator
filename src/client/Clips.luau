-- Hand-keyed animation clips for Poser. Times in seconds, angles in radians.
-- Each key: { time, { joint = { rx, ry, rz [, px, py, pz] } }, easing into this key }.
local Clips = {}

local function mix(base, over)
	local t = table.clone(base)
	for k, v in over do
		t[k] = v
	end
	return t
end
local LAG = { RE = 0.05, LE = 0.05, RW = 0.09, LW = 0.09, N = 0.06 }

-- ===== shared leg sets
local LOTUS = { RH = { -1.5, 0, -0.6 }, LH = { -1.5, 0, 0.6 }, RK = { 2.05, 0, 0 }, LK = { 2.05, 0, 0 }, RA = { -0.3, 0, 0 }, LA = { -0.3, 0, 0 } }
local HANG = { RH = { -0.18, 0, -0.12 }, LH = { 0.1, 0, 0.12 }, RK = { 0.55, 0, 0 }, LK = { 0.28, 0, 0 }, RA = { 0.35, 0, 0 }, LA = { 0.3, 0, 0 } }
local STAR = { RH = { 0.28, 0, -0.5 }, LH = { 0.28, 0, 0.5 }, RK = { 0.3, 0, 0 }, LK = { 0.3, 0, 0 }, RA = { 0.4, 0, 0 }, LA = { 0.4, 0, 0 } }
local WIDE = { RH = { -0.28, 0, -0.3 }, LH = { -0.28, 0, 0.3 }, RK = { 0.56, 0, 0 }, LK = { 0.56, 0, 0 }, RA = { -0.28, 0, 0.3 }, LA = { -0.28, 0, -0.3 }, Root = { 0, 0, 0, 0, -0.22, 0 } }
local ZERO_LEGS = { RH = { 0, 0, 0 }, LH = { 0, 0, 0 }, RK = { 0, 0, 0 }, LK = { 0, 0, 0 }, RA = { 0, 0, 0 }, LA = { 0, 0, 0 } }

-- ===== arm / torso poses
local NAMASTE = { RS = { -0.78, 0, 0.62 }, LS = { -0.78, 0, -0.62 }, RE = { -2.0, 0, 0 }, LE = { -2.0, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, W = { 0.05, 0, 0 }, N = { 0.1, 0, 0 } }
local BOW = mix(NAMASTE, { W = { 0.4, 0, 0 }, N = { 0.45, 0, 0 } })
local KNEES = { RS = { -0.55, 0, -0.36 }, LS = { -0.55, 0, 0.36 }, RE = { -0.72, 0, 0 }, LE = { -0.72, 0, 0 }, RW = { -0.5, 0, 0 }, LW = { -0.5, 0, 0 }, W = { 0, 0, 0 }, N = { 0.04, 0, 0 } }
local VEE = { RS = { -2.75, 0, -0.55 }, LS = { -2.75, 0, 0.55 }, RE = { -0.25, 0, 0 }, LE = { -0.25, 0, 0 }, RW = { 0.5, 0, 0 }, LW = { 0.5, 0, 0 }, W = { -0.18, 0, 0 }, N = { -0.42, 0, 0 } }
local CRUNCH = { RS = { -1.05, 0, 0.62 }, LS = { -1.05, 0, -0.62 }, RE = { -1.75, 0, 0 }, LE = { -1.75, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, W = { 0.44, 0, 0 }, N = { 0.5, 0, 0 } }
local BURST = { RS = { -0.35, 0, -1.5 }, LS = { -0.35, 0, 1.5 }, RE = { -0.08, 0, 0 }, LE = { -0.08, 0, 0 }, RW = { 0.6, 0, 0 }, LW = { 0.6, 0, 0 }, W = { -0.42, 0, 0 }, N = { -0.55, 0, 0 } }
local OPEN = { RS = { -0.55, 0, -1.2 }, LS = { -0.55, 0, 1.2 }, RE = { -0.3, 0, 0 }, LE = { -0.3, 0, 0 }, RW = { 0.3, 0, 0 }, LW = { 0.3, 0, 0 }, W = { -0.24, 0, 0 }, N = { -0.34, 0, 0 } }

-- ===== Guru Ji: bow, rise into lotus, summon, strain, gather, release, present
Clips.guru_bow = {
	len = 0.95, lag = LAG,
	keys = {
		{ 0, mix(ZERO_LEGS, { RS = { 0, 0, 0 }, LS = { 0, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 } }) },
		{ 0.38, NAMASTE, "outCubic" },
		{ 0.95, BOW, "smooth" },
	},
}
Clips.guru_rise = {
	len = 1.35, lag = LAG,
	keys = {
		{ 0, mix(BOW, ZERO_LEGS) },
		{ 0.45, { W = { -0.12, 0, 0 }, N = { -0.3, 0, 0 }, RS = { -1.35, 0, -0.15 }, LS = { -1.35, 0, 0.15 }, RE = { -1.25, 0, 0 }, LE = { -1.25, 0, 0 },
			RH = { -0.8, 0, -0.3 }, LH = { -0.8, 0, 0.3 }, RK = { 1.25, 0, 0 }, LK = { 1.25, 0, 0 } }, "inOutCubic" },
		{ 0.95, mix(LOTUS, { RS = { -2.25, 0, -0.95 }, LS = { -2.25, 0, 0.95 }, RE = { -0.3, 0, 0 }, LE = { -0.3, 0, 0 }, RW = { 0.4, 0, 0 }, LW = { 0.4, 0, 0 }, W = { -0.2, 0, 0 }, N = { -0.36, 0, 0 } }), "outBack" },
		{ 1.35, mix(LOTUS, KNEES), "inOutCubic" },
	},
}
Clips.guru_lotus = {
	len = 4, loop = true, lag = LAG,
	keys = {
		{ 0, mix(LOTUS, KNEES) },
		{ 2, mix(LOTUS, mix(KNEES, { W = { -0.06, 0, 0 }, N = { -0.05, 0, 0 }, RS = { -0.62, 0, -0.42 }, LS = { -0.62, 0, 0.42 } })), "smooth" },
	},
}
Clips.guru_summon = { -- arms draw slow opposing circles, torso sways with them
	len = 2.0, loop = true, lag = LAG,
	keys = {
		{ 0, mix(LOTUS, { RS = { -1.1, 0, -0.2 }, RE = { -1.05, 0, 0 }, LS = { -2.5, 0, 1.2 }, LE = { -0.2, 0, 0 }, W = { -0.06, -0.22, 0.05 }, N = { -0.2, 0.2, 0 }, RW = { 0.3, 0, 0 }, LW = { 0.3, 0, 0 } }) },
		{ 0.5, { RS = { -2.0, 0, -0.7 }, RE = { -0.5, 0, 0 }, LS = { -1.4, 0, 1.3 }, LE = { -0.6, 0, 0 }, W = { -0.1, 0, 0 }, N = { -0.28, 0, 0 } }, "smooth" },
		{ 1.0, { RS = { -2.5, 0, -1.2 }, RE = { -0.2, 0, 0 }, LS = { -1.1, 0, 0.2 }, LE = { -1.05, 0, 0 }, W = { -0.06, 0.22, -0.05 }, N = { -0.2, -0.2, 0 } }, "smooth" },
		{ 1.5, { RS = { -1.4, 0, -1.3 }, RE = { -0.6, 0, 0 }, LS = { -2.0, 0, 0.7 }, LE = { -0.5, 0, 0 }, W = { -0.1, 0, 0 }, N = { -0.28, 0, 0 } }, "smooth" },
	},
}
Clips.guru_strain = {
	len = 0.6, loop = true, lag = LAG,
	keys = {
		{ 0, mix(LOTUS, VEE) },
		{ 0.3, mix(LOTUS, mix(VEE, { RS = { -2.84, 0, -0.62 }, LS = { -2.84, 0, 0.62 }, N = { -0.48, 0, 0 } })), "smooth" },
	},
}
Clips.guru_gather = { -- reach back, then slam the hands together at the chest
	len = 0.5, lag = LAG,
	keys = {
		{ 0, mix(LOTUS, VEE) },
		{ 0.2, { RS = { -3.0, 0, -0.95 }, LS = { -3.0, 0, 0.95 }, W = { -0.32, 0, 0 }, N = { -0.55, 0, 0 } }, "outCubic" },
		{ 0.36, mix(LOTUS, CRUNCH), "inCubic" },
		{ 0.5, mix(LOTUS, CRUNCH) },
	},
}
Clips.guru_release = { -- everything flies open, legs kick out of the lotus
	len = 1.0, lag = { RE = 0.03, LE = 0.03, RW = 0.06, LW = 0.06, N = 0.04, RK = 0.05, LK = 0.05 },
	keys = {
		{ 0, mix(LOTUS, CRUNCH) },
		{ 0.13, mix(STAR, BURST), "outBack" },
		{ 1.0, mix(STAR, OPEN), "smooth" },
	},
}
Clips.guru_present = {
	len = 3, loop = true, lag = LAG,
	keys = {
		{ 0, mix(HANG, { RS = { -1.9, 0, -0.5 }, RE = { -0.35, 0, 0 }, RW = { 0.5, 0, 0 }, LS = { -0.4, 0, 0.72 }, LE = { -0.5, 0, 0 }, LW = { 0.2, 0, 0 }, W = { -0.1, 0.12, 0 }, N = { -0.3, -0.1, 0 } }) },
		{ 1.5, { RS = { -2.0, 0, -0.56 }, RE = { -0.28, 0, 0 }, LS = { -0.46, 0, 0.8 }, W = { -0.14, 0.16, 0 }, N = { -0.34, -0.12, 0 }, RK = { 0.65, 0, 0 }, LK = { 0.36, 0, 0 } }, "smooth" },
	},
}
Clips.guru_land = { -- drift back to standing
	len = 0.8, lag = LAG,
	keys = {
		{ 0, mix(HANG, OPEN) },
		{ 0.8, mix(ZERO_LEGS, { RS = { 0, 0, 0 }, LS = { 0, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0 } }), "inOutCubic" },
	},
}

-- ===== standing dealers (arms dealer, weapon walla, boutique): same beats on their feet
local RUB = { RS = { -0.9, 0, 0.48 }, LS = { -0.9, 0, -0.48 }, RE = { -1.5, 0, 0 }, LE = { -1.5, 0, 0 }, W = { 0.16, 0, 0 }, N = { 0.1, 0, 0 } }
Clips.deal_ready = {
	len = 0.9, lag = LAG,
	keys = {
		{ 0, mix(ZERO_LEGS, { RS = { 0, 0, 0 }, LS = { 0, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0 } }) },
		{ 0.35, RUB, "outCubic" },
		{ 0.5, mix(RUB, { RS = { -0.98, 0, 0.52 }, LS = { -0.82, 0, -0.44 } }), "smooth" },
		{ 0.65, mix(RUB, { RS = { -0.82, 0, 0.44 }, LS = { -0.98, 0, -0.52 } }), "smooth" },
		{ 0.9, mix(WIDE, RUB), "smooth" },
	},
}
Clips.deal_channel = {
	len = 1.6, loop = true, lag = LAG,
	keys = {
		{ 0, mix(WIDE, { RS = { -1.75, 0, -0.5 }, LS = { -1.45, 0, 0.3 }, RE = { -0.5, 0, 0 }, LE = { -0.8, 0, 0 }, RW = { 0.5, 0, 0 }, LW = { 0.5, 0, 0 }, W = { 0.05, -0.2, 0 }, N = { -0.3, 0.15, 0 } }) },
		{ 0.8, { RS = { -1.45, 0, -0.3 }, LS = { -1.75, 0, 0.5 }, RE = { -0.8, 0, 0 }, LE = { -0.5, 0, 0 }, W = { 0.05, 0.2, 0 }, N = { -0.3, -0.15, 0 }, Root = { 0, 0, 0, 0, -0.3, 0 } }, "smooth" },
	},
}
Clips.deal_strain = {
	len = 0.6, loop = true, lag = LAG,
	keys = {
		{ 0, mix(WIDE, VEE) },
		{ 0.3, mix(WIDE, mix(VEE, { RS = { -2.84, 0, -0.62 }, LS = { -2.84, 0, 0.62 }, Root = { 0, 0, 0, 0, -0.3, 0 } })), "smooth" },
	},
}
Clips.deal_gather = {
	len = 0.5, lag = LAG,
	keys = {
		{ 0, mix(WIDE, VEE) },
		{ 0.2, { RS = { -3.0, 0, -0.95 }, LS = { -3.0, 0, 0.95 }, W = { -0.32, 0, 0 }, N = { -0.55, 0, 0 }, Root = { 0, 0, 0, 0, -0.05, 0 } }, "outCubic" },
		{ 0.36, mix(WIDE, mix(CRUNCH, { Root = { 0, 0, 0, 0, -0.55, 0 }, RK = { 0.95, 0, 0 }, LK = { 0.95, 0, 0 }, RH = { -0.6, 0, -0.3 }, LH = { -0.6, 0, 0.3 }, RA = { -0.35, 0, 0.3 }, LA = { -0.35, 0, -0.3 } })), "inCubic" },
		{ 0.5, {} },
	},
}
Clips.deal_release = {
	len = 1.0, lag = { RE = 0.03, LE = 0.03, RW = 0.06, LW = 0.06, N = 0.04 },
	keys = {
		{ 0, mix(WIDE, mix(CRUNCH, { Root = { 0, 0, 0, 0, -0.55, 0 }, RK = { 0.95, 0, 0 }, LK = { 0.95, 0, 0 }, RH = { -0.6, 0, -0.3 }, LH = { -0.6, 0, 0.3 } })) },
		{ 0.13, mix(WIDE, mix(BURST, { Root = { 0, 0, 0, 0, 0.5, 0 }, RK = { 0.1, 0, 0 }, LK = { 0.1, 0, 0 }, RH = { 0.05, 0, -0.35 }, LH = { 0.05, 0, 0.35 }, RA = { 0.5, 0, 0.3 }, LA = { 0.5, 0, -0.3 } })), "outBack" },
		{ 0.45, { Root = { 0, 0, 0, 0, -0.22, 0 }, RK = { 0.56, 0, 0 }, LK = { 0.56, 0, 0 }, RH = { -0.28, 0, -0.3 }, LH = { -0.28, 0, 0.3 }, RA = { -0.28, 0, 0.3 }, LA = { -0.28, 0, -0.3 } }, "inCubic" },
		{ 1.0, mix(WIDE, OPEN), "smooth" },
	},
}
Clips.deal_present = {
	len = 3, loop = true, lag = LAG,
	keys = {
		{ 0, mix(ZERO_LEGS, { Root = { 0, 0, 0, 0, 0, 0 }, RS = { -1.9, 0, -0.5 }, RE = { -0.35, 0, 0 }, RW = { 0.5, 0, 0 }, LS = { -0.3, 0, 0.5 }, LE = { -1.3, 0, 0 }, W = { -0.1, 0.12, 0 }, N = { -0.3, -0.1, 0 } }) },
		{ 1.5, { RS = { -2.0, 0, -0.56 }, RE = { -0.28, 0, 0 }, W = { -0.14, 0.16, 0 }, N = { -0.34, -0.12, 0 } }, "smooth" },
	},
}
Clips.deal_land = Clips.guru_land

-- ===== talking (dialogue): loose, asymmetric hand gestures with head movement
Clips.talk = {
	len = 3.2, loop = true, lag = LAG,
	keys = {
		{ 0, { RS = { -0.95, 0, -0.1 }, RE = { -1.2, 0, 0 }, RW = { 0.4, 0, 0 }, LS = { -0.25, 0, 0.15 }, LE = { -0.5, 0, 0 }, W = { 0.04, 0.1, 0 }, N = { 0.02, -0.12, 0.04 } } },
		{ 0.45, { RS = { -1.25, 0, -0.35 }, RE = { -0.7, 0, 0 }, N = { -0.08, -0.05, 0 } }, "outBack" },
		{ 1.0, { RS = { -0.9, 0, 0.05 }, RE = { -1.35, 0, 0 }, LS = { -0.8, 0, 0.3 }, LE = { -1.1, 0, 0 }, W = { 0.06, -0.1, 0 }, N = { 0.08, 0.14, -0.04 } }, "smooth" },
		{ 1.5, { RS = { -0.7, 0, -0.3 }, RE = { -1.0, 0, 0 }, LS = { -1.1, 0, 0.5 }, LE = { -0.6, 0, 0 }, N = { -0.06, 0.08, 0 } }, "outBack" },
		{ 2.2, { RS = { -0.5, 0, -0.15 }, RE = { -0.8, 0, 0 }, LS = { -0.5, 0, 0.2 }, LE = { -0.9, 0, 0 }, W = { 0.02, 0, 0 }, N = { 0.1, 0, 0 } }, "smooth" },
		{ 2.6, { N = { 0.22, 0, 0 } }, "smooth" },
	},
}
Clips.nod = {
	len = 0.6, lag = LAG,
	keys = { { 0, { N = { 0, 0, 0 } } }, { 0.18, { N = { 0.3, 0, 0 } }, "outCubic" }, { 0.36, { N = { -0.05, 0, 0 } }, "smooth" }, { 0.6, { N = { 0, 0, 0 } }, "smooth" } },
}

Clips.mix = mix
return Clips
