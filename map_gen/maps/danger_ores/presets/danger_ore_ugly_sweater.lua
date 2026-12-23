local DOC = require 'map_gen.maps.danger_ores.configuration'
local Layouts = require 'map_gen.maps.danger_ores.modules.layouts'
local Scenario = require 'map_gen.maps.danger_ores.scenario'
local ScenarioInfo = require 'features.gui.info'

ScenarioInfo.set_map_name('Danger Ores - Ugly Sweater')
ScenarioInfo.add_map_extra_info([[
  The map is an ugly Christmas sweater, knitted in [item=iron-ore] [item=copper-ore] [item=coal]:
  bands of reindeer, trees, snowmen, presents and the odd biter in a Santa hat, with a patterned
  trim between them. Spawn is in the middle of a big bauble of iron and copper.
  Coal is pure; iron and copper have the other resources mixed in at a lower ratio.
  Every seed knits a different sweater.
]])

DOC.scenario_name = 'danger-ore-ugly-sweater'
Layouts.apply(DOC.map_config, require 'map_gen.maps.danger_ores.layouts.ugly_sweater')

DOC.map_config.tree_names = {'tree-01'} -- spruces

return Scenario.register(DOC)
