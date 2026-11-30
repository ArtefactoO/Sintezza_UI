local _, SUI = ...
if not SUI.isForever then return end

local module = SUI:RegisterModule("polestarFlight", {})

function module:Attach()
    if self.attached then return end
    local polestar = _G.Polestar
    if type(polestar) ~= "table" then return end
    local qol, nav = polestar.QoL, polestar.Nav
    local flight = type(qol) == "table" and qol.Flight
    if type(flight) ~= "table" or type(flight.Destination) ~= "function" or type(flight.SlotOf) ~= "function"
        or type(polestar.Get) ~= "function" or type(nav) ~= "table" or type(nav.HandedOff) ~= "function"
        or type(qol.CurrentStep) ~= "function" or type(qol.Open) ~= "function" or type(qol.On) ~= "function" then
        return
    end

    local destination = flight.Destination
    flight.Destination = function(...)
        local name, nodeID = destination(...)
        if nodeID or type(name) ~= "string" or qol.On("flightAutoTake")
            or not polestar.Get("nav.spfHandoff") or not nav.HandedOff() then
            return name, nodeID
        end

        -- The guide has the node ID even when Polestar falls back to its English location name.
        local view, raw = qol.CurrentStep()
        local goals = type(view) == "table" and view.goals
        if type(goals) == "table" and type(raw) == "table" then
            for index, goal in ipairs(goals) do
                if goal.t == "fly" and qol.Open(goal) then
                    local rawGoal = raw[index]
                    local location = (rawGoal and rawGoal.location) or goal.subject
                    if type(location) == "string" and location ~= "" then
                        local id = rawGoal and tonumber(rawGoal.node)
                        if location == name and id and id >= 1 and id % 1 == 0 then return name, id end
                        break
                    end
                end
            end
        end
        return name, nodeID
    end
    self.attached = true
end

function module:Initialize()
    self:Attach()
    if not self.attached then SUI:RegisterModuleEvent(self, "ADDON_LOADED") end
end

function module:WantsEvent()
    return not self.attached
end

function module:OnEvent(_, addon)
    if addon == "Polestar" then
        self:Attach()
        if self.attached then SUI:RefreshModuleEvents() end
    end
end
