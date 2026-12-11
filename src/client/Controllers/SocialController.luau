--!strict
-- Tombol Like muncul saat berada di kos pemain lain.

local Players = game:GetService("Players")
local HudController = require("./HudController")

local player = Players.LocalPlayer

local SocialController = {}

local function visiting(): (string?, Player?)
	local character = player.Character
	local plots = workspace:FindFirstChild("Plots")
	if not character or not plots then
		return nil, nil
	end
	local position = character:GetPivot().Position
	for _, other in Players:GetPlayers() do
		local id = other:GetAttribute("PlotId")
		local model = id and other ~= player and plots:FindFirstChild(id)
		if model then
			local origin = model:GetAttribute("Center") :: Vector3
			if math.abs(position.X - origin.X) <= 70 and math.abs(position.Z - origin.Z) <= 70 then
				return id, other
			end
		end
	end
	return nil, nil
end

function SocialController.start()
	local current: string? = nil
	local like = HudController.addButton("", 220, function()
		if current and HudController.invoke("LikeKos", current) == "ok" then
			current = nil
		end
	end)
	like.AnchorPoint = Vector2.new(0.5, 1)
	like.Position = UDim2.new(0.5, 0, 1, -116)
	like.Visible = false
	while true do
		local id, owner = visiting()
		current = id
		like.Visible = id ~= nil
		if owner then
			like.Text = `👍 Like kos {owner.DisplayName}`
		end
		task.wait(0.5)
	end
end

return SocialController
