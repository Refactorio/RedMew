-- In-game tests for the Christmas Tree 2026 layout: which ore or tile each tile gets.
local Declare = require 'utils.test.declare'
local Assert = require 'utils.test.assert'
local Layout = require 'map_gen.maps.danger_ores.modules.xmas_tree_layout'

local floor = math.floor

local function new_layout(seed)
    return Layout.new {random = game.create_random_generator(1000 + seed)}
end

Declare.module({'map_gen', 'xmas_tree_layout'}, function()
    Declare.test('there is iron and copper to mine right outside spawn, all round', function()
        -- Arrange: spawn's ore-free circle is 64 tiles across the radius
        local layout = new_layout(1)

        for eighth = 0, 7 do
            -- Act
            local counts, total = {}, 0
            for k = 0, 44 do
                local a = (eighth + k / 45) / 8 * 2 * math.pi
                for r = 66, 90, 4 do
                    local ore = layout.at(floor(r * math.cos(a)), floor(r * math.sin(a))) or 'none'
                    counts[ore] = (counts[ore] or 0) + 1
                    total = total + 1
                end
            end

            -- Assert
            local iron, copper = counts['iron-ore'] or 0, counts['copper-ore'] or 0
            local text = ('eighth %d: %d iron, %d copper of %d'):format(eighth, iron, copper, total)
            Assert.equal(total, iron + copper, text)
            Assert.is_true(math.min(iron, copper) > total * 0.15, text)
        end
    end)

    Declare.test('the way down the middle of the tree is land, wide enough to build on', function()
        for seed = 1, 4 do
            local layout = new_layout(seed)
            for y = 0, 6000, 5 do
                -- Act: 19 tiles across the middle, spread wider as the tree and its ponds grow
                local land = 0
                local step = math.max(5, y * 0.02)
                for k = -9, 9 do
                    if layout.at(floor(k * step), y) then
                        land = land + 1
                    end
                end

                -- Assert
                Assert.is_true(land >= 10, ('seed %d, y %d: %d of 19 tiles are land'):format(seed, y, land))
            end
        end
    end)

    Declare.test('no ore runs short on any part of the tree', function()
        for seed = 1, 4 do
            local layout = new_layout(seed)
            for _, rows in ipairs {{-192, 192}, {192, 1200}, {1200, 6000}} do
                -- Act
                local counts, total = {}, 0
                local step = (rows[2] - rows[1]) / 80
                for y = rows[1], rows[2], step do
                    for x = -rows[2], rows[2], step do
                        local ore = layout.at(floor(x), floor(y))
                        if ore then
                            counts[ore] = (counts[ore] or 0) + 1
                            total = total + 1
                        end
                    end
                end

                -- Assert
                for _, ore in ipairs {'iron-ore', 'copper-ore', 'coal'} do
                    local share = (counts[ore] or 0) / total
                    Assert.is_true(share > 0.15 and share < 0.6, ('seed %d, from %d: %s %.2f'):format(seed, rows[1], ore, share))
                end
            end
        end
    end)

    Declare.test('the same seed decorates the same tree, another seed another', function()
        -- Arrange
        local a, same, other = new_layout(1), new_layout(1), new_layout(2)
        local differs = 0

        -- Act
        for x = -1500, 1500, 37 do
            for y = -500, 2500, 37 do
                local ore, tile = a.at(x, y)
                local same_ore, same_tile = same.at(x, y)
                local other_ore, other_tile = other.at(x, y)
                Assert.equal(ore or tile, same_ore or same_tile)
                if (ore or tile) ~= (other_ore or other_tile) then
                    differs = differs + 1
                end
            end
        end

        -- Assert
        Assert.is_true(differs > 100, differs .. ' tiles differ')
    end)

    Declare.test('the snowflakes and the moon keep clear of the tree', function()
        for seed = 1, 4 do
            local layout = new_layout(seed)
            local snow = layout.settings.snow
            for y = -300, 3000, 25 do
                -- Act: going out from the middle, snow has water before it, never ore
                local last
                for x = 0, 3000, 5 do
                    local ore, tile = layout.at(x, y)
                    local here = ore or tile

                    -- Assert
                    if here == snow and last ~= snow then
                        Assert.is_true(last == layout.settings.sky or last == layout.settings.glow, ('seed %d at %d, %d: %s'):format(seed, x, y, tostring(last)))
                    end
                    last = here
                end
            end
        end
    end)
end)
