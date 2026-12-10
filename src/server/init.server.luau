--!strict
-- Bootstrap dua fase: init() semua service dulu, baru start().

local services: { any } = {}
local folder = script:FindFirstChild("Services")
if folder then
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(services, (require :: any)(child))
		end
	end
end

for _, service in services do
	if service.init then
		service.init()
	end
end

for _, service in services do
	if service.start then
		task.spawn(service.start)
	end
end
