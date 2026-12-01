// Launcher profile: reference range measured from the muzzle, not the player.
// Keep the same gravity in standing, crouching and airborne shots.
#constant GRENADE_LAUNCH_SPEED_PX_PER_MS 3.0
#constant GRENADE_LAUNCH_REFERENCE_RANGE_PX 675.0
#constant GRENADE_LAUNCH_DRAG_PER_MS 0.0
#constant GRENADE_STANDING_MUZZLE_OFFSET_Y -6.0

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ProtoGrenadeLoad(ProtoGrenade ref as TProtoGrenade,File ref as TFilePath)
	
	local i as integer
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoGrenade.FromJson(ReadFileString(File))
		
		if ImageLoad(ProtoGrenade.AnimGrenade.Image) = TRUE
			SpriteLoad(ProtoGrenade.AnimGrenade)
		endif
		
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeInit(GrenadeList ref as TGrenadeList)
	
	GrenadeList.Grenade.Length = -1
	GrenadeList.FirstFree = 0
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeNew(Grenade ref as TGrenade,ProtoGrenade ref as TProtoGrenade,World ref as TWorld,Position ref as TPosition,Angle as float,Radius as float,ReferenceMuzzleHeight as float,Now as integer)
	
	local Drop as float
	
	Grenade.Enabled = TRUE
    DamageOriginStart(Grenade.BulletData.DamageOrigin,DAMAGE_OBJECT_SONEC,0,DAMAGE_SOURCE_GRENADE)
	TimeSet(Grenade.ObjectData.MoveTimer,10,10)
	TimeReset(Grenade.ObjectData.MoveTimer,Now)
	
	Grenade.ObjectData.Position = Position
	CalcPosition(Grenade.ObjectData.Position,Angle,Radius)
	Grenade.PreviousPosition = Grenade.ObjectData.Position
	
	PhysicsLaunchVelocity(Grenade.ObjectData.MoveSpeed,Angle,GRENADE_LAUNCH_SPEED_PX_PER_MS)
	Grenade.ObjectData.MoveAcceleration.x = 0
	
	Grenade.ObjectData.MoveAlignment.x = 0
	Grenade.ObjectData.MoveAlignment.y = 0
	
	Grenade.SpriteData.Angle = Angle
	Grenade.SpriteData.Center = TRUE
	Grenade.SpriteData.Scale = 1
		
	ColorSet(Grenade.SpriteData.Color,255,255,255,255)
	
	Grenade.ObjectData.Size.Width = GetImageWidth(ProtoGrenade.AnimGrenade.Image.ID)*Grenade.SpriteData.Scale
	Grenade.ObjectData.Size.Height = GetImageHeight(ProtoGrenade.AnimGrenade.Image.ID)*Grenade.SpriteData.Scale

	// Existing horizontal grenade AABB uses image width as vertical size.
	Drop = ReferenceMuzzleHeight-Grenade.ObjectData.Size.Width*0.5
	if Drop < 1.0 then Drop = 1.0
	Grenade.ObjectData.MoveAcceleration.y = PhysicsHorizontalRangeGravity(Drop,GRENADE_LAUNCH_SPEED_PX_PER_MS,GRENADE_LAUNCH_REFERENCE_RANGE_PX)

	if Grenade.ObjectData.Size.Width > Grenade.ObjectData.Size.Height
		Grenade.ObjectData.Radius = Grenade.ObjectData.Size.Width * 0.5
	else
		Grenade.ObjectData.Radius = Grenade.ObjectData.Size.Height * 0.5
	endif
	
	SpritePositionCalc(Grenade.SpriteData.Position,Grenade.ObjectData.Position,World.Position)
	
	Grenade.BulletData.BulletType = 1
	Grenade.BulletData.Damage = 5
	
	Grenade.CollisionData.Position1.x = Grenade.ObjectData.Position.x - Grenade.ObjectData.Size.Height * 0.5
	Grenade.CollisionData.Position1.y = Grenade.ObjectData.Position.y - Grenade.ObjectData.Size.Width  * 0.5
	Grenade.CollisionData.Position2.x = Grenade.ObjectData.Position.x + Grenade.ObjectData.Size.Height * 0.5
	Grenade.CollisionData.Position2.y = Grenade.ObjectData.Position.y + Grenade.ObjectData.Size.Width  * 0.5
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeAdd(GrenadeList ref as TGrenadeList,ProtoGrenade ref as TProtoGrenade,World ref as TWorld,Position ref as TPosition,Angle as float,Radius as float,ReferenceMuzzleHeight as float,Now as integer,Depth ref as TWeaponDepth)
	
	local Found as integer
	local i as integer
	local Grenade as TGrenade
		
	GrenadeNew(Grenade,ProtoGrenade,World,Position,Angle,Radius,ReferenceMuzzleHeight,Now)
    Grenade.WeaponDepth = Depth
	
	Found = FALSE
	i = GrenadeList.FirstFree
	while Found = FALSE and i <= GrenadeList.Grenade.Length
		if GrenadeList.Grenade[i].Enabled = FALSE
			Found = TRUE
		else
			i = i+1
		endif
	endwhile
	
	if Found = FALSE
		GrenadeList.Grenade.Insert(Grenade)
		GrenadeList.FirstFree = GrenadeList.Grenade.Length
	else
		GrenadeList.Grenade[i] = Grenade
		GrenadeList.FirstFree = i+1
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeDelete(GrenadeList ref as TGrenadeList,Index as integer)
	
	GrenadeList.Grenade[Index].Enabled = FALSE
	if GrenadeList.FirstFree > Index
		GrenadeList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeDestroy(GrenadeList ref as TGrenadeList,Index as integer,ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,Position ref as TPosition,Now as integer)

	if GrenadeList.Grenade[Index].Enabled = FALSE then exitfunction
	GrenadeDelete(GrenadeList,Index)
	ExplosionAddAttributed(ExplosionList,ProtoExplosion,Game,1,Position,Now,GrenadeList.Grenade[Index].BulletData.DamageOrigin)

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Preserve the existing horizontal grenade AABB (image height on X).
function GrenadeBoxEntry(Grenade ref as TGrenade,MinPos ref as TPosition,MaxPos ref as TPosition)
    local Entry as float
    Entry = CollisionBoxSweepEntry(Grenade.PreviousPosition,Grenade.ObjectData.Position,MinPos,MaxPos,Grenade.ObjectData.Size.Height*0.5,Grenade.ObjectData.Size.Width*0.5)
endfunction Entry

function GrenadeCircleEntry(Grenade ref as TGrenade,Center ref as TPosition,Radius as float)
    local Entry as float
    Entry = CollisionCircleSweepEntry(Grenade.PreviousPosition,Grenade.ObjectData.Position,Center,Radius+Grenade.ObjectData.Radius)
endfunction Entry

// Sweep against the same 2px sampled target footprint used by FlarakAreaHits.
// A swept rectangle against each sampled point avoids skipping a target
// between projectile positions without altering the approved silo geometry.
function GrenadeFlarakEntry(Grenade ref as TGrenade,F ref as TFlarak,World ref as TWorld,Contact ref as TProjectileContact)
    local Entry as float
    Entry = CollisionFlarakEntry(Grenade.PreviousPosition,Grenade.ObjectData.Position,Grenade.SweepStartMs,Grenade.SweepEndMs,Grenade.ObjectData.Size.Height*0.5,Grenade.ObjectData.Size.Width*0.5,F,World,Contact,FALSE)
endfunction Entry

// One earliest hit over every existing grenade target type. Stable tie order
// retains legacy priority (bomb, rocket, orb, mines, chest, walker, drone,
// Flak/Flarak, pod, plate, bomber). No damage while collecting candidates.
function GrenadeCollideAll(Game ref as TGame,Now as integer)
    local i as integer
    local k as integer
    local Entry as float
    local BestEntry as float
    local BestType as integer
    local BestIndex as integer
    local Damage as integer
    local P as TPosition
    local MinPos as TPosition
    local MaxPos as TPosition
    local Impact as TPosition
    local Contact as TProjectileContact
    local BestContact as TProjectileContact
    local BoxContact as integer
    local FirstSlot as integer
    local LastSlot as integer
    FirstSlot = CollisionEventLoopFirst()
    LastSlot = CollisionEventLoopLast(Game.GrenadeList.Grenade.Length)
    if FirstSlot < 0 or LastSlot > Game.GrenadeList.Grenade.Length then exitfunction
    for i = FirstSlot to LastSlot
        if Game.GrenadeList.Grenade[i].Enabled = TRUE and CollisionEventSourceAllowed(PROJECTILE_EVENT_GRENADE,i)
            BestEntry = 2
            BestType = 0
            BestIndex = -1
            for k = 0 to Game.Bomber.Bomb.Length
                if Game.Bomber.Bomb[k].Enabled = TRUE
                    Entry = CollisionTimedCircleEntry(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,Game.Bomber.Bomb[k].PreviousPosition,Game.Bomber.Bomb[k].Position,Game.Bomber.Bomb[k].SweepStartMs,Game.Bomber.Bomb[k].LastMoveMs,BOMBER_BOMB_SHOT_RADIUS+Game.GrenadeList.Grenade[i].ObjectData.Radius)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 1
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to FlarakList.Length
                if FlarakList[k].Rocket1.Active = TRUE
                    P.x = FlarakList[k].Rocket1.PosX
                    P.y = FlarakList[k].Rocket1.PosY
                    Entry = CollisionTimedCircleEntry(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,FlarakList[k].Rocket1.CenterSweepStart,P,FlarakList[k].Rocket1.SweepStartMs,FlarakList[k].Rocket1.LastMs,FLARAK_ROCKET_SHOT_RADIUS+Game.GrenadeList.Grenade[i].ObjectData.Radius)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 2
                        BestIndex = k
                    endif
                endif
                if FlarakList[k].Rocket2.Active = TRUE
                    P.x = FlarakList[k].Rocket2.PosX
                    P.y = FlarakList[k].Rocket2.PosY
                    Entry = CollisionTimedCircleEntry(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,FlarakList[k].Rocket2.CenterSweepStart,P,FlarakList[k].Rocket2.SweepStartMs,FlarakList[k].Rocket2.LastMs,FLARAK_ROCKET_SHOT_RADIUS+Game.GrenadeList.Grenade[i].ObjectData.Radius)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 3
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to Game.OrbList.Orb.Length
                if Game.OrbList.Orb[k].Enabled = TRUE
                    Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],Game.OrbList.Orb[k].CollisionData.Position1,Game.OrbList.Orb[k].CollisionData.Position2,DAMAGE_OBJECT_ORB,Game.OrbList.Orb[k].FlameTargetId,0,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 4
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to Game.MineList.Mine.Length
                if Game.MineList.Mine[k].Enabled = TRUE
                    Entry = CollisionMineEntry(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,Game.GrenadeList.Grenade[i].ObjectData.Radius,Game.MineList.Mine[k])
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 5
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to Game.SimpleMineList.Mine.Length
                if Game.SimpleMineList.Mine[k].Enabled = TRUE
                    Entry = CollisionMineEntry(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,Game.GrenadeList.Grenade[i].ObjectData.Radius,Game.SimpleMineList.Mine[k])
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestType = 6
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to Game.ChestList.Chest.Length
                if Game.ChestList.Chest[k].Enabled = TRUE and WeaponDepthAllows(Game.GrenadeList.Grenade[i].WeaponDepth,Game.PlateList,Game.ChestList.Chest[k].CollisionData.Index,Game.ChestList.Chest[k].IsBackground) = TRUE
                    Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],Game.ChestList.Chest[k].CollisionData.Position1,Game.ChestList.Chest[k].CollisionData.Position2,DAMAGE_OBJECT_CHEST,Game.ChestList.Chest[k].FlameTargetId,0,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 7
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to Game.WalkerList.Walker.Length
                if Game.WalkerList.Walker[k].Enabled = TRUE and WeaponDepthAllows(Game.GrenadeList.Grenade[i].WeaponDepth,Game.PlateList,Game.WalkerList.Walker[k].PlateIndex,FALSE) = TRUE
                    Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],Game.WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,Game.WalkerList.Walker[k].WalkerCollisionData.Tower.Position2,DAMAGE_OBJECT_WALKER,Game.WalkerList.Walker[k].FlameTargetId,0,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 8
                        BestIndex = k
                    endif
                endif
            next k
            if Game.Drone.Enabled = TRUE
                MinPos.x = Game.Drone.Position.x-23
                MinPos.y = Game.Drone.Position.y-15
                MaxPos.x = Game.Drone.Position.x+23
                MaxPos.y = Game.Drone.Position.y+15
                Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],MinPos,MaxPos,DAMAGE_OBJECT_DRONE,Game.Drone.FlameTargetId,0,Contact)
                if Entry >= 0 and Entry < BestEntry
                    BestEntry = Entry
                    BestContact = Contact
                    BestType = 9
                    BestIndex = -1
                endif
            endif
            for k = 0 to FlarakList.Length
                if FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE and WeaponDepthAllows(Game.GrenadeList.Grenade[i].WeaponDepth,Game.PlateList,FlarakList[k].PlateIndex,FALSE) = TRUE
                    Entry = GrenadeFlarakEntry(Game.GrenadeList.Grenade[i],FlarakList[k],Game.World,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 10
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to JumppodList.Length
                if JumppodList[k].Enabled = TRUE and WeaponDepthAllows(Game.GrenadeList.Grenade[i].WeaponDepth,Game.PlateList,JumppodList[k].PlateIndex,FALSE) = TRUE
                    Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],JumppodList[k].Lower.CollisionData.Position1,JumppodList[k].Lower.CollisionData.Position2,DAMAGE_OBJECT_JUMPPOD,JumppodList[k].FlameTargetId,0,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 11
                        BestIndex = k
                    endif
                    Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],JumppodList[k].Upper.CollisionData.Position1,JumppodList[k].Upper.CollisionData.Position2,DAMAGE_OBJECT_JUMPPOD,JumppodList[k].FlameTargetId,1,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 11
                        BestIndex = k
                    endif
                endif
            next k
            for k = 0 to Game.PlateList.Plate.Length
                if Game.PlateList.Plate[k].Enabled = TRUE and WeaponDepthAllows(Game.GrenadeList.Grenade[i].WeaponDepth,Game.PlateList,k,FALSE) = TRUE
                    Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],Game.PlateList.Plate[k].CollisionData.Position1,Game.PlateList.Plate[k].CollisionData.Position2,PROJECTILE_TARGET_PLATE,Game.PlateList.Plate[k].WeaponDepthId,0,Contact)
                    if Entry >= 0 and Entry < BestEntry
                        BestEntry = Entry
                        BestContact = Contact
                        BestType = 12
                        BestIndex = k
                    endif
                endif
            next k
            if Game.Bomber.Enabled = TRUE
                MinPos.x = Game.Bomber.Position.x-BOMBER_HIT_HALF_WIDTH
                MinPos.y = Game.Bomber.Position.y-BOMBER_HIT_HALF_HEIGHT
                MaxPos.x = Game.Bomber.Position.x+BOMBER_HIT_HALF_WIDTH
                MaxPos.y = Game.Bomber.Position.y+BOMBER_HIT_HALF_HEIGHT
                Entry = CollisionGrenadeBoxEntry(Game.GrenadeList.Grenade[i],MinPos,MaxPos,DAMAGE_OBJECT_BOMBER,Game.Bomber.FlameTargetId,0,Contact)
                if Entry >= 0 and Entry < BestEntry
                    BestEntry = Entry
                    BestContact = Contact
                    BestType = 13
                    BestIndex = -1
                endif
            endif
            if CollisionEventAccept(PROJECTILE_EVENT_GRENADE,i,BestIndex,BestType,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,BestEntry)
                Impact = CollisionPositionAt(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,BestEntry)
                BoxContact = FALSE
                if BestType = 4 or BestType = 7 or BestType = 8 or BestType = 9 or BestType = 10 or BestType = 11 or BestType = 12 or BestType = 13 then BoxContact = TRUE
                if BoxContact = TRUE then Impact = BestContact.ContactPosition
                Damage = Game.GrenadeList.Grenade[i].BulletData.Damage
                // Intercepted projectile and grenade each explode once.
                // The common GrenadeDestroy call below uses the swept contact.
                if BestType = 1
                    CollisionResolveCircleContact(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,Game.Bomber.Bomb[BestIndex].PreviousPosition,Game.Bomber.Bomb[BestIndex].Position,Game.Bomber.Bomb[BestIndex].SweepStartMs,Game.Bomber.Bomb[BestIndex].LastMoveMs,BOMBER_BOMB_SHOT_RADIUS,BestEntry,Contact)
                    Impact = Contact.ContactPosition
                    P = Contact.TargetPosition
                    Game.Bomber.Bomb[BestIndex].Enabled = FALSE
                    ExplosionAddAttributed(Game.ExplosionList,Game.ProtoExplosion,Game,1,P,Now,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin)
                endif
                if BestType = 2
                    P.x = FlarakList[BestIndex].Rocket1.PosX
                    P.y = FlarakList[BestIndex].Rocket1.PosY
                    CollisionResolveCircleContact(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,FlarakList[BestIndex].Rocket1.CenterSweepStart,P,FlarakList[BestIndex].Rocket1.SweepStartMs,FlarakList[BestIndex].Rocket1.LastMs,FLARAK_ROCKET_SHOT_RADIUS,BestEntry,Contact)
                    Impact = Contact.ContactPosition
                    FlarakRocketInterceptAt(FlarakList[BestIndex].Rocket1,Game,Now,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,Contact.TargetPosition)
                    FlarakMarkFree(BestIndex)
                endif
                if BestType = 3
                    P.x = FlarakList[BestIndex].Rocket2.PosX
                    P.y = FlarakList[BestIndex].Rocket2.PosY
                    CollisionResolveCircleContact(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,FlarakList[BestIndex].Rocket2.CenterSweepStart,P,FlarakList[BestIndex].Rocket2.SweepStartMs,FlarakList[BestIndex].Rocket2.LastMs,FLARAK_ROCKET_SHOT_RADIUS,BestEntry,Contact)
                    Impact = Contact.ContactPosition
                    FlarakRocketInterceptAt(FlarakList[BestIndex].Rocket2,Game,Now,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,Contact.TargetPosition)
                    FlarakMarkFree(BestIndex)
                endif
                if BestType = 4
                    DamageApplyDelayedHealth(Game.OrbList.Orb[BestIndex].Health,Damage,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,DAMAGE_OBJECT_ORB,Game.OrbList.Orb[BestIndex].FlameTargetId)
                    ColorSet(Game.OrbList.Orb[BestIndex].SpriteData.Color,255,0,0,255)
                endif
                if BestType = 5
                    CollisionResolveCircleContact(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,Game.MineList.Mine[BestIndex].PreviousPosition,Game.MineList.Mine[BestIndex].ObjectData.Position,Game.MineList.Mine[BestIndex].SweepStartMs,Game.MineList.Mine[BestIndex].SweepEndMs,Game.MineList.Mine[BestIndex].ObjectData.Radius,BestEntry,Contact)
                    Impact = Contact.ContactPosition
                    DamageApplyDelayedHealth(Game.MineList.Mine[BestIndex].Health,Damage,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SMART_MINE,Game.MineList.Mine[BestIndex].FlameTargetId)
                    ColorSet(Game.MineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                endif
                if BestType = 6
                    CollisionResolveCircleContact(Game.GrenadeList.Grenade[i].PreviousPosition,Game.GrenadeList.Grenade[i].ObjectData.Position,Game.GrenadeList.Grenade[i].SweepStartMs,Game.GrenadeList.Grenade[i].SweepEndMs,Game.SimpleMineList.Mine[BestIndex].PreviousPosition,Game.SimpleMineList.Mine[BestIndex].ObjectData.Position,Game.SimpleMineList.Mine[BestIndex].SweepStartMs,Game.SimpleMineList.Mine[BestIndex].SweepEndMs,Game.SimpleMineList.Mine[BestIndex].ObjectData.Radius,BestEntry,Contact)
                    Impact = Contact.ContactPosition
                    DamageApplyDelayedHealth(Game.SimpleMineList.Mine[BestIndex].Health,Damage,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,DAMAGE_OBJECT_SIMPLE_MINE,Game.SimpleMineList.Mine[BestIndex].FlameTargetId)
                    ColorSet(Game.SimpleMineList.Mine[BestIndex].SpriteData.Color,255,0,0,255)
                endif
                if BestType = 7
                    DamageApplyDelayedHealth(Game.ChestList.Chest[BestIndex].Health,Damage,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,DAMAGE_OBJECT_CHEST,Game.ChestList.Chest[BestIndex].FlameTargetId)
                    ColorSet(Game.ChestList.Chest[BestIndex].SpriteData.Color,255,0,0,255)
                endif
                if BestType = 8
                    DamageApplyDelayedHealth(Game.WalkerList.Walker[BestIndex].Health,Damage,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin,DAMAGE_OBJECT_WALKER,Game.WalkerList.Walker[BestIndex].FlameTargetId)
                    Game.WalkerList.Walker[BestIndex].HitFlashUntil = Now+150
                    ColorSet(Game.WalkerList.Walker[BestIndex].WalkerSpriteData.Tower.Color,255,0,0,255)
                endif
                if BestType = 9 then DroneTakeDamage(Game.Drone,Damage,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin)
                if BestType = 10 then FlarakApplyDamage(FlarakList[BestIndex],Game,Damage,Now,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin)
                if BestType = 11 then JumppodApplyDamage(BestIndex,Game,Damage,Now,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin)
                if BestType = 13 then BomberTakeDamage(Game.Bomber,Game,Damage,Now,Game.GrenadeList.Grenade[i].BulletData.DamageOrigin)
                GrenadeDestroy(Game.GrenadeList,i,Game.ExplosionList,Game.ProtoExplosion,Game,Impact,Now)
            endif
        endif
    next i
endfunction

function GrenadeMove(Grenade ref as TGrenade,World ref as TWorld,Now as integer)
	local TimerDeltaMs as integer

	if Grenade.Enabled = TRUE
		Grenade.PreviousPosition = Grenade.ObjectData.Position
		// On a closed gate the displayed projectile remains at its current pose.
		Grenade.SweepStartMs = SonecDamageFrameStartMs
		if Grenade.ObjectData.MoveTimer.Stamp > Grenade.SweepStartMs then Grenade.SweepStartMs = Grenade.ObjectData.MoveTimer.Stamp
		Grenade.SweepEndMs = Now
		TimerDeltaMs = TimeGetDelta(Grenade.ObjectData.MoveTimer,Now)
		if TimerDeltaMs > 0
			Grenade.SweepStartMs = Grenade.ObjectData.MoveTimer.Stamp
			
			
			
			PhysicsBallisticStep(Grenade.ObjectData.Position,Grenade.ObjectData.MoveSpeed,Grenade.ObjectData.MoveAcceleration.y,GRENADE_LAUNCH_DRAG_PER_MS,TimerDeltaMs)
			
			SpritePositionCalc(Grenade.SpriteData.Position,Grenade.ObjectData.Position,World.Position)
			
			Grenade.CollisionData.Position1.x = Grenade.ObjectData.Position.x - Grenade.ObjectData.Size.Height * 0.5
			Grenade.CollisionData.Position1.y = Grenade.ObjectData.Position.y - Grenade.ObjectData.Size.Width  * 0.5
			Grenade.CollisionData.Position2.x = Grenade.ObjectData.Position.x + Grenade.ObjectData.Size.Height * 0.5
			Grenade.CollisionData.Position2.y = Grenade.ObjectData.Position.y + Grenade.ObjectData.Size.Width  * 0.5
			
			TimeReset(Grenade.ObjectData.MoveTimer,Now)
			
		endif
	endif

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeMoveAll(GrenadeList ref as TGrenadeList,World ref as TWorld,Now as integer)
	local i as integer
	for i = 0 to GrenadeList.Grenade.Length
		GrenadeMove(GrenadeList.Grenade[i],World,Now)
	next i
endfunction

// Cull only after testing the complete final movement segment.
function GrenadeCullAll(GrenadeList ref as TGrenadeList,World ref as TWorld)

	Local i as integer
	
	for i = 0 to GrenadeList.Grenade.Length
		if GrenadeList.Grenade[i].Enabled = TRUE
			if GrenadeList.Grenade[i].ObjectData.Position.y < -GrenadeList.Grenade[i].ObjectData.Size.Height
				GrenadeDelete(GrenadeList,i)
			else
				if GrenadeList.Grenade[i].ObjectData.Position.y > World.Size.Height+GrenadeList.Grenade[i].ObjectData.Size.Height
					GrenadeDelete(GrenadeList,i)
				else
					if GrenadeList.Grenade[i].ObjectData.Position.x > World.Size.Width+GrenadeList.Grenade[i].ObjectData.Size.Width
						GrenadeDelete(GrenadeList,i)
					else
						if GrenadeList.Grenade[i].ObjectData.Position.x < -GrenadeList.Grenade[i].ObjectData.Size.Width
							GrenadeDelete(GrenadeList,i)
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

function GrenadeDraw(Grenade ref as TGrenade,ProtoGrenade ref as TProtoGrenade)

	if Grenade.Enabled = TRUE
		SpriteDraw(ProtoGrenade.AnimGrenade.Sprite,Grenade.SpriteData)
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeDrawAll(GrenadeList ref as TGrenadeList,ProtoGrenade ref as TProtoGrenade)
	
	local i as integer
	
	for i = 0 to GrenadeList.Grenade.Length
		GrenadeDraw(GrenadeList.Grenade[i],ProtoGrenade)
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GrenadeCountAll(GrenadeList ref as TGrenadeList)
	
	local i as integer
	local Count as integer
	
	Count = 0
	
	for i = 0 to GrenadeList.Grenade.Length
		if GrenadeList.Grenade[i].Enabled = TRUE
			Count = Count +1
		endif
	next i
	
endfunction Count

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------






