local DOC = require 'map_gen.maps.danger_ores.configuration'
local Config = require 'config'
local Factory = require 'map_gen.maps.danger_ores.config.main_ores_factory'
local Scenario = require 'map_gen.maps.danger_ores.scenario'
local ScenarioInfo = require 'features.gui.info'

ScenarioInfo.set_map_name('Danger Ores - Christmas Tree 2026')
ScenarioInfo.add_map_extra_info([[
  The map is a decorated Christmas tree on a winter night, and spawn is in the star on top.
  The tree grows down forever, tier under tier, each bigger than the last: boughs of
  [item=iron-ore], garlands, frost and baubles of [item=copper-ore], and shadows of [item=coal].
  Coal is pure; iron and copper have the other resources mixed in at a lower ratio.
  The sky is water, and can't be filled in. The glint on a bauble is a pond.
]])

Config.day_night.enabled = true
Config.day_night.use_fixed_brightness = true
Config.day_night.fixed_brightness = 0.70

local SNOW = 'lab-white'

DOC.scenario_name = 'danger-ore-xmas-tree-2026'
DOC.map_config.main_ores_builder = require 'map_gen.maps.danger_ores.modules.main_ores_xmas_tree_2026'
DOC.map_config.main_ores = Factory.default():change_mix({{'coal', 1}}, 'coal')
DOC.map_config.main_ores_xmas_tree = {snow = SNOW}
DOC.map_config.main_ores_rotate = nil
DOC.map_config.water = nil
DOC.map_config.tree_names = {'tree-01'} -- spruces
-- No trees or biters on the snowflakes and the moon, which are out of reach.
DOC.map_config.post_map_func = function(map)
    return function(x, y, world)
        local tile = map(x, y, world)
        if type(tile) == 'table' and tile.tile == SNOW then
            return SNOW
        end
        return tile
    end
end
DOC.game.always_day = false
DOC.game.on_init = function()
    game.forces.player.technologies['landfill'].enabled = false
end
DOC.terraforming = {
    enabled = true,
    start_size = 12 * 32,
    min_pollution = 450,
    max_pollution = 24000,
    pollution_increment = 9
}

return Scenario.register(DOC)
