--!strict
-- Rig R15 polos untuk NPC, satu per bentuk badan. Klien menyalin lalu mendandaninya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Npc)

local NpcService = {}

function NpcService.start()
	local folder = Instance.new("Folder")
	folder.Name = "NpcRigs"
	folder.Parent = ReplicatedStorage

	for index, width in Config.builds do
		local description = Instance.new("HumanoidDescription")
		description.WidthScale = width
		description.DepthScale = width
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(
				description,
				Enum.HumanoidRigType.R15
			)
		end)
		if ok then
			local animate = result:FindFirstChild("Animate")
			if animate then
				animate:Destroy()
			end
			result.Name = `Rig{index}`
			result.Parent = folder
		else
			warn(`Rig NPC {index} gagal dibuat: {result}`)
		end
	end
end

return NpcService
