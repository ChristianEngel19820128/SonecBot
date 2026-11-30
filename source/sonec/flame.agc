
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ProtoFlameLoad(ProtoFlame ref as TProtoFlame,File as TFilePath)
	
	local i as integer
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoFlame.FromJson(ReadFileString(File))
		
		if ImageLoad(ProtoFlame.AnimFlame.Image) = TRUE
			SpriteLoad(ProtoFlame.AnimFlame)
		endif
		
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// One damage interval per particle and live target identity, on virtual game time.
#constant FLAME_DAMAGE_INTERVAL_MS 100
#constant FLAME_FIRE_INTERVAL_MS 50
#constant FLAME_FIRE_MAX_CATCHUP 4
// Preserve the approximate old 60 Hz visual lifetime, not the old 10ms
// frame-gated counter. Stage 25 is visible until the end of its own interval.
#constant FLAME_LIFE_STAGE_MS 17
#constant FLAME_LIFE_MAX_STAGE 25

// Inclusive absolute deadline. Consume every due slot, including intentionally
// dropped slots after a long stall, so no stale debt survives.
function FlameDueCount(NextMs as integer,Now as integer,IntervalMs as integer)
    local Due as integer
    if IntervalMs <= 0 or Now < NextMs then exitfunction 0
    Due = Floor((Now-NextMs)*1.0/IntervalMs)+1
endfunction Due

function FlameAgeStage(BirthMs as integer,Now as integer)
    local Stage as integer
    if Now <= BirthMs then exitfunction 0
    Stage = Floor((Now-BirthMs)*1.0/FLAME_LIFE_STAGE_MS)
endfunction Stage
global FlameTargetSerial as integer
// Test-only cumulative modes. Normal play remains reference (0).
global FlameOptimizationMode as integer
// Mode 4 is SPR plus a chronological, dense live-particle array.
global FlameDenseRemoves as integer
global FlameDenseMiddleRemoves as integer
global FlameStageReady as integer
global FlameStageScale as float[25]
global FlameStageRadiusFactor as float[25]
global FlameStageColor as TColor[25]
global FlameStageSprites as integer[-1]
global FlameStageSpriteBuildMs as integer
global FlameStageSpriteFallbacks as integer

function FlameStageTableInit()
    local k as integer
    for k = 0 to FLAME_LIFE_MAX_STAGE
        FlameStageScale[k] = 0.15+0.85*sqrt(k)/sqrt(FLAME_LIFE_MAX_STAGE)
        FlameStageRadiusFactor[k] = FlameStageScale[k]/0.15
        ColorSet(FlameStageColor[k],0,255,0,255-200*k/FLAME_LIFE_MAX_STAGE)
    next k
    FlameStageReady = TRUE
endfunction

function FlameStageSpriteClear()
    local k as integer
    for k = 0 to FlameStageSprites.Length
        if FlameStageSprites[k] > 0 then DeleteSprite(FlameStageSprites[k])
    next k
    FlameStageSprites.Length = -1
    FlameStageSpriteBuildMs = 0
    FlameStageSpriteFallbacks = 0
endfunction

function FlameStageSpriteBuild(ProtoFlame ref as TProtoFlame)
    local k as integer
    local SpriteID as integer
    local StartMs as integer
    FlameStageSpriteClear()
    if ProtoFlame.AnimFlame.Image.ID <= 0 then exitfunction FALSE
    if FlameStageReady = FALSE then FlameStageTableInit()
    StartMs = GetMilliseconds()
    for k = 0 to FLAME_LIFE_MAX_STAGE
        SpriteID = CreateSprite(ProtoFlame.AnimFlame.Image.ID)
        if SpriteID <= 0
            FlameStageSpriteClear()
            exitfunction FALSE
        endif
        FlameStageSprites.Insert(SpriteID)
        SetSpriteScaleByOffset(SpriteID,FlameStageScale[k],FlameStageScale[k])
        SetSpriteOffset(SpriteID,GetSpriteWidth(SpriteID)*0.5,GetSpriteHeight(SpriteID)*0.5)
        SetSpriteColor(SpriteID,FlameStageColor[k].Red,FlameStageColor[k].Green,FlameStageColor[k].Blue,FlameStageColor[k].Alpha)
    next k
    FlameStageSpriteBuildMs = GetMilliseconds()-StartMs
endfunction TRUE

// Compact read-only target snapshot for this collision phase only.
// Preserve the old flame-major and ascending orb-slot order.
type TFlameOrbPose
    Slot as integer
    TargetId as integer
    StartPos as TPosition
    EndPos as TPosition
    StartMs as integer
    EndMs as integer
    MinX as float
    MinY as float
    MaxX as float
    MaxY as float
    Radius as float
endtype
global FlameOrbPoses as TFlameOrbPose[-1]
global FlameOrbPoseCount as integer
global FlameOrbPairs as integer
global FlameOrbRejects as integer
global FlameOrbSweeps as integer

function FlameOrbPoseBounds(P ref as TFlameOrbPose)
    P.MinX = P.StartPos.x
    P.MaxX = P.StartPos.x
    P.MinY = P.StartPos.y
    P.MaxY = P.StartPos.y
    if P.EndPos.x < P.MinX then P.MinX = P.EndPos.x
    if P.EndPos.x > P.MaxX then P.MaxX = P.EndPos.x
    if P.EndPos.y < P.MinY then P.MinY = P.EndPos.y
    if P.EndPos.y > P.MaxY then P.MaxY = P.EndPos.y
endfunction

function FlameOrbPoseBuild(OrbList ref as TOrbList)
    local k as integer
    local Index as integer
    local PoseSlot as integer
    FlameOrbPoseCount = 0
    if FlameOrbPoses.Length < OrbList.Orb.Length then FlameOrbPoses.Length = OrbList.Orb.Length
    for k = 0 to OrbList.Orb.Length
        if OrbList.Orb[k].Enabled = TRUE
            Index = FlameOrbPoseCount
            FlameOrbPoses[Index].Slot = k
            FlameOrbPoses[Index].TargetId = OrbList.Orb[k].FlameTargetId
            FlameOrbPoses[Index].EndPos = OrbList.Orb[k].ObjectData.Position
            FlameOrbPoses[Index].StartPos = FlameOrbPoses[Index].EndPos
            FlameOrbPoses[Index].StartMs = ProjectileBoxEndMs
            FlameOrbPoses[Index].EndMs = ProjectileBoxEndMs
            FlameOrbPoses[Index].Radius = OrbList.Orb[k].ObjectData.Radius
            PoseSlot = CollisionBoxPoseFind(DAMAGE_OBJECT_ORB,FlameOrbPoses[Index].TargetId,0)
            if PoseSlot >= 0
                FlameOrbPoses[Index].StartPos.x = (ProjectileBoxPose[PoseSlot].MinPos.x+ProjectileBoxPose[PoseSlot].MaxPos.x)*0.5
                FlameOrbPoses[Index].StartPos.y = (ProjectileBoxPose[PoseSlot].MinPos.y+ProjectileBoxPose[PoseSlot].MaxPos.y)*0.5
                FlameOrbPoses[Index].StartMs = ProjectileBoxStartMs
            endif
            FlameOrbPoseBounds(FlameOrbPoses[Index])
            FlameOrbPoseCount = FlameOrbPoseCount+1
        endif
    next k
endfunction

// Same inclusive relative circle sweep as CollisionTimedCircleEntry, but
// boolean-only and scalar; the caller already checked the identical broadphase.
// Keep the reference arithmetic order (interpolate both paths, then subtract).
function FlameOrbTimedHit(A0 ref as TPosition,A1 ref as TPosition,AT0 as integer,AT1 as integer,P ref as TFlameOrbPose,R as float)
    local FromMs as integer
    local ToMs as integer
    local U0 as float
    local U1 as float
    local V0 as float
    local V1 as float
    local P0X as float
    local P0Y as float
    local P1X as float
    local P1Y as float
    local Q0X as float
    local Q0Y as float
    local Q1X as float
    local Q1Y as float
    local X as float
    local Y as float
    local DX as float
    local DY as float
    local A as float
    local B as float
    local C as float
    local Disc as float
    local Entry as float
    FromMs = AT0
    if P.StartMs > FromMs then FromMs = P.StartMs
    ToMs = AT1
    if P.EndMs < ToMs then ToMs = P.EndMs
    if ToMs < FromMs then exitfunction FALSE
    U0 = 1
    U1 = 1
    V0 = 1
    V1 = 1
    if AT1 > AT0
        U0 = (FromMs-AT0)*1.0/(AT1-AT0)
        U1 = (ToMs-AT0)*1.0/(AT1-AT0)
    endif
    if P.EndMs > P.StartMs
        V0 = (FromMs-P.StartMs)*1.0/(P.EndMs-P.StartMs)
        V1 = (ToMs-P.StartMs)*1.0/(P.EndMs-P.StartMs)
    endif
    P0X = A0.x+(A1.x-A0.x)*U0
    P0Y = A0.y+(A1.y-A0.y)*U0
    P1X = A0.x+(A1.x-A0.x)*U1
    P1Y = A0.y+(A1.y-A0.y)*U1
    Q0X = P.StartPos.x+(P.EndPos.x-P.StartPos.x)*V0
    Q0Y = P.StartPos.y+(P.EndPos.y-P.StartPos.y)*V0
    Q1X = P.StartPos.x+(P.EndPos.x-P.StartPos.x)*V1
    Q1Y = P.StartPos.y+(P.EndPos.y-P.StartPos.y)*V1
    X = P0X-Q0X
    Y = P0Y-Q0Y
    P1X = P1X-Q1X
    P1Y = P1Y-Q1Y
    C = X*X+Y*Y-R*R
    if C <= 0 then exitfunction TRUE
    DX = P1X-X
    DY = P1Y-Y
    A = DX*DX+DY*DY
    if A <= 0 then exitfunction FALSE
    B = X*DX+Y*DY
    Disc = B*B-A*C
    if Disc < 0 then exitfunction FALSE
    Entry = (-B-Sqrt(Disc))/A
    if Entry >= 0 and Entry <= 1 then exitfunction TRUE
endfunction FALSE

// One history lookup: -2 blocked/invalid, -1 new target, >=0 ready slot.
// No mutation until geometry confirms a hit.
function FlameOrbHitSlot(Flame ref as TFlame,TargetId as integer,Now as integer)
    local k as integer
    if DiagnosticFlameCounting = TRUE then DiagnosticFlameReadyChecks = DiagnosticFlameReadyChecks+1
    if TargetId <= 0 then exitfunction -2
    for k = 0 to Flame.HitList.Length
        if Flame.HitList[k].TargetId = TargetId
            if Now < Flame.HitList[k].NextHitMs then exitfunction -2
            exitfunction k
        endif
    next k
endfunction -1

function FlameOrbHitCommit(Flame ref as TFlame,TargetId as integer,Now as integer,HitSlot as integer)
    local Hit as TFlameHit
    if HitSlot >= 0
        Flame.HitList[HitSlot].NextHitMs = Now+FLAME_DAMAGE_INTERVAL_MS
    else
        Hit.TargetId = TargetId
        Hit.NextHitMs = Now+FLAME_DAMAGE_INTERVAL_MS
        Flame.HitList.Insert(Hit)
    endif
    if DiagnosticFlameCounting = TRUE then DiagnosticFlameAcceptedHits = DiagnosticFlameAcceptedHits+1
endfunction

// Precompute one flame's swept bounds and radius, one target pose per update.
// The broad phase uses exactly the reference squared-gap test and 0.01 margin.
function FlameCollideOrbsCached(FlameList ref as TFlameList,OrbList ref as TOrbList,Now as integer)
    local i as integer
    local k as integer
    local Slot as integer
    local HitSlot as integer
    local FlameRadius as float
    local R as float
    local BroadR as float
    local MinX as float
    local MaxX as float
    local MinY as float
    local MaxY as float
    local DX as float
    local DY as float
    if FlameList.Flame.Length < 0 or OrbList.Orb.Length < 0 then exitfunction
    FlameOrbPoseBuild(OrbList)
    if FlameOrbPoseCount <= 0 then exitfunction
    for i = 0 to FlameList.Flame.Length
        if FlameList.Flame[i].Enabled = TRUE
            FlameRadius = FlameCollisionRadius(FlameList.Flame[i])
            MinX = FlameList.Flame[i].PreviousPosition.x
            MaxX = MinX
            MinY = FlameList.Flame[i].PreviousPosition.y
            MaxY = MinY
            if FlameList.Flame[i].ObjectData.Position.x < MinX then MinX = FlameList.Flame[i].ObjectData.Position.x
            if FlameList.Flame[i].ObjectData.Position.x > MaxX then MaxX = FlameList.Flame[i].ObjectData.Position.x
            if FlameList.Flame[i].ObjectData.Position.y < MinY then MinY = FlameList.Flame[i].ObjectData.Position.y
            if FlameList.Flame[i].ObjectData.Position.y > MaxY then MaxY = FlameList.Flame[i].ObjectData.Position.y
            for k = 0 to FlameOrbPoseCount-1
                R = FlameRadius+FlameOrbPoses[k].Radius
                BroadR = R+0.01
                DX = 0
                DY = 0
                if MinX > FlameOrbPoses[k].MaxX then DX = MinX-FlameOrbPoses[k].MaxX
                if FlameOrbPoses[k].MinX > MaxX then DX = FlameOrbPoses[k].MinX-MaxX
                if MinY > FlameOrbPoses[k].MaxY then DY = MinY-FlameOrbPoses[k].MaxY
                if FlameOrbPoses[k].MinY > MaxY then DY = FlameOrbPoses[k].MinY-MaxY
                if DiagnosticFlameCounting = TRUE then FlameOrbPairs = FlameOrbPairs+1
                if DX*DX+DY*DY > BroadR*BroadR
                    if DiagnosticFlameCounting = TRUE then FlameOrbRejects = FlameOrbRejects+1
                else
                    HitSlot = FlameOrbHitSlot(FlameList.Flame[i],FlameOrbPoses[k].TargetId,Now)
                    if HitSlot >= -1
                        if DiagnosticFlameCounting = TRUE then FlameOrbSweeps = FlameOrbSweeps+1
                        if FlameOrbTimedHit(FlameList.Flame[i].PreviousPosition,FlameList.Flame[i].ObjectData.Position,FlameList.Flame[i].SweepStartMs,FlameList.Flame[i].SweepEndMs,FlameOrbPoses[k],R) = TRUE
                            Slot = FlameOrbPoses[k].Slot
                            FlameOrbHitCommit(FlameList.Flame[i],FlameOrbPoses[k].TargetId,Now,HitSlot)
                            DamageApplyDelayedHealth(OrbList.Orb[Slot].Health,FlameList.Flame[i].BulletData.Damage,FlameList.Flame[i].BulletData.DamageOrigin,DAMAGE_OBJECT_ORB,FlameOrbPoses[k].TargetId)
                            ColorSet(OrbList.Orb[Slot].SpriteData.Color,255,0,0,255)
                        endif
                    endif
                endif
            next k
        endif
    next i
endfunction

function FlameNewTargetId()
	FlameTargetSerial = FlameTargetSerial+1
endfunction FlameTargetSerial

// Read-only cooldown check before costly geometry. Never reserve a hit
// until actual contact is confirmed by the existing FlameCanDamage gate.
function FlameDamageReady(Flame ref as TFlame,TargetId as integer,Now as integer)
    local i as integer
    if DiagnosticFlameCounting = TRUE then DiagnosticFlameReadyChecks = DiagnosticFlameReadyChecks+1
    if TargetId <= 0 then exitfunction FALSE
    for i = 0 to Flame.HitList.Length
        if Flame.HitList[i].TargetId = TargetId
            if Now < Flame.HitList[i].NextHitMs then exitfunction FALSE
            exitfunction TRUE
        endif
    next i
endfunction TRUE

function FlameCanDamage(Flame ref as TFlame,TargetId as integer,Now as integer)
	local i as integer
	local Hit as TFlameHit
	if TargetId <= 0 then exitfunction FALSE
	for i = 0 to Flame.HitList.Length
		if Flame.HitList[i].TargetId = TargetId
			if Now < Flame.HitList[i].NextHitMs then exitfunction FALSE
			Flame.HitList[i].NextHitMs = Now+FLAME_DAMAGE_INTERVAL_MS
			if DiagnosticFlameCounting = TRUE then DiagnosticFlameAcceptedHits = DiagnosticFlameAcceptedHits+1
			exitfunction TRUE
		endif
	next i
	Hit.TargetId = TargetId
	Hit.NextHitMs = Now+FLAME_DAMAGE_INTERVAL_MS
	Flame.HitList.Insert(Hit)
	if DiagnosticFlameCounting = TRUE then DiagnosticFlameAcceptedHits = DiagnosticFlameAcceptedHits+1
endfunction TRUE

function FlameInit(FlameList ref as TFlameList)
	
	FlameList.Flame.Length = -1
	FlameTargetSerial = 0
	FlameList.FirstFree = 0
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameNew(Flame ref as TFlame,ProtoFlame ref as TProtoFlame,World ref as TWorld,InheritedSpeed as TSpeed,Position as TPosition,Angle as float,Radius as float,Now)
		
	Speed as TPosition
	
	Flame.Enabled = TRUE
    DamageOriginStart(Flame.BulletData.DamageOrigin,DAMAGE_OBJECT_SONEC,0,DAMAGE_SOURCE_FLAME)
	Flame.HitList.Length = -1
	TimeSet(Flame.ObjectData.MoveTimer,10,10)
	TimeReset(Flame.ObjectData.MoveTimer,Now)
	
	Flame.BirthMs = Now
	
	Flame.EffectData.LifeCycle = 0
	Flame.EffectData.LifeCycleMax = FLAME_LIFE_MAX_STAGE
	
	Flame.ObjectData.Position = Position
	CalcPosition(Flame.ObjectData.Position,Angle,Radius)
	
	Flame.ObjectData.MoveSpeedMax.x = 0
	Flame.ObjectData.MoveSpeedMax.y = 0
	
	Speed.x = 0
	Speed.y = 0
	CalcPosition(Speed,Angle,1)

	// Capture world velocity once, already converted to flame timer units.
	Flame.ObjectData.MoveSpeed.x = Speed.x + InheritedSpeed.x
	Flame.ObjectData.MoveSpeed.y = Speed.y + InheritedSpeed.y
	
	Flame.ObjectData.MoveAcceleration.x = 0.01
	Flame.ObjectData.MoveAcceleration.y = 0.01
	
	Flame.ObjectData.MoveAlignment.x = 0
	Flame.ObjectData.MoveAlignment.y = 0
	
	Flame.SpriteData.Angle = random(0,359)
	Flame.SpriteData.Center = TRUE
	Flame.SpriteData.Scale = 0.15
		
	ColorSet(Flame.SpriteData.Color,0,255,0,255)
	
	Flame.ObjectData.Size.Width = GetImageWidth(ProtoFlame.AnimFlame.Image.ID)*Flame.SpriteData.Scale
	Flame.ObjectData.Size.Height = GetImageHeight(ProtoFlame.AnimFlame.Image.ID)*Flame.SpriteData.Scale

	if Flame.ObjectData.Size.Width > Flame.ObjectData.Size.Height
		Flame.ObjectData.Radius = Flame.ObjectData.Size.Width * 0.5
	else
		Flame.ObjectData.Radius = Flame.ObjectData.Size.Height * 0.5
	endif
	
	SpritePositionCalc(Flame.SpriteData.Position,Flame.ObjectData.Position,World.Position)
	
	Flame.BulletData.BulletType = 1
	Flame.BulletData.Damage = 5
	
	Flame.CollisionData.Position1.x = Flame.ObjectData.Position.x - Flame.ObjectData.Size.Width  * 0.5
	Flame.CollisionData.Position1.y = Flame.ObjectData.Position.y - Flame.ObjectData.Size.Height * 0.5
	Flame.CollisionData.Position2.x = Flame.ObjectData.Position.x + Flame.ObjectData.Size.Width  * 0.5
	Flame.CollisionData.Position2.y = Flame.ObjectData.Position.y + Flame.ObjectData.Size.Height * 0.5
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// One particle per call. Callers own their virtual-time emission schedule.
function FlameAdd(FlameList ref as TFlameList,ProtoFlame ref as TProtoFlame,World ref as TWorld,InheritedSpeed as TSpeed,Position as TPosition,Angle as float,Radius as float,Now as integer,Depth ref as TWeaponDepth)
    local Found as integer
    local i as integer
    local Flame as TFlame

    FlameNew(Flame,ProtoFlame,World,InheritedSpeed,Position,Angle,Radius,Now)
    Flame.WeaponDepth = Depth
    if FlameOptimizationMode >= 4
        FlameList.Flame.Insert(Flame)
        exitfunction TRUE
    endif
    Found = FALSE
    i = FlameList.FirstFree
    while Found = FALSE and i <= FlameList.Flame.Length
        if FlameList.Flame[i].Enabled = FALSE
            Found = TRUE
        else
            i = i+1
        endif
    endwhile
    if Found = FALSE
        FlameList.Flame.Insert(Flame)
        FlameList.FirstFree = FlameList.Flame.Length
    else
        FlameList.Flame[i] = Flame
        FlameList.FirstFree = i+1
    endif
endfunction TRUE

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameDelete(FlameList ref as TFlameList,Index as integer)
	
	FlameList.Flame[Index].Enabled = FALSE
	if FlameList.FirstFree > Index
		FlameList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Base flame radius is stored at initial scale 0.15; the sprite grows over its lifetime.
// Use its current visual scale for collisions without changing object movement or sizes.
function FlameCollisionRadius(Flame ref as TFlame)

	local Radius as float
    local Stage as integer
    if FlameOptimizationMode >= 2 and FlameStageReady = TRUE
        Stage = Flame.EffectData.LifeCycle
        if Stage >= 0 and Stage <= FLAME_LIFE_MAX_STAGE
            if Flame.SpriteData.Scale = FlameStageScale[Stage]
                Radius = Flame.ObjectData.Radius*FlameStageRadiusFactor[Stage]
                exitfunction Radius
            endif
        endif
    endif

	Radius = Flame.ObjectData.Radius * (Flame.SpriteData.Scale / 0.15)

endfunction Radius

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// B01: unused legacy collision path removed (FlameCollide).

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameCollideOrbsReference(FlameList ref as TFlameList,OrbList ref as TOrbList,Now as integer)
	
	local i as integer
	local k as integer
	local Radius as float
	local FlameRadius as float
	
	for i = 0 to FlameList.Flame.Length
		if FlameList.Flame[i].Enabled = TRUE
			FlameRadius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to OrbList.Orb.Length
				if OrbList.Orb[k].Enabled = TRUE
                    if DiagnosticFlameCounting = TRUE then FlameOrbPairs = FlameOrbPairs+1
					if FlameDamageReady(FlameList.Flame[i],OrbList.Orb[k].FlameTargetId,Now) = TRUE
                        if DiagnosticFlameCounting = TRUE then FlameOrbSweeps = FlameOrbSweeps+1
					    if CollisionFlameOrbHits(FlameList.Flame[i],OrbList.Orb[k])
					    	if FlameCanDamage(FlameList.Flame[i],OrbList.Orb[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(OrbList.Orb[k].Health,FlameList.Flame[i].BulletData.Damage,FlameList.Flame[i].BulletData.DamageOrigin,DAMAGE_OBJECT_ORB,OrbList.Orb[k].FlameTargetId)
					    		ColorSet(OrbList.Orb[k].SpriteData.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameCollideOrbs(FlameList ref as TFlameList,OrbList ref as TOrbList,Now as integer)
    if FlameOptimizationMode >= 1
        FlameCollideOrbsCached(FlameList,OrbList,Now)
    else
        FlameCollideOrbsReference(FlameList,OrbList,Now)
    endif
endfunction

function FlameCollideMine(FlameList ref as TFlameList,MineList ref as TMineList,Now as integer,MineKind as integer)
	
	local i as integer
	local k as integer
	local Radius as float
	local FlameRadius as float
	
	for i = 0 to FlameList.Flame.Length
		if FlameList.Flame[i].Enabled = TRUE
			FlameRadius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to MineList.Mine.Length
				if MineList.Mine[k].Enabled = TRUE
					if FlameDamageReady(FlameList.Flame[i],MineList.Mine[k].FlameTargetId,Now) = TRUE
					    if CollisionFlameMineHits(FlameList.Flame[i],MineList.Mine[k])
					    	if FlameCanDamage(FlameList.Flame[i],MineList.Mine[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(MineList.Mine[k].Health,FlameList.Flame[i].BulletData.Damage,FlameList.Flame[i].BulletData.DamageOrigin,MineKind,MineList.Mine[k].FlameTargetId)
					    		ColorSet(MineList.Mine[k].SpriteData.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameCollideChest(FlameList ref as TFlameList,ChestList ref as TChestList,Now as integer,PlateList ref as TPlateList)
	
	local i as integer
	local k as integer
	local Radius as float
	local NearestPoint as TPosition
	
	for i = 0 to FlameList.Flame.Length
		if FlameList.Flame[i].Enabled = TRUE
			// ObjectData.Radius was calculated at spawn with SpriteData.Scale = 0.15.
			// Follow the current visual growth without changing other flame collision rules.
			Radius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to ChestList.Chest.Length
				if ChestList.Chest[k].Enabled = TRUE and WeaponDepthAllows(FlameList.Flame[i].WeaponDepth,PlateList,ChestList.Chest[k].CollisionData.Index,ChestList.Chest[k].IsBackground) = TRUE
					// Closest point on the chest AABB to the flame-circle center.
					if FlameDamageReady(FlameList.Flame[i],ChestList.Chest[k].FlameTargetId,Now) = TRUE
					    if CollisionFlameBoxHits(FlameList.Flame[i],ChestList.Chest[k].CollisionData.Position1,ChestList.Chest[k].CollisionData.Position2,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId,0,FALSE)
					    	if FlameCanDamage(FlameList.Flame[i],ChestList.Chest[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(ChestList.Chest[k].Health,FlameList.Flame[i].BulletData.Damage,FlameList.Flame[i].BulletData.DamageOrigin,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId)
					    		ColorSet(ChestList.Chest[k].SpriteData.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// Player flame vs. the existing Walker turret hit zone.
// Use the same growing flame circle as chest collisions, without changing
// the Walker's accepted pose, animation or projectile damage values.
//----------------------------------------------------------------------

function FlameCollideWalkers(FlameList ref as TFlameList,WalkerList ref as TWalkerList,Now as integer,PlateList ref as TPlateList)

	local i as integer
	local k as integer
	local Radius as float
	local NearestPoint as TPosition

	for i = 0 to FlameList.Flame.Length
		if FlameList.Flame[i].Enabled = TRUE
			Radius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to WalkerList.Walker.Length
				if WalkerList.Walker[k].Enabled = TRUE and FlameList.Flame[i].Enabled = TRUE and WeaponDepthAllows(FlameList.Flame[i].WeaponDepth,PlateList,WalkerList.Walker[k].PlateIndex,FALSE) = TRUE
					if FlameDamageReady(FlameList.Flame[i],WalkerList.Walker[k].FlameTargetId,Now) = TRUE
					    if CollisionFlameBoxHits(FlameList.Flame[i],WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,WalkerList.Walker[k].WalkerCollisionData.Tower.Position2,DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId,0,FALSE)
					    	if FlameCanDamage(FlameList.Flame[i],WalkerList.Walker[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(WalkerList.Walker[k].Health,FlameList.Flame[i].BulletData.Damage,FlameList.Flame[i].BulletData.DamageOrigin,DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId)
					    		WalkerList.Walker[k].HitFlashUntil = Now + 150
					    		ColorSet(WalkerList.Walker[k].WalkerSpriteData.Tower.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
		endif
	next i

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// D5b: player flames damage the drone using the existing growing flame radius.
function FlameCollideFlaraks(FlameList ref as TFlameList,Game ref as TGame,Now as integer)
    local i as integer
    local k as integer
    local R as float
    for i = 0 to FlameList.Flame.Length
        if FlameList.Flame[i].Enabled = TRUE
            R = FlameCollisionRadius(FlameList.Flame[i])
            for k = 0 to FlarakList.Length
                if FlameList.Flame[i].Enabled = TRUE and FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE and WeaponDepthAllows(FlameList.Flame[i].WeaponDepth,Game.PlateList,FlarakList[k].PlateIndex,FALSE) = TRUE
                    if FlameDamageReady(FlameList.Flame[i],FlarakList[k].FlameTargetId,Now) = TRUE
                        if CollisionFlameFlarakHits(FlameList.Flame[i],FlarakList[k],Game.World)
                            if FlameCanDamage(FlameList.Flame[i],FlarakList[k].FlameTargetId,Now) = TRUE
                                FlarakApplyDamage(FlarakList[k],Game,FlameList.Flame[i].BulletData.Damage,Now,FlameList.Flame[i].BulletData.DamageOrigin)
                            endif
                        endif
                    endif
                endif
            next k
        endif
    next i
endfunction

function FlameCollideDrone(FlameList ref as TFlameList,Drone ref as TDrone,Now as integer)
    local i as integer
    local MinPos as TPosition
    local MaxPos as TPosition
    local Radius as float
    for i = 0 to FlameList.Flame.Length
        if Drone.Enabled = TRUE and FlameList.Flame[i].Enabled = TRUE
            MinPos.x = Drone.Position.x-23
            MinPos.y = Drone.Position.y-15
            MaxPos.x = Drone.Position.x+23
            MaxPos.y = Drone.Position.y+15
            if FlameDamageReady(FlameList.Flame[i],Drone.FlameTargetId,Now) = TRUE
                if CollisionFlameBoxHits(FlameList.Flame[i],MinPos,MaxPos,DAMAGE_OBJECT_DRONE,Drone.FlameTargetId,0,FALSE)
                    if FlameCanDamage(FlameList.Flame[i],Drone.FlameTargetId,Now) = TRUE
                        DroneTakeDamage(Drone,FlameList.Flame[i].BulletData.Damage,FlameList.Flame[i].BulletData.DamageOrigin)
                    endif
                endif
            endif
        endif
    next i
endfunction

// The legacy drag is 0.01 per update at the 60 Hz reference.
function FlameBrakeSpeed(Speed as float,Brake as float)
	if Speed > 0
		if Speed <= Brake then exitfunction 0.0
		exitfunction Speed-Brake
	endif
	if Speed < 0
		if -Speed <= Brake then exitfunction 0.0
		exitfunction Speed+Brake
	endif
endfunction 0.0

// Integrate linear drag over the actual elapsed range; stop at zero,
// including when a long update would otherwise overshoot the stopping time.
function FlameAxisDistance(OldSpeed as float,NewSpeed as float,Brake as float,StepRange as float)
	if Brake > 0 and abs(OldSpeed) < Brake
		StepRange = StepRange*abs(OldSpeed)/Brake
	endif
endfunction (OldSpeed+NewSpeed)*0.5*StepRange

function FlameMove(Flame ref as TFlame,World ref as TWorld,Now as integer)
	local TimerDeltaMs as integer
	local TimerStepRange as float

	local OldSpeed as TSpeed
	local Brake as TSpeed
	local StepRange as float
	local ReferenceSteps as float

	if Flame.Enabled = TRUE
		Flame.PreviousPosition = Flame.ObjectData.Position
		// On a closed gate the displayed projectile remains at its current pose.
		Flame.SweepStartMs = SonecDamageFrameStartMs
		if Flame.ObjectData.MoveTimer.Stamp > Flame.SweepStartMs then Flame.SweepStartMs = Flame.ObjectData.MoveTimer.Stamp
		Flame.SweepEndMs = Now
		TimerDeltaMs = TimeGetDelta(Flame.ObjectData.MoveTimer,Now)
		if TimerDeltaMs > 0
			TimerStepRange = TimerDeltaMs
			if TimerLegacyMode = TRUE then TimerStepRange = Flame.ObjectData.MoveTimer.CalcRange
			Flame.SweepStartMs = Flame.ObjectData.MoveTimer.Stamp
			
			StepRange = TimerStepRange
			ReferenceSteps = TimerDeltaMs*0.06
			OldSpeed = Flame.ObjectData.MoveSpeed
			Brake.x = Flame.ObjectData.MoveAcceleration.x*ReferenceSteps
			Brake.y = Flame.ObjectData.MoveAcceleration.y*ReferenceSteps
			Flame.ObjectData.MoveSpeed.x = FlameBrakeSpeed(OldSpeed.x,Brake.x)
			Flame.ObjectData.MoveSpeed.y = FlameBrakeSpeed(OldSpeed.y,Brake.y)
			Flame.ObjectData.Position.x = Flame.ObjectData.Position.x + FlameAxisDistance(OldSpeed.x,Flame.ObjectData.MoveSpeed.x,Brake.x,StepRange)
			Flame.ObjectData.Position.y = Flame.ObjectData.Position.y + FlameAxisDistance(OldSpeed.y,Flame.ObjectData.MoveSpeed.y,Brake.y,StepRange)
			
			SpritePositionCalc(Flame.SpriteData.Position,Flame.ObjectData.Position,World.Position)
			
			Flame.CollisionData.Position1.x = Flame.ObjectData.Position.x - Flame.ObjectData.Size.Width  * 0.5
			Flame.CollisionData.Position1.y = Flame.ObjectData.Position.y - Flame.ObjectData.Size.Height * 0.5
			Flame.CollisionData.Position2.x = Flame.ObjectData.Position.x + Flame.ObjectData.Size.Width  * 0.5
			Flame.CollisionData.Position2.y = Flame.ObjectData.Position.y + Flame.ObjectData.Size.Height * 0.5
			
			TimeReset(Flame.ObjectData.MoveTimer,Now)
			
		endif
	endif

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameMoveAll(FlameList ref as TFlameList,World ref as TWorld,Now as integer)
	local i as integer
	for i = 0 to FlameList.Flame.Length
		FlameMove(FlameList.Flame[i],World,Now)
	next i
endfunction

// Only called before event collection or after all flame collision phases.
// No swap-remove: survivors retain chronological and relative draw order.
function FlameDenseRemove(FlameList ref as TFlameList,Index as integer)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        FlameDenseRemoves = FlameDenseRemoves+1
        if Index > 0 then FlameDenseMiddleRemoves = FlameDenseMiddleRemoves+1
    endif
    FlameList.Flame.Remove(Index)
endfunction

function FlameDenseValid(FlameList ref as TFlameList)
    local i as integer
    for i = 0 to FlameList.Flame.Length
        if FlameList.Flame[i].Enabled <> TRUE then exitfunction FALSE
        if i > 0
            if FlameList.Flame[i].BirthMs < FlameList.Flame[i-1].BirthMs then exitfunction FALSE
        endif
    next i
endfunction TRUE

function FlameCullDense(FlameList ref as TFlameList,World ref as TWorld)
    local i as integer
    i = 0
    while i <= FlameList.Flame.Length
        if FlameList.Flame[i].ObjectData.Position.y < -FlameList.Flame[i].ObjectData.Size.Height or FlameList.Flame[i].ObjectData.Position.y > World.Size.Height+FlameList.Flame[i].ObjectData.Size.Height or FlameList.Flame[i].ObjectData.Position.x > World.Size.Width+FlameList.Flame[i].ObjectData.Size.Width or FlameList.Flame[i].ObjectData.Position.x < -FlameList.Flame[i].ObjectData.Size.Width
            FlameDenseRemove(FlameList,i)
        else
            i = i+1
        endif
    endwhile
endfunction

function FlameCullAll(FlameList ref as TFlameList,World ref as TWorld)

	Local i as integer
    if FlameOptimizationMode >= 4
        FlameCullDense(FlameList,World)
        exitfunction
    endif
	
	for i = 0 to FlameList.Flame.Length
		if FlameList.Flame[i].Enabled = TRUE
			if FlameList.Flame[i].ObjectData.Position.y < -FlameList.Flame[i].ObjectData.Size.Height
				FlameDelete(FlameList,i)
			else
				if FlameList.Flame[i].ObjectData.Position.y > World.Size.Height+FlameList.Flame[i].ObjectData.Size.Height
					FlameDelete(FlameList,i)
				else
					if FlameList.Flame[i].ObjectData.Position.x > World.Size.Width+FlameList.Flame[i].ObjectData.Size.Width
						FlameDelete(FlameList,i)
					else
						if FlameList.Flame[i].ObjectData.Position.x < -FlameList.Flame[i].ObjectData.Size.Width
							FlameDelete(FlameList,i)
						endif
					endif
				endif
			endif
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameLifeCycleDense(FlameList ref as TFlameList,Now as integer)
    local i as integer
    local Stage as integer
    i = 0
    while i <= FlameList.Flame.Length
        Stage = FlameAgeStage(FlameList.Flame[i].BirthMs,Now)
        if Stage > FLAME_LIFE_MAX_STAGE
            FlameDenseRemove(FlameList,i)
        else
            if Stage <> FlameList.Flame[i].EffectData.LifeCycle
                FlameList.Flame[i].EffectData.LifeCycle = Stage
                FlameList.Flame[i].SpriteData.Scale = FlameStageScale[Stage]
                FlameList.Flame[i].SpriteData.Color = FlameStageColor[Stage]
            endif
            i = i+1
        endif
    endwhile
endfunction

function FlameLifeCycle(FlameList ref as TFlameList,Now as integer)
    local i as integer
    local Stage as integer
    if FlameOptimizationMode >= 4
        FlameLifeCycleDense(FlameList,Now)
        exitfunction
    endif
    for i = 0 to FlameList.Flame.Length
        if FlameList.Flame[i].Enabled = TRUE
            Stage = FlameAgeStage(FlameList.Flame[i].BirthMs,Now)
            if Stage > FLAME_LIFE_MAX_STAGE
                FlameDelete(FlameList,i)
            else
                if Stage <> FlameList.Flame[i].EffectData.LifeCycle
                    FlameList.Flame[i].EffectData.LifeCycle = Stage
                    if FlameOptimizationMode >= 2 and FlameStageReady = TRUE and FlameList.Flame[i].EffectData.LifeCycleMax = FLAME_LIFE_MAX_STAGE
                        FlameList.Flame[i].SpriteData.Scale = FlameStageScale[Stage]
                        FlameList.Flame[i].SpriteData.Color = FlameStageColor[Stage]
                    else
                        FlameList.Flame[i].SpriteData.Scale = 0.15+0.85*sqrt(Stage)/sqrt(FlameList.Flame[i].EffectData.LifeCycleMax)
                        ColorSet(FlameList.Flame[i].SpriteData.Color,0,255,0,255-200*Stage/FlameList.Flame[i].EffectData.LifeCycleMax)
                    endif
                endif
            endif
        endif
    next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameDraw(Flame ref as TFlame,ProtoFlame ref as TProtoFlame)
    local Stage as integer
    local SpriteID as integer

	if Flame.Enabled = TRUE
        if FlameOptimizationMode >= 3
            Stage = Flame.EffectData.LifeCycle
            if Stage >= 0 and Stage <= FlameStageSprites.Length
                if Flame.SpriteData.Center = TRUE and Flame.SpriteData.OffsetOn = FALSE and Flame.SpriteData.Scale = FlameStageScale[Stage] and Flame.SpriteData.Color.Value = FlameStageColor[Stage].Value
                    SpriteID = FlameStageSprites[Stage]
                    if SpriteID > 0
                        SetSpriteAngle(SpriteID,Flame.SpriteData.Angle)
                        SetSpritePositionByOffset(SpriteID,Flame.SpriteData.Position.x,Flame.SpriteData.Position.y)
                        DrawSprite(SpriteID)
                        exitfunction
                    endif
                endif
            endif
            if FramePerfActive = TRUE then FlameStageSpriteFallbacks = FlameStageSpriteFallbacks+1
        endif
		SpriteDraw(ProtoFlame.AnimFlame.Sprite,Flame.SpriteData)
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameDrawAll(FlameList ref as TFlameList,ProtoFlame ref as TProtoFlame)
	
	local i as integer
	
	for i = 0 to FlameList.Flame.Length
		FlameDraw(FlameList.Flame[i],ProtoFlame)
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameCountAll(FlameList ref as TFlameList)
	
	local i as integer
	local Count as integer
    if FlameOptimizationMode >= 4 then exitfunction FlameList.Flame.Length+1
	
	Count = 0
	
	for i = 0 to FlameList.Flame.Length
		if FlameList.Flame[i].Enabled = TRUE
			Count = Count +1
		endif
	next i
	
endfunction Count

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------


