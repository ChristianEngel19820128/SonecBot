
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ProtoFlameLoad(ProtoFlame ref as TProtoFlame,File ref as TFilePath)
	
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
// Zero preserves the existing synthetic collision fixtures. All real
// births explicitly normalize this policy; unsupported owners are visual only.
#constant FLAME_TARGET_EXISTING 0
#constant FLAME_TARGET_VISUAL 1
// F6: 26 visual stages; shorter life and increasing forward speed.
#constant FLAME_LIFE_STAGE_MS 13
#constant FLAME_LIFE_MAX_STAGE 25
#constant FLAME_LIFE_MS 338
#constant FLAME_FORWARD_START 0.65
#constant FLAME_FORWARD_END 1.15
#constant FLAME_RADIUS_FACTOR 0.80

// Inclusive absolute deadline. Consume every due slot, including intentionally
// dropped slots after a long stall, so no stale debt survives.
function FlameDueCount(NextMs as integer,Now as integer,IntervalMs as integer)
    local Due as integer
    if IntervalMs <= 0 or Now < NextMs then exitfunction 0
    Due = Floor((Now-NextMs)*1.0/IntervalMs)+1
endfunction Due

// The only supported damaging policy is the existing player target set.
// No opponent or environmental damage rules are invented here.
function FlameEmitterPolicy(OwnerKind as integer,RequestedPolicy as integer)
    if OwnerKind = DAMAGE_OBJECT_SONEC and RequestedPolicy = FLAME_TARGET_EXISTING then exitfunction FLAME_TARGET_EXISTING
endfunction FLAME_TARGET_VISUAL

function FlameEmitterInit(Emitter ref as TFlameEmitter,FirstMs as integer,IntervalMs as integer,MaxCatchup as integer,OwnerKind as integer,OwnerId as integer,TargetPolicy as integer)
    Emitter.NextFireMs = FirstMs
    Emitter.WasFiring = FALSE
    Emitter.IntervalMs = IntervalMs
    Emitter.MaxCatchup = MaxCatchup
    Emitter.OwnerKind = OwnerKind
    Emitter.OwnerId = OwnerId
    Emitter.TargetPolicy = FlameEmitterPolicy(OwnerKind,TargetPolicy)
    Emitter.Dropped = 0
endfunction

// Every source owns its clock. Idle does not accumulate debt; active
// stalls consume all elapsed slots and cap births at the configured limit.
function FlameEmitterDue(Emitter ref as TFlameEmitter,Now as integer,Active as integer)
    local Due as integer
    Emitter.Dropped = 0
    if Active = FALSE or Emitter.IntervalMs <= 0 or Emitter.MaxCatchup <= 0
        Emitter.WasFiring = FALSE
        exitfunction 0
    endif
    if Emitter.WasFiring = FALSE
        if Emitter.NextFireMs < Now then Emitter.NextFireMs = Now
        Emitter.WasFiring = TRUE
    endif
    Due = FlameDueCount(Emitter.NextFireMs,Now,Emitter.IntervalMs)
    if Due <= 0 then exitfunction 0
    Emitter.NextFireMs = Emitter.NextFireMs+Due*Emitter.IntervalMs
    if Due > Emitter.MaxCatchup
        Emitter.Dropped = Due-Emitter.MaxCatchup
        Due = Emitter.MaxCatchup
    endif
endfunction Due

function FlameAgeStage(BirthMs as integer,Now as integer)
    local Stage as integer
    if Now <= BirthMs then exitfunction 0
    Stage = Floor((Now-BirthMs)*1.0/FLAME_LIFE_STAGE_MS)
endfunction Stage
global FlameTargetSerial as integer
// One production policy: chronological dense particles.
global FlameDenseRemoves as integer
global FlameDenseMiddleRemoves as integer
global FlameStageReady as integer
global FlameStageScale as float[25]
global FlameStageRadiusFactor as float[25]
global FlameStageColor as TColor[25]
global FlameStageSprites as integer[-1]
global FlameStageSpriteBuildMs as integer
global FlameStageSpriteFallbacks as integer
global FlameProductionSpriteReady as integer


function FlameStageTableInit()
    local k as integer
    for k = 0 to FLAME_LIFE_MAX_STAGE
        FlameStageScale[k] = 0.15+0.85*sqrt(k)/sqrt(FLAME_LIFE_MAX_STAGE)
        FlameStageRadiusFactor[k] = (FlameStageScale[k]/0.15)*FLAME_RADIUS_FACTOR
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
    FlameProductionSpriteReady = FALSE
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

// Called once after FlameInit; no switching between sparse/dense live lists.
// GameInit already released the old sprite bank via DiagnosticBaseResetRound.
function FlamePrepareRound(ProtoFlame ref as TProtoFlame)
    if FlameStageReady = FALSE then FlameStageTableInit()
    // A missing bank keeps the exact manual-draw fallback.
    FlameProductionSpriteReady = FlameStageSpriteBuild(ProtoFlame)
endfunction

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
function FlameCollideOrbs(FlameList ref as TFlameList,OrbList ref as TOrbList,Now as integer)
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
        if FlameList.Flame[i].TargetPolicy = FLAME_TARGET_EXISTING
            FlameRadius = FlameCollisionRadius(FlameList.Flame[i])
            MinX = FlameList.Flame[i].PreviousPosition.x
            MaxX = MinX
            MinY = FlameList.Flame[i].PreviousPosition.y
            MaxY = MinY
            if FlameList.Flame[i].Position.x < MinX then MinX = FlameList.Flame[i].Position.x
            if FlameList.Flame[i].Position.x > MaxX then MaxX = FlameList.Flame[i].Position.x
            if FlameList.Flame[i].Position.y < MinY then MinY = FlameList.Flame[i].Position.y
            if FlameList.Flame[i].Position.y > MaxY then MaxY = FlameList.Flame[i].Position.y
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
                        if FlameOrbTimedHit(FlameList.Flame[i].PreviousPosition,FlameList.Flame[i].Position,FlameList.Flame[i].SweepStartMs,FlameList.Flame[i].SweepEndMs,FlameOrbPoses[k],R) = TRUE
                            Slot = FlameOrbPoses[k].Slot
                            FlameOrbHitCommit(FlameList.Flame[i],FlameOrbPoses[k].TargetId,Now,HitSlot)
                            DamageApplyDelayedHealth(OrbList.Orb[Slot].Health,FlameList.Flame[i].Damage,FlameList.Flame[i].DamageOrigin,DAMAGE_OBJECT_ORB,FlameOrbPoses[k].TargetId)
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
    if Flame.TargetPolicy <> FLAME_TARGET_EXISTING then exitfunction FALSE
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
    if Flame.TargetPolicy <> FLAME_TARGET_EXISTING then exitfunction FALSE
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
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameNew(Flame ref as TFlame,ProtoFlame ref as TProtoFlame,World ref as TWorld,InheritedSpeed ref as TSpeed,Position ref as TPosition,Angle as float,Radius as float,Now as integer,Emitter ref as TFlameEmitter)
    DamageOriginStart(Flame.DamageOrigin,Emitter.OwnerKind,Emitter.OwnerId,DAMAGE_SOURCE_FLAME)
    Flame.TargetPolicy = FlameEmitterPolicy(Emitter.OwnerKind,Emitter.TargetPolicy)
    Flame.HitList.Length = -1
    Flame.BirthMs = Now
    Flame.LifeCycle = 0
    Flame.BirthPosition = Position
    CalcPosition(Flame.BirthPosition,Angle,Radius)
    Flame.Position = Flame.BirthPosition
    Flame.PreviousPosition = Flame.Position
    Flame.SweepStartMs = Now
    Flame.SweepEndMs = Now
    Flame.ForwardDirection.x = 0
    Flame.ForwardDirection.y = 0
    CalcPosition(Flame.ForwardDirection,Angle,1)
    // World-space carrier velocity is constant, independent of forward acceleration.
    Flame.InheritedSpeed = InheritedSpeed
    Flame.DrawAngle = random(0,359)
    Flame.Size.Width = GetImageWidth(ProtoFlame.AnimFlame.Image.ID)*0.15
    Flame.Size.Height = GetImageHeight(ProtoFlame.AnimFlame.Image.ID)*0.15
    if Flame.Size.Width > Flame.Size.Height
        Flame.BaseRadius = Flame.Size.Width*0.5
    else
        Flame.BaseRadius = Flame.Size.Height*0.5
    endif
    SpritePositionCalc(Flame.RenderPosition,Flame.Position,World.Position)
    Flame.Damage = 5
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// One particle per call. Callers own their virtual-time emission schedule.
function FlameAdd(FlameList ref as TFlameList,ProtoFlame ref as TProtoFlame,World ref as TWorld,InheritedSpeed ref as TSpeed,Position ref as TPosition,Angle as float,Radius as float,Now as integer,Depth ref as TWeaponDepth,Emitter ref as TFlameEmitter)
    local Flame as TFlame
    FlameNew(Flame,ProtoFlame,World,InheritedSpeed,Position,Angle,Radius,Now,Emitter)
    Flame.WeaponDepth = Depth
    FlameList.Flame.Insert(Flame)
endfunction TRUE

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------



//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Base flame radius is stored at initial scale 0.15; the sprite grows over its lifetime.
// Collision LUT includes the F6 radius factor; visual scale is unchanged.
function FlameCollisionRadius(Flame ref as TFlame)
    local Radius as float
    Radius = Flame.BaseRadius*FlameStageRadiusFactor[Flame.LifeCycle]
endfunction Radius

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// B01: unused legacy collision path removed (FlameCollide).

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------



//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------



function FlameCollideMine(FlameList ref as TFlameList,MineList ref as TMineList,Now as integer,MineKind as integer)
	
	local i as integer
	local k as integer
	local Radius as float
	local FlameRadius as float
	
	for i = 0 to FlameList.Flame.Length
			FlameRadius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to MineList.Mine.Length
				if MineList.Mine[k].Enabled = TRUE
					if FlameDamageReady(FlameList.Flame[i],MineList.Mine[k].FlameTargetId,Now) = TRUE
					    if CollisionFlameMineHits(FlameList.Flame[i],MineList.Mine[k])
					    	if FlameCanDamage(FlameList.Flame[i],MineList.Mine[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(MineList.Mine[k].Health,FlameList.Flame[i].Damage,FlameList.Flame[i].DamageOrigin,MineKind,MineList.Mine[k].FlameTargetId)
					    		ColorSet(MineList.Mine[k].SpriteData.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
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
			// ObjectData.Radius was calculated at spawn with SpriteData.Scale = 0.15.
			// Follow the current visual growth without changing other flame collision rules.
			Radius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to ChestList.Chest.Length
				if ChestList.Chest[k].Enabled = TRUE and WeaponDepthAllows(FlameList.Flame[i].WeaponDepth,PlateList,ChestList.Chest[k].CollisionData.Index,ChestList.Chest[k].IsBackground) = TRUE
					// Closest point on the chest AABB to the flame-circle center.
					if FlameDamageReady(FlameList.Flame[i],ChestList.Chest[k].FlameTargetId,Now) = TRUE
					    if CollisionFlameBoxHits(FlameList.Flame[i],ChestList.Chest[k].CollisionData.Position1,ChestList.Chest[k].CollisionData.Position2,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId,0,FALSE)
					    	if FlameCanDamage(FlameList.Flame[i],ChestList.Chest[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(ChestList.Chest[k].Health,FlameList.Flame[i].Damage,FlameList.Flame[i].DamageOrigin,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId)
					    		ColorSet(ChestList.Chest[k].SpriteData.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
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
			Radius = FlameCollisionRadius(FlameList.Flame[i])
			for k = 0 to WalkerList.Walker.Length
				if WalkerList.Walker[k].Enabled = TRUE and WeaponDepthAllows(FlameList.Flame[i].WeaponDepth,PlateList,WalkerList.Walker[k].PlateIndex,FALSE) = TRUE
					if FlameDamageReady(FlameList.Flame[i],WalkerList.Walker[k].FlameTargetId,Now) = TRUE
					    if CollisionFlameBoxHits(FlameList.Flame[i],WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,WalkerList.Walker[k].WalkerCollisionData.Tower.Position2,DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId,0,FALSE)
					    	if FlameCanDamage(FlameList.Flame[i],WalkerList.Walker[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(WalkerList.Walker[k].Health,FlameList.Flame[i].Damage,FlameList.Flame[i].DamageOrigin,DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId)
					    		WalkerList.Walker[k].HitFlashUntil = Now + 150
					    		ColorSet(WalkerList.Walker[k].WalkerSpriteData.Tower.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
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
            R = FlameCollisionRadius(FlameList.Flame[i])
            for k = 0 to FlarakList.Length
                if FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE and WeaponDepthAllows(FlameList.Flame[i].WeaponDepth,Game.PlateList,FlarakList[k].PlateIndex,FALSE) = TRUE
                    if FlameDamageReady(FlameList.Flame[i],FlarakList[k].FlameTargetId,Now) = TRUE
                        if CollisionFlameFlarakHits(FlameList.Flame[i],FlarakList[k],Game.World)
                            if FlameCanDamage(FlameList.Flame[i],FlarakList[k].FlameTargetId,Now) = TRUE
                                FlarakApplyDamage(FlarakList[k],Game,FlameList.Flame[i].Damage,Now,FlameList.Flame[i].DamageOrigin)
                            endif
                        endif
                    endif
                endif
            next k
    next i
endfunction

function FlameCollideDrone(FlameList ref as TFlameList,Drone ref as TDrone,Now as integer)
    local i as integer
    local MinPos as TPosition
    local MaxPos as TPosition
    local Radius as float
    for i = 0 to FlameList.Flame.Length
        if Drone.Enabled = TRUE
            MinPos.x = Drone.Position.x-23
            MinPos.y = Drone.Position.y-15
            MaxPos.x = Drone.Position.x+23
            MaxPos.y = Drone.Position.y+15
            if FlameDamageReady(FlameList.Flame[i],Drone.FlameTargetId,Now) = TRUE
                if CollisionFlameBoxHits(FlameList.Flame[i],MinPos,MaxPos,DAMAGE_OBJECT_DRONE,Drone.FlameTargetId,0,FALSE)
                    if FlameCanDamage(FlameList.Flame[i],Drone.FlameTargetId,Now) = TRUE
                        DroneTakeDamage(Drone,FlameList.Flame[i].Damage,FlameList.Flame[i].DamageOrigin)
                    endif
                endif
            endif
        endif
    next i
endfunction

// The legacy drag is 0.01 per update at the 60 Hz reference.
// Analytic forward distance in world pixels from the birth point.
function FlameForwardDistance(AgeMs as integer)
    local Age as float
    local Distance as float
    Age = AgeMs
    if Age < 0 then Age = 0
    if Age > FLAME_LIFE_MS then Age = FLAME_LIFE_MS
    Distance = Age*(FLAME_FORWARD_START+0.5*(FLAME_FORWARD_END-FLAME_FORWARD_START)*Age/FLAME_LIFE_MS)
endfunction Distance

// Integrate linear drag over the actual elapsed range; stop at zero,
// including when a long update would otherwise overshoot the stopping time.


function FlameMove(Flame ref as TFlame,World ref as TWorld,Now as integer)
    local AgeMs as integer
    local Distance as float
    // Use real virtual-time endpoints; no movement gate or accumulated drift.
    // Lifecycle removes expired particles before this phase, as before F6.
    if Now < Flame.SweepEndMs then exitfunction
    Flame.PreviousPosition = Flame.Position
    Flame.SweepStartMs = Flame.SweepEndMs
    Flame.SweepEndMs = Now
    AgeMs = Now-Flame.BirthMs
    if AgeMs < 0 then AgeMs = 0
    if AgeMs > FLAME_LIFE_MS then AgeMs = FLAME_LIFE_MS
    Distance = FlameForwardDistance(AgeMs)
    Flame.Position.x = Flame.BirthPosition.x+Flame.InheritedSpeed.x*AgeMs+Flame.ForwardDirection.x*Distance
    Flame.Position.y = Flame.BirthPosition.y+Flame.InheritedSpeed.y*AgeMs+Flame.ForwardDirection.y*Distance
    SpritePositionCalc(Flame.RenderPosition,Flame.Position,World.Position)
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
        if i > 0
            if FlameList.Flame[i].BirthMs < FlameList.Flame[i-1].BirthMs then exitfunction FALSE
        endif
    next i
endfunction TRUE

function FlameCullAll(FlameList ref as TFlameList,World ref as TWorld)
    local i as integer
    i = 0
    while i <= FlameList.Flame.Length
        if FlameList.Flame[i].Position.y < -FlameList.Flame[i].Size.Height or FlameList.Flame[i].Position.y > World.Size.Height+FlameList.Flame[i].Size.Height or FlameList.Flame[i].Position.x > World.Size.Width+FlameList.Flame[i].Size.Width or FlameList.Flame[i].Position.x < -FlameList.Flame[i].Size.Width
            FlameDenseRemove(FlameList,i)
        else
            i = i+1
        endif
    endwhile
endfunction



//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameLifeCycle(FlameList ref as TFlameList,Now as integer)
    local i as integer
    local Stage as integer
    i = 0
    while i <= FlameList.Flame.Length
        Stage = FlameAgeStage(FlameList.Flame[i].BirthMs,Now)
        if Stage > FLAME_LIFE_MAX_STAGE
            FlameDenseRemove(FlameList,i)
        else
            FlameList.Flame[i].LifeCycle = Stage
            i = i+1
        endif
    endwhile
endfunction



//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function FlameDraw(Flame ref as TFlame,ProtoFlame ref as TProtoFlame)
    local Stage as integer
    local SpriteID as integer
    local Data as TSpriteData
    Stage = Flame.LifeCycle
    if Stage >= 0 and Stage <= FlameStageSprites.Length
        SpriteID = FlameStageSprites[Stage]
        if SpriteID > 0
            SetSpriteAngle(SpriteID,Flame.DrawAngle)
            SetSpritePositionByOffset(SpriteID,Flame.RenderPosition.x,Flame.RenderPosition.y)
            DrawSprite(SpriteID)
            exitfunction
        endif
    endif
    if FramePerfActive = TRUE or DiagnosticBaseLevel = 0 then FlameStageSpriteFallbacks = FlameStageSpriteFallbacks+1
    Data.Center = TRUE
    Data.Scale = FlameStageScale[Stage]
    Data.Color = FlameStageColor[Stage]
    Data.Angle = Flame.DrawAngle
    Data.Position = Flame.RenderPosition
    SpriteDraw(ProtoFlame.AnimFlame.Sprite,Data)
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
    local Count as integer
    Count = FlameList.Flame.Length+1
endfunction Count

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------


