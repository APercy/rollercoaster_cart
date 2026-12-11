local neighbor_offsets = {
    {x =  1, y =  0, z =  0},
    {x = -1, y =  0, z =  0},
    {x =  0, y =  0, z =  1},
    {x =  0, y =  0, z = -1},
}

local function are_neighbours_solid(pos)
    for _, offset in ipairs(neighbor_offsets) do
        local check_pos = vector.add(pos, offset)
        local node = core.get_node(check_pos)
        local def = core.registered_nodes[node.name]
        
        -- Note: "ignore" (unloaded mapblocks) has walkable = false by default
        if def.walkable == true then
            return true
        end
    end
    return false
end

local function eval_interception(pos, dir, length)
    local offset = vector.multiply(dir, length)
    local end_pos = vector.add(pos, offset)
    --core.chat_send_all(dump(end_pos))
    local cast = core.raycast(pos, end_pos, true, false)
    local thing = cast:next()
    while thing do
        if thing.type == "node" then
            local pos = thing.intersection_point
            if pos then
                local node = core.get_node(thing.under)
                --core.chat_send_all(dump(node.name))
                local def = core.registered_nodes[node.name]
                -- Note: "ignore" (unloaded mapblocks) has walkable = false by default
                if def.walkable == true then
                    if node.name:sub(1, 14) == "mcl_minecarts:" then
                        return false
                    end
                    --core.chat_send_all(dump(dir))
                    return true
                end
            end
        end
        thing = cast:next()
    end
    return false
end

local function eval_collision(pos, length, dir)
    if dir == nil then return false end
    for _, offset in ipairs(neighbor_offsets) do
        if math.abs(dir.z) > 0 then
            if offset.z == 0 then
                --core.chat_send_all("eixo z")
                if eval_interception(pos, offset, length) then return true end
            end
        end
        if math.abs(dir.x) > 0 then
            if offset.x == 0 then
                --core.chat_send_all("eixo x")
                if eval_interception(pos, offset, length) then return true end
            end
        end
    end
    return false
end

--overwright the rail check function to check if the rail is too narrow for the cart
function rollercoaster_cart:is_rail(pos, railtype, dir)
	local node = core.get_node(pos).name
	if node == "ignore" then
		-- we really need to know, so load it
		core.load_area(pos)
		node = core.get_node(pos).name
	end
	if core.get_item_group(node, "rail") == 0 then
		return false
	end
	if not railtype then
		return true
	end
    local is_solid = eval_collision(pos, 0.7, dir)
    if is_solid == true then
        return false
    end
    
	local retVal = core.get_item_group(node, "connect_to_raillike") == railtype
    return retVal
end

function rollercoaster_cart:check_front_up_down(pos, dir_, check_up, railtype)
	local dir = vector.new(dir_)
	local cur

	-- Front
	dir.y = 0
	cur = vector.add(pos, dir)
	if rollercoaster_cart:is_rail(cur, railtype, dir) then
		return dir
	end
	-- Up
	if check_up then
		dir.y = 1
		cur = vector.add(pos, dir)
		if rollercoaster_cart:is_rail(cur, railtype, dir) then
			return dir
		end
	end
	-- Down
	dir.y = -1
	cur = vector.add(pos, dir)
	if rollercoaster_cart:is_rail(cur, railtype, dir) then
		return dir
	end
	return nil
end

function rollercoaster_cart:get_rail_direction(pos_, dir, ctrl, old_switch, railtype)
	local pos = vector.round(pos_)
	local cur
	local left_check, right_check = true, true

	-- Check left and right
	local left = {x=0, y=0, z=0}
	local right = {x=0, y=0, z=0}
	if dir.z ~= 0 and dir.x == 0 then
		left.x = -dir.z
		right.x = dir.z
	elseif dir.x ~= 0 and dir.z == 0 then
		left.z = dir.x
		right.z = -dir.x
	end

	local straight_priority = ctrl and dir.y ~= 0

	-- Normal, to disallow rail switching up- & downhill
	if straight_priority then
		cur = self:check_front_up_down(pos, dir, true, railtype)
		if cur then
			return cur
		end
	end

	if ctrl then
		if old_switch == 1 then
			left_check = false
		elseif old_switch == 2 then
			right_check = false
		end
		if ctrl.left and left_check then
			cur = self:check_front_up_down(pos, left, false, railtype)
			if cur then
				return cur, 1
			end
			left_check = false
		end
		if ctrl.right and right_check then
			cur = self:check_front_up_down(pos, right, false, railtype)
			if cur then
				return cur, 2
			end
			right_check = true
		end
	end

	-- Normal
	if not straight_priority then
		cur = self:check_front_up_down(pos, dir, true, railtype)
		if cur then
			return cur
		end
	end

	-- Left, if not already checked
	if left_check then
		cur = rollercoaster_cart:check_front_up_down(pos, left, false, railtype)
		if cur then
			return cur
		end
	end

	-- Right, if not already checked
	if right_check then
		cur = rollercoaster_cart:check_front_up_down(pos, right, false, railtype)
		if cur then
			return cur
		end
	end

	-- Backwards
	if not old_switch then
		cur = rollercoaster_cart:check_front_up_down(pos, {
				x = -dir.x,
				y = dir.y,
				z = -dir.z
			}, true, railtype)
		if cur then
			return cur
		end
	end

	return {x=0, y=0, z=0}
end

function rollercoaster_cart:pathfinder(pos_, old_pos, old_dir, distance, ctrl,
		pf_switch, railtype)

	local pos = vector.round(pos_)
	if vector.equals(old_pos, pos) then
		return
	end

	local pf_pos = vector.round(old_pos)
	local pf_dir = vector.new(old_dir)
	distance = math.min(rollercoaster_cart.path_distance_max,
		math.floor(distance + 1))

	for i = 1, distance do
		pf_dir, pf_switch = self:get_rail_direction(
			pf_pos, pf_dir, ctrl, pf_switch or 0, railtype)

		if vector.equals(pf_dir, {x=0, y=0, z=0}) then
			-- No way forwards
			return pf_pos, pf_dir
		end

		pf_pos = vector.add(pf_pos, pf_dir)

		if vector.equals(pf_pos, pos) then
			-- Success! Cart moved on correctly
			return
		end
	end
	-- Not found. Put cart to predicted position
	return pf_pos, pf_dir
end

--painting
function rollercoaster_cart.paint(self, colstr)
    if colstr then
        self.color = colstr
        local l_textures = self.initial_properties.textures
        for _, texture in ipairs(l_textures) do
            local indx = texture:find('rollercoaster_cart_color.png')
            if indx then
                l_textures[_] = "rollercoaster_cart_color.png^[multiply:".. colstr
            end
        end
	    self.object:set_properties({textures=l_textures})
    end
end
