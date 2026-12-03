--[[
Song select carousel (prototype, 2026-11-30)

The goal is a song select that moves like a fast arcade jacket carousel: many
jackets visible at once, packed tightly on both sides of the centre preview,
quick to scroll, with the folders shown as tabs along the top.

The centre slot stays RIO's video preview box. The engine's MusicWheel still
does all the input, scrolling and two-part (difficulty) selection; this file
only decides where each jacket sits for a given (fractional) offset, so the
motion is smooth while the wheel moves.

Later, on iPad, touch swipes will drive the same wheel.

Set RIO_CAROUSEL = false to go back to the classic 5-jacket RIO wheel.
]]
RIO_CAROUSEL = true

-- Number of wheel items the engine creates when the carousel is on.
-- Odd, with enough spare items that no gap shows while scrolling fast.
RIO_CAROUSEL_ITEMS = 19

-- The centre is a square jacket (screen pixels). The preview video plays in
-- the same square on top of it (ScreenSelectMusic overlay/songPreview.lua);
-- a song without a video just shows its jacket.
RIO_CAROUSEL_SQUARE = 200
-- Room kept clear above and below the square for its glow: the title bar
-- ends this far above the square and the info band starts this far below.
RIO_CAROUSEL_GAP = 17.5
-- Seconds per step when the carousel moves (the song wheel's SwitchSeconds
-- in metrics.ini, and the group select).
RIO_CAROUSEL_SWITCH = 0.10
function RioCarouselCenterY() return SCREEN_CENTER_Y - 42.5 end

-- All sizes are in wheel units. ScreenSelectMusic zooms the wheel by 0.8
-- (and gives it fov 90, so rotated jackets get real perspective).
--
-- Look: like a modern arcade jacket carousel. Side jackets are turned about
-- 58 degrees so they read as a deep fan, packed tightly and overlapping, the
-- edge nearest the centre in front. The wheel draws outside-in (WheelBase),
-- so the inner jackets cover the outer ones on both sides.
local WHEEL_ZOOM   = 0.8
local JACKET       = 204               -- jacket size in MusicWheelItem Song NormalPart
local SQUARE_HALF  = (RIO_CAROUSEL_SQUARE / 2 + 4) / WHEEL_ZOOM  -- centre square plus its frame
local SIDE_ZOOM    = 0.74              -- side jackets
local ANGLE        = 58                -- degrees the side jackets are turned
local FIRST        = SQUARE_HALF + 64  -- centre of the first side jacket
local STEP         = 58                -- distance between side jackets
local SHRINK       = 0.025             -- each further jacket is this much smaller

-- x, zoom and angle of slot k (k >= 0, whole numbers), for the right side.
local function slot(k)
	if k <= 0 then
		return 0, RIO_CAROUSEL_SQUARE / WHEEL_ZOOM / JACKET, 0
	end
	return FIRST + STEP * (k - 1), SIDE_ZOOM * (1 - SHRINK * (k - 1)), ANGLE
end

-- Precompute the slots once per screen width.
local cache_w, cache = nil, {}
local function slots()
	if cache_w ~= SCREEN_WIDTH then
		cache = {}
		for k = 0, math.floor(RIO_CAROUSEL_ITEMS / 2) + 1 do
			local x, z, r = slot(k)
			cache[k] = { x = x, z = z, r = r }
		end
		cache_w = SCREEN_WIDTH
	end
	return cache
end

-- Where a jacket sits for a (fractional) offset from the centre, in wheel
-- units: x, zoom (of a JACKET-sized jacket), rotationy, alpha. nil = hidden.
local function place(offsetFromCenter)
	local s = slots()
	local a = math.abs(offsetFromCenter)
	local k = math.floor(a)
	local f = a - k
	local s0, s1 = s[k], s[k + 1]
	if not s0 then return nil end
	s1 = s1 or s0
	local x = s0.x + (s1.x - s0.x) * f
	local z = s0.z + (s1.z - s0.z) * f
	local r = s0.r + (s1.r - s0.r) * f
	if offsetFromCenter < 0 then x = -x; r = -r end

	-- Fade out the jackets that run past the screen edge.
	local edge = (SCREEN_WIDTH / 2) / WHEEL_ZOOM
	local inner = math.abs(x) - JACKET * z * 0.3  -- roughly where the turned jacket's inner edge is
	local alpha = 1
	if inner > edge then
		alpha = 0
	elseif inner > edge - 60 then
		alpha = (edge - inner) / 60
	end
	return x, z, r, alpha
end

function RioCarousel(self, offsetFromCenter, itemIndex, numItems)
	local x, z, r, alpha = place(offsetFromCenter)
	if not x then
		self:visible(false)
		return
	end
	self:visible(alpha > 0)
	self:x(x)
	-- The wheel sits at SCREEN_CENTER_Y-30; line the jackets up with the square.
	self:y((RioCarouselCenterY() - (SCREEN_CENTER_Y - 30)) / WHEEL_ZOOM)
	self:zoom(z)
	self:rotationy(r)
	self:diffusealpha(alpha)
end

-- The same layout in screen units, for other carousels that look like the
-- song wheel (the group select): x from the screen centre, zoom of a
-- RIO_CAROUSEL_JACKET-sized jacket, rotationy, alpha. nil = hidden.
RIO_CAROUSEL_JACKET = JACKET
function RioCarouselScreenSlot(offsetFromCenter)
	local x, z, r, alpha = place(offsetFromCenter)
	if not x then return nil end
	return x * WHEEL_ZOOM, z * WHEEL_ZOOM, r, alpha
end

-- The wheel transform used by metrics.ini.
function RioWheelTransform(self, offsetFromCenter, itemIndex, numItems)
	if RIO_CAROUSEL then
		return RioCarousel(self, offsetFromCenter, itemIndex, numItems)
	end
	return RioWheel(self, offsetFromCenter, itemIndex, numItems)
end

-- Folder jackets (used by the wheel's folder items and the group select).
-- Song groups get a placeholder jacket from Graphics/GroupJackets (made by
-- ios/Art/make_group_jackets.py). Sort folders (levels, letters, BPM, years)
-- show the RIO sort art on the band-less "sortbg" jacket.
local GROUP_JACKETS = {	-- a word in the folder name -> jacket
	{ "worldwide", "worldwide" }, { "season 2", "season2" }, { "miami", "miami" },
	{ "wip", "wip" }, { "work in progress", "wip" }, { "mixtape", "mixtapes" }, { "easy", "easy" },
}
function RioJacketPath(file)
	return THEME:GetCurrentThemeDirectory() .. "Graphics/GroupJackets/" .. file .. ".png"
end
-- The jacket for a song group, or nil.
function RioGroupJacket(name)
	local low = string.lower(name or "")
	for _, j in ipairs(GROUP_JACKETS) do
		if string.find(low, j[1], 1, true) then return RioJacketPath(j[2]) end
	end
	return nil
end
-- The RIO sort art for a folder the current sort made, or nil.
function RioSortArt(name)
	local so = GAMESTATE:GetSortOrder()
	if not so or not name then return nil end
	local sort = ToEnumShortString(so)
	local file = name
	if sort == "AllDifficultyMeter" or sort == "DoubleAllDifficultyMeter" then
		local n = tonumber(name)
		if not n then return nil end
		file = string.format("%02d", math.max(1, math.min(24, n)))
	elseif sort == "BPM" then
		local lo = tonumber((string.gsub(name, "-%d+", "")))
		if lo and lo >= 500 then file = "500" end
	elseif sort == "Origin" then
		local n = tonumber(name)
		if not n or n < 1990 or n > 2020 then file = "unknown" end
	end
	local path = THEME:GetCurrentThemeDirectory() .. "Graphics/SortOrder Banners/" .. sort .. "/" .. file .. ".png"
	if FILEMAN:DoesFileExist(path) then return path end
	return nil
end
