
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function BoxInBox(Box1P1 as TPosition,Box1P2 as TPosition,Box2P1 as TPosition,Box2P2 as TPosition)

	local Value as integer
	
	Value = FALSE

	if Box1P1.X <= Box2P2.X
		if Box1P2.X >= Box2P1.X
			if Box1P1.Y <= Box2P2.Y
				if Box1P2.Y >= Box2P1.Y
					Value = TRUE
				endif
			endif
		endif
	endif
	
endfunction Value

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------



// Pure geometry: earliest segment entry, -1 = miss, 0 = initial overlap.
// Expand a target AABB by projectile half extents (swept AABB).
function CollisionBoxSweepEntry(StartPos as TPosition,EndPos as TPosition,BoxMin as TPosition,BoxMax as TPosition,HalfW as float,HalfH as float)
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
    MinX = BoxMin.x-HalfW
    MaxX = BoxMax.x+HalfW
    MinY = BoxMin.y-HalfH
    MaxY = BoxMax.y+HalfH
    Dx = EndPos.x-StartPos.x
    Dy = EndPos.y-StartPos.y
    NearTime = 0
    FarTime = 1
    if Dx = 0
        if StartPos.x < MinX or StartPos.x > MaxX then exitfunction -1.0
    else
        AxisNear = (MinX-StartPos.x)/Dx
        AxisFar = (MaxX-StartPos.x)/Dx
        if AxisNear > AxisFar
            Temp = AxisNear
            AxisNear = AxisFar
            AxisFar = Temp
        endif
        if AxisNear > NearTime then NearTime = AxisNear
        if AxisFar < FarTime then FarTime = AxisFar
    endif
    if Dy = 0
        if StartPos.y < MinY or StartPos.y > MaxY then exitfunction -1.0
    else
        AxisNear = (MinY-StartPos.y)/Dy
        AxisFar = (MaxY-StartPos.y)/Dy
        if AxisNear > AxisFar
            Temp = AxisNear
            AxisNear = AxisFar
            AxisFar = Temp
        endif
        if AxisNear > NearTime then NearTime = AxisNear
        if AxisFar < FarTime then FarTime = AxisFar
    endif
    if NearTime <= FarTime and FarTime >= 0 and NearTime <= 1 then exitfunction NearTime
endfunction -1.0

// Exact segment-circle entry, including a circle entered before an endpoint
// whose closest approach would lie beyond the segment.
function CollisionCircleSweepEntry(StartPos as TPosition,EndPos as TPosition,Center as TPosition,Radius as float)
    local X as float
    local Y as float
    local Dx as float
    local Dy as float
    local A as float
    local B as float
    local C as float
    local Disc as float
    local Entry as float
    X = StartPos.x-Center.x
    Y = StartPos.y-Center.y
    C = X*X+Y*Y-Radius*Radius
    if C <= 0 then exitfunction 0.0
    Dx = EndPos.x-StartPos.x
    Dy = EndPos.y-StartPos.y
    A = Dx*Dx+Dy*Dy
    if A <= 0 then exitfunction -1.0
    B = X*Dx+Y*Dy
    Disc = B*B-A*C
    if Disc < 0 then exitfunction -1.0
    Entry = (-B-Sqrt(Disc))/A
    if Entry >= 0 and Entry <= 1 then exitfunction Entry
endfunction -1.0

// Relative segment against a horizontal capsule (half-length 0 = circle).
// Strict preserves the established enemy-bullet exclusion of pure tangency.
function CollisionRelativeSweepEntry(ShotStart as TPosition,ShotEnd as TPosition,TargetStart as TPosition,TargetEnd as TPosition,Radius as float,HalfLength as float,Strict as integer)
    local P0 as TPosition
    local P1 as TPosition
    local Center as TPosition
    local BoxMin as TPosition
    local BoxMax as TPosition
    local Dx as float
    local Dy as float
    local LengthSq as float
    local T as float
    local Entry as float
    local Best as float
    P0.x = ShotStart.x-TargetStart.x
    P0.y = ShotStart.y-TargetStart.y
    P1.x = ShotEnd.x-TargetEnd.x
    P1.y = ShotEnd.y-TargetEnd.y
    Center.x = 0
    Center.y = 0
    if HalfLength <= 0
        if Strict = TRUE
            Dx = P1.x-P0.x
            Dy = P1.y-P0.y
            LengthSq = Dx*Dx+Dy*Dy
            T = 0
            if LengthSq > 0
                T = -(P0.x*Dx+P0.y*Dy)/LengthSq
                if T < 0 then T = 0
                if T > 1 then T = 1
            endif
            Dx = P0.x+Dx*T
            Dy = P0.y+Dy*T
            if Dx*Dx+Dy*Dy >= Radius*Radius then exitfunction -1.0
        endif
        Entry = CollisionCircleSweepEntry(P0,P1,Center,Radius)
        exitfunction Entry
    endif
    BoxMin.x = -HalfLength
    BoxMin.y = -Radius
    BoxMax.x = HalfLength
    BoxMax.y = Radius
    Best = 2.0
    Entry = CollisionBoxSweepEntry(P0,P1,BoxMin,BoxMax,0,0)
    if Entry >= 0 then Best = Entry
    Center.x = -HalfLength
    Entry = CollisionCircleSweepEntry(P0,P1,Center,Radius)
    if Entry >= 0 and Entry < Best then Best = Entry
    Center.x = HalfLength
    Entry = CollisionCircleSweepEntry(P0,P1,Center,Radius)
    if Entry >= 0 and Entry < Best then Best = Entry
    if Best <= 1 then exitfunction Best
endfunction -1.0

// Conservative radius broad phase: distance between independent swept
// center AABBs, not just the current endpoints. No sqrt or time divisions.
// A miss cannot remove a true circle contact for any common time interval.
function CollisionBroadRadiusPossible(A0 as TPosition,A1 as TPosition,B0 as TPosition,B1 as TPosition,R as float)
    local AL as TPosition
    local AH as TPosition
    local BL as TPosition
    local BH as TPosition
    local DX as float
    local DY as float
    AL = A0
    AH = A0
    BL = B0
    BH = B0
    if A1.x < AL.x then AL.x = A1.x
    if A1.y < AL.y then AL.y = A1.y
    if A1.x > AH.x then AH.x = A1.x
    if A1.y > AH.y then AH.y = A1.y
    if B1.x < BL.x then BL.x = B1.x
    if B1.y < BL.y then BL.y = B1.y
    if B1.x > BH.x then BH.x = B1.x
    if B1.y > BH.y then BH.y = B1.y
    DX = 0
    DY = 0
    if AL.x > BH.x then DX = AL.x-BH.x
    if BL.x > AH.x then DX = BL.x-AH.x
    if AL.y > BH.y then DY = AL.y-BH.y
    if BL.y > AH.y then DY = BL.y-AH.y
    // Small conservative margin for floating-point boundaries.
    R = R+0.01
    if DX*DX+DY*DY > R*R then exitfunction FALSE
endfunction TRUE

// Relative circles, restricted to the common time interval. Entry is a
// fraction of the original A segment. Instantaneous paths test only now.
function CollisionTimedCircleEntry(A0 as TPosition,A1 as TPosition,AT0 as integer,AT1 as integer,B0 as TPosition,B1 as TPosition,BT0 as integer,BT1 as integer,Radius as float)
    local FromMs as integer
    local ToMs as integer
    local U0 as float
    local U1 as float
    local V0 as float
    local V1 as float
    local P0 as TPosition
    local P1 as TPosition
    local Q0 as TPosition
    local Q1 as TPosition
    local Entry as float
    FromMs = AT0
    if BT0 > FromMs then FromMs = BT0
    ToMs = AT1
    if BT1 < ToMs then ToMs = BT1
    if ToMs < FromMs then exitfunction -1.0
    if CollisionBroadRadiusPossible(A0,A1,B0,B1,Radius) = FALSE then exitfunction -1.0
    U0 = 1
    U1 = 1
    V0 = 1
    V1 = 1
    if AT1 > AT0
        U0 = (FromMs-AT0)*1.0/(AT1-AT0)
        U1 = (ToMs-AT0)*1.0/(AT1-AT0)
    endif
    if BT1 > BT0
        V0 = (FromMs-BT0)*1.0/(BT1-BT0)
        V1 = (ToMs-BT0)*1.0/(BT1-BT0)
    endif
    P0.x = A0.x+(A1.x-A0.x)*U0
    P0.y = A0.y+(A1.y-A0.y)*U0
    P1.x = A0.x+(A1.x-A0.x)*U1
    P1.y = A0.y+(A1.y-A0.y)*U1
    Q0.x = B0.x+(B1.x-B0.x)*V0
    Q0.y = B0.y+(B1.y-B0.y)*V0
    Q1.x = B0.x+(B1.x-B0.x)*V1
    Q1.y = B0.y+(B1.y-B0.y)*V1
    Entry = CollisionRelativeSweepEntry(P0,P1,Q0,Q1,Radius,0,FALSE)
    if Entry < 0 then exitfunction -1.0
    if AT1 = AT0 then exitfunction 0.0
endfunction U0+(U1-U0)*Entry

// Sample the active plasma rectangle at its current pose. Never test
// an incoming object's path before the discharge was created.
function CollisionTimedAreaEntry(StartPos as TPosition,EndPos as TPosition,StartMs as integer,EndMs as integer,AreaStartMs as integer,MinPos as TPosition,MaxPos as TPosition,Radius as float)
    local P as TPosition
    local T as float
    local Entry as float
    if AreaStartMs > EndMs then exitfunction -1.0
    T = 0
    if StartMs < AreaStartMs and EndMs > StartMs then T = (AreaStartMs-StartMs)*1.0/(EndMs-StartMs)
    P.x = StartPos.x+(EndPos.x-StartPos.x)*T
    P.y = StartPos.y+(EndPos.y-StartPos.y)*T
    Entry = CollisionBoxSweepEntry(P,EndPos,MinPos,MaxPos,Radius,Radius)
    if Entry < 0 then exitfunction -1.0
endfunction T+(1.0-T)*Entry


// Resolve the same normalized entry used by the sweep, in world space.
function CollisionPositionAt(A as TPosition,B as TPosition,Fraction as float)
    local P as TPosition
    P.x = A.x+(B.x-A.x)*Fraction
    P.y = A.y+(B.y-A.y)*Fraction
endfunction P

function CollisionPositionAtTime(A as TPosition,B as TPosition,StartMs as integer,EndMs as integer,ContactMs as float)
    local Fraction as float
    local P as TPosition
    Fraction = 1
    if EndMs > StartMs then Fraction = (ContactMs-StartMs)/(EndMs-StartMs)
    if Fraction < 0 then Fraction = 0
    if Fraction > 1 then Fraction = 1
    P = CollisionPositionAt(A,B,Fraction)
endfunction P

// Circle contacts distinguish projectile center, target center, surface.
function CollisionResolveCircleContact(A0 as TPosition,A1 as TPosition,AT0 as integer,AT1 as integer,B0 as TPosition,B1 as TPosition,BT0 as integer,BT1 as integer,TargetRadius as float,Entry as float,Contact ref as TProjectileContact)
    local DX as float
    local DY as float
    local D as float
    Contact.Fraction = Entry
    Contact.TimeMs = AT0+(AT1-AT0)*Entry
    Contact.ProjectilePosition = CollisionPositionAt(A0,A1,Entry)
    Contact.TargetPosition = CollisionPositionAtTime(B0,B1,BT0,BT1,Contact.TimeMs)
    Contact.ContactPosition = Contact.TargetPosition
    DX = Contact.ProjectilePosition.x-Contact.TargetPosition.x
    DY = Contact.ProjectilePosition.y-Contact.TargetPosition.y
    D = sqrt(DX*DX+DY*DY)
    if D > 0
        Contact.ContactPosition.x = Contact.TargetPosition.x+DX*TargetRadius/D
        Contact.ContactPosition.y = Contact.TargetPosition.y+DY*TargetRadius/D
    endif
endfunction

function CollisionMineEntry(A0 as TPosition,A1 as TPosition,AT0 as integer,AT1 as integer,Radius as float,Mine ref as TMine)
    local Entry as float
    Entry = CollisionTimedCircleEntry(A0,A1,AT0,AT1,Mine.PreviousPosition,Mine.ObjectData.Position,Mine.SweepStartMs,Mine.SweepEndMs,Radius+Mine.ObjectData.Radius)
endfunction Entry

// Convert a source sweep fraction into the target position at that time.
function CollisionTargetAtEntry(B0 as TPosition,B1 as TPosition,BT0 as integer,BT1 as integer,AT0 as integer,AT1 as integer,Entry as float)
    local P as TPosition
    P = CollisionPositionAtTime(B0,B1,BT0,BT1,AT0+(AT1-AT0)*Entry)
endfunction P


// Frame-start geometry, keyed by stable identity rather than recycled slots.
global ProjectileBoxPose as TProjectileBoxPose[-1]
global ProjectileFlarakPose as TFlarak[-1]
global ProjectileBoxStartMs as integer
global ProjectileBoxEndMs as integer
#constant PROJECTILE_TARGET_PLATE 1000

// Small bounded direct-mapped caches. A slot is only a hint: validate the
// actual snapshot identity on every lookup, including after pool recycling,
// round resets, debug tests and hash collisions. No per-frame clearing.
global ProjectileBoxLookup as integer[255]
global ProjectileFlarakLookup as integer[255]

function CollisionPoseBucket(Id as integer,Kind as integer,Zone as integer)
    local Bucket as integer
    // Reduce the ID before mixing, avoiding unbounded array sizes.
    Bucket = Id-floor(Id/256.0)*256
    Bucket = Bucket+Kind*17+Zone*37
    Bucket = Bucket-floor(Bucket/256.0)*256
    if Bucket < 0 or Bucket > 255 then exitfunction 0
endfunction Bucket

function CollisionBoxPoseFind(Kind as integer,Id as integer,Zone as integer)
    local Bucket as integer
    local Slot as integer
    local k as integer
    Bucket = CollisionPoseBucket(Id,Kind,Zone)
    Slot = ProjectileBoxLookup[Bucket]
    if Slot >= 0 and Slot <= ProjectileBoxPose.Length
        if ProjectileBoxPose[Slot].Kind = Kind and ProjectileBoxPose[Slot].TargetId = Id and ProjectileBoxPose[Slot].Zone = Zone then exitfunction Slot
    endif
    for k = 0 to ProjectileBoxPose.Length
        if ProjectileBoxPose[k].Kind = Kind and ProjectileBoxPose[k].TargetId = Id and ProjectileBoxPose[k].Zone = Zone
            ProjectileBoxLookup[Bucket] = k
            exitfunction k
        endif
    next k
endfunction -1

function CollisionFlarakPoseFind(Id as integer)
    local Bucket as integer
    local Slot as integer
    local k as integer
    Bucket = CollisionPoseBucket(Id,0,0)
    Slot = ProjectileFlarakLookup[Bucket]
    if Slot >= 0 and Slot <= ProjectileFlarakPose.Length
        if ProjectileFlarakPose[Slot].FlameTargetId = Id then exitfunction Slot
    endif
    for k = 0 to ProjectileFlarakPose.Length
        if ProjectileFlarakPose[k].FlameTargetId = Id
            ProjectileFlarakLookup[Bucket] = k
            exitfunction k
        endif
    next k
endfunction -1

function CollisionBoxPoseSave(Kind as integer,Id as integer,Zone as integer,A as TPosition,B as TPosition)
    local P as TProjectileBoxPose
    local Bucket as integer
    P.Kind = Kind
    P.TargetId = Id
    P.Zone = Zone
    P.MinPos = A
    P.MaxPos = B
    ProjectileBoxPose.Insert(P)
    Bucket = CollisionPoseBucket(Id,Kind,Zone)
    ProjectileBoxLookup[Bucket] = ProjectileBoxPose.Length
endfunction

function CollisionCaptureBoxes(Game ref as TGame,Now as integer)
    local k as integer
    local A as TPosition
    local B as TPosition
    ProjectileBoxPose.Length = -1
    ProjectileFlarakPose.Length = -1
    for k = 0 to FlarakList.Length
        if FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE then ProjectileFlarakPose.Insert(FlarakList[k])
    next k
    ProjectileBoxStartMs = SonecDamageFrameStartMs
    ProjectileBoxEndMs = Now
    for k = 0 to Game.OrbList.Orb.Length
        if Game.OrbList.Orb[k].Enabled = TRUE then CollisionBoxPoseSave(DAMAGE_OBJECT_ORB,Game.OrbList.Orb[k].FlameTargetId,0,Game.OrbList.Orb[k].CollisionData.Position1,Game.OrbList.Orb[k].CollisionData.Position2)
    next k
    for k = 0 to Game.ChestList.Chest.Length
        if Game.ChestList.Chest[k].Enabled = TRUE then CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,Game.ChestList.Chest[k].FlameTargetId,0,Game.ChestList.Chest[k].CollisionData.Position1,Game.ChestList.Chest[k].CollisionData.Position2)
    next k
    for k = 0 to Game.PlateList.Plate.Length
        if Game.PlateList.Plate[k].Enabled = TRUE then CollisionBoxPoseSave(PROJECTILE_TARGET_PLATE,Game.PlateList.Plate[k].WeaponDepthId,0,Game.PlateList.Plate[k].CollisionData.Position1,Game.PlateList.Plate[k].CollisionData.Position2)
    next k
    for k = 0 to Game.WalkerList.Walker.Length
        if Game.WalkerList.Walker[k].Enabled = TRUE then CollisionBoxPoseSave(DAMAGE_OBJECT_WALKER,Game.WalkerList.Walker[k].FlameTargetId,0,Game.WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,Game.WalkerList.Walker[k].WalkerCollisionData.Tower.Position2)
    next k
    if Game.Drone.Enabled = TRUE
        A.x = Game.Drone.Position.x-23
        A.y = Game.Drone.Position.y-15
        B.x = Game.Drone.Position.x+23
        B.y = Game.Drone.Position.y+15
        CollisionBoxPoseSave(DAMAGE_OBJECT_DRONE,Game.Drone.FlameTargetId,0,A,B)
    endif
    if Game.Bomber.Enabled = TRUE
        A.x = Game.Bomber.Position.x-BOMBER_HIT_HALF_WIDTH
        A.y = Game.Bomber.Position.y-BOMBER_HIT_HALF_HEIGHT
        B.x = Game.Bomber.Position.x+BOMBER_HIT_HALF_WIDTH
        B.y = Game.Bomber.Position.y+BOMBER_HIT_HALF_HEIGHT
        CollisionBoxPoseSave(DAMAGE_OBJECT_BOMBER,Game.Bomber.FlameTargetId,0,A,B)
    endif
    for k = 0 to JumppodList.Length
        if JumppodList[k].Enabled = TRUE
            CollisionBoxPoseSave(DAMAGE_OBJECT_JUMPPOD,JumppodList[k].FlameTargetId,0,JumppodList[k].Lower.CollisionData.Position1,JumppodList[k].Lower.CollisionData.Position2)
            CollisionBoxPoseSave(DAMAGE_OBJECT_JUMPPOD,JumppodList[k].FlameTargetId,1,JumppodList[k].Upper.CollisionData.Position1,JumppodList[k].Upper.CollisionData.Position2)
        endif
    next k
endfunction

// Each moving AABB face is linear; intersect the four linear inequalities.
function CollisionMovingBoxEntry(A0 as TPosition,A1 as TPosition,AT0 as integer,AT1 as integer,A as TPosition,B as TPosition,HW as float,HH as float,Kind as integer,Id as integer,Zone as integer,Contact ref as TProjectileContact)
    local k as integer
    local Slot as integer
    local T0 as float
    local T1 as float
    local U0 as float
    local U1 as float
    local P as TPosition
    local Q as TPosition
    local L0 as TPosition
    local L1 as TPosition
    local H0 as TPosition
    local H1 as TPosition
    local G0 as float[3]
    local G1 as float[3]
    local Enter as float
    local Leave as float
    local V as float
    local Entry as float
    local BroadMin as TPosition
    local BroadMax as TPosition
    Slot = CollisionBoxPoseFind(Kind,Id,Zone)
    T0 = ProjectileBoxStartMs
    T1 = ProjectileBoxEndMs
    if AT0 > T0 then T0 = AT0
    if AT1 < T1 then T1 = AT1
    // New targets are eligible only at their current pose/time.
    if Slot < 0 then T0 = ProjectileBoxEndMs
    if T1 < T0 then exitfunction -1.0
    BroadMin = A
    BroadMax = B
    if Slot >= 0
        if ProjectileBoxPose[Slot].MinPos.x < BroadMin.x then BroadMin.x = ProjectileBoxPose[Slot].MinPos.x
        if ProjectileBoxPose[Slot].MinPos.y < BroadMin.y then BroadMin.y = ProjectileBoxPose[Slot].MinPos.y
        if ProjectileBoxPose[Slot].MaxPos.x > BroadMax.x then BroadMax.x = ProjectileBoxPose[Slot].MaxPos.x
        if ProjectileBoxPose[Slot].MaxPos.y > BroadMax.y then BroadMax.y = ProjectileBoxPose[Slot].MaxPos.y
    endif
    if A0.x+HW < BroadMin.x and A1.x+HW < BroadMin.x then exitfunction -1.0
    if A0.x-HW > BroadMax.x and A1.x-HW > BroadMax.x then exitfunction -1.0
    if A0.y+HH < BroadMin.y and A1.y+HH < BroadMin.y then exitfunction -1.0
    if A0.y-HH > BroadMax.y and A1.y-HH > BroadMax.y then exitfunction -1.0
    U0 = 1
    U1 = 1
    if AT1 > AT0
        U0 = (T0-AT0)/(AT1-AT0)
        U1 = (T1-AT0)/(AT1-AT0)
    endif
    P = CollisionPositionAt(A0,A1,U0)
    Q = CollisionPositionAt(A0,A1,U1)
    L0 = A
    L1 = A
    H0 = B
    H1 = B
    if Slot >= 0
        L0 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MinPos,A,ProjectileBoxStartMs,ProjectileBoxEndMs,T0)
        L1 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MinPos,A,ProjectileBoxStartMs,ProjectileBoxEndMs,T1)
        H0 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MaxPos,B,ProjectileBoxStartMs,ProjectileBoxEndMs,T0)
        H1 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MaxPos,B,ProjectileBoxStartMs,ProjectileBoxEndMs,T1)
    endif
    G0[0] = P.x-L0.x+HW
    G1[0] = Q.x-L1.x+HW
    G0[1] = H0.x-P.x+HW
    G1[1] = H1.x-Q.x+HW
    G0[2] = P.y-L0.y+HH
    G1[2] = Q.y-L1.y+HH
    G0[3] = H0.y-P.y+HH
    G1[3] = H1.y-Q.y+HH
    Enter = 0
    Leave = 1
    for k = 0 to 3
        if G0[k] < 0 and G1[k] < 0 then exitfunction -1.0
        if G0[k] < 0
            V = -G0[k]/(G1[k]-G0[k])
            if V > Enter then Enter = V
        endif
        if G1[k] < 0
            V = G0[k]/(G0[k]-G1[k])
            if V < Leave then Leave = V
        endif
    next k
    if Enter > Leave then exitfunction -1.0
    Entry = U0+(U1-U0)*Enter
    Contact.Fraction = Entry
    Contact.TimeMs = T0+(T1-T0)*Enter
    Contact.ProjectilePosition = CollisionPositionAt(P,Q,Enter)
    L0 = CollisionPositionAt(L0,L1,Enter)
    H0 = CollisionPositionAt(H0,H1,Enter)
    Contact.TargetPosition.x = (L0.x+H0.x)*0.5
    Contact.TargetPosition.y = (L0.y+H0.y)*0.5
    Contact.ContactPosition = Contact.ProjectilePosition
    if Contact.ContactPosition.x < L0.x then Contact.ContactPosition.x = L0.x
    if Contact.ContactPosition.x > H0.x then Contact.ContactPosition.x = H0.x
    if Contact.ContactPosition.y < L0.y then Contact.ContactPosition.y = L0.y
    if Contact.ContactPosition.y > H0.y then Contact.ContactPosition.y = H0.y
endfunction Entry

function CollisionBulletBoxEntry(Bullet ref as TBullet,A as TPosition,B as TPosition,Kind as integer,Id as integer,Zone as integer)
    local Contact as TProjectileContact
    local Entry as float
    local StartMs as integer
    StartMs = Bullet.SonecSweepStartMs
    if Bullet.SonecSweepReady = FALSE and StartMs < SonecDamageFrameStartMs then StartMs = SonecDamageFrameStartMs
    Entry = CollisionMovingBoxEntry(Bullet.PreviousPosition,Bullet.ObjectData.Position,StartMs,Bullet.SonecSweepEndMs,A,B,Bullet.ObjectData.Radius,Bullet.ObjectData.Radius,Kind,Id,Zone,Contact)
endfunction Entry

function CollisionGrenadeBoxEntry(Grenade ref as TGrenade,A as TPosition,B as TPosition,Kind as integer,Id as integer,Zone as integer,Contact ref as TProjectileContact)
    local Entry as float
    Entry = CollisionMovingBoxEntry(Grenade.PreviousPosition,Grenade.ObjectData.Position,Grenade.SweepStartMs,Grenade.SweepEndMs,A,B,Grenade.ObjectData.Size.Height*0.5,Grenade.ObjectData.Size.Width*0.5,Kind,Id,Zone,Contact)
endfunction Entry


// Shared moving composite footprint. Preserve the MG center-point rule and
// the grenade's existing rectangular footprint / 2px target sample grid.
function CollisionFlarakEntry(A0 as TPosition,A1 as TPosition,AT0 as integer,AT1 as integer,HW as float,HH as float,F ref as TFlarak,World ref as TWorld,Contact ref as TProjectileContact,Circle as integer)
    local Old as TFlarak
    local Pose as TFlarak
    local G as TFlarakPointGeometry
    local P as TPosition
    local Q as TPosition
    local MinPos as TPosition
    local MaxPos as TPosition
    local T0 as float
    local T1 as float
    local U0 as float
    local U1 as float
    local U as float
    local V as float
    local TimeMs as float
    local AngleDelta as float
    local Travel as float
    local Steps as integer
    local k as integer
    local ix as integer
    local iy as integer
    local Found as integer
    local Slot as integer
    local BestD as float
    local Dist as float
    local Entry as float
    local BroadR as float
    if F.Enabled = FALSE or F.Destroyed = TRUE then exitfunction -1.0
    Slot = CollisionFlarakPoseFind(F.FlameTargetId)
    if Slot >= 0
        Old = ProjectileFlarakPose[Slot]
    else
        Old = F
    endif
    T0 = ProjectileBoxStartMs
    T1 = ProjectileBoxEndMs
    if AT0 > T0 then T0 = AT0
    if AT1 < T1 then T1 = AT1
    if Slot < 0 then T0 = ProjectileBoxEndMs
    if T1 < T0 then exitfunction -1.0
    // Both poses closed: the interpolated frame cannot expose a hitbox.
    if Old.CurrentFrame <= 1 and F.CurrentFrame <= 1 then exitfunction -1.0
    // 73 encloses every corner of the existing 46 x 56 half-bound.
    // HW+HH conservatively encloses the projectile rectangle as well.
    P.x = Old.WorldX
    P.y = Old.WorldY
    Q.x = F.WorldX
    Q.y = F.WorldY
    BroadR = 73.0+HW+HH
    if Circle = TRUE then BroadR = 27.0+HW
    if CollisionBroadRadiusPossible(A0,A1,P,Q,BroadR) = FALSE then exitfunction -1.0
    U0 = 1
    U1 = 1
    if AT1 > AT0
        U0 = (T0-AT0)/(AT1-AT0)
        U1 = (T1-AT0)/(AT1-AT0)
    endif
    MinPos.x = Old.WorldX-46
    if F.WorldX-46 < MinPos.x then MinPos.x = F.WorldX-46
    MinPos.y = Old.WorldY-56
    if F.WorldY-56 < MinPos.y then MinPos.y = F.WorldY-56
    MaxPos.x = Old.WorldX+46
    if F.WorldX+46 > MaxPos.x then MaxPos.x = F.WorldX+46
    MaxPos.y = Old.WorldY+40
    if F.WorldY+40 > MaxPos.y then MaxPos.y = F.WorldY+40
    P = CollisionPositionAt(A0,A1,U0)
    Q = CollisionPositionAt(A0,A1,U1)
    Entry = CollisionBoxSweepEntry(P,Q,MinPos,MaxPos,HW,HH)
    if Entry < 0 then exitfunction -1.0
    AngleDelta = F.CurrentLauncherAngle-Old.CurrentLauncherAngle
    while AngleDelta > 180
        AngleDelta = AngleDelta-360
    endwhile
    while AngleDelta < -180
        AngleDelta = AngleDelta+360
    endwhile
    Travel = abs(Q.x-P.x)+abs(Q.y-P.y)+abs(F.WorldX-Old.WorldX)+abs(F.WorldY-Old.WorldY)+abs(AngleDelta)*0.8+abs(F.CurrentFrame-Old.CurrentFrame)*4
    Travel = Travel+abs(F.NowMs-Old.NowMs)*1.0*FLARAK_FLAK_RISE_PX/FLARAK_FLAK_RISE_MS
    Steps = ceil(Travel/1.0)
    if Steps < 1 then Steps = 1
    // Constant state fields are copied once; only geometry changes per sample.
    Pose = F
    for k = 0 to Steps
        U = U0+(U1-U0)*k/Steps
        TimeMs = T0+(T1-T0)*k/Steps
        V = 1
        if ProjectileBoxEndMs > ProjectileBoxStartMs then V = (TimeMs-ProjectileBoxStartMs)/(ProjectileBoxEndMs-ProjectileBoxStartMs)
        Pose.WorldX = Old.WorldX+(F.WorldX-Old.WorldX)*V
        Pose.WorldY = Old.WorldY+(F.WorldY-Old.WorldY)*V
        Pose.CurrentLauncherAngle = Old.CurrentLauncherAngle+AngleDelta*V
        Pose.CurrentFrame = floor(Old.CurrentFrame+(F.CurrentFrame-Old.CurrentFrame)*V+0.5)
        Pose.NowMs = floor(Old.NowMs+(F.NowMs-Old.NowMs)*V+0.5)
        P = CollisionPositionAt(A0,A1,U)
        Found = FALSE
        if Circle = TRUE
            if FlarakCircleHits(Pose,P.x,P.y,HW) then Found = TRUE
        else
        if HW = 0 and HH = 0
            if FlarakPointHits(Pose,World,P.x,P.y)
                Found = TRUE
                Q = P
            endif
        else
            FlarakPreparePointGeometry(Pose,G)
            BestD = 1000000000
            // Only examine samples in the grenade's immediate rectangle.
            for ix = ceil((P.x-HW-Pose.WorldX)/2.0) to floor((P.x+HW-Pose.WorldX)/2.0)
                for iy = ceil((P.y-HH-Pose.WorldY)/2.0) to floor((P.y+HH-Pose.WorldY)/2.0)
                    Q.x = Pose.WorldX+ix*2
                    Q.y = Pose.WorldY+iy*2
                    if FlarakPreparedPointHits(G,Q.x,Q.y)
                        Dist = (Q.x-P.x)*(Q.x-P.x)+(Q.y-P.y)*(Q.y-P.y)
                        if Dist < BestD
                            BestD = Dist
                            Contact.ContactPosition = Q
                            Found = TRUE
                        endif
                    endif
                next iy
            next ix
        endif
        endif
        if Found = TRUE
            Contact.Fraction = U
            Contact.TimeMs = TimeMs
            Contact.ProjectilePosition = P
            Contact.TargetPosition.x = Pose.WorldX
            Contact.TargetPosition.y = Pose.WorldY
            if Circle = TRUE or (HW = 0 and HH = 0) then Contact.ContactPosition = P
            exitfunction U
        endif
    next k
endfunction -1.0


// Flame circles keep their rounded corners, unlike the MG expanded AABB.
// Split the relative path at the four moving faces. In each interval the
// closest-point displacement is linear and its squared length quadratic.
function CollisionFlameBoxHits(Flame ref as TFlame,A as TPosition,B as TPosition,Kind as integer,Id as integer,Zone as integer,Square as integer)
    local Contact as TProjectileContact
    local Entry as float
    local R as float
    local Slot as integer
    local k as integer
    local n as integer
    local i as integer
    local T0 as float
    local T1 as float
    local U as float
    local V as float
    local Tmp as float
    local P as TPosition
    local Q as TPosition
    local L0 as TPosition
    local L1 as TPosition
    local H0 as TPosition
    local H1 as TPosition
    local G0 as float[3]
    local G1 as float[3]
    local Cuts as float[5]
    local D0 as TPosition
    local D1 as TPosition
    local C as TPosition
    R = FlameCollisionRadius(Flame)
    Entry = CollisionMovingBoxEntry(Flame.PreviousPosition,Flame.ObjectData.Position,Flame.SweepStartMs,Flame.SweepEndMs,A,B,R,R,Kind,Id,Zone,Contact)
    if Entry < 0 then exitfunction FALSE
    if Square = TRUE then exitfunction TRUE
    Slot = CollisionBoxPoseFind(Kind,Id,Zone)
    T0 = Contact.TimeMs
    T1 = ProjectileBoxEndMs
    if Flame.SweepEndMs < T1 then T1 = Flame.SweepEndMs
    P = CollisionPositionAtTime(Flame.PreviousPosition,Flame.ObjectData.Position,Flame.SweepStartMs,Flame.SweepEndMs,T0)
    Q = CollisionPositionAtTime(Flame.PreviousPosition,Flame.ObjectData.Position,Flame.SweepStartMs,Flame.SweepEndMs,T1)
    L0 = A
    L1 = A
    H0 = B
    H1 = B
    if Slot >= 0
        L0 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MinPos,A,ProjectileBoxStartMs,ProjectileBoxEndMs,T0)
        L1 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MinPos,A,ProjectileBoxStartMs,ProjectileBoxEndMs,T1)
        H0 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MaxPos,B,ProjectileBoxStartMs,ProjectileBoxEndMs,T0)
        H1 = CollisionPositionAtTime(ProjectileBoxPose[Slot].MaxPos,B,ProjectileBoxStartMs,ProjectileBoxEndMs,T1)
    endif
    G0[0] = L0.x-P.x
    G1[0] = L1.x-Q.x
    G0[1] = P.x-H0.x
    G1[1] = Q.x-H1.x
    G0[2] = L0.y-P.y
    G1[2] = L1.y-Q.y
    G0[3] = P.y-H0.y
    G1[3] = Q.y-H1.y
    Cuts[0] = 0
    Cuts[1] = 1
    n = 1
    for k = 0 to 3
        if G0[k]*G1[k] < 0
            n = n+1
            Cuts[n] = -G0[k]/(G1[k]-G0[k])
        endif
    next k
    for i = 0 to n-1
        for k = i+1 to n
            if Cuts[k] < Cuts[i]
                Tmp = Cuts[i]
                Cuts[i] = Cuts[k]
                Cuts[k] = Tmp
            endif
        next k
    next i
    C.x = 0
    C.y = 0
    for i = 0 to n-1
        U = Cuts[i]
        V = Cuts[i+1]
        D0.x = CollisionPositive(G0[0]+(G1[0]-G0[0])*U)+CollisionPositive(G0[1]+(G1[1]-G0[1])*U)
        D0.y = CollisionPositive(G0[2]+(G1[2]-G0[2])*U)+CollisionPositive(G0[3]+(G1[3]-G0[3])*U)
        D1.x = CollisionPositive(G0[0]+(G1[0]-G0[0])*V)+CollisionPositive(G0[1]+(G1[1]-G0[1])*V)
        D1.y = CollisionPositive(G0[2]+(G1[2]-G0[2])*V)+CollisionPositive(G0[3]+(G1[3]-G0[3])*V)
        if CollisionCircleSweepEntry(D0,D1,C,R) >= 0 then exitfunction TRUE
    next i
endfunction FALSE

function CollisionPositive(V as float)
    if V < 0 then exitfunction 0.0
endfunction V

function CollisionFlameOrbHits(Flame ref as TFlame,Orb ref as TOrb)
    local A as TPosition
    local B as TPosition
    local Slot as integer
    local k as integer
    local StartMs as integer
    A = Orb.ObjectData.Position
    B = A
    StartMs = ProjectileBoxEndMs
    Slot = CollisionBoxPoseFind(DAMAGE_OBJECT_ORB,Orb.FlameTargetId,0)
    if Slot >= 0
        A.x = (ProjectileBoxPose[Slot].MinPos.x+ProjectileBoxPose[Slot].MaxPos.x)*0.5
        A.y = (ProjectileBoxPose[Slot].MinPos.y+ProjectileBoxPose[Slot].MaxPos.y)*0.5
        StartMs = ProjectileBoxStartMs
    endif
    if CollisionTimedCircleEntry(Flame.PreviousPosition,Flame.ObjectData.Position,Flame.SweepStartMs,Flame.SweepEndMs,A,B,StartMs,ProjectileBoxEndMs,FlameCollisionRadius(Flame)+Orb.ObjectData.Radius) >= 0 then exitfunction TRUE
endfunction FALSE

function CollisionFlameMineHits(Flame ref as TFlame,Mine ref as TMine)
    local Entry as float
    Entry = CollisionMineEntry(Flame.PreviousPosition,Flame.ObjectData.Position,Flame.SweepStartMs,Flame.SweepEndMs,FlameCollisionRadius(Flame),Mine)
    if Entry >= 0 then exitfunction TRUE
endfunction FALSE

function CollisionFlameFlarakHits(Flame ref as TFlame,F ref as TFlarak,World ref as TWorld)
    local Contact as TProjectileContact
    local R as float
    local Entry as float
    R = FlameCollisionRadius(Flame)
    Entry = CollisionFlarakEntry(Flame.PreviousPosition,Flame.ObjectData.Position,Flame.SweepStartMs,Flame.SweepEndMs,R,R,F,World,Contact,TRUE)
    if Entry >= 0 then exitfunction TRUE
endfunction FALSE


// Projectile event arbitration. All candidate passes are read-only while
// scanning; only the selected source/target pair may mutate state on replay.
// Re-scan after a consumed event to avoid stale target candidates.
#constant PROJECTILE_EVENT_BOMB_IMPACT 1
#constant PROJECTILE_EVENT_ROCKET_IMPACT 2
#constant PROJECTILE_EVENT_ENEMY_BULLET 3
#constant PROJECTILE_EVENT_PLAYER_BULLET 4
#constant PROJECTILE_EVENT_GRENADE 5
#constant PROJECTILE_EVENT_FLAME_BOMB 6
#constant PROJECTILE_EVENT_FLAME_ROCKET 7
#constant PROJECTILE_EVENT_PLASMA_BOMB 8
#constant PROJECTILE_EVENT_PLASMA_ROCKET 9
global ProjectileEventMode as integer
global ProjectileEventKind as integer
global ProjectileEventSource as integer
global ProjectileEventTarget as integer
global ProjectileEventZone as integer
global ProjectileEventTime as float
global ProjectileEventApplied as integer
global ProjectileEventFirstScan as integer

// Only the nearest candidate per consuming projectile and actual contacts
// for penetrating weapons are recorded. Order is the original scan order.
type TProjectileEventCandidate
    Enabled as integer
    Kind as integer
    Source as integer
    Target as integer
    Zone as integer
    ContactMs as float
endtype
global ProjectileEventCandidates as TProjectileEventCandidate[-1]
global ProjectileEventCollectCache as integer
global ProjectileEventCandidateIndex as integer

function CollisionEventLoopFirst()
    if ProjectileEventMode = 2 then exitfunction ProjectileEventSource
endfunction 0

function CollisionEventLoopLast(LastSlot as integer)
    if ProjectileEventMode = 2 then exitfunction ProjectileEventSource
endfunction LastSlot

// These existing branches only consume their bullet and update delayed HP,
// hit flash and trace. No candidate can target the consumed bullet, and
// target removal is handled outside the event phase. All other event
// families conservatively invalidate the candidate cache.
function CollisionEventCanReuse(Kind as integer,Zone as integer)
    if Kind = PROJECTILE_EVENT_PLAYER_BULLET
        if Zone >= 1 and Zone <= 5 then exitfunction TRUE
    endif
    if Kind = PROJECTILE_EVENT_ENEMY_BULLET
        if Zone >= 2 and Zone <= 4 then exitfunction TRUE
    endif
endfunction FALSE

// A plain bomb/platform impact consumes only its bomb and queues a
// blast. The blast's damage is applied after the event phase. Reuse
// candidates only if no active weapon could have targeted that bomb.
// Enemy bullets test Sonec, mines and chests, never bombs.
function CollisionEventBombReuseAllowed(Game ref as TGame,Kind as integer,Zone as integer,HasRocket as integer)
    local k as integer
    if Kind <> PROJECTILE_EVENT_BOMB_IMPACT or Zone <> 3 or HasRocket = TRUE then exitfunction FALSE
    for k = 0 to Game.BulletList.Bullet.Length
        if Game.BulletList.Bullet[k].Enabled = TRUE and Game.BulletList.Bullet[k].CollisionData.CollisionType <> TYPEENEMY then exitfunction FALSE
    next k
    for k = 0 to Game.GrenadeList.Grenade.Length
        if Game.GrenadeList.Grenade[k].Enabled = TRUE then exitfunction FALSE
    next k
    for k = 0 to Game.FlameList.Flame.Length
        if Game.FlameList.Flame[k].Enabled = TRUE then exitfunction FALSE
    next k
    for k = 0 to Game.PlasmaBlitzList.PlasmaBlitz.Length
        if Game.PlasmaBlitzList.PlasmaBlitz[k].Enabled = TRUE then exitfunction FALSE
    next k
endfunction TRUE

function CollisionEventCanReuseAfterReplay(Game ref as TGame,Kind as integer,Zone as integer)
    local k as integer
    local Allowed as integer
    if CollisionEventCanReuse(Kind,Zone) then exitfunction TRUE
    if Kind <> PROJECTILE_EVENT_BOMB_IMPACT or Zone <> 3 then exitfunction FALSE
    // Keep mixed rocket/bomb phases on the conservative existing path.
    for k = 0 to FlarakList.Length
        if FlarakList[k].Rocket1.Active = TRUE or FlarakList[k].Rocket2.Active = TRUE then exitfunction FALSE
    next k
    Allowed = CollisionEventBombReuseAllowed(Game,Kind,Zone,FALSE)
endfunction Allowed

function CollisionEventPickCached()
    local i as integer
    ProjectileEventKind = 0
    ProjectileEventCandidateIndex = -1
    for i = 0 to ProjectileEventCandidates.Length
        if ProjectileEventCandidates[i].Enabled = TRUE
            if ProjectileEventKind = 0 or ProjectileEventCandidates[i].ContactMs < ProjectileEventTime
                ProjectileEventKind = ProjectileEventCandidates[i].Kind
                ProjectileEventSource = ProjectileEventCandidates[i].Source
                ProjectileEventTarget = ProjectileEventCandidates[i].Target
                ProjectileEventZone = ProjectileEventCandidates[i].Zone
                ProjectileEventTime = ProjectileEventCandidates[i].ContactMs
                ProjectileEventCandidateIndex = i
            endif
        endif
    next i
endfunction

function CollisionEventSourceAllowed(Kind as integer,Source as integer)
    if ProjectileEventMode <> 2 then exitfunction TRUE
    if ProjectileEventKind = Kind and ProjectileEventSource = Source then exitfunction TRUE
endfunction FALSE

function CollisionEventAccept(Kind as integer,Source as integer,Target as integer,Zone as integer,StartMs as integer,EndMs as integer,Entry as float)
    local T as float
    local Candidate as TProjectileEventCandidate
    if Entry < 0 or Entry > 1 then exitfunction FALSE
    if ProjectileEventMode = 0 then exitfunction TRUE
    T = (StartMs-ProjectileBoxStartMs)*1.0+(EndMs-StartMs)*Entry
    if ProjectileEventMode = 1
        if ProjectileEventCollectCache = TRUE
            Candidate.Enabled = TRUE
            Candidate.Kind = Kind
            Candidate.Source = Source
            Candidate.Target = Target
            Candidate.Zone = Zone
            Candidate.ContactMs = T
            ProjectileEventCandidates.Insert(Candidate)
        endif
        // Strict comparison preserves pass/slot order for exact ties.
        if ProjectileEventKind = 0 or T < ProjectileEventTime
            ProjectileEventKind = Kind
            ProjectileEventSource = Source
            ProjectileEventTarget = Target
            ProjectileEventZone = Zone
            ProjectileEventTime = T
            if ProjectileEventCollectCache = TRUE then ProjectileEventCandidateIndex = ProjectileEventCandidates.Length
        endif
        exitfunction FALSE
    endif
    if ProjectileEventApplied = FALSE and ProjectileEventKind = Kind and ProjectileEventSource = Source and ProjectileEventTarget = Target and ProjectileEventZone = Zone
        ProjectileEventApplied = TRUE
        exitfunction TRUE
    endif
endfunction FALSE

function CollisionEventPass(Game ref as TGame,Now as integer)
    local k as integer
    local HasBomb as integer
    local HasRocket as integer
    for k = 0 to Game.Bomber.Bomb.Length
        if Game.Bomber.Bomb[k].Enabled = TRUE
            HasBomb = TRUE
            exit
        endif
    next k
    for k = 0 to FlarakList.Length
        if FlarakList[k].Rocket1.Active = TRUE or FlarakList[k].Rocket2.Active = TRUE
            HasRocket = TRUE
            exit
        endif
    next k
    // Natural impacts win exact ties; consuming shots then penetrating
    // interceptors. No damage is applied by these passes during collection.
    if HasBomb = TRUE then BomberBombCollideAll(Game.Bomber,Game,Now)
    if HasRocket = TRUE then FlarakRocketImpactEvents(Game,Now)
    if FramePerfActive = TRUE then DetailPerfStart(31)
    BulletCollide(Game.BulletList,Game.Sonec,Game.Shield,Game,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(31)
    if FramePerfActive = TRUE then DetailPerfStart(32)
    BulletCollidePlayerTargets(Game.BulletList,Game.OrbList,Game.WalkerList,Game.MineList,Game.SimpleMineList,Game.ChestList,Game.Drone,Game,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(32)
    if FramePerfActive = TRUE then DetailPerfStart(6)
    GrenadeCollideAll(Game,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(6)
    if HasBomb = TRUE then BomberBombCollideFlames(Game.Bomber,Game.FlameList,Game,Now)
    if HasRocket = TRUE then FlarakRocketCollideFlames(Game,Now)
    if HasBomb = TRUE then BomberBombCollidePlasmaBlitz(Game.Bomber,Game.PlasmaBlitzList,Game,Now)
    if HasRocket = TRUE then FlarakRocketCollidePlasma(Game,Now)
endfunction

// Replay only the selected family. Its outer loop is limited to the
// selected source, and the existing narrow-phase/target check still runs.
function CollisionEventReplay(Game ref as TGame,Now as integer)
    if ProjectileEventKind = PROJECTILE_EVENT_BOMB_IMPACT then BomberBombCollideAll(Game.Bomber,Game,Now)
    if ProjectileEventKind = PROJECTILE_EVENT_ROCKET_IMPACT then FlarakRocketImpactEvents(Game,Now)
    if ProjectileEventKind = PROJECTILE_EVENT_ENEMY_BULLET
        if FramePerfActive = TRUE then DetailPerfStart(33)
        BulletCollide(Game.BulletList,Game.Sonec,Game.Shield,Game,Now)
        if FramePerfActive = TRUE then DetailPerfEnd(33)
    endif
    if ProjectileEventKind = PROJECTILE_EVENT_PLAYER_BULLET
        if FramePerfActive = TRUE then DetailPerfStart(34)
        BulletCollidePlayerTargets(Game.BulletList,Game.OrbList,Game.WalkerList,Game.MineList,Game.SimpleMineList,Game.ChestList,Game.Drone,Game,Now)
        if FramePerfActive = TRUE then DetailPerfEnd(34)
    endif
    if ProjectileEventKind = PROJECTILE_EVENT_GRENADE
        if FramePerfActive = TRUE then DetailPerfStart(7)
        GrenadeCollideAll(Game,Now)
        if FramePerfActive = TRUE then DetailPerfEnd(7)
    endif
    if ProjectileEventKind = PROJECTILE_EVENT_FLAME_BOMB then BomberBombCollideFlames(Game.Bomber,Game.FlameList,Game,Now)
    if ProjectileEventKind = PROJECTILE_EVENT_FLAME_ROCKET then FlarakRocketCollideFlames(Game,Now)
    if ProjectileEventKind = PROJECTILE_EVENT_PLASMA_BOMB then BomberBombCollidePlasmaBlitz(Game.Bomber,Game.PlasmaBlitzList,Game,Now)
    if ProjectileEventKind = PROJECTILE_EVENT_PLASMA_ROCKET then FlarakRocketCollidePlasma(Game,Now)
endfunction

function CollisionResolveProjectileEvents(Game ref as TGame,Now as integer)
    local Reuse as integer
    ProjectileEventFirstScan = TRUE
    CollisionDebugBeginEvents()
    Reuse = FALSE
    repeat
        ProjectileEventMode = 1
        ProjectileEventKind = 0
        ProjectileEventApplied = FALSE
        ProjectileEventCandidateIndex = -1
        if Reuse = TRUE
            if FramePerfActive = TRUE then DetailPerfStart(38)
            CollisionEventPickCached()
            if FramePerfActive = TRUE then DetailPerfEnd(38)
            if ProjectileEventKind > 0 then CollisionDebugCacheReuses = CollisionDebugCacheReuses+1
        else
            ProjectileEventCandidates.Length = -1
            ProjectileEventCollectCache = TRUE
            if FramePerfActive = TRUE
                DetailPerfShotCounts[4] = DetailPerfShotCounts[4]+1
                DetailPerfStart(36)
            endif
            CollisionEventPass(Game,Now)
            if FramePerfActive = TRUE then DetailPerfEnd(36)
            ProjectileEventCollectCache = FALSE
            CollisionDebugScans = CollisionDebugScans+1
        endif
        ProjectileEventFirstScan = FALSE
        if ProjectileEventKind = 0 then exit
        ProjectileEventMode = 2
        if FramePerfActive = TRUE
            DetailPerfShotCounts[5] = DetailPerfShotCounts[5]+1
            DetailPerfStart(37)
        endif
        CollisionEventReplay(Game,Now)
        if FramePerfActive = TRUE then DetailPerfEnd(37)
        if ProjectileEventApplied = FALSE
            CollisionDebugReplayFailed = CollisionDebugReplayFailed+1
            exit
        endif
        CollisionDebugWriteEvent(Now)
        Reuse = CollisionEventCanReuseAfterReplay(Game,ProjectileEventKind,ProjectileEventZone)
        if ProjectileEventCandidateIndex >= 0 and ProjectileEventCandidateIndex <= ProjectileEventCandidates.Length
            ProjectileEventCandidates[ProjectileEventCandidateIndex].Enabled = FALSE
        else
            Reuse = FALSE
        endif
    until FALSE
    ProjectileEventCollectCache = FALSE
    ProjectileEventCandidates.Length = -1
    ProjectileEventMode = 0
endfunction
