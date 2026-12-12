local is_minetest = core.get_modpath("player_api")
local is_mcl = core.get_modpath("mcl_player")

local function sit(player)
    --set_animation(frame_range, frame_speed, frame_blend, frame_loop)
    player:set_animation({x =  81, y = 160},30, 0, true)
    if core.get_modpath("emote") then emote.start(player:get_player_name(), "sit") end
end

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
    if is_minetest then
        player_api.player_attached[name] = true
        player_api.set_animation(player, "sit")
    elseif is_mcl then
        mcl_player.player_attached[name] = true
        mcl_player.player_set_animation(player, "sit" , 30)
        sit(player)
    end

    -- make the driver sit
    core.after(1, function()
        if player then
            --core.chat_send_all("okay")
            sit(player)
            --apply_physics_override(player, {speed=0,gravity=0,jump=0})
        end
    end)
end

local function is_player_attached(player)
    if is_minetest then
        if player_api.player_attached[player:get_player_name()] == true then
            return true
        end
        return false
    elseif is_mcl then
        if mcl_player.player_attached[player:get_player_name()] == true then
            return true
        end
        return false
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
                    --core.chat_send_all("pegou -> "..dump(i))
                    return self._passengers_base[i]
                --else
                    --core.chat_send_all("não pegou -> "..dump(i))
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
    local eye_y = 2.5
    if is_mcl then eye_y = -4 end
    
    player:set_eye_offset({x = 0, y = eye_y, z = 1}, {x = 0, y = -4, z = -30})
    if is_minetest then
        player_api.player_attached[name] = true
    elseif is_mcl then
        mcl_player.player_attached[name] = true
    end
    
    if not self.driver then self.driver = name end
    -- make the driver sit
    core.after(0.2, function()
        player = core.get_player_by_name(name)
        if player then
            if is_minetest then
                player_api.set_animation(player, "sit")
            elseif is_mcl then
                mcl_player.player_set_animation(player, "sit")
            end
        end
    end)
end

local function stand(player)
    local name = player:get_player_name()
    if is_minetest then
        if player_api.player_attached[name] then
            player_api.player_attached[name] = nil
        end
        player_api.set_animation(player, "stand")
    elseif is_mcl then
        if mcl_player.player_attached[name] then
            mcl_player.player_attached[name] = nil
        end
        mcl_player.player_set_animation(player, "stand")
    end
    player:set_eye_offset({x=0,y=0,z=0},{x=0,y=0,z=0})
end

-- dettach player
local function dettach(self, player)
    local name = player:get_player_name()
    if self.driver == name then self.driver = nil end
    -- detach the player
    player:set_detach()
    stand(player)

    -- move player up
    core.after(0.1, function(pos)
        --pos.y = pos.y + 2
        player:set_pos(pos)
    end, player:get_pos())
end

function rollercoaster_cart.set_eye_pos(player, dir)
    if not player then return end
    local eye_y = 2.5
    if is_mcl then eye_y = -4 end
    local eyepos = {x = 0, y = eye_y, z = 1} --neutro
    if dir.y == -1 then --descendo
        --core.chat_send_all("desce")
        --eyepos = {x = 0, y = eye_y-2, z = 9}
        eyepos = {x = 0, y = eye_y+2, z = 2}
    elseif dir.y == 1 then --subindo
        --core.chat_send_all("sobe")
        --eyepos = {x = 0, y = eye_y, z = -9}
        eyepos = {x = 0, y = eye_y+6, z = 0}
    end
    player:set_eye_offset(eyepos, {x = 0, y = eye_y, z = -30})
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


