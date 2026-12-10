--!strict
-- Bootstrap dua fase: init() semua controller dulu, baru start().

local controllers: { any } = {}
local folder = script:FindFirstChild("Controllers")
if folder then
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(controllers, (require :: any)(child))
		end
	end
end

for _, controller in controllers do
	if controller.init then
		controller.init()
	end
end

for _, controller in controllers do
	if controller.start then
		task.spawn(controller.start)
	end
end
