--!strict
-- Suasana hari raya di klien. Nyepi: gelap, sunyi, langit berbintang.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NIGHT = { ClockTime = 0, Brightness = 0.3, ExposureCompensation = -0.6 }

local CultureController = {}

function CultureController.start()
	local lighting = Lighting :: any
	local normal: { [string]: any }? = nil
	local function apply()
		if ReplicatedStorage:GetAttribute("Nyepi") == true then
			if not normal then
				local saved: { [string]: any } = {}
				for property, value in NIGHT do
					saved[property] = lighting[property]
					lighting[property] = value
				end
				normal = saved
			end
		elseif normal then
			for property, value in normal do
				lighting[property] = value
			end
			normal = nil
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Nyepi"):Connect(apply)
	apply()
end

return CultureController
