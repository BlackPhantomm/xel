-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- On and off duty. Salaries, the commands of this resource and dispatch go by it.

local say = Jobs.say

local function toggle(player)
	local job = XEL.shared.jobs and XEL.shared.jobs[player.job.name]
	-- A job of the core with duty = false: always at work, nothing to take or leave.
	if Config.duty.never[player.job.name] or (job and job.duty == false) then
		return player:notify(say("noDuty"), "error")
	end
	if not XEL.cooldown(player.source, "duty", Config.duty.pause) then
		return player:notify(say("slowDown"), "warning")
	end
	local on_duty = not player.job.onDuty
	local ok, reason = player:setDuty(on_duty)
	if not ok then
		return player:notify(Jobs.why(reason), "error")
	end
	player:notify(say(on_duty and "onDutyNow" or "offDutyNow"), "success")
end

if Config.duty.command then
	XEL.registerCommand("duty", { help = function() return say("helpDuty") end, playersOnly = true }, function(ctx)
		toggle(ctx.player)
	end)
end

local never = {}
for name in Config.duty.never do
	table.insert(never, name)
end

XEL.registerPlaceType("duty", {
	label = function() return say("duty") end,
	prompt = function() return say("dutyPrompt") end,
	radius = 2,
	jobs = true, -- each job needs one
	except = never,
	duty = true, -- not those with duty = false in xel_core/config/jobs.luau
	fields = { job = "only for people with this job" }, -- the core sees to it
}, toggle)
