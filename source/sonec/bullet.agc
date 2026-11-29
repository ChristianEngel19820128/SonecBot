
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Bullet modifications: normal ammunition remains the default for all existing callers.
#constant BULLET_MOD_STANDARD 0
#constant BULLET_MOD_EXPLOSIVE 1
#constant BULLET_EXPLOSIVE_FUSE_MIN_MS 175
#constant BULLET_EXPLOSIVE_FUSE_MAX_MS 200
#constant BULLET_EXPLOSIVE_EXPLOSION_TYPE 3

function ProtoBulletLoad(ProtoBullet ref as TProtoBullet,File ref as TFilePath)
	
	local i as integer
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoBullet.FromJson(ReadFileString(File))
		
		if ImageLoad(ProtoBullet.AnimBullet.Image) = TRUE
			SpriteLoad(ProtoBullet.AnimBullet)
		endif
		
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletInit(BulletList ref as TBulletList)
	
	BulletList.Bullet.Length = -1
	BulletList.FirstFree = 0
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// World-space AABB enclosing the sprite at its current rotation.
// For the old 90/270 degree shots this has the same bounds as before.
// It is not a swept segment test or pixel-perfect oriented collision.
function BulletCollisionBoundsCalculate(Bullet ref as TBullet)
	local HalfImageWidth as float
	local HalfImageHeight as float
	local ExtentX as float
	local ExtentY as float
	local c as float
	local sn as float

	HalfImageWidth = Bullet.ObjectData.Size.Width*0.5
	HalfImageHeight = Bullet.ObjectData.Size.Height*0.5
	c = Cos(Bullet.SpriteData.Angle)
	sn = Sin(Bullet.SpriteData.Angle)
	ExtentX = abs(HalfImageWidth*c) + abs(HalfImageHeight*sn)
	ExtentY = abs(HalfImageWidth*sn) + abs(HalfImageHeight*c)

	Bullet.CollisionData.Position1.x = Bullet.ObjectData.Position.x - ExtentX
	Bullet.CollisionData.Position1.y = Bullet.ObjectData.Position.y - ExtentY
	Bullet.CollisionData.Position2.x = Bullet.ObjectData.Position.x + ExtentX
	Bullet.CollisionData.Position2.y = Bullet.ObjectData.Position.y + ExtentY
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletNew(Bullet ref as TBullet,ProtoBullet ref as TProtoBullet,World ref as TWorld,Position ref as TPosition,Angle as float,Radius as float,CollisionType as integer,Now as integer)
	
	Speed as TPosition
	
	Bullet.Enabled = TRUE
    DamageOriginStart(Bullet.BulletData.DamageOrigin,DAMAGE_OBJECT_UNKNOWN,0,DAMAGE_SOURCE_BULLET)
    if CollisionType = TYPEPLAYERONE then Bullet.BulletData.DamageOrigin.OwnerKind = DAMAGE_OBJECT_SONEC
    WeaponDepthReset(Bullet.WeaponDepth)
	Bullet.Modification = BULLET_MOD_STANDARD
	Bullet.ExplodeAtMs = 0
	TimeSet(Bullet.ObjectData.MoveTimer,10,10)
	TimeReset(Bullet.ObjectData.MoveTimer,Now)
	
	Bullet.ObjectData.Position = Position
	CalcPosition(Bullet.ObjectData.Position,Angle,Radius)
	Bullet.PreviousPosition = Bullet.ObjectData.Position
	Bullet.OutsideWorld = FALSE
	Bullet.SonecSweepStartMs = Now
	Bullet.SonecSweepEndMs = Now
	Bullet.SonecSweepReady = TRUE
	
	Bullet.ObjectData.MoveSpeedMax.x = 0
	Bullet.ObjectData.MoveSpeedMax.y = 0
	
	Speed.x = 0
	Speed.y = 0
	CalcPosition(Speed,Angle,3)

	Bullet.ObjectData.MoveSpeed.x = Speed.x
	Bullet.ObjectData.MoveSpeed.y = Speed.y

	Bullet.ObjectData.MoveAcceleration.x = 0
	Bullet.ObjectData.MoveAcceleration.y = 0
	
	Bullet.ObjectData.MoveAlignment.x = 0
	Bullet.ObjectData.MoveAlignment.y = 0
	
	Bullet.SpriteData.Angle = Angle
	Bullet.SpriteData.Center = TRUE
	Bullet.SpriteData.Scale = 1
		
	ColorSet(Bullet.SpriteData.Color,255,255,255,255)
	
	Bullet.ObjectData.Size.Width = GetImageWidth(ProtoBullet.AnimBullet.Image.ID)*Bullet.SpriteData.Scale
	Bullet.ObjectData.Size.Height = GetImageHeight(ProtoBullet.AnimBullet.Image.ID)*Bullet.SpriteData.Scale

	if Bullet.ObjectData.Size.Width > Bullet.ObjectData.Size.Height
		Bullet.ObjectData.Radius = Bullet.ObjectData.Size.Width * 0.5
	else
		Bullet.ObjectData.Radius = Bullet.ObjectData.Size.Height * 0.5
	endif
	
	SpritePositionCalc(Bullet.SpriteData.Position,Bullet.ObjectData.Position,World.Position)
	
	Bullet.CollisionData.CollisionType = CollisionType
	Bullet.BulletData.BulletType = 1
	Bullet.BulletData.Damage = 25
	
	BulletCollisionBoundsCalculate(Bullet)
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Return the actual inserted/reused slot; callers may ignore the result.
function BulletAdd(BulletList ref as TBulletList,ProtoBullet ref as TProtoBullet,World ref as TWorld,Position ref as TPosition,Angle as float,Radius as float,CollisionType as integer,Now as integer)
	
	local Found as integer
	local i as integer
	local Bullet as TBullet
		
	BulletNew(Bullet,ProtoBullet,World,Position,Angle,Radius,CollisionType,Now)
	
	Found = FALSE
	i = BulletList.FirstFree
	while Found = FALSE and i <= BulletList.Bullet.Length
		if BulletList.Bullet[i].Enabled = FALSE
			Found = TRUE
		else
			i = i+1
		endif
	endwhile
	
	if Found = FALSE
		BulletList.Bullet.Insert(Bullet)
		BulletList.FirstFree = BulletList.Bullet.Length
        i = BulletList.Bullet.Length
	else
		BulletList.Bullet[i] = Bullet
		BulletList.FirstFree = i+1
	endif
	
endfunction i

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Configure exactly the bullet slot returned by BulletAdd.
function BulletSetModification(BulletList ref as TBulletList,Index as integer,Modification as integer,Now as integer)
    if Index < 0 or Index > BulletList.Bullet.Length then exitfunction
    if BulletList.Bullet[Index].Enabled = FALSE then exitfunction
    BulletList.Bullet[Index].Modification = Modification
    if Modification = BULLET_MOD_EXPLOSIVE
        BulletList.Bullet[Index].ExplodeAtMs = Now+Random(BULLET_EXPLOSIVE_FUSE_MIN_MS,BULLET_EXPLOSIVE_FUSE_MAX_MS)
    else
        BulletList.Bullet[Index].ExplodeAtMs = 0
    endif
endfunction

// Fuse detonations use the existing explosion system and its damage rules.
// BulletMove stops explosive rounds at the deadline; call after Sonec impact checks.
function BulletExplosiveFuses(BulletList ref as TBulletList,Game ref as TGame,Now as integer)
    local i as integer
    for i = 0 to BulletList.Bullet.Length
        if BulletList.Bullet[i].Enabled = TRUE and BulletList.Bullet[i].Modification = BULLET_MOD_EXPLOSIVE
            if Now >= BulletList.Bullet[i].ExplodeAtMs and BulletList.Bullet[i].OutsideWorld = FALSE
                ExplosionAddAttributed(Game.ExplosionList,Game.ProtoExplosion,Game,BULLET_EXPLOSIVE_EXPLOSION_TYPE,BulletList.Bullet[i].ObjectData.Position,Now,BulletList.Bullet[i].BulletData.DamageOrigin)
                BulletDelete(BulletList,i)
            endif
        endif
    next i
endfunction

function BulletDelete(BulletList ref as TBulletList,Index as integer)
	
	BulletList.Bullet[Index].Enabled = FALSE
	if BulletList.FirstFree > Index
		BulletList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// K1d: two body circles are the active enemy-bullet hitbox.
// Change the switch to 0 to restore the proven K1c single-circle damage path.
#constant SONEC_TWO_CIRCLE_TEST 1
#constant SONEC_TWO_CIRCLE_DAMAGE 1
global SonecTwoCircleChecks as integer
global SonecTwoCircleBoth as integer
global SonecTwoCircleOldOnly as integer
global SonecTwoCircleNewOnly as integer
// F3 only controls the visible outlines; comparison remains active.
global SonecCollisionDebugVisible as integer
// Debug-only: track each circle independently; both can light up on one sweep.
#constant SONEC_COLLISION_DEBUG_HIT_MS 200
global SonecCollisionDebugHitUntil0 as integer
global SonecCollisionDebugHitUntil1 as integer

// Preserve strict hit geometry and the legacy diagnostic comparison.
function BulletSonecCircleEntry(Bullet ref as TBullet,Sonec ref as TSonec,CircleIndex as integer)
    local Entry as float
    Entry = SonecDamageSweepEntry(Sonec,Bullet.PreviousPosition,Bullet.ObjectData.Position,Bullet.SonecSweepStartMs,Bullet.SonecSweepEndMs,CircleIndex,0,0,TRUE)
endfunction Entry

function BulletCollide(BulletList ref as TBulletList,Sonec ref as TSonec,Shield ref as TShield,Game ref as TGame,Now as integer)
    local i as integer
    local Impact as TPosition
    local Entry as float
    local OldEntry as float
    local UpperEntry as float
    local LowerEntry as float
    local NewEntry as float
    local BestEntry as float
    local BestType as integer
    local BestIndex as integer
    local k as integer
    local TargetEntry as float

    local FirstSlot as integer
    local LastSlot as integer
    FirstSlot = CollisionEventLoopFirst()
    LastSlot = CollisionEventLoopLast(BulletList.Bullet.Length)
    if FirstSlot < 0 or LastSlot > BulletList.Bullet.Length then exitfunction
    for i = FirstSlot to LastSlot
        if BulletList.Bullet[i].Enabled = TRUE and CollisionEventSourceAllowed(PROJECTILE_EVENT_ENEMY_BULLET,i)
            if BulletList.Bullet[i].CollisionData.CollisionType = TYPEENEMY and BulletList.Bullet[i].SonecSweepReady = TRUE
                local OldHit as integer
                local NewHit as integer
                local DamageHit as integer
                OldHit = FALSE
                NewHit = FALSE
                DamageHit = FALSE
                OldEntry = -1.0
                NewEntry = -1.0
                UpperEntry = -1.0
                LowerEntry = -1.0
                if SONEC_TWO_CIRCLE_TEST = 1
                    OldEntry = BulletSonecCircleEntry(BulletList.Bullet[i],Sonec,-1)
                    UpperEntry = BulletSonecCircleEntry(BulletList.Bullet[i],Sonec,0)
                    LowerEntry = BulletSonecCircleEntry(BulletList.Bullet[i],Sonec,1)
                    NewEntry = UpperEntry
                    if LowerEntry >= 0 and (NewEntry < 0 or LowerEntry < NewEntry) then NewEntry = LowerEntry
                    if OldEntry >= 0 then OldHit = TRUE
                    if NewEntry >= 0 then NewHit = TRUE
                    if ProjectileEventMode = 0 or ProjectileEventFirstScan = TRUE
                    SonecTwoCircleChecks = SonecTwoCircleChecks+1
                    if OldHit = TRUE and NewHit = TRUE then SonecTwoCircleBoth = SonecTwoCircleBoth+1
                    if OldHit = TRUE and NewHit = FALSE then SonecTwoCircleOldOnly = SonecTwoCircleOldOnly+1
                    if OldHit = FALSE and NewHit = TRUE then SonecTwoCircleNewOnly = SonecTwoCircleNewOnly+1
                    endif
                endif
                if SONEC_TWO_CIRCLE_DAMAGE = 1 and SONEC_TWO_CIRCLE_TEST = 1
                    DamageHit = NewHit
                    Entry = NewEntry
                else
                    if SONEC_TWO_CIRCLE_TEST = 0 then OldEntry = BulletSonecCircleEntry(BulletList.Bullet[i],Sonec,-1)
                    Entry = OldEntry
                    if Entry >= 0 then DamageHit = TRUE
                endif
                BestEntry = 2
                BestType = 0
                BestIndex = -1
                if DamageHit = TRUE
                    BestEntry = Entry
                    BestType = 1
                endif
                for k = 0 to Game.MineList.Mine.Length
                    if Game.MineList.Mine[k].Enabled = TRUE
                        TargetEntry = BulletMineSweepEntry(BulletList.Bullet[i],Game.MineList.Mine[k])
                        if TargetEntry >= 0 and TargetEntry < BestEntry
                            BestEntry = TargetEntry
                            BestType = 2
                            BestIndex = k
                        endif
                    endif
                next k
                for k = 0 to Game.SimpleMineList.Mine.Length
                    if Game.SimpleMineList.Mine[k].Enabled = TRUE
                        TargetEntry = BulletMineSweepEntry(BulletList.Bullet[i],Game.SimpleMineList.Mine[k])
                        if TargetEntry >= 0 and TargetEntry < BestEntry
                            BestEntry = TargetEntry
                            BestType = 3
                            BestIndex = k
                        endif
                    endif
                next k
                for k = 0 to Game.ChestList.Chest.Length
                    if Game.ChestList.Chest[k].Enabled = TRUE and WeaponDepthAllows(BulletList.Bullet[i].WeaponDepth,Game.PlateList,Game.ChestList.Chest[k].CollisionData.Index,Game.ChestList.Chest[k].IsBackground) = TRUE
                        TargetEntry = CollisionBulletBoxEntry(BulletList.Bullet[i],Game.ChestList.Chest[k].CollisionData.Position1,Game.ChestList.Chest[k].CollisionData.Position2,DAMAGE_OBJECT_CHEST,Game.ChestList.Chest[k].FlameTargetId,0)
                        if TargetEntry >= 0 and TargetEntry < BestEntry
                            BestEntry = TargetEntry
                            BestType = 4
                            BestIndex = k
                        endif
                    endif
                next k
                if CollisionEventAccept(PROJECTILE_EVENT_ENEMY_BULLET,i,BestIndex,BestType,BulletList.Bullet[i].SonecSweepStartMs,BulletList.Bullet[i].SonecSweepEndMs,BestEntry)
                if BestType = 2
                    DamageApplyDelayedHealth(Game.MineList.Mine[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SMART_MINE,Game.MineList.Mine[BestIndex].FlameTargetId)
                    ColorSet(Game.MineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                    BulletDelete(BulletList,i)
                endif
                if BestType = 3
                    DamageApplyDelayedHealth(Game.SimpleMineList.Mine[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SIMPLE_MINE,Game.SimpleMineList.Mine[BestIndex].FlameTargetId)
                    ColorSet(Game.SimpleMineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                    BulletDelete(BulletList,i)
                endif
                if BestType = 4
                    DamageApplyDelayedHealth(Game.ChestList.Chest[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_CHEST,Game.ChestList.Chest[BestIndex].FlameTargetId)
                    ColorSet(Game.ChestList.Chest[BestIndex].SpriteData.Color,255,0,0,255)
                    BulletDelete(BulletList,i)
                endif
                if BestType = 1
                    // Diagnostic only: identify which body circle(s) the active sweep touched.
                    if SONEC_TWO_CIRCLE_TEST = 1 and SONEC_TWO_CIRCLE_DAMAGE = 1
                        local DebugHitUntil as integer
                        DebugHitUntil = GetMilliseconds() + SONEC_COLLISION_DEBUG_HIT_MS
                        if UpperEntry >= 0 then SonecCollisionDebugHitUntil0 = DebugHitUntil
                        if LowerEntry >= 0 then SonecCollisionDebugHitUntil1 = DebugHitUntil
                    endif
                    // Explosive rounds use area damage instead of a second direct-hit damage event.
                    if BulletList.Bullet[i].Modification = BULLET_MOD_EXPLOSIVE
                        // Entry refers to the original world-space segment.
                        Impact = BulletList.Bullet[i].ObjectData.Position
                        if Entry >= 0
                            Impact.x = BulletList.Bullet[i].PreviousPosition.x+(Impact.x-BulletList.Bullet[i].PreviousPosition.x)*Entry
                            Impact.y = BulletList.Bullet[i].PreviousPosition.y+(Impact.y-BulletList.Bullet[i].PreviousPosition.y)*Entry
                        endif
                        BulletDelete(BulletList,i)
                        ExplosionAddAttributed(Game.ExplosionList,Game.ProtoExplosion,Game,BULLET_EXPLOSIVE_EXPLOSION_TYPE,Impact,Now,BulletList.Bullet[i].BulletData.DamageOrigin)
                    else
                    // Keep the established proportional shield protection and health damage.
                    local HealthBeforeHit as integer
    local DamageResult as TDamageResult
                    HealthBeforeHit = Sonec.Health.State
                    DamageApplySonec(Sonec,Shield,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,0,Now,DamageResult)
                    if Sonec.Health.State < HealthBeforeHit then SonecHitFlashUntil = Now + SONEC_HIT_FLASH_MS
                    BulletDelete(BulletList,i)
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

// B01: unused legacy collision path removed (BulletCollideOrbs).

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// B01: unused legacy collision path removed (BulletCollideWalkers).

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// K1: earliest contact along the bullet's last movement segment against
// a stationary mine circle at the currently sampled position.
// Returns -1 on miss, otherwise entry fraction [0,1] for nearest-hit ordering.
// No hitbox enlargement: retain the existing bullet + mine radii.
function BulletMineSweepEntry(Bullet ref as TBullet,Mine ref as TMine)
    local Entry as float
    Entry = CollisionMineEntry(Bullet.PreviousPosition,Bullet.ObjectData.Position,Bullet.SonecSweepStartMs,Bullet.SonecSweepEndMs,Bullet.ObjectData.Radius,Mine)
endfunction Entry

// K1b: earliest intersection of a moving bullet center with an AABB.
// The bullet radius expands the target bounds; this is a conservative
// swept-circle/AABB approximation, not a pixel-perfect sprite collision.
// Return -1 for a miss or the first segment entry fraction [0,1].
function BulletBoxSweepEntry(Bullet ref as TBullet,BoxMin ref as TPosition,BoxMax ref as TPosition)
    local Dx as float
    local Dy as float
    local MinX as float
    local MaxX as float
    local MinY as float
    local MaxY as float
    local NearTime as float
    local FarTime as float
    local AxisNear as float
    local AxisFar as float
    local Temp as float
    local Entry as float

    Entry = -1
    MinX = BoxMin.x - Bullet.ObjectData.Radius
    MaxX = BoxMax.x + Bullet.ObjectData.Radius
    MinY = BoxMin.y - Bullet.ObjectData.Radius
    MaxY = BoxMax.y + Bullet.ObjectData.Radius
    Dx = Bullet.ObjectData.Position.x - Bullet.PreviousPosition.x
    Dy = Bullet.ObjectData.Position.y - Bullet.PreviousPosition.y
    NearTime = 0
    FarTime = 1

    if Dx = 0
        if Bullet.PreviousPosition.x < MinX or Bullet.PreviousPosition.x > MaxX then exitfunction Entry
    else
        AxisNear = (MinX-Bullet.PreviousPosition.x)/Dx
        AxisFar = (MaxX-Bullet.PreviousPosition.x)/Dx
        if AxisNear > AxisFar
            Temp = AxisNear
            AxisNear = AxisFar
            AxisFar = Temp
        endif
        if AxisNear > NearTime then NearTime = AxisNear
        if AxisFar < FarTime then FarTime = AxisFar
    endif

    if Dy = 0
        if Bullet.PreviousPosition.y < MinY or Bullet.PreviousPosition.y > MaxY then exitfunction Entry
    else
        AxisNear = (MinY-Bullet.PreviousPosition.y)/Dy
        AxisFar = (MaxY-Bullet.PreviousPosition.y)/Dy
        if AxisNear > AxisFar
            Temp = AxisNear
            AxisNear = AxisFar
            AxisFar = Temp
        endif
        if AxisNear > NearTime then NearTime = AxisNear
        if AxisFar < FarTime then FarTime = AxisFar
    endif

    if NearTime <= FarTime and FarTime >= 0 and NearTime <= 1
        Entry = NearTime
    endif
endfunction Entry

// K1b: choose one earliest player-bullet hit across ALL supported targets.
// Tie priority is stable: orb, Walker turret, intelligent mine, simple mine,
// chest. Enemy bullets continue to use their existing collision functions.
// Earliest sampled center hit against the approved Flarak/Flak shapes.
// Sample at <= 2px intervals to avoid tunneling through the narrow stem.
function BulletFlarakSweepEntry(Bullet ref as TBullet,F ref as TFlarak,World ref as TWorld)
    local Contact as TProjectileContact
    local StartMs as integer
    local Entry as float
    StartMs = Bullet.SonecSweepStartMs
    if Bullet.SonecSweepReady = FALSE and StartMs < SonecDamageFrameStartMs then StartMs = SonecDamageFrameStartMs
    Entry = CollisionFlarakEntry(Bullet.PreviousPosition,Bullet.ObjectData.Position,StartMs,Bullet.SonecSweepEndMs,0,0,F,World,Contact,FALSE)
endfunction Entry

function BulletCollidePlayerTargets(BulletList ref as TBulletList,OrbList ref as TOrbList,WalkerList ref as TWalkerList,MineList ref as TMineList,SimpleMineList ref as TMineList,ChestList ref as TChestList,Drone ref as TDrone,Game ref as TGame,Now as integer)
    local i as integer
    local k as integer
    local BestType as integer
    local BestIndex as integer
    local BestEntry as float
    local Entry as float
    local DroneMin as TPosition
    local DroneMax as TPosition
    local StartMs as integer
    local Impact as TPosition

    local FirstSlot as integer
    local LastSlot as integer
    FirstSlot = CollisionEventLoopFirst()
    LastSlot = CollisionEventLoopLast(BulletList.Bullet.Length)
    if FirstSlot < 0 or LastSlot > BulletList.Bullet.Length then exitfunction
    for i = FirstSlot to LastSlot
        if BulletList.Bullet[i].Enabled = TRUE and BulletList.Bullet[i].CollisionData.CollisionType = TYPEPLAYERONE and CollisionEventSourceAllowed(PROJECTILE_EVENT_PLAYER_BULLET,i)
            BestType = 0
            BestIndex = -1
            BestEntry = 2
            StartMs = BulletList.Bullet[i].SonecSweepStartMs
            if BulletList.Bullet[i].SonecSweepReady = FALSE and StartMs < SonecDamageFrameStartMs then StartMs = SonecDamageFrameStartMs
            // Preserve old tie priority: intercepted bombs, rockets, then bodies.
            for k = 0 to Game.Bomber.Bomb.Length
                if Game.Bomber.Bomb[k].Enabled = TRUE
                    Entry = CollisionTimedCircleEntry(BulletList.Bullet[i].PreviousPosition,BulletList.Bullet[i].ObjectData.Position,StartMs,BulletList.Bullet[i].SonecSweepEndMs,Game.Bomber.Bomb[k].PreviousPosition,Game.Bomber.Bomb[k].Position,Game.Bomber.Bomb[k].SweepStartMs,Game.Bomber.Bomb[k].LastMoveMs,BOMBER_BOMB_SHOT_RADIUS+BulletList.Bullet[i].ObjectData.Radius)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 9
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to FlarakList.Length
                Entry = FlarakRocketBulletEntry(FlarakList[k].Rocket1,BulletList.Bullet[i])
                if Entry >= 0 and Entry < BestEntry
                    BestEntry = Entry
                    BestType = 10
                    BestIndex = k
                endif
                Entry = FlarakRocketBulletEntry(FlarakList[k].Rocket2,BulletList.Bullet[i])
                if Entry >= 0 and Entry < BestEntry
                    BestEntry = Entry
                    BestType = 11
                    BestIndex = k
                endif
            next k

            for k = 0 to OrbList.Orb.Length
                if OrbList.Orb[k].Enabled = TRUE
                    Entry = CollisionBulletBoxEntry(BulletList.Bullet[i],OrbList.Orb[k].CollisionData.Position1,OrbList.Orb[k].CollisionData.Position2,DAMAGE_OBJECT_ORB,OrbList.Orb[k].FlameTargetId,0)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 1
                        BestIndex = k
                    endif
                endif
            next k

            for k = 0 to WalkerList.Walker.Length
                if WalkerList.Walker[k].Enabled = TRUE and WeaponDepthAllows(BulletList.Bullet[i].WeaponDepth,Game.PlateList,WalkerList.Walker[k].PlateIndex,FALSE) = TRUE
                    Entry = CollisionBulletBoxEntry(BulletList.Bullet[i],WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,WalkerList.Walker[k].WalkerCollisionData.Tower.Position2,DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId,0)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 2
                        BestIndex = k
                    endif
                endif
            next k

            for k = 0 to MineList.Mine.Length
                if MineList.Mine[k].Enabled = TRUE
                    Entry = BulletMineSweepEntry(BulletList.Bullet[i],MineList.Mine[k])
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 3
                        BestIndex = k
                    endif
                endif
            next k

            for k = 0 to SimpleMineList.Mine.Length
                if SimpleMineList.Mine[k].Enabled = TRUE
                    Entry = BulletMineSweepEntry(BulletList.Bullet[i],SimpleMineList.Mine[k])
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 4
                        BestIndex = k
                    endif
                endif
            next k

            for k = 0 to ChestList.Chest.Length
                if ChestList.Chest[k].Enabled = TRUE and WeaponDepthAllows(BulletList.Bullet[i].WeaponDepth,Game.PlateList,ChestList.Chest[k].CollisionData.Index,ChestList.Chest[k].IsBackground) = TRUE
                    Entry = CollisionBulletBoxEntry(BulletList.Bullet[i],ChestList.Chest[k].CollisionData.Position1,ChestList.Chest[k].CollisionData.Position2,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId,0)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 5
                        BestIndex = k
                    endif
                endif
            next k

            // Drone joins the same nearest-hit sweep as all other player targets.
            if Drone.Enabled = TRUE
                DroneMin.x = Drone.Position.x-23
                DroneMin.y = Drone.Position.y-15
                DroneMax.x = Drone.Position.x+23
                DroneMax.y = Drone.Position.y+15
                Entry = CollisionBulletBoxEntry(BulletList.Bullet[i],DroneMin,DroneMax,DAMAGE_OBJECT_DRONE,Drone.FlameTargetId,0)
                if Entry >= 0 and Entry < BestEntry
                    BestEntry = Entry
                    BestType = 6
                endif
            endif

            // Include deployed Flarak/Flak in the same nearest-hit decision.
            for k = 0 to FlarakList.Length
                if FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE and WeaponDepthAllows(BulletList.Bullet[i].WeaponDepth,Game.PlateList,FlarakList[k].PlateIndex,FALSE) = TRUE
                    Entry = BulletFlarakSweepEntry(BulletList.Bullet[i],FlarakList[k],Game.World)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 7
                        BestIndex = k
                    endif
                endif
            next k

            // Both rectangles participate in the same nearest-hit sweep, including wrecks.
            for k = 0 to JumppodList.Length
                if JumppodList[k].Enabled = TRUE and WeaponDepthAllows(BulletList.Bullet[i].WeaponDepth,Game.PlateList,JumppodList[k].PlateIndex,FALSE) = TRUE
                    Entry = JumppodBulletEntry(BulletList.Bullet[i],JumppodList[k])
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 8
                        BestIndex = k
                    endif
                endif
            next k
            if Game.Bomber.Enabled = TRUE
                DroneMin.x = Game.Bomber.Position.x-BOMBER_HIT_HALF_WIDTH
                DroneMin.y = Game.Bomber.Position.y-BOMBER_HIT_HALF_HEIGHT
                DroneMax.x = Game.Bomber.Position.x+BOMBER_HIT_HALF_WIDTH
                DroneMax.y = Game.Bomber.Position.y+BOMBER_HIT_HALF_HEIGHT
                Entry = CollisionBulletBoxEntry(BulletList.Bullet[i],DroneMin,DroneMax,DAMAGE_OBJECT_BOMBER,Game.Bomber.FlameTargetId,0)
                if Entry >= 0 and Entry < BestEntry
                    BestEntry = Entry
                    BestType = 12
                endif
            endif
            if CollisionEventAccept(PROJECTILE_EVENT_PLAYER_BULLET,i,BestIndex,BestType,StartMs,BulletList.Bullet[i].SonecSweepEndMs,BestEntry)
            if BestType = 9
                Impact = CollisionTargetAtEntry(Game.Bomber.Bomb[BestIndex].PreviousPosition,Game.Bomber.Bomb[BestIndex].Position,Game.Bomber.Bomb[BestIndex].SweepStartMs,Game.Bomber.Bomb[BestIndex].LastMoveMs,StartMs,BulletList.Bullet[i].SonecSweepEndMs,BestEntry)
                Game.Bomber.Bomb[BestIndex].Enabled = FALSE
                ExplosionAddAttributed(Game.ExplosionList,Game.ProtoExplosion,Game,1,Impact,Now,BulletList.Bullet[i].BulletData.DamageOrigin)
                BulletDelete(BulletList,i)
            endif
            if BestType = 10
                FlarakRocketInterceptSweep(FlarakList[BestIndex].Rocket1,Game,Now,BulletList.Bullet[i].BulletData.DamageOrigin,StartMs,BulletList.Bullet[i].SonecSweepEndMs,BestEntry)
                FlarakMarkFree(BestIndex)
                BulletDelete(BulletList,i)
            endif
            if BestType = 11
                FlarakRocketInterceptSweep(FlarakList[BestIndex].Rocket2,Game,Now,BulletList.Bullet[i].BulletData.DamageOrigin,StartMs,BulletList.Bullet[i].SonecSweepEndMs,BestEntry)
                FlarakMarkFree(BestIndex)
                BulletDelete(BulletList,i)
            endif
            if BestType = 12
                BomberTakeDamage(Game.Bomber,Game,BulletList.Bullet[i].BulletData.Damage,Now,BulletList.Bullet[i].BulletData.DamageOrigin)
                BulletDelete(BulletList,i)
            endif
            if BestType = 8
                JumppodApplyDamage(BestIndex,Game,BulletList.Bullet[i].BulletData.Damage,Now,BulletList.Bullet[i].BulletData.DamageOrigin)
                BulletDelete(BulletList,i)
            endif
            if BestType = 7
                FlarakApplyDamage(FlarakList[BestIndex],Game,BulletList.Bullet[i].BulletData.Damage,Now,BulletList.Bullet[i].BulletData.DamageOrigin)
                BulletDelete(BulletList,i)
            endif
            if BestType = 1
                DamageApplyDelayedHealth(OrbList.Orb[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_ORB,OrbList.Orb[BestIndex].FlameTargetId)
                ColorSet(OrbList.Orb[BestIndex].SpriteData.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
            if BestType = 2
                DamageApplyDelayedHealth(WalkerList.Walker[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_WALKER,WalkerList.Walker[BestIndex].FlameTargetId)
                WalkerList.Walker[BestIndex].HitFlashUntil = Now + 150
                ColorSet(WalkerList.Walker[BestIndex].WalkerSpriteData.Tower.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
            if BestType = 3
                DamageApplyDelayedHealth(MineList.Mine[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SMART_MINE,MineList.Mine[BestIndex].FlameTargetId)
                ColorSet(MineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
            if BestType = 4
                DamageApplyDelayedHealth(SimpleMineList.Mine[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SIMPLE_MINE,SimpleMineList.Mine[BestIndex].FlameTargetId)
                ColorSet(SimpleMineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
            if BestType = 6
                DroneTakeDamage(Drone,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin)
                BulletDelete(BulletList,i)
            endif
            if BestType = 5
                DamageApplyDelayedHealth(ChestList.Chest[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_CHEST,ChestList.Chest[BestIndex].FlameTargetId)
                ColorSet(ChestList.Chest[BestIndex].SpriteData.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
            endif
        endif
    next i
endfunction

// One scan across BOTH mine types ensures the nearest valid hit wins, even
// when an intelligent and a simple mine lie on the same bullet trajectory.
// Enemy bullets retain their prior endpoint-circle behavior for this K1 step.
function BulletCollideMines(BulletList ref as TBulletList,MineList ref as TMineList,SimpleMineList ref as TMineList)
    local i as integer
    local k as integer
    local BestType as integer
    local BestIndex as integer
    local BestEntry as float
    local Entry as float
    local Radius as float

    for i = 0 to BulletList.Bullet.Length
        if BulletList.Bullet[i].Enabled = TRUE
            BestType = 0
            BestIndex = -1
            BestEntry = 2

            for k = 0 to MineList.Mine.Length
                if MineList.Mine[k].Enabled = TRUE
                    Entry = -1
                    if BulletList.Bullet[i].CollisionData.CollisionType = TYPEPLAYERONE
                        Entry = BulletMineSweepEntry(BulletList.Bullet[i],MineList.Mine[k])
                    else
                        Radius = CalcRadius(BulletList.Bullet[i].ObjectData.Position,MineList.Mine[k].ObjectData.Position)
                        if Radius < BulletList.Bullet[i].ObjectData.Radius + MineList.Mine[k].ObjectData.Radius then Entry = 1
                    endif
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 1
                        BestIndex = k
                    endif
                endif
            next k

            for k = 0 to SimpleMineList.Mine.Length
                if SimpleMineList.Mine[k].Enabled = TRUE
                    Entry = -1
                    if BulletList.Bullet[i].CollisionData.CollisionType = TYPEPLAYERONE
                        Entry = BulletMineSweepEntry(BulletList.Bullet[i],SimpleMineList.Mine[k])
                    else
                        Radius = CalcRadius(BulletList.Bullet[i].ObjectData.Position,SimpleMineList.Mine[k].ObjectData.Position)
                        if Radius < BulletList.Bullet[i].ObjectData.Radius + SimpleMineList.Mine[k].ObjectData.Radius then Entry = 1
                    endif
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 2
                        BestIndex = k
                    endif
                endif
            next k

            if BestType = 1
                DamageApplyDelayedHealth(MineList.Mine[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SMART_MINE,MineList.Mine[BestIndex].FlameTargetId)
                ColorSet(MineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
            if BestType = 2
                DamageApplyDelayedHealth(SimpleMineList.Mine[BestIndex].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SIMPLE_MINE,SimpleMineList.Mine[BestIndex].FlameTargetId)
                ColorSet(SimpleMineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                BulletDelete(BulletList,i)
            endif
        endif
    next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletCollideChest(BulletList ref as TBulletList,ChestList ref as TChestList,PlateList ref as TPlateList)
	
	local i as integer
	local k as integer
	local Radius as float
	
	for i = 0 to BulletList.Bullet.Length
		if BulletList.Bullet[i].Enabled = TRUE
			for k = 0 to ChestList.Chest.Length
				if ChestList.Chest[k].Enabled = TRUE and WeaponDepthAllows(BulletList.Bullet[i].WeaponDepth,PlateList,ChestList.Chest[k].CollisionData.Index,ChestList.Chest[k].IsBackground) = TRUE
					if BulletList.Bullet[i].Enabled = TRUE and CollisionBulletBoxEntry(BulletList.Bullet[i],ChestList.Chest[k].CollisionData.Position1,ChestList.Chest[k].CollisionData.Position2,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId,0) >= 0
						DamageApplyDelayedHealth(ChestList.Chest[k].Health,BulletList.Bullet[i].BulletData.Damage,BulletList.Bullet[i].BulletData.DamageOrigin,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId)
						BulletDelete(BulletList,i)
						ColorSet(ChestList.Chest[k].SpriteData.Color,255,0,0,255)
					endif
				endif
			next k
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletMove(Bullet ref as TBullet,World ref as TWorld,Now as integer)

    local MoveUntil as integer
    local MoveDue as integer
    local StepRange as float
    local TimerDeltaMs as integer
	if Bullet.Enabled = TRUE
		// Always preserve a single-segment sweep, also when the 10-ms gate is closed.
		Bullet.PreviousPosition = Bullet.ObjectData.Position
        MoveUntil = Now
        MoveDue = FALSE
        StepRange = 0
        Bullet.SonecSweepReady = FALSE
        Bullet.SonecSweepStartMs = Bullet.ObjectData.MoveTimer.Stamp
        Bullet.SonecSweepEndMs = Now
        if Bullet.Modification = BULLET_MOD_EXPLOSIVE and Now >= Bullet.ExplodeAtMs
            // A fuse inside this frame is an event on the path, not at the
            // overshot endpoint. Flush even a final sub-10ms movement.
            MoveUntil = Bullet.ExplodeAtMs
            if MoveUntil > Bullet.ObjectData.MoveTimer.Stamp
                StepRange = MoveUntil-Bullet.ObjectData.MoveTimer.Stamp
                if TimerLegacyMode = TRUE then StepRange = (MoveUntil-Bullet.ObjectData.MoveTimer.Stamp)*0.001*Bullet.ObjectData.MoveTimer.Range*Bullet.ObjectData.MoveTimer.Multiplier
                MoveDue = TRUE
            endif
        else
            TimerDeltaMs = TimeGetDelta(Bullet.ObjectData.MoveTimer,Now)
            if TimerDeltaMs > 0
                StepRange = TimerDeltaMs
                if TimerLegacyMode = TRUE then StepRange = Bullet.ObjectData.MoveTimer.CalcRange
                MoveDue = TRUE
            endif
        endif
        // Resolve a closed movement gate on its next actual step.
        // A newly spawned round may test only its current muzzle point.
        Bullet.SonecSweepEndMs = MoveUntil
        if MoveDue = TRUE or Bullet.SonecSweepStartMs = MoveUntil then Bullet.SonecSweepReady = TRUE
		if MoveDue = TRUE
			
			Bullet.ObjectData.Position.x = Bullet.ObjectData.Position.x + Bullet.ObjectData.MoveSpeed.x * StepRange
			Bullet.ObjectData.Position.y = Bullet.ObjectData.Position.y + Bullet.ObjectData.MoveSpeed.y * StepRange
			
			SpritePositionCalc(Bullet.SpriteData.Position,Bullet.ObjectData.Position,World.Position)
			
			BulletCollisionBoundsCalculate(Bullet)
			
			TimeReset(Bullet.ObjectData.MoveTimer,MoveUntil)
			
		endif
	endif

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletMoveAll(BulletList ref as TBulletList,World ref as TWorld,Now as integer)

	Local i as integer
	
	for i = 0 to BulletList.Bullet.Length
		if BulletList.Bullet[i].Enabled = TRUE
            if FramePerfActive = TRUE
                if BulletList.Bullet[i].CollisionData.CollisionType = TYPEENEMY
                    DetailPerfShotCounts[1] = DetailPerfShotCounts[1]+1
                    if BulletList.Bullet[i].BulletData.DamageOrigin.OwnerKind = DAMAGE_OBJECT_FLARAK then DetailPerfShotCounts[2] = DetailPerfShotCounts[2]+1
                else
                    DetailPerfShotCounts[3] = DetailPerfShotCounts[3]+1
                endif
            endif
			BulletMove(BulletList.Bullet[i],World,Now)
			BulletList.Bullet[i].OutsideWorld = FALSE
			if BulletList.Bullet[i].ObjectData.Position.y < -BulletList.Bullet[i].ObjectData.Size.Height
				BulletList.Bullet[i].OutsideWorld = TRUE
			else
				if BulletList.Bullet[i].ObjectData.Position.y > World.Size.Height+BulletList.Bullet[i].ObjectData.Size.Height
					BulletList.Bullet[i].OutsideWorld = TRUE
				else
					if BulletList.Bullet[i].ObjectData.Position.x > World.Size.Width+BulletList.Bullet[i].ObjectData.Size.Width
						BulletList.Bullet[i].OutsideWorld = TRUE
					else
						if BulletList.Bullet[i].ObjectData.Position.x < -BulletList.Bullet[i].ObjectData.Size.Width
							BulletList.Bullet[i].OutsideWorld = TRUE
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

function BulletCullAll(BulletList ref as TBulletList)
    local i as integer
    for i = 0 to BulletList.Bullet.Length
        if BulletList.Bullet[i].Enabled = TRUE and BulletList.Bullet[i].OutsideWorld = TRUE then BulletDelete(BulletList,i)
    next i
endfunction

function BulletDraw(Bullet ref as TBullet,ProtoBullet ref as TProtoBullet)

	if Bullet.Enabled = TRUE
		SpriteDraw(ProtoBullet.AnimBullet.Sprite,Bullet.SpriteData)
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletDrawAll(BulletList ref as TBulletList,ProtoBullet ref as TProtoBullet)
	
	local i as integer
	
	for i = 0 to BulletList.Bullet.Length
		BulletDraw(BulletList.Bullet[i],ProtoBullet)
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BulletCountAll(BulletList ref as TBulletList)
	
	local i as integer
	local Count as integer
	
	Count = 0
	
	for i = 0 to BulletList.Bullet.Length
		if BulletList.Bullet[i].Enabled = TRUE
			Count = Count +1
		endif
	next i
	
endfunction Count

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------






