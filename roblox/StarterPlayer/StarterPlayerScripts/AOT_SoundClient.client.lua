-- AOT sound.
-- LocalScript: StarterPlayer/StarterPlayerScripts/AOT_SoundClient
-- Requires: ReplicatedStorage/AOT_Shared/AOT_SoundConfig, AOT_ODMConfig,
--           AOT_CombatConfig, AOT_MissionConfig, AOT_Progression, AOT_InputConfig,
--           AOT_Settings (player volume settings scale the mixer)
--
-- Cosmetic and local to each client. Listens to state other systems already
-- replicate (the same signals AOT_VFXClient uses) and plays the matching
-- sound slots from AOT_SoundConfig. Empty slots are skipped silently.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("AOT_Shared")
local Config = require(shared:WaitForChild("AOT_SoundConfig"))
local ODMConfig = require(shared:WaitForChild("AOT_ODMConfig"))
local CombatConfig = require(shared:WaitForChild("AOT_CombatConfig"))
local MissionConfig = require(shared:WaitForChild("AOT_MissionConfig"))
local Progression = require(shared:WaitForChild("AOT_Progression"))
local InputConfig = require(shared:WaitForChild("AOT_InputConfig"))
local Settings = require(shared:WaitForChild("AOT_Settings"))
local Sounds = Config.Sounds

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local TITAN_TAG = "AOT_Titan"
local DUMMY_ATTRIBUTE = "AOT_TrainingDummy"
local DEAD_ATTRIBUTE = "AOT_Dead"
local GRABBED_ATTRIBUTE = "AOT_Grabbed"

-- Mixer -----------------------------------------------------------------------

local function soundGroup(name: string, volume: number): SoundGroup
	local group = SoundService:FindFirstChild(name) or Instance.new("SoundGroup")
	group.Name = name
	group.Volume = volume
	group.Parent = SoundService
	return group
end

local sfxGroup = soundGroup("AOT_SFX", Config.SFXVolume)
local musicGroup = soundGroup("AOT_Music", Config.MusicVolume)
local uiGroup = soundGroup("AOT_UI", Config.UIVolume)

-- Player volume settings (0-100%) scale the mixer levels above.
local function applyVolumes()
	sfxGroup.Volume = Config.SFXVolume * Settings.Get("EffectsVolume") / 100
	musicGroup.Volume = Config.MusicVolume * Settings.Get("MusicVolume") / 100
	uiGroup.Volume = Config.UIVolume * Settings.Get("UIVolume") / 100
end
applyVolumes()
Settings.Changed:Connect(applyVolumes)

-- Sound helpers ----------------------------------------------------------------

local function makeSound(slot, parent: Instance, group: SoundGroup, looped: boolean): Sound?
	if not slot or not slot.Id or slot.Id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = slot.Id
	sound.Volume = slot.Volume or 0.5
	sound.PlaybackSpeed = (slot.Pitch or 1) + (looped and 0 or (math.random() * 2 - 1) * (slot.PitchVariance or 0))
	sound.Looped = looped
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = slot.RollOff or 200
	sound.SoundGroup = group
	sound.Parent = parent
	return sound
end

-- 2D one-shot (UI, own hits).
local function play2D(slot, group: SoundGroup?)
	local sound = makeSound(slot, SoundService, group or sfxGroup, false)
	if sound then
		sound:Play()
		Debris:AddItem(sound, 8)
	end
end

-- 3D one-shot at a world position.
local function playAt(slot, position: Vector3)
	if not slot or slot.Id == "" or (position - camera.CFrame.Position).Magnitude > (slot.RollOff or 200) then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	local sound = makeSound(slot, attachment, sfxGroup, false)
	if sound then
		sound:Play()
	end
	Debris:AddItem(attachment, 8)
end

-- Per-character sounds (every player) ----------------------------------------------

local function setupCharacter(owner: Player, character: Model)
	local connections = {}
	local torso = character:WaitForChild("UpperTorso", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not torso or not root then
		return
	end

	local gasLoop = makeSound(Sounds.GasBoostLoop, torso, sfxGroup, true)
	local reelLoop = makeSound(Sounds.ReelLoop, torso, sfxGroup, true)

	table.insert(connections, RunService.Heartbeat:Connect(function()
		local hooks = 0
		local stateFolder = character:FindFirstChild(ODMConfig.StateFolderName)
		if stateFolder then
			for _, side in ipairs(ODMConfig.Sides) do
				local value = stateFolder:FindFirstChild(side .. "Anchor")
				if value and value.Value then
					hooks += 1
				end
			end
		end
		local boosting = character:GetAttribute(ODMConfig.BoostingAttribute) == true
		if gasLoop and gasLoop.IsPlaying ~= boosting then
			if boosting then gasLoop:Play() else gasLoop:Stop() end
		end
		if reelLoop and reelLoop.IsPlaying ~= (hooks > 0) then
			if hooks > 0 then reelLoop:Play() else reelLoop:Stop() end
		end
	end))

	-- Hook bites.
	task.spawn(function()
		local stateFolder = character:WaitForChild(ODMConfig.StateFolderName, 15)
		if not stateFolder then
			return
		end
		for _, side in ipairs(ODMConfig.Sides) do
			local value = stateFolder:WaitForChild(side .. "Anchor", 5)
			if value and value:IsA("ObjectValue") then
				table.insert(connections, value.Changed:Connect(function(anchor)
					if anchor and anchor:IsA("Attachment") then
						playAt(Sounds.HookImpact, anchor.WorldPosition)
					end
				end))
			end
		end
	end)

	-- Swings.
	table.insert(connections, character:GetAttributeChangedSignal(CombatConfig.SlashAttribute):Connect(function()
		playAt(Sounds.Slash, root.Position)
	end))

	-- Grabbed: the titan roars (heard by everyone nearby).
	table.insert(connections, character:GetAttributeChangedSignal(GRABBED_ATTRIBUTE):Connect(function()
		if character:GetAttribute(GRABBED_ATTRIBUTE) then
			playAt(Sounds.TitanGrabRoar, root.Position)
			if owner == player then
				play2D(Sounds.PlayerGrabbedLocal)
			end
		end
	end))

	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
		end
	end)
end

local function watchPlayer(owner: Player)
	owner.CharacterAdded:Connect(function(character)
		task.spawn(setupCharacter, owner, character)
	end)
	if owner.Character then
		task.spawn(setupCharacter, owner, owner.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, owner in ipairs(Players:GetPlayers()) do
	watchPlayer(owner)
end

-- Own hook launches (input only; the server may still reject the hook) ------------

local HOOK_KEYS = {}
for _, key in ipairs(InputConfig.Bindings.LeftHook) do
	HOOK_KEYS[key] = true
end
for _, key in ipairs(InputConfig.Bindings.RightHook) do
	HOOK_KEYS[key] = true
end

-- gameProcessed is always true for these keys (AOT_ODMClient binds them with
-- ContextActionService), so only skip while typing in a TextBox.
UserInputService.InputBegan:Connect(function(input)
	if not (HOOK_KEYS[input.KeyCode] or HOOK_KEYS[input.UserInputType]) or UserInputService:GetFocusedTextBox() then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not character:GetAttribute(GRABBED_ATTRIBUTE) then
		play2D(Sounds.HookFireLocal)
	end
end)

-- Own combat feedback ---------------------------------------------------------------

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local feedback = remotes:WaitForChild(CombatConfig.FeedbackRemote)
	local Feedback = CombatConfig.Feedback
	local slots = {
		[Feedback.NapeKill] = Sounds.NapeKill,
		[Feedback.NapeHit] = Sounds.NapeHit,
		[Feedback.LimbHit] = Sounds.LimbHit,
		[Feedback.BladeBroken] = Sounds.BladeBroken,
		[Feedback.Reloaded] = Sounds.Reloaded,
		[Feedback.Resupplied] = Sounds.Resupplied,
	}
	feedback.OnClientEvent:Connect(function(kind: string)
		local slot = slots[kind]
		if slot then
			play2D(slot)
		end
	end)
end)

-- Rank up ----------------------------------------------------------------------

do
	local Attributes = Progression.Attributes
	local lastRank = player:GetAttribute(Attributes.RankIndex) or 1
	player:GetAttributeChangedSignal(Attributes.RankIndex):Connect(function()
		local rank = player:GetAttribute(Attributes.RankIndex) or 1
		-- Saved rank loading in isn't a promotion.
		if player:GetAttribute(Attributes.Loaded) == true and rank > lastRank then
			play2D(Sounds.RankUp, uiGroup)
		end
		lastRank = rank
	end)
end

-- Music and mission stings -------------------------------------------------------------

local currentMusic: Sound? = nil

local function playMusic(id: string)
	if currentMusic and currentMusic.SoundId == id then
		return
	end
	local fade = TweenInfo.new(Config.MusicFadeSeconds)
	if currentMusic then
		local old = currentMusic
		TweenService:Create(old, fade, { Volume = 0 }):Play()
		Debris:AddItem(old, Config.MusicFadeSeconds + 0.1)
		currentMusic = nil
	end
	if id == "" then
		return
	end
	local music = Instance.new("Sound")
	music.SoundId = id
	music.Looped = true
	music.Volume = 0
	music.SoundGroup = musicGroup
	music.Parent = SoundService
	music:Play()
	TweenService:Create(music, fade, { Volume = 1 }):Play()
	currentMusic = music
end

task.spawn(function()
	local state = ReplicatedStorage:WaitForChild(MissionConfig.StateFolderName)
	local Phases = MissionConfig.Phases
	local function onPhase(isInitial: boolean)
		local phase = state:GetAttribute("Phase")
		if phase == Phases.Active then
			playMusic(Config.Music.Mission)
			if not isInitial then
				play2D(Sounds.MissionStart, uiGroup)
			end
		elseif phase == Phases.Result then
			local success = state:GetAttribute("Result") == "Success"
			playMusic(success and Config.Music.Success or Config.Music.Failed)
			if not isInitial then
				play2D(success and Sounds.MissionComplete or Sounds.MissionFailed, uiGroup)
			end
		else
			playMusic(Config.Music.Intermission)
		end
	end
	state:GetAttributeChangedSignal("Phase"):Connect(function()
		onPhase(false)
	end)
	onPhase(true)
end)

-- Titans: footsteps and death steam ---------------------------------------------------

type TitanSound = { height: number, nextStep: number, leftFoot: boolean, deathPlayed: boolean }
local titanSounds: { [Model]: TitanSound } = setmetatable({}, { __mode = "k" }) :: any

-- Wind rush while flying fast (local).
local wind = makeSound(Sounds.WindLoop, SoundService, sfxGroup, true)
if wind then
	wind.Volume = 0
	wind:Play()
end

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()

	for _, titan in ipairs(CollectionService:GetTagged(TITAN_TAG)) do
		if not titan:IsA("Model") or titan:GetAttribute(DUMMY_ATTRIBUTE) == true or not titan:IsDescendantOf(workspace) then
			continue
		end
		local info = titanSounds[titan]
		if not info then
			info = { height = titan:GetExtentsSize().Y, nextStep = 0, leftFoot = false, deathPlayed = false }
			titanSounds[titan] = info
		end

		if titan:GetAttribute(DEAD_ATTRIBUTE) == true then
			if not info.deathPlayed then
				info.deathPlayed = true
				local torso = titan:FindFirstChild("UpperTorso")
				if torso and torso:IsA("BasePart") then
					playAt(Sounds.TitanDeathSteam, torso.Position)
				end
			end
			continue
		end

		local root = titan:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local velocity = root.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			if speed > 2 and now >= info.nextStep then
				info.nextStep = now + math.clamp(info.height * 0.35 / speed, 0.25, 2.5)
				info.leftFoot = not info.leftFoot
				local foot = titan:FindFirstChild(info.leftFoot and "LeftFoot" or "RightFoot")
				if foot and foot:IsA("BasePart") and (foot.Position - camera.CFrame.Position).Magnitude <= Config.FootstepRange then
					playAt(Sounds.TitanFootstep, foot.Position)
				end
			end
		end
	end

	if wind then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local target = 0
		local pitch = Config.WindMinPitch
		if humanoid and humanoid.Health > 0 and root and humanoid.FloorMaterial == Enum.Material.Air then
			local fraction = math.clamp((root.AssemblyLinearVelocity.Magnitude - Config.WindStartSpeed) / (ODMConfig.MaxSpeed - Config.WindStartSpeed), 0, 1)
			target = Config.WindMaxVolume * fraction
			pitch = Config.WindMinPitch + (Config.WindMaxPitch - Config.WindMinPitch) * fraction
		end
		local blend = math.clamp(dt * 5, 0, 1)
		wind.Volume += (target - wind.Volume) * blend
		wind.PlaybackSpeed += (pitch - wind.PlaybackSpeed) * blend
	end
end)
