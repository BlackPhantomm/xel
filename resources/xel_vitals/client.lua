local told, at = nil, 0

CreateThread(function()
	while true do
		local me = PlayerPedId()
		local most = GetEntityMaxHealth(me)
		local health = most > 0 and math.floor(GetEntityHealth(me) / most * 100 + 0.5) or nil
		at = at + 1
		-- Now and then again: xel_core may have started after us.
		if health and (health ~= told or at % 20 == 0) then
			told = health
			pcall(function()
				exports.xel_core:vitals({ health = health })
			end)
		end
		Wait(250)
	end
end)
