--[[
Folder tabs for the song select carousel (prototype, 2026-11-30).
Shows the song folders across the top of the screen and highlights the open one.
Folders still change through the RIO group select (UpLeft/UpRight on the pads).
Only loaded when RIO_CAROUSEL is on (see Scripts/10 Carousel.lua).
]]
local MAX_TABS = 5
local TAB_Y = SCREEN_TOP + 22
local ACCENT = color("#FF2E93")

local function shortName(group)
	return (string.gsub(group, "^%d%d? ?%- ?", ""))
end

local function currentGroup()
	local g = getenv("cur_group")
	if not g or g == "" then
		local screen = SCREENMAN:GetTopScreen()
		if screen and screen.GetMusicWheel then
			g = screen:GetMusicWheel():GetSelectedSection()
			-- Same fallback the classic label used: other actors read cur_group too.
			if g and g ~= "" then setenv("cur_group", g) end
		end
	end
	return g or ""
end

-- Which folders to show: the open one in the middle, its neighbours around it.
local function visibleTabs()
	local groups = getAvailableGroups()
	local cur = currentGroup()
	local idx
	for i, g in ipairs(groups) do
		if g == cur then idx = i end
	end
	if not idx then
		-- A sort-generated folder (Title, BPM...) or a playlist: show it on its own.
		return { cur }, 1
	end
	local n = math.min(MAX_TABS, #groups)
	local first = math.max(1, math.min(idx - math.floor(n / 2), #groups - n + 1))
	local out = {}
	for i = first, first + n - 1 do out[#out + 1] = groups[i] end
	return out, idx - first + 1
end

local tabWidth = math.min(190, (SCREEN_WIDTH - 40) / MAX_TABS)

local t = Def.ActorFrame{
	InitCommand=function(self) self:y(TAB_Y) end;
	OnCommand=function(self)
		-- cur_group is only set by the folder picker, so it can still hold the
		-- folder from an earlier visit (e.g. after the editor opened a song in
		-- another folder). The wheel knows which folder is really open.
		local screen = SCREENMAN:GetTopScreen()
		local wheel = screen and screen.GetMusicWheel and screen:GetMusicWheel()
		local open = wheel and wheel:GetSelectedSection()
		if open and open ~= "" then setenv("cur_group", open) end
		self:playcommand("Refresh")
	end;
	StartSelectingSongMessageCommand=function(self) self:playcommand("Refresh") end;
	CurrentSongChangedMessageCommand=function(self) self:playcommand("Refresh") end;
	RefreshCommand=function(self)
		local tabs, sel = visibleTabs()
		local n = #tabs
		local left = SCREEN_CENTER_X - (n * tabWidth) / 2
		for i = 1, MAX_TABS do
			local tab = self:GetChild("Tab" .. i)
			if i <= n then
				tab:visible(true)
				tab:x(left + (i - 0.5) * tabWidth)
				tab:playcommand("Set", { name = shortName(tabs[i]), selected = (i == sel) })
			else
				tab:visible(false)
			end
		end
	end;

	-- Dark band behind the tabs.
	Def.Quad{
		InitCommand=function(self)
			self:x(SCREEN_CENTER_X):zoomto(SCREEN_WIDTH, 30):diffuse(color("0,0,0,0.55"))
				:fadeleft(0.15):faderight(0.15)
		end;
	};
}

for i = 1, MAX_TABS do
	t[#t + 1] = Def.ActorFrame{
		Name="Tab" .. i;
		Def.Quad{
			Name="Underline";
			InitCommand=function(self) self:y(12):zoomto(tabWidth - 16, 3):diffuse(ACCENT) end;
			SetCommand=function(self, p)
				self:stoptweening():decelerate(0.1):diffusealpha(p.selected and 1 or 0)
			end;
		};
		LoadFont("monsterrat/_montserrat semi bold 60px")..{
			InitCommand=function(self)
				self:zoom(0.22):maxwidth((tabWidth - 12) / 0.22):uppercase(true):skewx(-0.15)
			end;
			SetCommand=function(self, p)
				self:settext(p.name)
				self:stoptweening():decelerate(0.1)
				if p.selected then
					self:diffuse(Color("White")):diffusealpha(1)
				else
					self:diffuse(Color("White")):diffusealpha(0.45)
				end
			end;
		};
	}
end

return t
