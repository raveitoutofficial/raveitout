-- Carousel: folders are square jackets the same size as the song jackets
-- (204), so the wheel spacing looks even. Song groups get their placeholder
-- jacket; sort folders (levels, letters...) the RIO sort art on a square
-- jacket; anything else the blank jacket with its name written on it.
-- (Helpers in Scripts/10 Carousel.lua.)
if RIO_CAROUSEL then
	local SIZE = 204
	return Def.ActorFrame{
		Def.Sprite{
			Name="Jacket";
			SetMessageCommand=function(self, param)
				local group = RioGroupJacket(param.Text)
				local art = not group and RioSortArt(param.Text)
				self:Load(group or RioJacketPath(art and "sortbg" or "generic"), "mipmaps")
				self:scaletoclipped(SIZE, SIZE)
				-- the art and the name are siblings; tell them what to show
				local p = self:GetParent()
				p:GetChild("Art"):visible(art and true or false)
				if art then p:GetChild("Art"):Load(art, "mipmaps"):scaletoclipped(SIZE, SIZE) end
				p:GetChild("Name"):settext((group or art) and "" or
					string.upper((string.gsub(param.Text or "", "^%d%d? ?%- ?", ""))))
			end;
		};
		Def.Sprite{ Name="Art" };
		LoadFont("bebas/_bebas neue bold 90px")..{
			Name="Name";
			InitCommand=function(self) self:y(7):zoom(0.36):maxwidth((SIZE - 20) / 0.36) end;
		};
	};
end


return Def.ActorFrame{
	LoadActor("folder")..{
	SetMessageCommand=function(self,param)
		local group = SONGMAN:GetSongGroupBannerPath(param.Text);
		if FILEMAN:DoesFileExist(group) then
			self:Load(group);
			self:scaletoclipped(128,120);
		else
			self:Load(THEME:GetPathG("","MusicWheelItem SectionCollapsed NormalPart/folder"));
		end;
	end;
	};
	
	Def.Quad{
		InitCommand=cmd(horizalign,center;zoomto,128,120;diffuse,0,0,0,0.65;x,0;y,0;);
		SetMessageCommand=function(self,param)
			if FILEMAN:DoesFileExist(SONGMAN:GetSongGroupBannerPath(param.Text)) then
				self:visible(true);
			else
				self:visible(false);
			end;
		end;
	};
	
};