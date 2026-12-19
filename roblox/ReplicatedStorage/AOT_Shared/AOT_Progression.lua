-- AOT progression: ranks, XP rewards and perks.
-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_Progression
-- Shared by AOT_ProgressionService (server: saving, XP, perks) and
-- AOT_ProgressionClient (rank HUD). Pure data and helpers.

local Progression = {}

-- XP rewards ------------------------------------------------------------------

Progression.XP = {
	KillByType = { Pure = 40, Abnormal = 75 }, -- training dummies give nothing
	KillDefault = 40, -- any other titan type
	MissionSuccess = 150, -- everyone in the server when a mission is won
	MissionFailed = 30, -- everyone in the server, for taking part
	SoldierRescued = 30, -- the player who reached the soldier
}

-- Ranks -----------------------------------------------------------------------
-- Each rank's perks are added on top of every lower rank's perks.
-- Perk keys:
--   GasMultiplier        × max gas (multiplies with lower ranks)
--   ExtraSpareBlades     + spare blade sets
--   ExtraBladeDurability + hits per blade pair
--   ReloadMultiplier     × reload time (multiplies)
--   DamageMultiplier     × slash damage (multiplies)

Progression.Ranks = {
	{ Name = "Trainee", XP = 0, Perks = {}, Description = "Basic training complete." },
	{ Name = "Cadet", XP = 300, Perks = { GasMultiplier = 1.1 }, Description = "+10% gas capacity" },
	{ Name = "Soldier", XP = 900, Perks = { ExtraSpareBlades = 1 }, Description = "+1 spare blade set" },
	{ Name = "Veteran", XP = 2000, Perks = { ExtraBladeDurability = 2 }, Description = "+2 hits per blade pair" },
	{ Name = "Squad Leader", XP = 3800, Perks = { GasMultiplier = 1.1, ReloadMultiplier = 0.8 }, Description = "+10% gas, 20% faster reload" },
	{ Name = "Section Commander", XP = 6500, Perks = { ExtraSpareBlades = 1 }, Description = "+1 spare blade set" },
	{ Name = "Captain", XP = 10000, Perks = { DamageMultiplier = 1.1 }, Description = "+10% slash damage" },
}

-- Player attributes the server sets; other systems read the perk ones when
-- a character spawns (so perks apply from the next spawn).
Progression.Attributes = {
	XP = "AOT_XP",
	RankIndex = "AOT_RankIndex",
	RankName = "AOT_RankName",
	Saving = "AOT_ProgressSaving", -- false when DataStores are unavailable
	Loaded = "AOT_ProgressLoaded", -- true once saved data has been applied
	GasMultiplier = "AOT_PerkGasMultiplier",
	ExtraSpareBlades = "AOT_PerkExtraSpareBlades",
	ExtraBladeDurability = "AOT_PerkExtraBladeDurability",
	ReloadMultiplier = "AOT_PerkReloadMultiplier",
	DamageMultiplier = "AOT_PerkDamageMultiplier",
}

-- Index into Ranks for an XP total.
function Progression.RankIndexForXP(xp: number): number
	local index = 1
	for i, rank in ipairs(Progression.Ranks) do
		if xp >= rank.XP then
			index = i
		end
	end
	return index
end

-- Combined perks for everything up to and including rankIndex.
function Progression.PerksForRank(rankIndex: number)
	local perks = {
		GasMultiplier = 1,
		ExtraSpareBlades = 0,
		ExtraBladeDurability = 0,
		ReloadMultiplier = 1,
		DamageMultiplier = 1,
	}
	for i = 1, math.min(rankIndex, #Progression.Ranks) do
		local rankPerks = Progression.Ranks[i].Perks
		perks.GasMultiplier *= rankPerks.GasMultiplier or 1
		perks.ExtraSpareBlades += rankPerks.ExtraSpareBlades or 0
		perks.ExtraBladeDurability += rankPerks.ExtraBladeDurability or 0
		perks.ReloadMultiplier *= rankPerks.ReloadMultiplier or 1
		perks.DamageMultiplier *= rankPerks.DamageMultiplier or 1
	end
	return perks
end

-- Progress toward the next rank: (fraction 0-1, xpIntoRank, xpNeeded).
-- At max rank: (1, 0, 0).
function Progression.RankProgress(xp: number): (number, number, number)
	local index = Progression.RankIndexForXP(xp)
	local current = Progression.Ranks[index]
	local nextRank = Progression.Ranks[index + 1]
	if not nextRank then
		return 1, 0, 0
	end
	local span = nextRank.XP - current.XP
	local into = xp - current.XP
	return math.clamp(into / span, 0, 1), into, span
end

-- Reads a perk attribute from a player with a safe default.
function Progression.GetPerk(player: Player, key: string, default: number): number
	local value = player:GetAttribute(Progression.Attributes[key])
	return typeof(value) == "number" and value or default
end

return Progression
