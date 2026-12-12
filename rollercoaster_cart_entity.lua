-- carts/cart_entity.lua

-- support for MT game translation.
local S = core.get_translator("rollercoaster_cart")

local colors ={
    black='#2b2b2b',
    blue='#0063b0',
    brown='#8c5922',
    cyan='#07B6BC',
    dark_green='#567a42',
    dark_grey='#6d6d6d',
    green='#4ee34c',
    grey='#9f9f9f',
    magenta='#ff0098',
    orange='#ff8b0e',
    pink='#ff62c6',
    red='#dc1818',
    violet='#a437ff',
    white='#FFFFFF',
    yellow='#ffe400',
}

local origin_methods = nil
if carts then origin_methods = carts
elseif mcl_minecarts then origin_methods = mcl_minecarts end

minetest.register_entity('rollercoaster_cart:pivot_mesh',{
initial_properties = {
	physical = false,
	collide_with_objects=false,
	pointable=false,
	visual = "mesh",
	mesh = "rollercoaster_cart_pivot_mesh.b3d",
    textures = {"rollercoaster_cart_alpha.png",},
	},

    on_activate = function(self,std)
	    self.sdata = minetest.deserialize(std) or {}
	    if self.sdata.remove then self.object:remove() end
        self.object:set_armor_groups({immortal=1})
    end,

    get_staticdata=function(self)
      self.sdata.remove=true
      return minetest.serialize(self.sdata)
    end,
})

local rollercoaster_cart_entity = {
	initial_properties = {
		physical = false, -- otherwise going uphill breaks
		collisionbox = {-1.0, -0.5, -1.0, 1.0, 0.5, 1.0},
		visual = "mesh",
		mesh = "rollercoaster_cart.b3d",
		visual_size = {x=1, y=1},
		textures = {"rollercoaster_cart_strut.png", "rollercoaster_cart_strut.png", "rollercoaster_cart_color.png", "rollercoaster_cart_strut.png", },
	},

	driver = nil,
	punched = false, -- used to re-send velocity and position
	velocity = {x=0, y=0, z=0}, -- only used on punch
	old_dir = {x=1, y=0, z=0}, -- random value to start the cart on punch
	old_pos = nil,
	old_switch = 0,
	railtype = nil,
	attached_items = {},
    _seat_pos = {{x=4.0, y=-2, z=-4.5},{x=-4.0, y=-2, z=-4.5}},
    color = "#dc1818",
}

local function seats_create(self)
    if self.object then
        local pos = self.object:get_pos()
        self._passengers_base = {}
        self._passengers = {}
        if self._seat_pos then 
            local max_seats = table.getn(self._seat_pos)
            for i=1, max_seats do
                self._passengers_base[i] = minetest.add_entity(pos,'rollercoaster_cart:pivot_mesh')
                if self._passengers_base[i] then
                    if not self._seats_rot then
                        --self._passengers_base[i]:set_attach(self.object,'',self._seat_pos[i],{x=0,y=0,z=0})
                        if i == 1 then self._passengers_base[i]:set_attach(self.object,'r_seat',{x=0,y=0,z=0},{x=0,y=180,z=0}) end
                        if i == 2 then self._passengers_base[i]:set_attach(self.object,'l_seat',{x=0,y=0,z=0},{x=0,y=180,z=0}) end
                    else
                        --self._passengers_base[i]:set_attach(self.object,'',self._seat_pos[i],{x=0,y=self._seats_rot[i],z=0})
                        if i == 1 then self._passengers_base[i]:set_attach(self.object,'r_seat',{x=0,y=0,z=0},{x=0,y=self._seats_rot[i],z=0}) end
                        if i == 2 then self._passengers_base[i]:set_attach(self.object,'l_seat',{x=0,y=0,z=0},{x=0,y=self._seats_rot[i],z=0}) end
                    end
                end
            end
        end
    end
end

local function children_destroy(self)
    local obj_children = self.object:get_children()
    for _, child in ipairs(obj_children) do
        child:remove()
    end
end

local function cart_destroy(self, clicker)
    children_destroy(self)
	-- Pick up cart
    local lua_ent = self.object:get_luaentity()
    local pos = self.object:get_pos()
    local obj_name = lua_ent.name
    local staticdata = lua_ent:get_staticdata(self)
    local stack = ItemStack(obj_name)
    local stack_meta = stack:get_meta()
    stack_meta:set_string("staticdata", staticdata)

    local inv = clicker:get_inventory()
    if inv then
        if inv:room_for_item("main", stack) then
            inv:add_item("main", stack)
        else
            if pos then
                minetest.add_item({x=pos.x+math.random()-0.5,y=pos.y,z=pos.z+math.random()-0.5}, stack)
            end
        end
    end

	self.object:remove()
end

function rollercoaster_cart_entity:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then
		return
	end
	local player_name = clicker:get_player_name()

	-- Player digs cart by right click
	if self.driver == player_name then
		if self.sound_handle then
			core.sound_stop(self.sound_handle)
		end
		-- Detach driver and items
		if self.old_pos then
			self.object:set_pos(self.old_pos)
		end

        rollercoaster_cart.dettach_players(self)

        if not clicker:get_player_control().aux1 then
            cart_destroy(self, clicker)
        end

		return
    else
        rollercoaster_cart.manage_attachment(clicker, self.object)
	end
end

function rollercoaster_cart_entity:on_activate(staticdata, dtime_s)
    if staticdata ~= "" and staticdata ~= nil then
	    self.sdata = core.deserialize(staticdata)
	    if type(self.sdata) ~= "table" then
		    return
	    end
        self.color = self.sdata.stored_color or "#dc1818"
        self.railtype = self.sdata.railtype
        self.old_dir = self.sdata.old_dir or self.old_dir
        self.object:set_properties(properties)
        if self.sdata.remove then self.object:remove() end
    end

    if self.color then rollercoaster_cart.paint(self, self.color) end

	self.object:set_armor_groups({immortal=1})
    seats_create(self)
end

function rollercoaster_cart_entity:get_staticdata()
	return core.serialize({
		railtype = self.railtype,
		old_dir = self.old_dir,
        stored_color = self.color,
	})
end

-- 0.5.x and later: When the driver leaves
function rollercoaster_cart_entity:on_detach_child(child)
	if child and child:get_player_name() == self.driver then
		-- Clean up eye height
		rollercoaster_cart.manage_attachment(child, nil)
		self.driver = nil
	end
end

function rollercoaster_cart_entity:on_punch(puncher, time_from_last_punch, tool_capabilities, direction)
	local pos = self.object:get_pos()
	local vel = self.object:get_velocity()
	if not self.railtype or vector.equals(vel, {x=0, y=0, z=0}) then
		local node = core.get_node(pos).name
		self.railtype = core.get_item_group(node, "connect_to_raillike")
	end

    -- deal with painting
    local itmstck=puncher:get_wielded_item()
    local item_name = ""
    if itmstck then item_name = itmstck:get_name() end
    if itmstck then
	    local _,indx = item_name:find('dye:')
	    if indx and self.driver == puncher:get_player_name() then
            --lets paint!!!!
		    local color = item_name:sub(indx+1)
		    local colstr = colors[color]
            --core.chat_send_all(color ..' '.. dump(colstr))
		    if colstr then
                self.color = colstr
                rollercoaster_cart.paint(self, colstr)
			    itmstck:set_count(itmstck:get_count()-1)
			    puncher:set_wielded_item(itmstck)
                return
		    end
            -- end painting
        end
    end

	-- Punched by non-player
	if not puncher or not puncher:is_player() then
		local cart_dir = rollercoaster_cart:get_rail_direction(pos, self.old_dir, nil, nil, self.railtype)
		if vector.equals(cart_dir, {x=0, y=0, z=0}) then
			return
		end
		self.velocity = vector.multiply(cart_dir, 2)
		self.punched = true
		return
	end
	-- Player digs cart by sneak-punch
	if puncher:get_player_control().sneak and self.driver == puncher:get_player_name() then
		if self.sound_handle then
			core.sound_stop(self.sound_handle)
		end
		-- Detach driver and items
		if self.old_pos then
			self.object:set_pos(self.old_pos)
		end

        rollercoaster_cart.dettach_players(self)
        cart_destroy(self, puncher)

		return
	end
	-- Player punches cart to alter velocity
	if puncher:get_player_name() == self.driver then
		if math.abs(vel.x + vel.z) > rollercoaster_cart.punch_speed_max then
			return
		end
	end

	local punch_dir = origin_methods:velocity_to_dir(puncher:get_look_dir())
	punch_dir.y = 0
	local cart_dir = rollercoaster_cart:get_rail_direction(pos, punch_dir, nil, nil, self.railtype)
	if vector.equals(cart_dir, {x=0, y=0, z=0}) then
		return
	end

	local punch_interval = 1
	-- Faulty tool registrations may cause the interval to be set to 0 !
	if tool_capabilities and (tool_capabilities.full_punch_interval or 0) > 0 then
		punch_interval = tool_capabilities.full_punch_interval
	end
	time_from_last_punch = math.min(time_from_last_punch or punch_interval, punch_interval)
	local f = 2 * (time_from_last_punch / punch_interval)

	self.velocity = vector.multiply(cart_dir, f)
	self.old_dir = cart_dir
	self.punched = true
end

local function rail_on_step_event(handler, obj, dtime)
	if handler then
		handler(obj, dtime)
	end
end

-- sound refresh interval = 1.0sec
local function rail_sound(self, dtime)
	if not self.sound_ttl then
		self.sound_ttl = 1.0
		return
	elseif self.sound_ttl > 0 then
		self.sound_ttl = self.sound_ttl - dtime
		return
	end
	self.sound_ttl = 1.0
	if self.sound_handle then
		local handle = self.sound_handle
		self.sound_handle = nil
		core.after(0.2, core.sound_stop, handle)
	end
	local vel = self.object:get_velocity()
	local speed = vector.length(vel)
	if speed > 0 then
		self.sound_handle = core.sound_play(
			"carts_cart_moving", {
			object = self.object,
			gain = (speed / rollercoaster_cart.speed_max) / 2,
			loop = true,
		})
	end
end

local function get_railparams(pos)
	local node = core.get_node(pos)
    if origin_methods.railparams then
        return origin_methods.railparams[node.name] or {}
    else
        return {}
    end
end

local v3_len = vector.length
local function rail_on_step(self, dtime)
	local vel = self.object:get_velocity()
	if self.punched then
		vel = vector.add(vel, self.velocity)
		self.object:set_velocity(vel)
		self.old_dir.y = 0
	elseif vector.equals(vel, {x=0, y=0, z=0}) then
		return
	end

	local pos = self.object:get_pos()
	local dir = origin_methods:velocity_to_dir(vel)
	local dir_changed = not vector.equals(dir, self.old_dir)
	local update = {}

	if self.old_pos and not self.punched and not dir_changed then
		local flo_pos = vector.round(pos)
		local flo_old = vector.round(self.old_pos)
		if vector.equals(flo_pos, flo_old) then
			-- Do not check one node multiple times
			return
		end
	end

	local ctrl, player

	-- Get player controls
	if self.driver then
		player = core.get_player_by_name(self.driver)
		if player then
			ctrl = player:get_player_control()
		end
	end

	local stop_wiggle = false
	if self.old_pos and not dir_changed then
		-- Detection for "skipping" nodes (perhaps use average dtime?)
		-- It's sophisticated enough to take the acceleration in account
		local acc = self.object:get_acceleration()
		local distance = dtime * (v3_len(vel) + 0.5 * dtime * v3_len(acc))

		local new_pos, new_dir = rollercoaster_cart:pathfinder(
			pos, self.old_pos, self.old_dir, distance, ctrl,
			self.old_switch, self.railtype
		)

		if new_pos then
			-- No rail found: set to the expected position
			pos = new_pos
			update.pos = true
			dir = new_dir
		end
	elseif self.old_pos and self.old_dir.y ~= 1 and not self.punched then
		-- Stop wiggle
		stop_wiggle = true
	end

	local railparams

	-- dir:         New moving direction of the cart
	-- switch_keys: Currently pressed L(1) or R(2) key,
	--              used to ignore the key on the next rail node
	local switch_keys
	dir, switch_keys = rollercoaster_cart:get_rail_direction(
		pos, dir, ctrl, self.old_switch, self.railtype
	)
	dir_changed = not vector.equals(dir, self.old_dir)

	local acc = 0
	if stop_wiggle or vector.equals(dir, {x=0, y=0, z=0}) then
		dir = vector.new(self.old_dir)
		vel = {x = 0, y = 0, z = 0}
		local pos_r = vector.round(pos)
		if not rollercoaster_cart:is_rail(pos_r, self.railtype)
				and self.old_pos then
			pos = self.old_pos
		elseif not stop_wiggle then
			-- End of rail: Smooth out.
			pos = pos_r
			dir_changed = false
			dir.y = 0
		else
			pos.y = math.floor(pos.y + 0.5)
		end
		update.pos = true
		update.vel = true
	else
		-- Direction change detected
		if dir_changed then
			vel = vector.multiply(dir, math.abs(vel.x + vel.z))
			update.vel = true
			if dir.y ~= self.old_dir.y then
				pos = vector.round(pos)
				update.pos = true
			end
		end
		-- Center on the rail
		if dir.z ~= 0 and math.floor(pos.x + 0.5) ~= pos.x then
			pos.x = math.floor(pos.x + 0.5)
			update.pos = true
		end
		if dir.x ~= 0 and math.floor(pos.z + 0.5) ~= pos.z then
			pos.z = math.floor(pos.z + 0.5)
			update.pos = true
		end

		-- Slow down or speed up..
		acc = dir.y * -5.0 -- -4.0

		-- Get rail for corrected position
		railparams = get_railparams(pos)

		-- no need to check for railparams == nil since we always make it exist.
		local speed_mod = railparams.acceleration
		if speed_mod and speed_mod ~= 0 then
			-- Try to make it similar to the original carts mod
			acc = acc + speed_mod
		else
			-- Handbrake or coast
			if ctrl and ctrl.down then
				acc = acc - 3
			else
				acc = acc - 0.4
			end
		end
	end

	-- Limit cart speed
	local vel_len = vector.length(vel)
	if vel_len > rollercoaster_cart.speed_max then
		vel = vector.multiply(vel, rollercoaster_cart.speed_max / vel_len)
		update.vel = true
	end
	if vel_len >= rollercoaster_cart.speed_max and acc > 0 then
		acc = 0
	end

	self.object:set_acceleration(vector.multiply(dir, acc))

	self.old_pos = vector.round(pos)
	self.old_dir = vector.new(dir)
	self.old_switch = switch_keys

	if self.punched then
		-- Collect dropped items
		for _, obj_ in pairs(core.get_objects_inside_radius(pos, 1)) do
			local ent = obj_:get_luaentity()
			-- Careful here: physical_state and disable_physics are item-internal APIs
			if ent and ent.name == "__builtin:item" and ent.physical_state then
				ent:disable_physics()
				obj_:set_attach(self.object, "", {x=0, y=0, z=0}, {x=0, y=0, z=0})
				self.attached_items[#self.attached_items + 1] = obj_
			end
		end
		self.punched = false
		update.vel = true
	end

	railparams = railparams or get_railparams(pos)

	if not (update.vel or update.pos) then
		rail_on_step_event(railparams.on_step, self, dtime)
		return
	end

	local yaw = 0
	if dir.x < 0 then
		yaw = 0.5
	elseif dir.x > 0 then
		yaw = 1.5
	elseif dir.z < 0 then
		yaw = 1
	end
	self.object:set_yaw(yaw * math.pi)

	local anim = {x=0, y=0} --neutro
	if dir.y == -1 then
		anim = {x=1, y=1} --descendo
	elseif dir.y == 1 then
		anim = {x=2, y=2} --subindo
	end
	self.object:set_animation(anim, 1, 0)

    if not self.last_dir_y then self.last_dir_y = 0 end
    if self._seat_pos and dir.y ~= self.last_dir_y then
        self.last_dir_y = dir.y
        local max_seats = table.getn(self._seat_pos)
        for i=1, max_seats do
            if self._passengers_base[i] then
                local children = self._passengers_base[i]:get_children()
                local children_count = table.getn(children)
                --core.chat_send_all("childs "..dump(children_count))
                if children_count > 0 then
                    for j=1, children_count do
                        rollercoaster_cart.set_eye_pos(children[j], dir)
                    end
                end
            end
        end
    end
    self.last_dir_y = dir.y

	if update.vel then
		self.object:set_velocity(vel)
	end
	if update.pos then
		if dir_changed then
			self.object:set_pos(pos)
		else
			self.object:move_to(pos)
		end
	end

	-- call event handler
	rail_on_step_event(railparams.on_step, self, dtime)
end

function rollercoaster_cart_entity:on_step(dtime)
	rail_on_step(self, dtime)
	rail_sound(self, dtime)
end

core.register_entity("rollercoaster_cart:cart", rollercoaster_cart_entity)

local function put_cart(thing, itemstack)
    local stack_meta = itemstack:get_meta()
    local staticdata = stack_meta:get_string("staticdata")
    local dir = vector.new(0, 0, -1)
	local obj = core.add_entity(thing, "rollercoaster_cart:cart", staticdata)
    local node = core.get_node(thing).name
    local railtype = core.get_item_group(node, "connect_to_raillike")
    local cart_dir = rollercoaster_cart:get_rail_direction(thing, dir, nil, nil, railtype)
    obj:set_yaw(vector.dir_to_rotation(cart_dir).y)
    return obj
end

core.register_tool("rollercoaster_cart:cart", {
	description = S("Rollercoaster Cart") .. "\n" .. S("(Sneak+Click to pick up)"),
	inventory_image = "rollercoaster_cart_ico.png",
    stack_max = 1,
	on_place = function(itemstack, placer, pointed_thing)
		local under = pointed_thing.under
		local node = core.get_node(under)
		local udef = core.registered_nodes[node.name]
		if udef and udef.on_rightclick and
				not (placer and placer:is_player() and
				placer:get_player_control().sneak) then
			return udef.on_rightclick(under, node, placer, itemstack,
				pointed_thing) or itemstack
		end

		if pointed_thing.type ~= "node" then
			return
		end

        --local stack_meta = itemstack:get_meta()
        --local staticdata = stack_meta:get_string("staticdata")

        --placer:get_look_horizontal()
		if rollercoaster_cart:is_rail(pointed_thing.under) then
            put_cart(pointed_thing.under, itemstack)
		elseif rollercoaster_cart:is_rail(pointed_thing.above) then
            put_cart(pointed_thing.above, itemstack)
		else
			return
		end

		core.sound_play({name = "default_place_node_metal", gain = 0.5},
			{pos = pointed_thing.above}, true)

		local player_name = placer and placer:get_player_name() or ""
		--if not core.is_creative_enabled(player_name) then
			itemstack:take_item()
		--end
		return itemstack
	end,
})

core.register_craft({
	output = "rollercoaster_cart:cart",
	recipe = {
        {"", "", "default:steel_ingot"},
		{"default:steel_ingot", "", "default:steel_ingot"},
		{"default:steel_ingot", "default:steel_ingot", "default:steel_ingot"},
	},
})


