-- Pure-Lua layout for the Danger Ores "Ugly Sweater" map: a Christmas sweater knitted in ore.
-- ZERO Factorio dependencies. Randomness comes from the injected `random(n) -> [1, n]`, drawn
-- once for a seed; everything after that is computed per tile, so nothing needs to be stored.
--
-- The map is a grid of V-shaped stitches, each all one yarn (ore). Bands run across it, each
-- with one yarn behind, a pair of motifs (a reindeer, tree, snowman...) repeating along it and
-- a patterned trim under them. The yarns take turns as the one behind, so no two neighbouring
-- bands share it, and all of them are in every band. Spawn is in the middle of a big bauble, in
-- the yarns that aren't behind its band.
local Motifs = require 'map_gen.maps.danger_ores.modules.sweater_motifs'

local floor = math.floor
local abs = math.abs

local Public = {}

--- Default settings; `Public.new` fills any the caller leaves out from these. The caller gives
--- `yarns`, the names of the ores (three or more).
Public.defaults = {
    -- spawn_yarn: the yarn behind spawn's band; coal if it is one of the yarns, else the last
    stitch_width = 15, -- tiles
    stitch_height = 13.5,
    stitch_dip = 3, -- how much lower a stitch's middle is than its sides
    motif_size = 15, -- stitches, across and down
    motif_gap = 4, -- stitches between the motifs along a band
    padding = 2 -- rows of stitches above and below the motifs
}

local function sorted_names(t)
    local names = {}
    for name in pairs(t) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

local function shuffle(names, random)
    for i = #names, 2, -1 do
        local j = random(i)
        names[i], names[j] = names[j], names[i]
    end
    return names
end

-- Rows of characters as rows of 1 (yarn), 2 (accent) and 0 (what's behind).
local function parse(rows)
    local grid = {width = #rows[1], height = #rows}
    for i, row in ipairs(rows) do
        local cells = {}
        for j = 1, #row do
            local c = row:sub(j, j)
            cells[j] = c == '#' and 1 or c == 'o' and 2 or 0
        end
        grid[i] = cells
    end
    return grid
end

local function parse_all(patterns)
    local grids = {}
    for name, rows in pairs(patterns) do
        grids[name] = parse(rows)
    end
    return grids
end

--- Builds a layout: `ore_at(x, y)` says which yarn the tile at (x, y) gets.
function Public.new(options)
    local settings = {}
    for key, value in pairs(Public.defaults) do
        settings[key] = value
    end
    for key, value in pairs(options) do
        settings[key] = value
    end

    local yarns = settings.yarns
    local count = yarns and #yarns or 0
    if count < 3 then
        error('Ugly Sweater: needs three yarns or more, got ' .. count)
    end
    local spawn_index
    for i, yarn in ipairs(yarns) do
        if yarn == (settings.spawn_yarn or 'coal') then
            spawn_index = i
        end
    end
    if not spawn_index then
        if settings.spawn_yarn then
            error('Ugly Sweater: ' .. settings.spawn_yarn .. ' is not one of the yarns')
        end
        spawn_index = count
    end
    local spawn_yarn = yarns[spawn_index]
    settings.spawn_yarn = spawn_yarn

    local random = settings.random
    local motif_names = shuffle(sorted_names(Motifs.motifs), random)
    local trim_names = shuffle(sorted_names(Motifs.trims), random)
    local motifs = parse_all(Motifs.motifs)
    local trims = parse_all(Motifs.trims)
    local step = random(2) == 1 and 1 or -1 -- which way the yarns take turns, going down

    -- For each yarn behind, the others in order.
    local others_of = {}
    for i = 1, count do
        local others = {}
        for k = 1, count - 1 do
            others[k] = yarns[(i - 1 + k) % count + 1]
        end
        others_of[i] = others
    end

    local width, height, dip = settings.stitch_width, settings.stitch_height, settings.stitch_dip
    local half_width = width / 2
    local size, padding = settings.motif_size, settings.padding
    local repeat_columns = size + settings.motif_gap
    local motif_rows = size + 2 * padding
    local trim_rows = trims[trim_names[1]].height
    local band_rows = motif_rows + trim_rows
    -- spawn is in the middle of a motif's place, which its bauble takes, padding and all
    local bauble = parse(Motifs.spawn)
    local bauble_left = (bauble.width - size) / 2
    local x_offset = size * width / 2
    local y_offset = (padding + size / 2) * height
    local half_motifs = floor(#motif_names / 2)

    local function pick(cell, behind, main, accent)
        if cell == 1 then
            return main
        elseif cell == 2 then
            return accent
        end
        return behind
    end

    local function ore_at(x, y)
        x = x + x_offset
        local column = floor(x / width)
        local side = abs(x - column * width - half_width) / half_width
        local row = floor((y + y_offset + dip * (side - 0.5)) / height)

        local band = floor(row / band_rows)
        row = row - band * band_rows
        local index = (spawn_index - 1 + band * step) % count + 1
        local behind = yarns[index]
        local others = others_of[index]
        local n = count - 1

        if row >= motif_rows then
            local trim = trims[trim_names[band % #trim_names + 1]]
            local cell = trim[row - motif_rows + 1][column % trim.width + 1]
            return pick(cell, behind, others[band % n + 1], others[(band + 1) % n + 1])
        end

        if band == 0 and column >= -bauble_left and column < size + bauble_left then
            return pick(bauble[row + 1][column + bauble_left + 1], behind, others[1], others[2])
        end

        row = row - padding
        if row < 0 or row >= size then
            return behind
        end
        -- every other band is shifted by half a repeat, like bricks
        if band % 2 == 1 then
            column = column + floor(repeat_columns / 2)
        end
        local place = floor(column / repeat_columns)
        column = column - place * repeat_columns
        if column >= size then
            return behind
        end
        -- two motifs take turns, and each faces the other way every second time
        local name = motif_names[(band + place % 2 * half_motifs) % #motif_names + 1]
        if place % 4 >= 2 then
            column = size - 1 - column
        end
        local cell = motifs[name][row + 1][column + 1]
        return pick(cell, behind, others[place % n + 1], others[(place + 1) % n + 1])
    end

    return {ore_at = ore_at, settings = settings}
end

return Public
