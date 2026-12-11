--!strict
-- Semua audio diputar di klien. Aturan: AGENTS-audio.md.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local AudioIds = (require :: any)(Shared:WaitForChild("AudioIds"))
local Rules = Shared:WaitForChild("Rules")
local Cues = (require :: any)(Rules:WaitForChild("Sound"))
local Travel = (require :: any)(Rules:WaitForChild("Travel"))

local player = Players.LocalPlayer

local VOLUMES = { Music = 0.5, Ambience = 0.6, SFX = 0.8, UI = 0.7 }
local FADE = TweenInfo.new(3)

local AudioController = {}

local groups: { [string]: SoundGroup } = {}
local loops: { [string]: Sound } = {}
local targets: { [string]: number } = {}
local musicOff = false

local function create(soundId: string, group: string, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.SoundGroup = groups[group]
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

function AudioController.play(name: string)
	local list = AudioIds.sfx[name]
	if not list then
		return
	end
	local group = if name == "click" or name == "error" then "UI" else "SFX"
	local sound = create(list[math.random(#list)], group, if name == "loss" then 0.8 else 0.6)
	local pitch = if name == "loss" or name == "error" then 0.7 else 1
	sound.PlaybackSpeed = pitch * (0.95 + math.random() * 0.1)
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	-- Ended tidak terpanggil kalau audio gagal dimuat
	task.delay(12, sound.Destroy, sound)
	sound:Play()
end

local function fade(name: string, volume: number)
	if targets[name] == volume then
		return
	end
	targets[name] = volume
	local sound = loops[name]
	if volume > 0 and not sound.IsPlaying then
		sound:Play()
	end
	TweenService:Create(sound, FADE, { Volume = volume }):Play()
end

-- Nyepi: kota hening, hanya jangkrik. Area pura: tanpa musik latar game.
local function mix()
	local nyepi = ReplicatedStorage:GetAttribute("Nyepi") == true
	local rainy = ReplicatedStorage:GetAttribute("Rainy") == true
	local character = player.Character
	local at = character and character:GetPivot().Position
	local sacred = at ~= nil and Travel.inSacred(at.X, at.Z)

	fade("music", if musicOff or nyepi or sacred then 0 else 0.45)
	fade("city", if nyepi or sacred then 0 else 0.2)
	fade("night", if nyepi then 0.5 else 0)
	fade("rain", if rainy and not nyepi then 0.35 else 0)
	groups.UI.Volume = if nyepi then VOLUMES.UI / 2 else VOLUMES.UI
end

local function clickable(instance: Instance)
	if instance:IsA("GuiButton") then
		instance.Activated:Connect(function()
			AudioController.play("click")
		end)
	end
end

function AudioController.init()
	for name, volume in VOLUMES do
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = volume
		group.Parent = SoundService
		groups[name] = group
	end
	loops.music = create(AudioIds.music, "Music", 0)
	for name, soundId in AudioIds.ambience do
		loops[name] = create(soundId, "Ambience", 0)
	end
	for _, sound in loops do
		sound.Looped = true
	end
end

function AudioController.start()
	local gui = player:WaitForChild("PlayerGui")
	for _, instance in gui:GetDescendants() do
		clickable(instance)
	end
	gui.DescendantAdded:Connect(clickable)

	local before: any = nil
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = remotes:WaitForChild("State") :: RemoteEvent
	state.OnClientEvent:Connect(function(current: any)
		musicOff = current.musicOff == true
		for _, cue in Cues.cues(before, current) do
			AudioController.play(cue)
		end
		before = current
	end)

	task.spawn(
		ContentProvider.PreloadAsync,
		ContentProvider,
		{ loops.music, loops.city } :: { Instance }
	)
	while true do
		mix()
		task.wait(0.5)
	end
end

return AudioController
