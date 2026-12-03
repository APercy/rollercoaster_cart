local function getVehicleFromPlayer(player)
    local seat = player:get_attach()
    if seat then
        local vehicle = seat:get_attach()
        if vehicle then
            return vehicle
        else
            return seat
        end
    end
    return nil
end

local function sit_player(player, name)
    if not player then return end
    if airutils.is_minetest then
        player_api.player_attached[name] = true
        player_api.set_animation(player, "sit")
    elseif airutils.is_mcl then
        mcl_player.player_attached[name] = true
        mcl_player.player_set_animation(player, "sit" , 30)
        airutils.sit(player)
    end

    -- make the driver sit
    core.after(1, function()
        if player then
            --core.chat_send_all("okay")
            airutils.sit(player)
            --apply_physics_override(player, {speed=0,gravity=0,jump=0})
        end
    end)
end

--returns 0 for old, 1 for new
local function detect_player_api(player)
    local player_proterties = player:get_properties()
    --local mesh = "character.b3d"
    --if player_proterties.mesh == mesh then
    if core.get_modpath("player_api") then
        local models = player_api.registered_models
        local character = models[player_proterties.mesh]
        --core.chat_send_all(dump(character));
        if character then
            if character.animations.sit.eye_height then
                --core.chat_send_all(dump(character.animations.sit.eye_height));
                if character.animations.sit.eye_height == 0.8 then
                    --core.chat_send_all("new model");
                    return 1
                else
                    --core.chat_send_all("new height");
                    return 2 --strange bug with armor ands skins returning 1.47
                end
            else
                --core.chat_send_all("old model");
                return 0
            end
        end
    end

    return 0
end

local function is_player_attached(player)
    if player_api.player_attached[player:get_player_name()] == true then
        return true
    end
    return false
end

local function get_free_seat(self)
    if not self._passengers_base then return nil end
    if self._seat_pos then
        local max_seats = table.getn(self._seat_pos)
        for i=1, max_seats do
            if self._passengers_base[i] then
                local children_count = table.getn(self._passengers_base[i]:get_children())
                --core.chat_send_all("childs "..dump(children_count))
                if children_count == 0 then
                    return self._passengers_base[i]
                end
            end
        end
    end
    return nil
end

-- attach player
local function attach(self, player, passenger_seat_base)
    local name = player:get_player_name()

    player:set_attach(passenger_seat_base, "", {x = 0, y = 0, z = 0}, {x = 0, y = 0, z = 0})
    local eye_y = -4
    if detect_player_api(player) == 1 then
        eye_y = 2.5
    end
    player:set_eye_offset({x = 0, y = eye_y, z = 1}, {x = 0, y = -4, z = -30})
    player_api.player_attached[name] = true
    if not self.driver then self.driver = name end
    -- make the driver sit
    core.after(0.2, function()
        player = core.get_player_by_name(name)
        if player then
	        player_api.set_animation(player, "sit")
        end
    end)
end

-- dettach player
local function dettach(self, player)
    local name = player:get_player_name()
    if self.driver == name then self.driver = nil end
    -- detach the player
    player:set_detach()
    player_api.player_attached[name] = nil
    player:set_eye_offset({x=0,y=0,z=0},{x=0,y=0,z=0})
    player_api.set_animation(player, "stand")

    -- move player up
    core.after(0.1, function(pos)
        --pos.y = pos.y + 2
        player:set_pos(pos)
    end, player:get_pos())
end

function rollercoaster_cart.manage_attachment(player, obj)
	if not player then
		return
	end

    local self = nil
    local seat = nil
    if obj then
        self = obj:get_luaentity()
        if not self then
            return
        else
            seat = get_free_seat(self)
        end
    end

    if is_player_attached(player) == false then
        if seat ~= nil then
            attach(self, player, seat)
            return
        end
    else
        dettach(self, player)
        return
    end
    if obj == nil then
        dettach(self, player)
    end
end

function rollercoaster_cart.dettach_players(self)
    if self._seat_pos then
        local max_seats = table.getn(self._seat_pos)
        for i=1, max_seats do
            if self._passengers_base[i] then
                local children = self._passengers_base[i]:get_children()
                local children_count = table.getn(children)
                --core.chat_send_all("childs "..dump(children_count))
                if children_count > 0 then
                    for j=1, children_count do
                        dettach(self, children[j])
                    end
                end
            end
        end
    end
end


