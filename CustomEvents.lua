local GRA, gra = unpack(select(2, ...))

-----------------------------------------
-- custom events
-- Internal UI events are dispatched locally and synchronously.
-- They used to be AceComm whispers to yourself: other players could spoof them,
-- and ChatThrottleLib dropped them during encounter chat lockdown (REVIEW.md H3).
--
-- API (unchanged):
--   GRA:RegisterEvent(event, key, func)  -- one listener per (event, key); registering again replaces it
--   GRA:UnregisterEvent(event, key)
--   GRA:FireEvent(event, ...)            -- calls every listener before it returns
--
-- Every listener gets its own deep copy of each table argument, so one listener
-- can't change the data another listener (or the caller) sees (REVIEW.md M17).
-- An error in one listener goes to the error handler and doesn't stop the others,
-- or the caller of FireEvent.
-----------------------------------------
local listeners = {} -- [event] = {[key] = func}

local function DeepCopy(v, seen)
	if type(v) ~= "table" then return v end
	if seen[v] then return seen[v] end
	local copy = {}
	seen[v] = copy
	for k, val in pairs(v) do
		copy[DeepCopy(k, seen)] = DeepCopy(val, seen)
	end
	return copy
end

local SafeCall = securecallfunction or function(func, ...)
	local ok, err = pcall(func, ...)
	if not ok then geterrorhandler()(err) end
end

function GRA:RegisterEvent(customEvent, onEventFuncName, onEventFunc)
	if not listeners[customEvent] then listeners[customEvent] = {} end
	listeners[customEvent][onEventFuncName] = onEventFunc
end

function GRA:UnregisterEvent(customEvent, onEventFuncName)
	if listeners[customEvent] then
		listeners[customEvent][onEventFuncName] = nil
	end
end

function GRA:FireEvent(customEvent, ...)
	local funcs = listeners[customEvent]
	if not funcs then return end

	-- snapshot the listeners: a listener may (un)register listeners while we dispatch
	local keys = {}
	for key in pairs(funcs) do
		keys[#keys + 1] = key
	end

	local n = select("#", ...)
	local args = {...}
	local hasTable = false
	for i = 1, n do
		if type(args[i]) == "table" then hasTable = true break end
	end

	for _, key in ipairs(keys) do
		local func = funcs[key] -- skip listeners unregistered by an earlier listener
		if func then
			if hasTable then
				local copies = {}
				for i = 1, n do
					copies[i] = DeepCopy(args[i], {})
				end
				SafeCall(func, unpack(copies, 1, n))
			else
				SafeCall(func, unpack(args, 1, n))
			end
		end
	end
end
