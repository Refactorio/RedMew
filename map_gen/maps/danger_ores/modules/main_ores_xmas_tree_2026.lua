-- Christmas Tree 2026: a decorated tree in ore on a night sky of water (see
-- xmas_tree_layout.lua), which says what each tile gets. `config.main_ores_xmas_tree` overrides
-- the layout's defaults: which ore is the needles, the shade and the trim, sizes...
local b = require 'map_gen.shared.builders'
local Layout = require 'map_gen.maps.danger_ores.modules.xmas_tree_layout'

return function(config)
    local main_ores = config.main_ores
    local overrides = config.main_ores_xmas_tree or {}

    return function(tile_builder, ore_builder, spawn_shape, water_shape, random_gen)
        local shapes = {}
        for _, ore_data in ipairs(main_ores) do
            local land = tile_builder(ore_data.tiles)
            local ratios = ore_data.ratios
            local weighted = b.prepare_weighted_array(ratios)
            local ore = ore_builder(ore_data.name, ore_data.start, ratios, weighted)
            shapes[ore_data.name] = b.apply_entity(land, ore)
        end

        local options = {random = random_gen}
        for key, value in pairs(overrides) do
            options[key] = value
        end
        local layout = Layout.new(options)
        for _, role in ipairs {'needles', 'shade', 'trim'} do
            local name = layout.settings[role]
            if not shapes[name] then
                error('Christmas Tree 2026: ' .. name .. ' is not one of the main ores')
            end
        end

        local at = layout.at
        local function tree(x, y, world)
            local ore, tile = at(x, y)
            if ore then
                return shapes[ore](x, y, world)
            end
            return tile
        end

        return b.any {spawn_shape, water_shape, tree}
    end
end
