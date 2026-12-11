-- carts/init.lua

-- Load support for MT game translation.
local S = minetest.get_translator("rollercoaster_cart")

rollercoaster_cart = {}
rollercoaster_cart.modpath = minetest.get_modpath("rollercoaster_cart")

-- Maximal speed of the cart in m/s (min = -1)
rollercoaster_cart.speed_max = 10
-- Set to -1 to disable punching the cart from inside (min = -1)
rollercoaster_cart.punch_speed_max = 6
-- Maximal distance for the path correction (for dtime peaks)
rollercoaster_cart.path_distance_max = 3

dofile(rollercoaster_cart.modpath.."/functions.lua")
dofile(rollercoaster_cart.modpath.."/attach_management.lua")
dofile(rollercoaster_cart.modpath.."/rollercoaster_cart_entity.lua")


