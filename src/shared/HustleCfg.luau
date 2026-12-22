-- "Come back" rewards, shared so the server pays exactly what the client advertises.
local HustleCfg = {}

-- Dada's tiffin boxes: unlocked by minutes played today (UTC day), claimed in order. Rewards use LiveData.grant kinds.
HustleCfg.TIFFINS = {
	{ min = 2, label = "1,000 rupees", rewards = { { kind = "rupees", amount = 1000 } } },
	{ min = 6, label = "2 pet spins", rewards = { { kind = "spins", amount = 2 } } },
	{ min = 12, label = "a luck potion", rewards = { { kind = "luck", amount = 1 } } },
	{ min = 20, label = "5,000 rupees", rewards = { { kind = "rupees", amount = 5000 } } },
	{ min = 30, label = "5 pet spins + 10,000", rewards = { { kind = "spins", amount = 5 }, { kind = "rupees", amount = 10000 } } },
}

-- extra login-streak prize on top of the daily rupees
function HustleCfg.streak(day)
	if day % 7 == 0 then
		return { label = "10 pet spins + 25,000", rewards = { { kind = "spins", amount = 10 }, { kind = "rupees", amount = 25000 } } }
	elseif day % 7 == 3 then
		return { label = "a luck potion", rewards = { { kind = "luck", amount = 1 } } }
	elseif day % 7 == 5 then
		return { label = "5 pet spins", rewards = { { kind = "spins", amount = 5 } } }
	end
	return { label = "2 pet spins", rewards = { { kind = "spins", amount = 2 } } }
end

return HustleCfg
