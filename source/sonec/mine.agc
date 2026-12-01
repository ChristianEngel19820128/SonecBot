
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ProtoMineLoad(ProtoMine ref as TProtoMine,File ref as TFilePath)
	
	local i as integer
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoMine.FromJson(ReadFileString(File))

		if ImageLoad(ProtoMine.AnimMine.Image) = TRUE
			SpriteLoad(ProtoMine.AnimMine)
		endif
		
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineInit(MineList ref as TMineList)
	
	TimeSet(MineList.CreateTimer,1000,1)
	MineList.Mine.Length = -1
	MineList.FirstFree = 0
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineNew(Mine ref as TMine,ProtoMine ref as TProtoMine,World ref as TWorld,y as integer,Now as integer)
	
	Mine.Enabled = TRUE
	Mine.FlameTargetId = FlameNewTargetId()
    DamageClearDelayedOrigin(Mine.Health)
	TimeSet(Mine.ObjectData.MoveTimer,10,10)
	TimeReset(Mine.ObjectData.MoveTimer,Now)
	
	Mine.ObjectData.MoveSpeed.x = random(35,100)*0.001
	Mine.ObjectData.MoveSpeed.y = 0
	
	Mine.ObjectData.Size.Width = GetImageWidth(ProtoMine.AnimMine.Image.ID)
	Mine.ObjectData.Size.Height = GetImageHeight(ProtoMine.AnimMine.Image.ID)
	
	if Mine.ObjectData.Size.Width > Mine.ObjectData.Size.Height
		Mine.ObjectData.Radius = Mine.ObjectData.Size.Width * 0.5
	else
		Mine.ObjectData.Radius = Mine.ObjectData.Size.Height * 0.5
	endif
	
	Mine.ObjectData.Position.x = World.Size.Width + Mine.ObjectData.Size.Width*0.5
	Mine.ObjectData.Position.y = y
	
	Mine.SpriteData.Angle  = 0
	Mine.SpriteData.Center = TRUE
	Mine.SpriteData.Scale  = 1
	
	ColorSet(Mine.SpriteData.Color,0,255,0,35)
	
	SpritePositionCalc(Mine.SpriteData.Position,Mine.ObjectData.Position,World.Position)
	
	Mine.Health.StateMax = 25
	Mine.Health.State = 25
	Mine.Health.RegRate = 1000
	
	TimeSet(Mine.Health.RegenerationTimer,Mine.Health.RegRate,1)
	TimeReset(Mine.Health.RegenerationTimer,Now)
	
	Mine.CollisionData.Position1.x = Mine.ObjectData.Position.x - Mine.ObjectData.Size.Width  * 0.5
	Mine.CollisionData.Position1.y = Mine.ObjectData.Position.y - Mine.ObjectData.Size.Height * 0.5
	Mine.CollisionData.Position2.x = Mine.ObjectData.Position.x + Mine.ObjectData.Size.Width  * 0.5
	Mine.CollisionData.Position2.y = Mine.ObjectData.Position.y + Mine.ObjectData.Size.Height * 0.5
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineAdd(MineList ref as TMineList,ProtoMine ref as TProtoMine,World ref as TWorld,Now as integer)
	
	local Value as integer
	local Found as integer
	local i as integer
	local Mine as TMine
	local y as integer

	y = random(64,floor((World.Size.Height-64)/8))*8
	
	Value = -1
	
	if MineExists(MineList,World,y) = FALSE
	
		if TimeGetDelta(MineList.CreateTimer,Now) > 0
			
			MineNew(Mine,ProtoMine,World,y,Now)
			
			Found = FALSE
			i = MineList.FirstFree
			while Found = FALSE and i <= MineList.Mine.Length
				if MineList.Mine[i].Enabled = FALSE
					Found = TRUE
				else
					i = i+1
				endif
			endwhile
			
			if Found = FALSE
				MineList.Mine.Insert(Mine)
				MineList.FirstFree = MineList.Mine.Length
				Value = MineList.Mine.Length
			else
				MineList.Mine[i] = Mine
				MineList.FirstFree = i+1
				Value = i
			endif
		
			TimeReset(MineList.CreateTimer,Now)
			
		endif
	endif
	
endfunction Value


//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineExists(MineList ref as TMineList,World ref as TWorld,y as integer)
	
	local Value as integer
	local i as integer
	
	Value = FALSE
	
	for i = 0 to MineList.Mine.Length
		if MineList.Mine[i].Enabled = TRUE
			if MineList.Mine[i].ObjectData.Position.y > y - MineList.Mine[i].ObjectData.Size.Height*4
				if MineList.Mine[i].ObjectData.Position.y < y + MineList.Mine[i].ObjectData.Size.Height*4
					Value = TRUE
				endif
			endif
		endif
		
	next i
	
endfunction Value

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineDelete(MineList ref as TMineList,Index as integer)
	
	MineList.Mine[Index].Enabled = FALSE
	if MineList.FirstFree > Index
		MineList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineDestroy(MineList ref as TMineList,Index as integer,ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,Position ref as TPosition,Now as integer)

	ExplosionAddProfile(Game,1,Position,Now,MineList.Mine[Index].Health.PendingDamageOrigin,ExplosionConfig.Mine)
	MineDelete(MineList,Index)

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineCheckAll(MineList ref as TMineList,ProtoMine ref as TProtoMine)
	
	local i as integer
	local px as float
	local pdx as float
	
	for i = 0 to MineList.Mine.Length
		
		if MineList.Mine[i].Enabled = TRUE
		
			px = MineList.Mine[i].ObjectData.Position.x
			pdx = MineList.Mine[i].ObjectData.Size.Width*0.5
				
			if px+pdx < 0
				MineDelete(MineList,i)
			endif
			
		endif
		
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineHealthRegenerate(MineList ref as TMineList,Game ref as TGame,Now as integer)
	
	local i as integer
	
	for i = 0 to MineList.Mine.Length
		if MineList.Mine[i].Enabled = TRUE
			if TimeGetDelta(MineList.Mine[i].Health.RegenerationTimer,Now) > 0
				ColorSet(MineList.Mine[i].SpriteData.Color,0,255,0,35)
				if MineList.Mine[i].Health.State + REGHEALTH <= MineList.Mine[i].Health.StateMax
					MineList.Mine[i].Health.State = MineList.Mine[i].Health.State + REGHEALTH
				else
					if MineList.Mine[i].Health.State < MineList.Mine[i].Health.StateMax
						MineList.Mine[i].Health.State = MineList.Mine[i].Health.StateMax
					endif
				endif
				TimeReset(MineList.Mine[i].Health.RegenerationTimer,Now)
			endif
			if MineList.Mine[i].Health.State >= 0 then DamageClearDelayedOrigin(MineList.Mine[i].Health)
            if MineList.Mine[i].Health.State < 0
                DamageRecordDestruction(MineList.Mine[i].Health.PendingDamageOrigin,DAMAGE_OBJECT_SMART_MINE,MineList.Mine[i].FlameTargetId,Now)
				RewardDrop(Game,REWARD_OBJECT_SMART_MINE,MineList.Mine[i].ObjectData.Position,Now)
				MineDestroy(MineList,i,Game.ExplosionList,Game.ProtoExplosion,Game,MineList.Mine[i].ObjectData.Position,Now)
			endif
		endif
	next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineCollideSonec(MineList ref as TMineList,Sonec ref as TSonec,Game ref as TGame,Now as integer,MineKind as integer)

    local i as integer
    local CircleIndex as integer
    local Radius as float
    local DeltaX as float
    local DeltaY as float
    local Hit as integer

    for i = 0 to MineList.Mine.Length
        if MineList.Mine[i].Enabled = TRUE
            // S3: both smart and simple mines share Sonec's two body circles.
            // Keep the mine's own collision radius and the existing explosion flow.
            Radius = SonecHitCircleRadius(Sonec)+MineList.Mine[i].ObjectData.Radius
            DeltaX = MineList.Mine[i].ObjectData.Position.x-Sonec.ObjectData.Position.x
            Hit = FALSE
            for CircleIndex = 0 to 1
                DeltaY = MineList.Mine[i].ObjectData.Position.y-SonecHitCircleY(Sonec,CircleIndex)
                if DeltaX*DeltaX+DeltaY*DeltaY < Radius*Radius then Hit = TRUE
            next CircleIndex
            if Hit = TRUE
                // A collision destroys the mine and grants its established reward.
                DamageOriginStart(MineList.Mine[i].Health.PendingDamageOrigin,MineKind,MineList.Mine[i].FlameTargetId,DAMAGE_SOURCE_CONTACT)
                DamageRecordImmediateDestruction(MineList.Mine[i].Health.State,MineList.Mine[i].Health.PendingDamageOrigin,MineKind,MineList.Mine[i].FlameTargetId,Now)
                RewardDrop(Game,REWARD_OBJECT_SMART_MINE,MineList.Mine[i].ObjectData.Position,Now)
                MineDestroy(MineList,i,Game.ExplosionList,Game.ProtoExplosion,Game,MineList.Mine[i].ObjectData.Position,Now)
            endif
        endif
    next i

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineMove(Mine ref as TMine,Sonec ref as TSonec,Inenergie ref as TInenergie,World ref as TWorld,Now as integer)
	local TimerDeltaMs as integer
	local TimerStepRange as float

	local x as float
	local y as float
	local sx as float
	local sy as float
	local r as float
	local Radius as float
	local Angle as float
	
	if Mine.Enabled = TRUE
		Mine.PreviousPosition = Mine.ObjectData.Position
		Mine.SweepStartMs = SonecDamageFrameStartMs
		if Mine.ObjectData.MoveTimer.Stamp > Mine.SweepStartMs then Mine.SweepStartMs = Mine.ObjectData.MoveTimer.Stamp
		Mine.SweepEndMs = Now
		TimerDeltaMs = TimeGetDelta(Mine.ObjectData.MoveTimer,Now)
		if TimerDeltaMs > 0
			TimerStepRange = TimerDeltaMs
			if TimerLegacyMode = TRUE then TimerStepRange = Mine.ObjectData.MoveTimer.CalcRange
		    Mine.SweepStartMs = Mine.ObjectData.MoveTimer.Stamp
			
			x = Mine.ObjectData.Position.x
			y = Mine.ObjectData.Position.y
			sx = Mine.ObjectData.MoveSpeed.x
			sy = Mine.ObjectData.MoveSpeed.y
			r = TimerStepRange
			
			Radius = CalcRadius(Mine.ObjectData.Position,Sonec.ObjectData.Position)
			if Radius < 250 or Inenergie.Enabled = TRUE 
				Angle = CalcAngle(Mine.ObjectData.Position,Sonec.ObjectData.Position)
				CalcPosition(Mine.ObjectData.Position,Angle,TimerStepRange*0.15)
			else
				Mine.ObjectData.Position.x = x - sx*r
			endif
			
			SpritePositionCalc(Mine.SpriteData.Position,Mine.ObjectData.Position,World.Position)
			
			Mine.CollisionData.Position1.x = Mine.ObjectData.Position.x - (Mine.ObjectData.Size.Width  * 0.5)
			Mine.CollisionData.Position1.y = Mine.ObjectData.Position.y - (Mine.ObjectData.Size.Height * 0.5)
			Mine.CollisionData.Position2.x = Mine.ObjectData.Position.x + (Mine.ObjectData.Size.Width  * 0.5)
			Mine.CollisionData.Position2.y = Mine.ObjectData.Position.y + (Mine.ObjectData.Size.Height * 0.5)
			
			TimeReset(Mine.ObjectData.MoveTimer,Now)
			
		endif
	endif
		
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineMoveAll(MineList ref as TMineList,Sonec ref as TSonec,Inenergie ref as TInenergie,World ref as TWorld,Now as integer)
	
	local i as integer
	
	for i = 0 to MineList.Mine.Length
		MineMove(MineList.Mine[i],Sonec,Inenergie,World,Now)
		if MineList.Mine[i].ObjectData.Position.x + MineList.Mine[i].ObjectData.Size.Width < World.Position.x
			MineDelete(MineList,i)
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineDraw(Mine ref as TMine,ProtoMine ref as TProtoMine)
	
	if Mine.Enabled = TRUE
		SpriteDraw(ProtoMine.AnimMine.Sprite,Mine.SpriteData)
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineDrawAll(MineList ref as TMineList,ProtoMine ref as TProtoMine)
	
	local i as integer
	
	for i = 0 to MineList.Mine.Length
		MineDraw(MineList.Mine[i],ProtoMine)
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function MineCountAll(MineList ref as TMineList)
	
	local i as integer
	local Count as integer
	
	Count = 0
	
	for i = 0 to MineList.Mine.Length
		if MineList.Mine[i].Enabled = TRUE
			Count = Count +1
		endif
	next i
	
endfunction Count

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------







