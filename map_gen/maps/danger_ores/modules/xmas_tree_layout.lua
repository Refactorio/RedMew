-- Pure-Lua layout for the Danger Ores "Christmas Tree 2026" map: a decorated tree on a winter
-- night, drawn in ore. ZERO Factorio dependencies. Randomness comes from the injected
-- `random(n) -> [1, n]`, drawn once for a seed; the rest is a hash of (place, seed).
--
-- Spawn is in the star on top. Under it the tree grows down forever, in tiers of boughs that each
-- hang over the next, every tier `growth` times the size of the one above: tier k is drawn in its
-- own units, u = x / its size and v = y / its size, so the tree looks as rich far down as it does
-- at the top. On a tier hang a garland with lights and patterned baubles; the glint on a bauble
-- is a pond. Round the tree is the night sky, all water: snowflakes, and a moon with Santa's
-- sleigh flying past it.
local Shapes = require 'map_gen.maps.danger_ores.modules.art_shapes'

local floor = math.floor
local abs = math.abs
local sqrt = math.sqrt
local cos = math.cos
local sin = math.sin
local log = math.log
local max = math.max
local pi = math.pi
local atan2 = math.atan2 or math.atan -- Lua 5.2 (Factorio) has atan2; later Luas take atan(y, x)

local Public = {}

--- Default settings; `Public.new` fills any the caller leaves out from these. Lengths are in
--- tiles, or in a tier's size where it says so.
Public.defaults = {
    needles = 'iron-ore', -- the boughs
    shade = 'coal', -- shadows, creases and outlines
    trim = 'copper-ore', -- garlands, and most of the baubles
    -- the star: its two inks by turns all round
    star = 235,
    star_inner = 118,
    star_outline = 22,
    -- the tiers
    first_tier = 560,
    growth = 1.5,
    slope = 0.66, -- half a tier's width at its bottom, in its size
    boughs = 7, -- round lobes along a tier's bottom
    -- the sky
    flake_cell = 420,
    moon = {x = 760, y = -560, radius = 300},
    sky = 'deepwater',
    glow = 'water',
    snow = 'lab-white' -- the base game has no snow; out here nobody walks on it
}

local PATTERNS = {'stripes', 'zigzag', 'swirl', 'star', 'dots', 'bands'}

-- Santa's sleigh and two reindeer, flying left; for art_shapes, about 40 units long.
local SLEIGH = {
    {'poly', {6, -1}, {19, -1}, {20, -7}, {17, -7}, {15, -4}, {9, -4}, {7, -3}},
    {'poly', {6, -1}, {19, -1}, {17, 3}, {8, 3}},
    {'line', 0.9, {4, 3}, {5, 5}, {18, 5}, {20, 3.5}},
    {'line', 0.8, {9, 3}, {9, 5}},
    {'line', 0.8, {16, 3}, {16, 5}},
    {'disc', 2.6, 11, -4.5}, -- Santa
    {'disc', 1.6, 10.5, -8},
    {'poly', {9, -8.8}, {12.2, -8.8}, {13.8, -11.5}},
    {'disc', 0.7, 14, -11.3},
    {'disc', 3, 16, -6}, -- the sack
    {'line', 0.5, {7, -2}, {-18, -4}},
    -- reindeer
    {'line', 3, {-1, -2}, {-6, -2.6}},
    {'line', 1.6, {-6, -3}, {-8, -6}, {-10, -5.6}},
    {'line', 0.8, {-0.6, -1}, {2, 2}, {4, 2.4}},
    {'line', 0.8, {-6, -1.6}, {-9, 0.6}, {-11, -0.4}},
    {'line', 0.6, {-7.6, -6.4}, {-6.4, -9.4}},
    {'line', 0.6, {-7, -8}, {-5, -8.6}},
    {'line', 3, {-13, -3.4}, {-18, -4}},
    {'line', 1.6, {-18, -4.4}, {-20, -7.4}, {-22, -7}},
    {'line', 0.8, {-12.6, -2.4}, {-10, 0.4}, {-8, 0.8}},
    {'line', 0.8, {-18, -3}, {-21, -0.8}, {-23, -1.8}},
    {'line', 0.6, {-19.6, -7.8}, {-18.4, -10.8}},
    {'line', 0.6, {-19, -9.4}, {-17, -10}}
}

--- Builds a layout: `at(x, y)` returns what the tile at (x, y) gets: an ore's name, or nil and a
--- tile's name where there is no ore (sky, snowflakes, moon, ponds).
function Public.new(options)
    local settings = {}
    for key, value in pairs(Public.defaults) do
        settings[key] = value
    end
    for key, value in pairs(options) do
        settings[key] = value
    end

    local needles, shade, trim = settings.needles, settings.shade, settings.trim
    local seed = settings.random(Shapes.PRIME - 1)
    local first, growth, slope, boughs = settings.first_tier, settings.growth, settings.slope, settings.boughs
    local log_growth = log(growth)

    -- Tiers ---------------------------------------------------------------------------------

    local function side(v) -- half a tier's width at v; it flares out towards the bottom
        return slope * (0.2 * v + 0.8 * v * v)
    end

    local function bottom(u) -- where a tier ends at u: round boughs, hanging lower at the sides
        local t = u / slope
        local lobe = (t * boughs / 2 + 0.5) % 1 * 2 - 1
        return 0.93 + 0.1 * t * t + 0.075 * sqrt(max(0, 1 - lobe * lobe))
    end

    local function garland(u) -- the height of the garland at u, sagging between three hooks
        local t = (u / 0.4 + 0.5) % 1 * 2 - 1
        return 0.7 + 0.055 * (1 - t * t) + 0.1 * u * u
    end

    local tiers = {}
    local function get_tier(k)
        local tier = tiers[k]
        if tier then
            return tier
        end
        local next01 = Shapes.hash_stream(seed, k, 1)
        tier = {size = first * growth ^ k, baubles = {}}
        -- One bauble hangs in each of four or five places, high and low by turns.
        local count = 4 + k % 2
        for i = 1, count do
            local u = ((i - 0.5) / count * 2 - 1) * 0.46 + (next01() - 0.5) * 0.04
            local high = (i + k) % 2 == 0
            local v = (high and 0.82 or 0.87) + (next01() - 0.5) * 0.03
            local radius = 0.068 + 0.016 * next01()
            if abs(u) + radius < side(v) - 0.02 then
                tier.baubles[#tier.baubles + 1] = {
                    u = u, v = v, radius = radius,
                    pattern = PATTERNS[floor(next01() * #PATTERNS) + 1],
                    tilt = (next01() - 0.5) * 0.8
                }
            end
        end
        tiers[k] = tier
        return tier
    end

    local function bauble_ink(bauble, du, dv)
        local r = sqrt(du * du + dv * dv) / bauble.radius
        if r > 0.86 then
            return shade
        end
        if (du / bauble.radius + 0.36) ^ 2 + (dv / bauble.radius + 0.4) ^ 2 < 0.03 then
            return nil, settings.glow
        end
        local c, s = cos(bauble.tilt), sin(bauble.tilt)
        local a, b = (du * c + dv * s) / bauble.radius, (dv * c - du * s) / bauble.radius
        local pattern = bauble.pattern
        local alt
        if pattern == 'stripes' then
            alt = floor(a * 2.4 + 0.5) % 2 == 1
        elseif pattern == 'zigzag' then
            alt = floor((b + abs((a * 1.6) % 1 - 0.5) * 0.7) * 2.2) % 2 == 1
        elseif pattern == 'swirl' then
            alt = floor((atan2(b, a) / (2 * pi) + r * 0.35) * 6) % 2 == 1
        elseif pattern == 'star' then
            local f = abs((atan2(b, a) / (2 * pi) * 5) % 1 - 0.5) * 2
            alt = r < 0.32 + 0.42 * f
        elseif pattern == 'dots' then
            local p, q = (a * 1.8) % 1 - 0.5, (b * 1.8) % 1 - 0.5
            alt = p * p + q * q < 0.09
        else
            alt = abs(b) < 0.3
        end
        return alt and needles or trim
    end

    -- What tier k puts at (x, y): false when it isn't there.
    local function tier_at(k, x, y)
        local tier = get_tier(k)
        local u, v = x / tier.size, y / tier.size
        for _, bauble in ipairs(tier.baubles) do
            local du, dv = u - bauble.u, v - bauble.v
            local r = bauble.radius
            if du * du + dv * dv < r * r then
                return true, bauble_ink(bauble, du, dv)
            elseif abs(du) < 0.02 and dv < 0 and dv > -r - 0.028 then
                return true, shade -- its cap
            end
        end
        local edge = bottom(u)
        local width = side(v)
        if v > edge or abs(u) > width then
            -- the shadow it casts on the tier under it
            if v > 0.5 and v < edge + 0.045 and abs(u) < width then
                return 'shadow'
            end
            return false
        end
        -- the garland and its lights
        local d = v - garland(u)
        local light = (u / 0.1 + 0.5) % 1 - 0.5
        local dl = (light * 0.1) ^ 2 + d * d
        if dl < 0.02 ^ 2 then
            return true, needles
        elseif dl < 0.038 ^ 2 or abs(d) < 0.022 then
            return true, trim
        end
        -- creases between the boughs, wider towards the bottom
        local lane = u / side(max(v, 0.3)) * slope
        local t = lane / slope
        local crease = abs((t * boughs / 2 + 0.5 + 0.5) % 1 - 0.5) * 2 / boughs * width * 2
        if v > 0.77 and crease < 0.05 * (v - 0.77) / 0.2 then
            return true, shade
        end
        -- a frosted edge
        if v > edge - 0.075 then
            return true, trim
        end
        return true, needles
    end

    local function tree_at(x, y)
        if y < first * 0.1 then
            return false
        end
        local k = max(0, floor(log(y / (first * 1.12)) / log_growth))
        local shadow = false
        for i = k, k + 2 do
            local hit, ore, tile = tier_at(i, x, y)
            if hit == true then
                if shadow and ore then
                    return true, shade
                end
                return true, ore, tile
            end
            shadow = shadow or hit == 'shadow'
        end
        return false
    end

    -- The star ------------------------------------------------------------------------------

    local star, star_inner, star_outline = settings.star, settings.star_inner, settings.star_outline
    -- How far out the star's edge is, going at `a` turns from straight up; and the facet there.
    local tip = pi / 5
    local ex, ey = star_inner * cos(tip) - star, star_inner * sin(tip)
    local edge_length = sqrt(ex * ex + ey * ey)
    local function star_at(x, y)
        local r = sqrt(x * x + y * y)
        if r > star + star_outline * 3 then
            return false
        end
        local a = (atan2(x, -y) / (2 * pi)) % 1 * 10
        local facet = floor(a)
        local f = a - facet
        if facet % 2 == 1 then
            f = 1 - f
        end
        local px, py = r * cos(f * tip), r * sin(f * tip)
        -- signed distance to the line from the tip to the inner corner, negative inside
        local d = (py * -ex + (px - star) * ey) / edge_length
        if d < 0 then
            return true, facet % 2 == 0 and trim or needles
        elseif d < star_outline and px < star + star_outline then
            return true, shade
        end
        return false
    end

    -- The sky -------------------------------------------------------------------------------

    local moon = settings.moon
    local sleigh = Shapes.make_figure(SLEIGH, 'sleigh', 1, moon.x + 15, moon.y + 30, 11.5, 0.12, 1)

    local function flake(x, y, radius, style)
        local r = sqrt(x * x + y * y)
        if r > radius then
            return false
        end
        local a = atan2(y, x) % (pi / 3)
        if a > pi / 6 then
            a = pi / 3 - a
        end
        local p, q = r * cos(a) / radius, r * sin(a) / radius
        if q < 0.055 then
            return true
        end
        -- branches at 60 degrees off each arm
        local w = 0.05
        for i = 1, 2 do
            local at = (i == 1 and 0.36 or 0.64) + style * 0.06
            local along = (p - at) * 0.5 + q * 0.866
            local off = abs((p - at) * 0.866 - q * 0.5)
            if off < w and along > 0 and along < (i == 1 and 0.34 or 0.26) then
                return true
            end
        end
        return style > 0.5 and abs(p * 0.866 + q * 0.5 - 0.22) < 0.045
    end

    -- half the tree's greatest width near y
    local function tree_reach(y)
        return y < 0 and 0 or y * 0.9 + 60
    end

    local cell = settings.flake_cell
    local function sky_at(x, y)
        local mx, my = x - moon.x, y - moon.y
        local md2 = mx * mx + my * my
        if Shapes.covers(sleigh, x, y) then
            return md2 < moon.radius ^ 2 and settings.sky or settings.snow
        end
        if md2 < moon.radius ^ 2 then
            return settings.snow
        elseif md2 < (moon.radius + 50) ^ 2 then
            return settings.glow
        end
        local i, j = floor(x / cell), floor(y / cell)
        local next01 = Shapes.hash_stream(seed + 1, i, j)
        local radius = cell * (0.14 + 0.2 * next01())
        local room = cell / 2 - radius
        local cx = (i + 0.5) * cell + (next01() * 2 - 1) * room
        local cy = (j + 0.5) * cell + (next01() * 2 - 1) * room
        local style = next01()
        local clear = abs(cx) - radius > tree_reach(cy + radius) and cx * cx + cy * cy > (star + radius + 60) ^ 2
            and (cx - moon.x) ^ 2 + (cy - moon.y) ^ 2 > (moon.radius + radius + 160) ^ 2
        if clear and flake(x - cx, y - cy, radius, style) then
            return settings.snow
        end
        -- the star's shine: rays of lighter water
        local d2 = x * x + y * y
        if d2 < (star * 2.6) ^ 2 then
            local a = (atan2(x, -y) / (2 * pi)) % 1 * 20
            if abs(a % 1 - 0.5) < 0.2 * (1 - sqrt(d2) / (star * 2.6)) + 0.04 then
                return settings.glow
            end
        end
        return settings.sky
    end

    local function at(x, y)
        local hit, ore, tile = star_at(x, y)
        if hit then
            return ore, tile
        end
        hit, ore, tile = tree_at(x, y)
        if hit then
            return ore, tile
        end
        return nil, sky_at(x, y)
    end

    return {at = at, settings = settings}
end

return Public
