-- In-game tests for the Ugly Sweater layout: which yarn (ore) each tile gets.
local Declare = require 'utils.test.declare'
local Assert = require 'utils.test.assert'
local Layout = require 'map_gen.maps.danger_ores.modules.sweater_layout'
local Motifs = require 'map_gen.maps.danger_ores.modules.sweater_motifs'

local floor = math.floor
local YARNS = {'copper-ore', 'coal', 'iron-ore'}

local function new_layout(seed, yarns)
    return Layout.new {yarns = yarns or YARNS, random = game.create_random_generator(1000 + seed)}
end

Declare.module({'map_gen', 'sweater_layout'}, function()
    Declare.test('every motif and trim fits the grid', function()
        for name, rows in pairs(Motifs.motifs) do
            Assert.equal(Layout.defaults.motif_size, #rows, name .. ' rows')
            for i, row in ipairs(rows) do
                Assert.equal(Layout.defaults.motif_size, #row, name .. ' row ' .. i)
            end
        end
        local bauble_rows = Layout.defaults.motif_size + 2 * Layout.defaults.padding
        Assert.equal(bauble_rows, #Motifs.spawn, 'bauble rows')
        for i, row in ipairs(Motifs.spawn) do
            Assert.equal(#Motifs.spawn[1], #row, 'bauble row ' .. i)
        end
        for name, rows in pairs(Motifs.trims) do
            Assert.equal(6, #rows, name .. ' rows')
            for i, row in ipairs(rows) do
                Assert.equal(#rows[1], #row, name .. ' row ' .. i)
            end
        end
    end)

    Declare.test('there is iron and copper to mine right outside spawn, all round', function()
        for seed = 1, 5 do
            -- Arrange: spawn's ore-free circle is 64 tiles across the radius
            local layout = new_layout(seed)

            for eighth = 0, 7 do
                -- Act
                local counts, total = {}, 0
                for k = 0, 44 do
                    local a = (eighth + k / 45) / 8 * 2 * math.pi
                    for r = 66, 90, 4 do
                        local ore = layout.ore_at(floor(r * math.cos(a)), floor(r * math.sin(a)))
                        counts[ore] = (counts[ore] or 0) + 1
                        total = total + 1
                    end
                end

                -- Assert
                local iron, copper = counts['iron-ore'] or 0, counts['copper-ore'] or 0
                local text = ('seed %d, eighth %d: %d iron, %d copper of %d'):format(seed, eighth, iron, copper, total)
                Assert.equal(total, iron + copper, text)
                Assert.is_true(math.min(iron, copper) > total * 0.15, text)
            end
        end
    end)

    Declare.test('no ore runs short, near or far, on any seed', function()
        for seed = 1, 8 do
            local layout = new_layout(seed)
            for _, reach in ipairs {700, 5000} do
                -- Act
                local counts, total = {}, 0
                for x = -reach, reach, reach / 100 do
                    for y = -reach, reach, reach / 100 do
                        local ore = layout.ore_at(floor(x), floor(y))
                        counts[ore] = (counts[ore] or 0) + 1
                        total = total + 1
                    end
                end

                -- Assert
                for _, ore in ipairs(YARNS) do
                    local share = (counts[ore] or 0) / total
                    Assert.is_true(share > 0.22 and share < 0.48, ('seed %d, %d tiles: %s %.2f'):format(seed, reach, ore, share))
                end
            end
        end
    end)

    Declare.test('the same seed knits the same sweater, another seed another', function()
        -- Arrange
        local a, same, other = new_layout(1), new_layout(1), new_layout(2)
        local differs = 0

        -- Act
        for x = -1500, 1500, 31 do
            for y = -1500, 1500, 31 do
                local ore = a.ore_at(x, y)
                Assert.equal(ore, same.ore_at(x, y))
                if ore ~= other.ore_at(x, y) then
                    differs = differs + 1
                end
            end
        end

        -- Assert
        Assert.is_true(differs > 500, differs .. ' tiles differ')
    end)

    Declare.test('without coal the last yarn is behind spawn, and four yarns all get used', function()
        -- Arrange
        local yarns = {'ore-a', 'ore-b', 'ore-c', 'ore-d'}
        local layout = new_layout(3, yarns)
        local seen = {}

        -- Act
        for x = -2000, 2000, 41 do
            for y = -2000, 2000, 41 do
                seen[layout.ore_at(x, y)] = true
            end
        end

        -- Assert
        Assert.equal('ore-d', layout.settings.spawn_yarn)
        for _, yarn in ipairs(yarns) do
            Assert.is_true(seen[yarn], yarn)
        end
    end)

    Declare.test('two yarns are refused', function()
        local ok = pcall(new_layout, 1, {'coal', 'iron-ore'})
        Assert.is_true(not ok, 'a sweater of two yarns was knitted')
    end)
end)
