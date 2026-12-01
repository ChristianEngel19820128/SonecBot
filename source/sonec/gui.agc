
//----------------------------------------------------------------------
//
//----------------------------------------------------------------------

function GuiImagesLoad(Gui ref as TGui)
	
	Gui.bar_horizontal.Image.File.Path = "/media/gfx/gui"
	Gui.bar_horizontal.Image.File.Name = "bar_horizontal.png"
	if FilePathSetAndCheck(Gui.bar_horizontal.Image.File) = TRUE
		if ImageLoad(Gui.bar_horizontal.Image) = TRUE
			SpriteLoad(Gui.bar_horizontal)
		endif
	endif
	
	Gui.bar_horizontal_small.Image.File.Path = "/media/gfx/gui"
	Gui.bar_horizontal_small.Image.File.Name = "bar_horizontal_small.png"
	if FilePathSetAndCheck(Gui.bar_horizontal_small.Image.File) = TRUE
		if ImageLoad(Gui.bar_horizontal_small.Image) = TRUE
			SpriteLoad(Gui.bar_horizontal_small)
		endif
	endif
	
	Gui.bar_horizontal_grenade_small.Image.File.Path = "/media/gfx/gui"
	Gui.bar_horizontal_grenade_small.Image.File.Name = "bar_horizontal_grenade_small.png"
	if FilePathSetAndCheck(Gui.bar_horizontal_grenade_small.Image.File) = TRUE
		if ImageLoad(Gui.bar_horizontal_grenade_small.Image) = TRUE
			SpriteLoad(Gui.bar_horizontal_grenade_small)
		endif
	endif
	
	Gui.bar_vertical.Image.File.Path = "/media/gfx/gui"
	Gui.bar_vertical.Image.File.Name = "bar_vertical.png"
	if FilePathSetAndCheck(Gui.bar_vertical.Image.File) = TRUE
		if ImageLoad(Gui.bar_vertical.Image) = TRUE
			SpriteLoad(Gui.bar_vertical)
		endif
	endif
	
	Gui.bar_vertical_small.Image.File.Path = "/media/gfx/gui"
	Gui.bar_vertical_small.Image.File.Name = "bar_vertical_small.png"
	if FilePathSetAndCheck(Gui.bar_vertical_small.Image.File) = TRUE
		if ImageLoad(Gui.bar_vertical_small.Image) = TRUE
			SpriteLoad(Gui.bar_vertical_small)
		endif
	endif
	
	
endfunction

//----------------------------------------------------------------------
//
//----------------------------------------------------------------------

// Shared opacity for the in-game HUD bars; adjust after visual tests.
#constant HUD_BAR_ALPHA 100

function GuiEnergyDraw(Gui ref as TGui,Sonec ref as TSonec,Screen ref as TSize,Now as integer)
	
	local Data as TSpriteData
	local i as integer
	local max as integer
	local maxOverload as integer
	local EnergyLoad as integer
	local EnergyOverload as integer
	local EnergyBarsMax as integer
	local OverloadBarsMax as integer
	local shieldTrail as float
	local trailBars as integer
	local shieldTop as integer
	
	Data.Position.x = 10
	max = ceil(Sonec.Health.State*150.0/Sonec.Health.StateMax)
	maxOverload = ceil(Sonec.EnergyShield.State*25.0/Sonec.EnergyShield.StateMax)
	
	if max < 6
		ColorSet(Data.Color,255,0,0,HUD_BAR_ALPHA)
	else
		ColorSet(Data.Color,0,255,0,HUD_BAR_ALPHA)
	endif
	
	for i = 1 to max
		Data.Position.y = Screen.Height -37 - i*(GetSpriteHeight(Gui.bar_horizontal_small.Sprite.ID))
		SpriteDraw(Gui.bar_horizontal_small.Sprite,Data)
	next i
	
	ColorSet(Data.Color,0,127,255,HUD_BAR_ALPHA)
	
	for i = max+1 to max+maxOverload
		Data.Position.y = Screen.Height -37 - i*(GetSpriteHeight(Gui.bar_horizontal_small.Sprite.ID))
		SpriteDraw(Gui.bar_horizontal_small.Sprite,Data)
	next i

	// Red trail follows the current blue shield bar and fades toward zero.
	shieldTrail = 0
	if Sonec.EnergyShield.DamageTrailEndMs > Now and Sonec.EnergyShield.DamageTrailEndMs > Sonec.EnergyShield.DamageTrailStartMs
		shieldTrail = Sonec.EnergyShield.DamageTrailAmount * (Sonec.EnergyShield.DamageTrailEndMs-Now) / (Sonec.EnergyShield.DamageTrailEndMs-Sonec.EnergyShield.DamageTrailStartMs)
	endif
	trailBars = ceil(shieldTrail*25.0/Sonec.EnergyShield.StateMax)
	if trailBars > 25-maxOverload then trailBars = 25-maxOverload
	if trailBars < 0 then trailBars = 0
	shieldTop = max+maxOverload
	ColorSet(Data.Color,255,40,40,HUD_BAR_ALPHA)
	for i = shieldTop+1 to shieldTop+trailBars
		Data.Position.y = Screen.Height -37 - i*(GetSpriteHeight(Gui.bar_horizontal_small.Sprite.ID))
		SpriteDraw(Gui.bar_horizontal_small.Sprite,Data)
	next i
	
	
	if Sonec.Energy.State > Sonec.Energy.StateMax
		EnergyLoad = Sonec.Energy.StateMax
		EnergyOverload = Sonec.Energy.State - Sonec.Energy.StateMax
	else
		EnergyLoad = Sonec.Energy.State
		EnergyOverload = 0
	endif
	
	// Match the displayed energy + overload capacity to HP (150) + shield (25).
	// Small HP segments are 2 px high; energy segments are 5 px + 2 px spacing.
	// This gives 43 green + 7 red slots, about 350 px in total.
	EnergyBarsMax = floor(150.0*GetSpriteHeight(Gui.bar_horizontal_small.Sprite.ID)/(GetSpriteHeight(Gui.bar_horizontal.Sprite.ID)+2)+0.5)
	OverloadBarsMax = floor(25.0*GetSpriteHeight(Gui.bar_horizontal_small.Sprite.ID)/(GetSpriteHeight(Gui.bar_horizontal.Sprite.ID)+2)+0.5)

	Data.Position.x = 30
	max = ceil(EnergyLoad*EnergyBarsMax*1.0/Sonec.Energy.StateMax)
	// The first 1500 overload units fill the reserved red HUD section.
	maxOverload = ceil(EnergyOverload*OverloadBarsMax*1.0/1500.0)
	if maxOverload > OverloadBarsMax then maxOverload = OverloadBarsMax
	
	ColorSet(Data.Color,0,255,0,HUD_BAR_ALPHA)
	for i = 1 to max
		Data.Position.y = Screen.Height -35 - i*(GetSpriteHeight(Gui.bar_horizontal.Sprite.ID)+2)
		SpriteDraw(Gui.bar_horizontal.Sprite,Data)
	next i
	
	if EnergyOverload > 0
		ColorSet(Data.Color,255,0,0,HUD_BAR_ALPHA)
		for i = max+1 to max+maxOverload
			Data.Position.y = Screen.Height -35 - i*(GetSpriteHeight(Gui.bar_horizontal.Sprite.ID)+2)
			SpriteDraw(Gui.bar_horizontal.Sprite,Data)
		next i
	endif
	
	Data.Position.x = 66
	max = ceil(Sonec.MGun.Ammo*100.0/Sonec.MGun.AmmoMax)
	
	if max < 6
		ColorSet(Data.Color,255,0,0,HUD_BAR_ALPHA)
	else
		ColorSet(Data.Color,0,255,0,HUD_BAR_ALPHA)
	endif
	
	for i = 1 to max
		Data.Position.y = Screen.Height -36 - i*(GetSpriteHeight(Gui.bar_horizontal_small.Sprite.ID)+1)
		SpriteDraw(Gui.bar_horizontal_small.Sprite,Data)
	next i
	
	Data.Position.x = 92
	max = Sonec.GrenadeLauncher.Ammo
	
	if max < 6
		ColorSet(Data.Color,255,0,0,HUD_BAR_ALPHA)
	else
		ColorSet(Data.Color,0,255,0,HUD_BAR_ALPHA)
	endif
	
	for i = 1 to max
		Data.Position.y = Screen.Height -36 - i*(GetSpriteHeight(Gui.bar_horizontal_grenade_small.Sprite.ID)+1)
		SpriteDraw(Gui.bar_horizontal_grenade_small.Sprite,Data)
	next i
	
endfunction

//----------------------------------------------------------------------
//
//----------------------------------------------------------------------

