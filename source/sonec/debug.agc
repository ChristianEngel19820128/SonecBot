// B03a/b: F10 toggles diagnostic geometry; F11 area, F12 platform bomb.
global ExplosionDebugVisible as integer
global DiagnosticNumberBank as integer
global DiagnosticNumberBankText as integer
global ExplosionDebugLineSprite as integer
global ExplosionDebugText as integer
global ExplosionDebugTraceEnabled as integer
global ExplosionDebugTraceStarted as integer
global ExplosionDebugTraceSequence as integer
global ExplosionDebugSummary as string
global ExplosionDebugTesting as integer

function ExplosionDebugInput(Game ref as TGame,Now as integer)
    local P as TPosition
    local Origin as TDamageOrigin
    local i as integer
    local Best as integer
    local Distance as float
    local BestDistance as float
    local AreaPressed as integer
    local WavePressed as integer
    local BombPressed as integer
    if GAME_DEBUG_ENABLED = 0 then exitfunction
    if ExplosionDebugVisible = FALSE then exitfunction
    if DiagnosticNumberBank = TRUE
        AreaPressed = GetKeyPressed(KEY_4)
        WavePressed = GetKeyPressed(KEY_5)
        BombPressed = GetKeyPressed(KEY_6)
    endif
    if Device$ = "windows"
        if GetRawKeyPressed(122) = 1
            if GetKeyState(KEY_SHIFT) = 1
                WavePressed = TRUE
            else
                AreaPressed = TRUE
            endif
        endif
        if GetRawKeyPressed(123) = 1 then BombPressed = TRUE
    endif
    if AreaPressed = FALSE and WavePressed = FALSE and BombPressed = FALSE then exitfunction
    P.x = GetPointerX()
    P.y = GetPointerY()+Game.World.Position.y
    if AreaPressed = TRUE then ExplosionAddProfile(Game,1,P,Now,Origin,ExplosionConfig.Area)
    if WavePressed = TRUE then ExplosionAddProfile(Game,5,P,Now,Origin,ExplosionConfig.Wave)
    if BombPressed = TRUE
        Best = -1
        BestDistance = 999999
        for i = 0 to Game.PlateList.Plate.Length
            if Game.PlateList.Plate[i].Enabled = TRUE
                if P.x >= Game.PlateList.Plate[i].CollisionData.Position1.x and P.x <= Game.PlateList.Plate[i].CollisionData.Position2.x
                    Distance = abs(P.y-Game.PlateList.Plate[i].CollisionData.Position1.y)
                    if Distance < BestDistance
                        Best = i
                        BestDistance = Distance
                    endif
                endif
            endif
        next i
        if Best >= 0
            if P.y > Game.PlateList.Plate[Best].CollisionData.Position1.y then P.y = Game.PlateList.Plate[Best].CollisionData.Position1.y
            ExplosionAddAboveYAttributed(Game.ExplosionList,Game.ProtoExplosion,Game,1,P,Game.PlateList.Plate[Best].CollisionData.Position1.y,Game.PlateList.Plate[Best].CollisionData.Position1.x,Game.PlateList.Plate[Best].CollisionData.Position2.x,Best,Now,Origin)
        endif
    endif
endfunction

function ExplosionDebugLine(X1 as float,Y1 as float,X2 as float,Y2 as float,R as integer,G as integer,B as integer)
    local DX as float
    local DY as float
    local L as float
    DX = X2-X1
    DY = Y2-Y1
    L = sqrt(DX*DX+DY*DY)
    if L <= 0 then exitfunction
    if ExplosionDebugLineSprite = 0 then ExplosionDebugLineSprite = CreateSprite(0)
    SetSpriteSize(ExplosionDebugLineSprite,L,1)
    SetSpriteOffset(ExplosionDebugLineSprite,0,0.5)
    SetSpriteAngle(ExplosionDebugLineSprite,ATan2(DY,DX))
    SetSpritePositionByOffset(ExplosionDebugLineSprite,X1,Y1)
    SetSpriteColor(ExplosionDebugLineSprite,R,G,B,255)
    DrawSprite(ExplosionDebugLineSprite)
endfunction

function ExplosionDebugDraw(Game ref as TGame)
    local i as integer
    local k as integer
    local X as float
    local Y as float
    local R as float
    local X1 as float
    local Y1 as float
    local X2 as float
    local Y2 as float
    local H as float
    local Edge as float
    local TopY as float
    local DX as float
    local L as float
    if GAME_DEBUG_ENABLED = 0 or ExplosionDebugVisible = FALSE then exitfunction
    if ExplosionDebugText = 0
        ExplosionDebugText = CreateText("")
        SetTextSize(ExplosionDebugText,12)
        SetTextPosition(ExplosionDebugText,8,120)
    endif
    SetTextString(ExplosionDebugText,"B03 M bank: 2 geometry | 4 area | 5 wave | 6 bomb | JSON "+Str(ExplosionConfigLoaded)+" fallback "+Str(ExplosionConfigFallbacks)+" | wave frames "+Str(Game.ProtoExplosion.AnimExplosion[5].Length+1)+" graphic "+Str(ExplosionConfig.Wave.Graphic))
    DrawText(ExplosionDebugText)
    for i = 0 to Game.ExplosionList.Explosion.Length
        if Game.ExplosionList.Explosion[i].Enabled = TRUE
            X = Game.ExplosionList.Explosion[i].ObjectData.Position.x
            Y = Game.ExplosionList.Explosion[i].ObjectData.Position.y-Game.World.Position.y
            R = Game.ExplosionList.Explosion[i].ObjectData.Radius
            for k = 0 to 35
                X1 = X+cos(k*10)*R
                Y1 = Y+sin(k*10)*R
                X2 = X+cos((k+1)*10)*R
                Y2 = Y+sin((k+1)*10)*R
                ExplosionDebugLine(X1,Y1,X2,Y2,0,255,255)
            next k
            if Game.ExplosionList.Explosion[i].Profile.DamageMode = EXPLOSION_MODE_WAVE and Game.ExplosionList.Explosion[i].DamageActive = TRUE
                R = Game.ExplosionList.Explosion[i].WaveInnerRadius
                for k = 0 to 35
                    X1 = X+cos(k*10)*R
                    Y1 = Y+sin(k*10)*R
                    X2 = X+cos((k+1)*10)*R
                    Y2 = Y+sin((k+1)*10)*R
                    ExplosionDebugLine(X1,Y1,X2,Y2,255,255,0)
                next k
            endif
            if Game.ExplosionList.Explosion[i].LimitDamageBelowY = TRUE
                TopY = Game.ExplosionList.Explosion[i].DamageMaxY-Game.World.Position.y
                H = ExplosionMaxFloat(1.0,TopY-Y)
                for k = 0 to 1
                    Edge = Game.ExplosionList.Explosion[i].ImpactPlateLeftX
                    if k = 1 then Edge = Game.ExplosionList.Explosion[i].ImpactPlateRightX
                    DX = Edge-X
                    L = sqrt(DX*DX+H*H)
                    if L > 0
                        ExplosionDebugLine(Edge,TopY,Edge+DX/L*Game.ExplosionList.Explosion[i].DesignRadius,TopY+H/L*Game.ExplosionList.Explosion[i].DesignRadius,255,100,0)
                    endif
                next k
            endif
        endif
    next i
endfunction

 // Central accepted-hit trace, separate from B02 damage results.
function ExplosionDebugTraceHit(E ref as TExplosion,Kind as integer,Id as integer,Zone as integer,Now as integer,DeltaMs as integer)
    local FileID as integer
    local Row as string
    local Distance as float
    local Fraction as float
    if DiagnosticCsvAllowed = FALSE or ExplosionDebugTraceEnabled = FALSE or ExplosionDebugTesting = TRUE then exitfunction
    SetFolder("/")
    if ExplosionDebugTraceStarted = FALSE
        FileID = OpenToWrite("sonec_explosion_diagnostics.csv",0)
        if FileID = 0
            ExplosionDebugTraceEnabled = FALSE
            exitfunction
        endif
        WriteLine(FileID,"round,sequence,update,now_ms,source_id,mode,target_kind,target_id,zone,delta_ms,interval_ms,contact_distance,contact_fraction,previous_radius,outer_radius,inner_radius,max_radius,width,edge_percent,profile_damage,base_damage,damage_type,ap")
        CloseFile(FileID)
        ExplosionDebugTraceStarted = TRUE
    endif
    FileID = OpenToWrite("sonec_explosion_diagnostics.csv",1)
    if FileID = 0
        ExplosionDebugTraceEnabled = FALSE
        exitfunction
    endif
    Distance = -1
    Fraction = -1
    if E.Profile.DamageMode = EXPLOSION_MODE_WAVE
        Distance = E.ContactDistance
        Fraction = E.ContactTime
    endif
    ExplosionDebugTraceSequence = ExplosionDebugTraceSequence+1
    Row = Str(DamageTraceRound)+","+Str(ExplosionDebugTraceSequence)+","+Str(ExplosionUpdateSerial)+","+Str(Now)+","+Str(E.BulletData.DamageOrigin.SourceId)+","+Str(E.Profile.DamageMode)+","+Str(Kind)+","+Str(Id)+","+Str(Zone)+","+Str(DeltaMs)+","+Str(E.Profile.HitIntervalMs)+","+Str(Distance)+","+Str(Fraction)
    Row = Row+","+Str(E.WavePreviousRadius)+","+Str(E.ObjectData.Radius)+","+Str(E.WaveInnerRadius)+","+Str(E.DesignRadius)+","+Str(E.Profile.WaveWidth)+","+Str(E.Profile.EdgePercent)+","+Str(E.Profile.Damage)+","+Str(ExplosionContactDamage(E))+","+Str(E.Profile.DamageType)+","+Str(E.Profile.ArmorPenetration)
    WriteLine(FileID,Row)
    CloseFile(FileID)
endfunction

// Reference for the former two-pass clipped explosion path.
function ExplosionDebugClippedFlarakReference(E ref as TExplosion,F ref as TFlarak,W ref as TWorld)
    local IX as integer
    local IY as integer
    local P as TPosition
    local R as float
    R = E.ObjectData.Radius
    if FlarakAreaHits(F,W,E.ObjectData.Position.x,E.ObjectData.Position.y,R,R,TRUE) = FALSE then exitfunction FALSE
    for IX = -23 to 23
        P.x = F.WorldX+IX*2
        for IY = -28 to 20
            P.y = F.WorldY+IY*2
            if FlarakPointHits(F,W,P.x,P.y)
                if ExplosionPointHits(E,P) then exitfunction TRUE
            endif
        next IY
    next IX
endfunction FALSE

function ExplosionDebugClippedFlarakTest(Variant as integer)
    local E as TExplosion
    local F as TFlarak
    local W as TWorld
    local FrameIndex as integer
    local AngleIndex as integer
    local CaseIndex as integer
    local Expected as integer
    local HitCount as integer
    local MissCount as integer
    F.Enabled = TRUE
    F.Variant = Variant
    F.WorldX = 123.25
    F.WorldY = 80.5
    F.FlakRiseStartMs = 1000
    E.Profile.DamageMode = EXPLOSION_MODE_BOMB
    E.LimitDamageBelowY = TRUE
    E.DamageMaxY = F.WorldY
    E.ImpactPlateLeftX = F.WorldX-10
    E.ImpactPlateRightX = F.WorldX+10
    for FrameIndex = 1 to 5
        F.CurrentFrame = FrameIndex
        for AngleIndex = 0 to 3
            F.CurrentLauncherAngle = AngleIndex*45
            F.NowMs = 1000+AngleIndex*250
            for CaseIndex = 0 to 7
                E.ObjectData.Position.x = F.WorldX
                E.ObjectData.Position.y = F.WorldY
                E.ObjectData.Radius = 30
                select CaseIndex
                    case 0
                        E.ObjectData.Radius = 2
                    endcase
                    case 1
                        E.ObjectData.Position.y = F.WorldY-18
                        E.ObjectData.Radius = 1
                    endcase
                    case 2
                        E.ObjectData.Position.x = F.WorldX-35
                        E.ObjectData.Radius = 20
                    endcase
                    case 3
                        E.ObjectData.Position.x = F.WorldX+35
                        E.ObjectData.Radius = 20
                    endcase
                    case 4
                        E.ObjectData.Position.y = F.WorldY+14
                        E.ObjectData.Radius = 2
                    endcase
                    case 5
                        E.ObjectData.Position.x = F.WorldX+14
                        E.ObjectData.Position.y = F.WorldY-4
                        E.ObjectData.Radius = 10
                    endcase
                    case 6
                        E.ObjectData.Position.x = F.WorldX+100
                    endcase
                endselect
                Expected = ExplosionDebugClippedFlarakReference(E,F,W)
                if ExplosionFlarakHits(E,F,W) <> Expected then exitfunction FALSE
                if Expected = TRUE
                    HitCount = HitCount+1
                else
                    MissCount = MissCount+1
                endif
            next CaseIndex
        next AngleIndex
    next FrameIndex
    if HitCount = 0 or MissCount = 0 then exitfunction FALSE
    F.Destroyed = TRUE
    if ExplosionFlarakHits(E,F,W) then exitfunction FALSE
endfunction TRUE

// Exercise all four sublattices, including contacts missed by the first
// coarse pass, and compare ordinary blasts with the unchanged 2px reference.
function ExplosionDebugAdaptiveFlarakTest(Variant as integer)
    local E as TExplosion
    local F as TFlarak
    local W as TWorld
    local FrameIndex as integer
    local AngleIndex as integer
    local CaseIndex as integer
    local ModeIndex as integer
    local Expected as integer
    local HitCount as integer
    local MissCount as integer
    F.Enabled = TRUE
    F.Variant = Variant
    F.WorldX = 123.25
    F.WorldY = 80.5
    F.FlakRiseStartMs = 1000
    F.NowMs = 1500
    F.CurrentFrame = 5
    F.CurrentLauncherAngle = 0
    E.DamageMaxY = F.WorldY+10
    E.ImpactPlateLeftX = F.WorldX-10
    E.ImpactPlateRightX = F.WorldX+10
    E.ObjectData.Radius = 0.25
    for ModeIndex = 0 to 1
        E.LimitDamageBelowY = ModeIndex
        E.Profile.DamageMode = EXPLOSION_MODE_AREA
        if ModeIndex = 1 then E.Profile.DamageMode = EXPLOSION_MODE_BOMB
        for CaseIndex = 0 to 3
            E.ObjectData.Position.x = F.WorldX+floor(CaseIndex/2.0)*2
            E.ObjectData.Position.y = F.WorldY+(CaseIndex-floor(CaseIndex/2.0)*2)*2
            if ExplosionFlarakHits(E,F,W) = FALSE then exitfunction FALSE
        next CaseIndex
        // Between lattice points: no hit even though inside the continuous shape.
        E.ObjectData.Position.x = F.WorldX+1
        E.ObjectData.Position.y = F.WorldY+1
        if ExplosionFlarakHits(E,F,W) then exitfunction FALSE
    next ModeIndex
    E.LimitDamageBelowY = FALSE
    E.Profile.DamageMode = EXPLOSION_MODE_AREA
    for FrameIndex = 1 to 5
        F.CurrentFrame = FrameIndex
        for AngleIndex = 0 to 3
            F.CurrentLauncherAngle = AngleIndex*45
            F.NowMs = 1000+AngleIndex*250
            for CaseIndex = 0 to 7
                E.ObjectData.Position.x = F.WorldX+(CaseIndex-4)*9
                E.ObjectData.Position.y = F.WorldY+(CaseIndex-3)*5
                E.ObjectData.Radius = 1+CaseIndex*3
                Expected = FlarakAreaHits(F,W,E.ObjectData.Position.x,E.ObjectData.Position.y,E.ObjectData.Radius,E.ObjectData.Radius,TRUE)
                if ExplosionFlarakHits(E,F,W) <> Expected then exitfunction FALSE
                if Expected = TRUE
                    HitCount = HitCount+1
                else
                    MissCount = MissCount+1
                endif
            next CaseIndex
        next AngleIndex
    next FrameIndex
    if HitCount = 0 or MissCount = 0 then exitfunction FALSE
endfunction TRUE

// Local synthetic geometry and histories; no live HP or explosion insertion.
// Compare the shared axis window with exact enumeration, including
// tangent endpoints, fractional coordinates and empty windows.
function ExplosionDebugRasterWindowTest()
    local W as TRasterAxisWindow2
    local Origin as float
    local LowerBound as float
    local UpperBound as float
    local P as float
    local i as integer
    local j as integer
    local k as integer
    local Expected as integer
    local Actual as integer
    for i = 0 to 4
        Origin = 123.25+i*0.125
        if i = 3 then Origin = 999999.5
        if i = 4 then Origin = -999999.5
        for j = -35 to 35
            LowerBound = Origin+j
            UpperBound = LowerBound+Abs(j)*0.25
            W.FirstIndex = -23
            W.LastIndex = 23
            RasterClipAxis2(W,Origin,LowerBound,UpperBound)
            for k = -23 to 23
                P = Origin+k*2
                Expected = FALSE
                if P >= LowerBound and P <= UpperBound then Expected = TRUE
                Actual = FALSE
                if k >= W.FirstIndex and k <= W.LastIndex then Actual = TRUE
                if Expected <> Actual then exitfunction FALSE
            next k
        next j
    next i
endfunction TRUE

function ExplosionDebugWindowFlarakTest(Variant as integer)
    local E as TExplosion
    local F as TFlarak
    local W as TWorld
    local PoseIndex as integer
    local CaseIndex as integer
    local ModeIndex as integer
    local Expected as integer
    local Hits as integer
    local Misses as integer
    F.Enabled = TRUE
    F.Variant = Variant
    F.FlakRiseStartMs = 1000
    for PoseIndex = 0 to 5
        F.WorldX = 123.25
        F.WorldY = -80.5
        if PoseIndex = 4 then F.WorldX = 999990.25
        if PoseIndex = 5 then F.WorldX = 1000010.25
        F.CurrentFrame = 5
        if PoseIndex = 0 then F.CurrentFrame = 2
        if PoseIndex = 1 then F.CurrentFrame = 4
        F.CurrentLauncherAngle = PoseIndex*37
        F.NowMs = 1000+PoseIndex*100
        E.DamageMaxY = F.WorldY-4
        E.ImpactPlateLeftX = F.WorldX-18
        E.ImpactPlateRightX = F.WorldX+18
        for ModeIndex = 0 to 1
            E.LimitDamageBelowY = ModeIndex
            E.Profile.DamageMode = EXPLOSION_MODE_AREA
            if ModeIndex = 1 then E.Profile.DamageMode = EXPLOSION_MODE_BOMB
            for CaseIndex = 0 to 15
                E.ObjectData.Position.x = F.WorldX+(CaseIndex-8)*4
                E.ObjectData.Position.y = F.WorldY+(CaseIndex-8)*1.5
                E.ObjectData.Radius = 2+CaseIndex*0.5
                if CaseIndex = 0
                    E.ObjectData.Position.x = F.WorldX
                    E.ObjectData.Position.y = F.WorldY+14
                    E.ObjectData.Radius = 0.25
                endif
                if CaseIndex = 1
                    E.ObjectData.Position.x = F.WorldX+1
                    E.ObjectData.Position.y = F.WorldY+1
                    E.ObjectData.Radius = 1
                endif
                if CaseIndex = 2
                    E.ObjectData.Position.x = F.WorldX+40
                    E.ObjectData.Position.y = F.WorldY
                    E.ObjectData.Radius = 10
                endif
                if CaseIndex = 3
                    E.ObjectData.Position.x = F.WorldX
                    E.ObjectData.Position.y = F.WorldY-4
                    E.ObjectData.Radius = 50
                endif
                if ModeIndex = 1
                    Expected = ExplosionDebugClippedFlarakReference(E,F,W)
                else
                    Expected = FlarakAreaHits(F,W,E.ObjectData.Position.x,E.ObjectData.Position.y,E.ObjectData.Radius,E.ObjectData.Radius,TRUE)
                endif
                if ExplosionFlarakHits(E,F,W) <> Expected then exitfunction FALSE
                if Expected = TRUE
                    Hits = Hits+1
                else
                    Misses = Misses+1
                endif
            next CaseIndex
        next ModeIndex
    next PoseIndex
    if Hits = 0 or Misses = 0 then exitfunction FALSE
endfunction TRUE

// Reuse one cache across distinct explosions and pose/identity changes.
// Compare with the original independent area and clipped reference scans.
function ExplosionDebugRasterCacheTest(Variant as integer)
    local E as TExplosion
    local F as TFlarak
    local W as TWorld
    local Cache as TExplosionFlarakRasterCache
    local PoseIndex as integer
    local CaseIndex as integer
    local ModeIndex as integer
    local Expected as integer
    local Actual as integer
    local Hits as integer
    local Misses as integer
    local Builds as integer
    F.Enabled = TRUE
    F.Variant = Variant
    F.FlameTargetId = 123
    F.WorldX = 123.25
    F.WorldY = -80.5
    F.CurrentFrame = 5
    F.FlakRiseStartMs = 1000
    F.NowMs = 1500
    for PoseIndex = 0 to 9
        // Change one cache-key property at a time, including identity
        // and an intermediate rise pose.
        if PoseIndex = 1 then F.CurrentLauncherAngle = 37
        if PoseIndex = 2 then F.WorldX = F.WorldX+0.125
        if PoseIndex = 3 then F.WorldY = F.WorldY-0.25
        if PoseIndex = 4 then F.NowMs = 1250
        if PoseIndex = 5 then F.FlakRiseStartMs = 1100
        if PoseIndex = 6 then F.CurrentFrame = 3
        if PoseIndex = 7 then F.FlameTargetId = 124
        if PoseIndex = 8 then F.WorldX = 1000010.25
        if PoseIndex = 9 then F.CurrentFrame = 5
        E.DamageMaxY = F.WorldY-4
        E.ImpactPlateLeftX = F.WorldX-12
        E.ImpactPlateRightX = F.WorldX+18
        // First two relevant calls prove lazy construction and reuse.
        E.Profile.DamageMode = EXPLOSION_MODE_AREA
        E.LimitDamageBelowY = FALSE
        E.ObjectData.Position.x = F.WorldX
        E.ObjectData.Position.y = F.WorldY+8
        E.ObjectData.Radius = 25
        Expected = FlarakAreaHits(F,W,E.ObjectData.Position.x,E.ObjectData.Position.y,25,25,TRUE)
        if ExplosionAreaFlarakHitsCached(E,F,Cache) <> Expected then exitfunction FALSE
        if Cache.Built = TRUE then exitfunction FALSE
        if ExplosionAreaFlarakHitsCached(E,F,Cache) <> Expected then exitfunction FALSE
        if Cache.Built = FALSE then exitfunction FALSE
        if Cache.Samples.Length < 0 then exitfunction FALSE
        Builds = Builds+1
        for ModeIndex = 0 to 1
            E.LimitDamageBelowY = ModeIndex
            E.Profile.DamageMode = EXPLOSION_MODE_AREA
            if ModeIndex = 1 then E.Profile.DamageMode = EXPLOSION_MODE_BOMB
            for CaseIndex = 0 to 15
                E.ObjectData.Position.x = F.WorldX+(CaseIndex-8)*4.25
                E.ObjectData.Position.y = F.WorldY+(CaseIndex-8)*1.5
                E.ObjectData.Radius = 1+CaseIndex*2
                if CaseIndex = 0
                    E.ObjectData.Position.x = F.WorldX
                    E.ObjectData.Position.y = F.WorldY+14
                    E.ObjectData.Radius = 0.25
                endif
                if CaseIndex = 1
                    E.ObjectData.Position.x = F.WorldX+1
                    E.ObjectData.Position.y = F.WorldY+1
                    E.ObjectData.Radius = 1
                endif
                if ModeIndex = 1
                    Expected = ExplosionDebugClippedFlarakReference(E,F,W)
                else
                    Expected = FlarakAreaHits(F,W,E.ObjectData.Position.x,E.ObjectData.Position.y,E.ObjectData.Radius,E.ObjectData.Radius,TRUE)
                endif
                Actual = ExplosionAreaFlarakHitsCached(E,F,Cache)
                if Actual <> Expected then exitfunction FALSE
                if Actual = TRUE
                    Hits = Hits+1
                else
                    Misses = Misses+1
                endif
            next CaseIndex
        next ModeIndex
    next PoseIndex
    // Destruction/disable must bypass a previously built cache.
    F.Destroyed = TRUE
    if ExplosionAreaFlarakHitsCached(E,F,Cache) then exitfunction FALSE
    F.Destroyed = FALSE
    F.Enabled = FALSE
    if ExplosionAreaFlarakHitsCached(E,F,Cache) then exitfunction FALSE
    if Hits = 0 or Misses = 0 or Builds <> 10 then exitfunction FALSE
endfunction TRUE

// The original ExplosionPointHits remains the independent reference.
// Sample points above/below/on the platform and both shadow edges,
// including tangencies, fractional coordinates and near-zero radii.
function ExplosionDebugFlarakDamageOrderTest()
    local E as TExplosion
    local P as TPosition
    local ModeIndex as integer
    local CaseIndex as integer
    local IX as integer
    local IY as integer
    local Expected as integer
    local HitCount as integer
    local MissCount as integer
    local ShadowCount as integer
    E.ImpactPlateLeftX = 110.25
    E.ImpactPlateRightX = 136.25
    E.DamageMaxY = 80.5
    for ModeIndex = 0 to 1
        E.LimitDamageBelowY = ModeIndex
        E.Profile.DamageMode = EXPLOSION_MODE_AREA
        if ModeIndex = 1 then E.Profile.DamageMode = EXPLOSION_MODE_BOMB
        for CaseIndex = 0 to 7
            E.ObjectData.Position.x = 123.25+(CaseIndex-3)*6.5
            E.ObjectData.Position.y = 80.5-(CaseIndex-2)*4.25
            E.ObjectData.Radius = 0.25+CaseIndex*8
            for IX = -16 to 16
                P.x = 123.25+IX*2
                for IY = -12 to 12
                    P.y = 80.5+IY*2
                    Expected = ExplosionPointHits(E,P)
                    if ExplosionFlarakDamagePointHits(E,P) <> Expected then exitfunction FALSE
                    if Expected = TRUE
                        HitCount = HitCount+1
                    else
                        MissCount = MissCount+1
                    endif
                    if ExplosionDamageAllowed(E,P) = FALSE then ShadowCount = ShadowCount+1
                next IY
            next IX
        next CaseIndex
    next ModeIndex
    if HitCount = 0 or MissCount = 0 or ShadowCount = 0 then exitfunction FALSE
    // Exact inclusive radius and platform boundary comparisons.
    E.LimitDamageBelowY = TRUE
    E.Profile.DamageMode = EXPLOSION_MODE_BOMB
    E.ObjectData.Position.x = E.ImpactPlateLeftX
    E.ObjectData.Position.y = E.DamageMaxY-10
    E.ObjectData.Radius = 20
    P.x = E.ImpactPlateLeftX
    P.y = E.DamageMaxY+10
    if ExplosionFlarakDamagePointHits(E,P) then exitfunction FALSE
    P.y = E.DamageMaxY-30
    if ExplosionFlarakDamagePointHits(E,P) = FALSE then exitfunction FALSE
    P.y = E.DamageMaxY
    if ExplosionFlarakDamagePointHits(E,P) = FALSE then exitfunction FALSE
endfunction TRUE

function ExplosionDebugRunSelfTests()
    local E as TExplosion
    local A as TPosition
    local B as TPosition
    local Passed as integer
    local Saved as TExplosionPose[-1]
    Saved = ExplosionPreviousPose
    ExplosionPreviousPose.Length = -1
    ExplosionDebugTesting = TRUE
    ExplosionProfileDefaults(E.Profile,EXPLOSION_MODE_WAVE)
    E.DesignRadius = 200
    E.ObjectData.Radius = 100
    E.WavePreviousRadius = 60
    E.Profile.WaveWidth = 20
    E.TargetKind = DAMAGE_OBJECT_CHEST
    E.TargetId = 999999
    E.TargetZone = 0
    E.Hits.Length = -1
    E.ContactDistance = 0
    if ExplosionContactDamage(E) = 100 then Passed = Passed+1
    E.ContactDistance = 100
    if ExplosionContactDamage(E) = 40 then Passed = Passed+1
    E.ContactDistance = 200
    if ExplosionContactDamage(E) = 25 then Passed = Passed+1
    E.Profile.EdgePercent = 100
    if ExplosionContactDamage(E) = 100 then Passed = Passed+1
    E.Profile.EdgePercent = 25
    E.Profile.Damage = 1
    if ExplosionContactDamage(E) = 1 then Passed = Passed+1
    E.Profile.Damage = 100
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,1,0,100) then Passed = Passed+1
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,1,0,900) = FALSE then Passed = Passed+1
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,2,0,100) then Passed = Passed+1
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,1,1,100) then Passed = Passed+1
    E.Hits.Length = -1
    E.Profile.DamageMode = EXPLOSION_MODE_AREA
    E.Profile.HitIntervalMs = 100
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,1,0,0) then Passed = Passed+1
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,1,0,99) = FALSE then Passed = Passed+1
    if ExplosionAcceptHit(E,DAMAGE_OBJECT_CHEST,1,0,100) then Passed = Passed+1
    E.Profile.DamageMode = EXPLOSION_MODE_WAVE
    // New target behind the front, then inside the current ring.
    A.x = 50
    if ExplosionWaveShape(E,A,A,0) = FALSE then Passed = Passed+1
    A.x = 90
    if ExplosionWaveShape(E,A,A,0) then Passed = Passed+1
    // Stationary target reached between frames.
    A.x = 75
    ExplosionPoseSave(E.TargetKind,E.TargetId,0,A,A,0)
    if ExplosionWaveShape(E,A,A,0)
        if abs(E.ContactDistance-75) < 0.1 then Passed = Passed+1
    endif
    // Moving inward crosses the outer front.
    ExplosionPreviousPose.Length = -1
    A.x = 130
    ExplosionPoseSave(E.TargetKind,E.TargetId,0,A,A,0)
    B.x = 30
    if ExplosionWaveShape(E,B,B,0) then Passed = Passed+1
    // Moving outward catches the rear boundary.
    ExplosionPreviousPose.Length = -1
    A.x = 10
    ExplosionPoseSave(E.TargetKind,E.TargetId,0,A,A,0)
    B.x = 130
    if ExplosionWaveShape(E,B,B,0) then Passed = Passed+1
    // Zero-width front still crosses a stationary target.
    ExplosionPreviousPose.Length = -1
    E.Profile.WaveWidth = 0
    A.x = 75
    ExplosionPoseSave(E.TargetKind,E.TargetId,0,A,A,0)
    if ExplosionWaveShape(E,A,A,0) then Passed = Passed+1
    ExplosionPreviousPose = Saved
    ExplosionDebugTesting = FALSE
    if ExplosionDebugClippedFlarakTest(FLARAK_VARIANT_ROCKET) then Passed = Passed+1
    if ExplosionDebugClippedFlarakTest(FLARAK_VARIANT_FLAK) then Passed = Passed+1
    if ExplosionDebugAdaptiveFlarakTest(FLARAK_VARIANT_ROCKET) then Passed = Passed+1
    if ExplosionDebugAdaptiveFlarakTest(FLARAK_VARIANT_FLAK) then Passed = Passed+1
    if ExplosionDebugRasterWindowTest() then Passed = Passed+1
    if ExplosionDebugWindowFlarakTest(FLARAK_VARIANT_ROCKET) then Passed = Passed+1
    if ExplosionDebugWindowFlarakTest(FLARAK_VARIANT_FLAK) then Passed = Passed+1
    if ExplosionDebugRasterCacheTest(FLARAK_VARIANT_ROCKET) then Passed = Passed+1
    if ExplosionDebugRasterCacheTest(FLARAK_VARIANT_FLAK) then Passed = Passed+1
    if ExplosionDebugFlarakDamageOrderTest() then Passed = Passed+1
    ExplosionDebugSummary = Str(Passed)+"/28"
endfunction


// B03e event trace: accepted replay events only, not candidate scans.
global CollisionDebugSummary as string
global CollisionDebugTraceStarted as integer
global CollisionDebugSequence as integer
global CollisionDebugScans as integer
global CollisionDebugCacheReuses as integer
global CollisionDebugApplied as integer
global CollisionDebugReplayFailed as integer
global CollisionDebugReverse as integer
global CollisionDebugLastTime as float

function CollisionDebugBeginEvents()
    CollisionDebugScans = 0
    CollisionDebugCacheReuses = 0
    CollisionDebugApplied = 0
    CollisionDebugReplayFailed = 0
    CollisionDebugReverse = 0
    CollisionDebugLastTime = -1000000000
endfunction

function CollisionDebugWriteEvent(Now as integer)
    local FileID as integer
    local Row as string
    CollisionDebugApplied = CollisionDebugApplied+1
    if ProjectileEventTime < CollisionDebugLastTime then CollisionDebugReverse = CollisionDebugReverse+1
    CollisionDebugLastTime = ProjectileEventTime
    if DiagnosticCsvAllowed = FALSE or ExplosionDebugTraceEnabled = FALSE or ExplosionDebugTesting = TRUE then exitfunction
    SetFolder("/")
    if CollisionDebugTraceStarted = FALSE
        FileID = OpenToWrite("sonec_projectile_diagnostics.csv",0)
        if FileID = 0
            ExplosionDebugTraceEnabled = FALSE
            exitfunction
        endif
        WriteLine(FileID,"round,sequence,update,now_ms,frame_start_ms,event_order,scan,contact_offset_ms,event_kind,source_slot,target_slot,target_zone,reverse_count")
        CloseFile(FileID)
        CollisionDebugTraceStarted = TRUE
    endif
    FileID = OpenToWrite("sonec_projectile_diagnostics.csv",1)
    if FileID = 0
        ExplosionDebugTraceEnabled = FALSE
        exitfunction
    endif
    CollisionDebugSequence = CollisionDebugSequence+1
    Row = Str(DamageTraceRound)+","+Str(CollisionDebugSequence)+","+Str(ExplosionUpdateSerial)+","+Str(Now)+","+Str(ProjectileBoxStartMs)+","+Str(CollisionDebugApplied)+","+Str(CollisionDebugScans)+","+Str(ProjectileEventTime)+","+Str(ProjectileEventKind)+","+Str(ProjectileEventSource)+","+Str(ProjectileEventTarget)+","+Str(ProjectileEventZone)+","+Str(CollisionDebugReverse)
    WriteLine(FileID,Row)
    CloseFile(FileID)
endfunction

// Compare the prepared raster predicate against the unchanged reference.
function CollisionDebugPreparedPointTest(Variant as integer)
    local F as TFlarak
    local G as TFlarakPointGeometry
    local W as TWorld
    local Frame as integer
    local A as integer
    local R as integer
    local IX as integer
    local IY as integer
    local X as float
    local Y as float
    F.Enabled = TRUE
    F.Variant = Variant
    F.WorldX = 123.25
    F.WorldY = -47.5
    F.FlakRiseStartMs = 1000
    for Frame = 1 to 5
        F.CurrentFrame = Frame
        for A = 0 to 3
            F.CurrentLauncherAngle = A*45
            for R = 0 to 2
                F.NowMs = 1000+R*250
                FlarakPreparePointGeometry(F,G)
                for IX = -12 to 12
                    X = F.WorldX+IX*2
                    for IY = -12 to 12
                        Y = F.WorldY+IY*2
                        if FlarakPreparedPointHits(G,X,Y) <> FlarakPointHits(F,W,X,Y) then exitfunction FALSE
                    next IY
                next IX
            next R
        next A
    next Frame
    F.Destroyed = TRUE
    FlarakPreparePointGeometry(F,G)
    if FlarakPreparedPointHits(G,F.WorldX,F.WorldY+14) then exitfunction FALSE
endfunction TRUE

function CollisionDebugExplosionEligibleTest()
    local E as TExplosion
    local H as TExplosionHit
    E.Profile.DamageMode = EXPLOSION_MODE_AREA
    E.Profile.HitIntervalMs = 100
    E.Hits.Length = -1
    H.TargetKind = DAMAGE_OBJECT_FLARAK
    H.TargetId = 42
    H.Zone = 0
    H.LastMs = 1000
    E.Hits.Insert(H)
    if ExplosionHitEligible(E,DAMAGE_OBJECT_FLARAK,42,0,1099) then exitfunction FALSE
    if ExplosionHitEligible(E,DAMAGE_OBJECT_FLARAK,42,0,1100) = FALSE then exitfunction FALSE
    if ExplosionHitEligible(E,DAMAGE_OBJECT_FLARAK,43,0,1001) = FALSE then exitfunction FALSE
    E.Profile.DamageMode = EXPLOSION_MODE_WAVE
    if ExplosionHitEligible(E,DAMAGE_OBJECT_FLARAK,42,0,2000) then exitfunction FALSE
    if ExplosionHitEligible(E,DAMAGE_OBJECT_FLARAK,42,1,2000) = FALSE then exitfunction FALSE
    if E.Hits.Length <> 0 or E.Hits[0].LastMs <> 1000 then exitfunction FALSE
endfunction TRUE

// Synthetic checks call the production geometry and arbitration functions.
// No live targets, HP, sprite creation or event pass execution.
// Exact former pixelwise placement functions, for selftests only.
function CollisionDebugFlarakPlacementReference(Plate ref as TPlate,PlateIndex as integer,ChestList ref as TChestList)
    local Candidate as integer
    local MaxLeft as integer
    local ChestIndex as integer
    local Blocked as integer
    local BestLeft as integer
    local BestDistance as float
    local Distance as float
    local ChestLeft as float
    local ChestRight as float
    MaxLeft = Floor(Plate.ObjectData.Size.Width-FLARAK_TEST_CELL_W)
    BestLeft = -1
    BestDistance = Plate.ObjectData.Size.Width+1
    for Candidate = 0 to MaxLeft
        Blocked = FALSE
        for ChestIndex = 0 to ChestList.Chest.Length
            if ChestList.Chest[ChestIndex].Enabled = TRUE and ChestList.Chest[ChestIndex].CollisionData.Index = PlateIndex
                ChestLeft = ChestList.Chest[ChestIndex].CollisionData.Position.x
                ChestRight = ChestLeft+ChestList.Chest[ChestIndex].ObjectData.Size.Width
                if Candidate < ChestRight and Candidate+FLARAK_TEST_CELL_W > ChestLeft
                    Blocked = TRUE
                endif
            endif
        next ChestIndex
        if Blocked = FALSE
            Distance = Abs(Candidate+FLARAK_TEST_CELL_W*0.5-Plate.ObjectData.Size.Width*0.5)
            if Distance < BestDistance
                BestDistance = Distance
                BestLeft = Candidate
            endif
        endif
    next Candidate
endfunction BestLeft

function CollisionDebugPodPlacementReference(Plate ref as TPlate,PlateIndex as integer,ChestList ref as TChestList)
    local Candidate as integer
    local k as integer
    local Blocked as integer
    local LeftX as float
    local RightX as float
    local OtherLeft as float
    local OtherRight as float
    local Best as float
    local Dist as float
    local BestDist as float
    Best = -1
    BestDist = Plate.ObjectData.Size.Width+1
    for Candidate = Ceil(JUMPPOD_CELL_W*0.5) to Floor(Plate.ObjectData.Size.Width-JUMPPOD_CELL_W*0.5)
        LeftX = Candidate-JUMPPOD_CELL_W*0.5
        RightX = Candidate+JUMPPOD_CELL_W*0.5
        Blocked = FALSE
        for k = 0 to ChestList.Chest.Length
            if ChestList.Chest[k].Enabled = TRUE and ChestList.Chest[k].CollisionData.Index = PlateIndex
                OtherLeft = ChestList.Chest[k].CollisionData.Position.x
                OtherRight = OtherLeft+ChestList.Chest[k].ObjectData.Size.Width
                if LeftX < OtherRight and RightX > OtherLeft then Blocked = TRUE
            endif
        next k
        for k = 0 to FlarakList.Length
            if FlarakList[k].Enabled = TRUE and FlarakList[k].PlateIndex = PlateIndex and FlarakCarrierMatches(FlarakList[k],Plate) = TRUE
                OtherLeft = FlarakList[k].PlateOffsetX-FLARAK_TEST_CELL_W*0.5
                OtherRight = OtherLeft+FLARAK_TEST_CELL_W
                if LeftX < OtherRight and RightX > OtherLeft then Blocked = TRUE
            endif
        next k
        for k = 0 to JumppodList.Length
            if JumppodList[k].Enabled = TRUE and JumppodList[k].PlateIndex = PlateIndex
                OtherLeft = JumppodList[k].OffsetX-JUMPPOD_CELL_W*0.5
                OtherRight = OtherLeft+JUMPPOD_CELL_W
                if LeftX < OtherRight and RightX > OtherLeft then Blocked = TRUE
            endif
        next k
        if Blocked = FALSE
            Dist = Abs(Candidate-Plate.ObjectData.Size.Width*0.5)
            if Dist < BestDist
                Best = Candidate
                BestDist = Dist
            endif
        endif
    next Candidate
endfunction Best

function CollisionDebugPlacementCases(PodMode as integer)
    local Plate as TPlate
    local Chests as TChestList
    local C as TChest
    local F as TFlarak
    local J as TJumppod
    local WidthIndex as integer
    local CaseIndex as integer
    local k as integer
    local Expected as float
    local Actual as float
    local Hits as integer
    local Misses as integer
    Plate.Enabled = TRUE
    Plate.WeaponDepthId = 70001
    for WidthIndex = 0 to 6
        Plate.ObjectData.Size.Width = 79+WidthIndex*53.25
        if WidthIndex = 1 then Plate.ObjectData.Size.Width = 80
        if WidthIndex = 2 then Plate.ObjectData.Size.Width = 81
        for CaseIndex = 0 to 9
            Chests.Chest.Length = -1
            FlarakList.Length = -1
            JumppodList.Length = -1
            // Empty, fully blocked, exact fit, fractional/touching edges,
            // overlapping and unsorted intervals, both chest colors,
            // disabled entries and entries on another platform.
            for k = 0 to CaseIndex-1
                C.Enabled = TRUE
                C.IsBackground = FALSE
                C.CollisionData.Index = 4
                C.CollisionData.Position.x = Plate.ObjectData.Size.Width*0.5-13.25+k*23.5
                C.ObjectData.Size.Width = 12.5+k*7
                if k = 1 then C.IsBackground = TRUE
                if k = 2 then C.Enabled = FALSE
                if k = 3 then C.CollisionData.Index = 5
                if k = 4 then C.CollisionData.Position.x = 0
                if k = 5 then C.CollisionData.Position.x = 80
                if k = 6 then C.ObjectData.Size.Width = Plate.ObjectData.Size.Width
                if k = 7 then C.CollisionData.Position.x = 79.99999
                Chests.Chest.Insert(C)
            next k
            if PodMode = TRUE and CaseIndex >= 3
                F.Enabled = TRUE
                F.PlateIndex = 4
                F.CarrierPlateId = Plate.WeaponDepthId
                F.PlateOffsetX = Plate.ObjectData.Size.Width-40
                FlarakList.Insert(F)
                F.CarrierPlateId = Plate.WeaponDepthId+1
                F.PlateOffsetX = 40
                FlarakList.Insert(F)
                F.CarrierPlateId = Plate.WeaponDepthId
                F.PlateIndex = 5
                FlarakList.Insert(F)
                J.Enabled = TRUE
                J.PlateIndex = 4
                J.OffsetX = 40
                if CaseIndex >= 5 then JumppodList.Insert(J)
                J.PlateIndex = 5
                JumppodList.Insert(J)
                J.PlateIndex = 4
                J.Enabled = FALSE
                JumppodList.Insert(J)
            endif
            if PodMode = TRUE
                Expected = CollisionDebugPodPlacementReference(Plate,4,Chests)
                Actual = JumppodFreeCenter(Plate,4,Chests)
            else
                Expected = CollisionDebugFlarakPlacementReference(Plate,4,Chests)
                Actual = FlarakFindFreeOffsetX(Plate,4,Chests)
            endif
            if Expected <> Actual then exitfunction FALSE
            if Actual >= 0
                Hits = Hits+1
            else
                Misses = Misses+1
            endif
        next CaseIndex
    next WidthIndex
    if Hits = 0 or Misses = 0 then exitfunction FALSE
endfunction TRUE

function CollisionDebugPlacementTest(PodMode as integer)
    local SavedFlaraks as TFlarak[-1]
    local SavedPods as TJumppod[-1]
    local Passed as integer
    SavedFlaraks = FlarakList
    SavedPods = JumppodList
    Passed = CollisionDebugPlacementCases(PodMode)
    FlarakList = SavedFlaraks
    JumppodList = SavedPods
endfunction Passed

// Former center-out search retained only for regression comparisons.
function CollisionDebugWalkerPlacementReference(ChestList ref as TChestList,Plate ref as TPlate,PlateIndex as integer)

	local SpawnOffsetX as float
	local HullHalfWidth as float
	local CenterOffsetX as float
	local CandidateX as float
	local SearchSteps as integer
	local i as integer

	SpawnOffsetX = -1
	HullHalfWidth = WALKER_HULL_HALF_WIDTH + WALKER_HULL_HORIZONTAL_CLEARANCE
	if Plate.ObjectData.Size.Width >= HullHalfWidth*2
		CenterOffsetX = Plate.ObjectData.Size.Width*0.5
		SearchSteps = Floor(CenterOffsetX-HullHalfWidth)
		for i = 0 to SearchSteps
			if SpawnOffsetX < 0
				CandidateX = CenterOffsetX + i
				if CandidateX + HullHalfWidth <= Plate.ObjectData.Size.Width
					if WalkerChestAreaFree(ChestList,PlateIndex,CandidateX,-30.0) = TRUE
						SpawnOffsetX = CandidateX
					endif
				endif
			endif
			if SpawnOffsetX < 0 and i > 0
				CandidateX = CenterOffsetX - i
				if CandidateX - HullHalfWidth >= 0
					if WalkerChestAreaFree(ChestList,PlateIndex,CandidateX,-30.0) = TRUE
						SpawnOffsetX = CandidateX
					endif
				endif
			endif
		next i
	endif

endfunction SpawnOffsetX

function CollisionDebugWalkerPlacementTest()
    local Plate as TPlate
    local Chests as TChestList
    local C as TChest
    local WidthIndex as integer
    local CaseIndex as integer
    local k as integer
    local Expected as float
    local Actual as float
    local Hits as integer
    local Misses as integer
    local CenterX as float
    Plate.Enabled = TRUE
    for WidthIndex = 0 to 9
        Plate.ObjectData.Size.Width = 109+WidthIndex*46.25
        if WidthIndex = 1 then Plate.ObjectData.Size.Width = 110
        if WidthIndex = 2 then Plate.ObjectData.Size.Width = 111
        CenterX = Plate.ObjectData.Size.Width*0.5
        for CaseIndex = 0 to 9
            Chests.Chest.Length = -1
            for k = 0 to CaseIndex-1
                C.Enabled = TRUE
                C.IsBackground = FALSE
                C.CollisionData.Index = 4
                C.CollisionData.Position.x = CenterX-10.25+k*19.5
                C.CollisionData.Position.y = -30
                C.ObjectData.Size.Width = 20.5+k*5
                C.ObjectData.Size.Height = 30
                if k = 1 then C.IsBackground = TRUE
                if k = 2 then C.Enabled = FALSE
                if k = 3 then C.CollisionData.Index = 5
                if k = 4 then C.CollisionData.Position.y = 5
                if k = 5 then C.CollisionData.Position.y = -110
                if k = 6 then C.CollisionData.Position.x = 0
                if k = 7 then C.ObjectData.Size.Width = Plate.ObjectData.Size.Width
                Chests.Chest.Insert(C)
            next k
            Expected = CollisionDebugWalkerPlacementReference(Chests,Plate,4)
            Actual = WalkerFindSpawnOffset(Chests,Plate,4)
            if Expected <> Actual then exitfunction FALSE
            if Actual >= 0
                Hits = Hits+1
            else
                Misses = Misses+1
            endif
        next CaseIndex
    next WidthIndex
    if Hits = 0 or Misses = 0 then exitfunction FALSE
    // Symmetric obstacle: exact edge contact at either side is legal.
    // The old center-out order chooses the right side on equal distances.
    Plate.ObjectData.Size.Width = 300.5
    CenterX = Plate.ObjectData.Size.Width*0.5
    Chests.Chest.Length = -1
    C.Enabled = TRUE
    C.IsBackground = FALSE
    C.CollisionData.Index = 4
    C.CollisionData.Position.x = CenterX-10
    C.CollisionData.Position.y = -30
    C.ObjectData.Size.Width = 20
    C.ObjectData.Size.Height = 30
    Chests.Chest.Insert(C)
    if WalkerFindSpawnOffset(Chests,Plate,4) <> CenterX+65 then exitfunction FALSE
    Chests.Chest[0].IsBackground = TRUE
    if WalkerFindSpawnOffset(Chests,Plate,4) <> CenterX then exitfunction FALSE
endfunction TRUE

// No live objects, sprites or damage: exercise the actual new guard.
function CollisionDebugBombReuseGuardTest()
    local G as TGame
    G.BulletList.Bullet.Length = 1
    G.GrenadeList.Grenade.Length = 0
    G.FlameList.Flame.Length = -1
    G.PlasmaBlitzList.PlasmaBlitz.Length = 0
    G.BulletList.Bullet[0].Enabled = TRUE
    G.BulletList.Bullet[0].CollisionData.CollisionType = TYPEENEMY
    G.BulletList.Bullet[1].CollisionData.CollisionType = TYPEPLAYERONE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,FALSE) = FALSE then exitfunction FALSE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,1,FALSE) then exitfunction FALSE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,2,FALSE) then exitfunction FALSE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_GRENADE,3,FALSE) then exitfunction FALSE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,TRUE) then exitfunction FALSE
    G.BulletList.Bullet[1].Enabled = TRUE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,FALSE) then exitfunction FALSE
    G.BulletList.Bullet[1].Enabled = FALSE
    G.GrenadeList.Grenade[0].Enabled = TRUE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,FALSE) then exitfunction FALSE
    G.GrenadeList.Grenade[0].Enabled = FALSE
    G.FlameList.Flame.Length = 0
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,FALSE) then exitfunction FALSE
    G.FlameList.Flame.Length = -1
    G.PlasmaBlitzList.PlasmaBlitz[0].Enabled = TRUE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,FALSE) then exitfunction FALSE
    G.PlasmaBlitzList.PlasmaBlitz[0].Enabled = FALSE
    if CollisionEventBombReuseAllowed(G,PROJECTILE_EVENT_BOMB_IMPACT,3,FALSE) = FALSE then exitfunction FALSE
endfunction TRUE

function CollisionDebugRunSelfTests()
    local A as TPosition
    local B as TPosition
    local C as TPosition
    local D as TPosition
    local P as TPosition
    local Contact as TProjectileContact
    local Entry as float
    local Passed as integer
    local BombSlot as integer
    local CacheOrderOK as integer
    local Saved as TProjectileBoxPose[-1]
    local SavedStart as integer
    local SavedEnd as integer
    local SavedMode as integer
    local SavedKind as integer
    local SavedSource as integer
    local SavedTarget as integer
    local SavedZone as integer
    local SavedTime as float
    local SavedApplied as integer
    local M as TMine
    local TestFlame as TFlame
    local F as TFlarak
    local W as TWorld
    local SavedFlarak as TFlarak[-1]
    SavedFlarak = ProjectileFlarakPose
    Saved = ProjectileBoxPose
    SavedStart = ProjectileBoxStartMs
    SavedEnd = ProjectileBoxEndMs
    SavedMode = ProjectileEventMode
    SavedKind = ProjectileEventKind
    SavedSource = ProjectileEventSource
    SavedTarget = ProjectileEventTarget
    SavedZone = ProjectileEventZone
    SavedTime = ProjectileEventTime
    SavedApplied = ProjectileEventApplied
    ProjectileBoxPose.Length = -1
    ProjectileBoxStartMs = 100
    ProjectileBoxEndMs = 200
    A.x = 0
    B.x = 100
    C.x = 50
    D.x = 50
    // 1: circle crossed entirely, endpoints outside.
    Entry = CollisionCircleSweepEntry(A,B,C,10)
    if abs(Entry-0.4) < 0.001 then Passed = Passed+1
    // 2: endpoint inside, actual entry before endpoint.
    B.x = 45
    Entry = CollisionCircleSweepEntry(A,B,C,10)
    if abs(Entry-40.0/45.0) < 0.001 then Passed = Passed+1
    // 3: two moving circles approach.
    B.x = 100
    C.x = 100
    D.x = 0
    Entry = CollisionTimedCircleEntry(A,B,100,200,C,D,100,200,10)
    if abs(Entry-0.45) < 0.001 then Passed = Passed+1
    // 4: different existence intervals cannot collide.
    Entry = CollisionTimedCircleEntry(A,B,100,140,C,D,150,200,10)
    if Entry < 0 then Passed = Passed+1
    // 5: target center and surface distinct at contact.
    CollisionResolveCircleContact(A,B,100,200,C,D,100,200,6,0.45,Contact)
    if abs(Contact.ProjectilePosition.x-45) < 0.001 and abs(Contact.TargetPosition.x-55) < 0.001 and abs(Contact.ContactPosition.x-49) < 0.001 then Passed = Passed+1
    // 6: moving mine crosses stationary shot.
    M.PreviousPosition.x = 100
    M.ObjectData.Position.x = 0
    M.ObjectData.Radius = 5
    M.SweepStartMs = 100
    M.SweepEndMs = 200
    A.x = 50
    Entry = CollisionMineEntry(A,A,100,200,5,M)
    if abs(Entry-0.4) < 0.001 then Passed = Passed+1
    // 7: translating box crosses a stationary projectile.
    C.x = 90
    C.y = -5
    D.x = 110
    D.y = 5
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,999999,0,C,D)
    C.x = -10
    D.x = 10
    Entry = CollisionMovingBoxEntry(A,A,100,200,C,D,0,0,DAMAGE_OBJECT_CHEST,999999,0,Contact)
    if abs(Entry-0.4) < 0.001 then Passed = Passed+1
    // 8: surface contact on expanded stationary rectangle.
    ProjectileBoxPose.Length = -1
    C.x = 40
    D.x = 60
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,999999,0,C,D)
    A.x = 0
    B.x = 100
    Entry = CollisionMovingBoxEntry(A,B,100,200,C,D,5,5,DAMAGE_OBJECT_CHEST,999999,0,Contact)
    if abs(Entry-0.35) < 0.001 and abs(Contact.ContactPosition.x-40) < 0.001 then Passed = Passed+1
    // 9: newly spawned target cannot be hit before frame end.
    Entry = CollisionMovingBoxEntry(A,B,100,200,C,D,0,0,DAMAGE_OBJECT_CHEST,999998,0,Contact)
    if Entry < 0 then Passed = Passed+1
    // 10: independent zones do not inherit old poses.
    Entry = CollisionMovingBoxEntry(A,B,100,200,C,D,0,0,DAMAGE_OBJECT_CHEST,999999,1,Contact)
    if Entry < 0 then Passed = Passed+1
    // 11: interpolated target position at source entry time.
    C.x = 100
    D.x = 0
    P = CollisionTargetAtEntry(C,D,100,200,120,160,0.5)
    if abs(P.x-60) < 0.001 then Passed = Passed+1
    // 12: plasma cannot intercept before creation.
    C.x = 40
    D.x = 60
    Entry = CollisionTimedAreaEntry(A,B,100,200,170,C,D,0)
    if Entry < 0 then Passed = Passed+1
    // 13-18: real selector, read-only collection, time vs fraction,
    // exact tie, replay filtering, single application, fresh rescan.
    ProjectileEventMode = 1
    ProjectileEventKind = 0
    ProjectileEventApplied = FALSE
    if CollisionEventAccept(PROJECTILE_EVENT_BOMB_IMPACT,1,0,1,100,200,0.6) = FALSE then Passed = Passed+1
    Entry = CollisionEventAccept(PROJECTILE_EVENT_GRENADE,2,1,1,100,150,0.8)
    if ProjectileEventKind = PROJECTILE_EVENT_GRENADE and abs(ProjectileEventTime-40) < 0.001 then Passed = Passed+1
    Entry = CollisionEventAccept(PROJECTILE_EVENT_PLAYER_BULLET,3,1,9,120,160,0.5)
    if ProjectileEventKind = PROJECTILE_EVENT_GRENADE then Passed = Passed+1
    ProjectileEventMode = 2
    if CollisionEventSourceAllowed(PROJECTILE_EVENT_PLAYER_BULLET,3) = FALSE and CollisionEventSourceAllowed(PROJECTILE_EVENT_GRENADE,2) = TRUE then Passed = Passed+1
    if CollisionEventAccept(PROJECTILE_EVENT_GRENADE,2,1,1,100,150,0.8)
        if CollisionEventAccept(PROJECTILE_EVENT_GRENADE,2,1,1,100,150,0.8) = FALSE then Passed = Passed+1
    endif
    ProjectileEventMode = 1
    ProjectileEventKind = 0
    ProjectileEventApplied = FALSE
    Entry = CollisionEventAccept(PROJECTILE_EVENT_BOMB_IMPACT,4,0,1,100,200,0.3)
    Entry = CollisionEventAccept(PROJECTILE_EVENT_GRENADE,5,4,1,100,200,0.5)
    if ProjectileEventKind = PROJECTILE_EVENT_BOMB_IMPACT and abs(ProjectileEventTime-30) < 0.001 then Passed = Passed+1
    // 19-24: conservative broad phase; reject distant pairs, never
    // reject crossing paths, tangency or a moving target passing a shot.
    A.x = 0
    A.y = 0
    B = A
    C.x = 100
    C.y = 100
    D = C
    if CollisionBroadRadiusPossible(A,B,C,D,10) = FALSE then Passed = Passed+1
    B.x = 100
    C.x = 50
    C.y = 0
    D = C
    if CollisionBroadRadiusPossible(A,B,C,D,10) then Passed = Passed+1
    B = A
    C.x = 8
    C.y = 8
    D = C
    if CollisionBroadRadiusPossible(A,B,C,D,10) = FALSE then Passed = Passed+1
    C.x = 100
    C.y = 0
    D.x = -100
    D.y = 0
    if CollisionBroadRadiusPossible(A,B,C,D,1) then Passed = Passed+1
    C.x = 10
    D = C
    if CollisionBroadRadiusPossible(A,B,C,D,10) then Passed = Passed+1
    ProjectileBoxPose.Length = -1
    C.x = 90
    C.y = -5
    D.x = 110
    D.y = 5
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,999999,0,C,D)
    C.x = -110
    D.x = -90
    Entry = CollisionMovingBoxEntry(A,A,100,200,C,D,0,0,DAMAGE_OBJECT_CHEST,999999,0,Contact)
    if abs(Entry-0.45) < 0.001 then Passed = Passed+1
    // 25-36: analytic circle/rectangle and half-disk geometry, then
    // production pose and continuous time sampling. No live sprite needed.
    if FlarakCircleRectLocalHits(8,0,6,3,2) then Passed = Passed+1
    if FlarakCircleRectLocalHits(8.1,0,6,3,2) = FALSE then Passed = Passed+1
    if FlarakCircleRectLocalHits(7,4,6,3,1) = FALSE then Passed = Passed+1
    if FlarakCircleHalfDiskHits(0,-16,15,1) then Passed = Passed+1
    if FlarakCircleHalfDiskHits(0,2,15,1) = FALSE then Passed = Passed+1
    if FlarakCircleHalfDiskHits(0,1,15,1) then Passed = Passed+1
    if FlarakCircleHalfDiskHits(16,1,15,1.5) then Passed = Passed+1
    F.Enabled = TRUE
    F.FlameTargetId = 999999
    F.CurrentFrame = 2
    if FlarakCircleHits(F,8,13,2) then Passed = Passed+1
    F.CurrentFrame = 5
    F.CurrentLauncherAngle = 90
    if FlarakCircleHits(F,0,-18,1) then Passed = Passed+1
    F.CurrentLauncherAngle = 0
    ProjectileFlarakPose.Length = -1
    ProjectileFlarakPose.Insert(F)
    A.x = -50
    A.y = -6
    B.x = 50
    B.y = -6
    Entry = CollisionFlarakEntry(A,B,100,200,2,2,F,W,Contact,TRUE)
    if Entry >= 0.30 and Entry <= 0.33 then Passed = Passed+1
    A.y = -20
    B.y = -20
    Entry = CollisionFlarakEntry(A,B,100,200,2,2,F,W,Contact,TRUE)
    if Entry < 0 then Passed = Passed+1
    F.CurrentFrame = 1
    ProjectileFlarakPose.Length = -1
    ProjectileFlarakPose.Insert(F)
    A.y = 0
    B.y = 0
    Entry = CollisionFlarakEntry(A,B,100,200,2,2,F,W,Contact,TRUE)
    if Entry < 0 then Passed = Passed+1
    // 37-44: cooldown preview must be read-only, target-local and
    // identical to the existing commit gate at the interval boundary.
    TestFlame.HitList.Length = -1
    if FlameDamageReady(TestFlame,0,100) = FALSE then Passed = Passed+1
    if FlameDamageReady(TestFlame,1,100) = TRUE and TestFlame.HitList.Length = -1 then Passed = Passed+1
    if FlameCanDamage(TestFlame,1,100) then Passed = Passed+1
    if FlameDamageReady(TestFlame,1,199) = FALSE then Passed = Passed+1
    if FlameDamageReady(TestFlame,2,199) = TRUE and TestFlame.HitList.Length = 0 then Passed = Passed+1
    if FlameDamageReady(TestFlame,1,200) = TRUE and TestFlame.HitList[0].NextHitMs = 200 then Passed = Passed+1
    if FlameCanDamage(TestFlame,1,200) then Passed = Passed+1
    if FlameDamageReady(TestFlame,1,299) = FALSE and FlameDamageReady(TestFlame,1,300) = TRUE then Passed = Passed+1
    // 45-52: cache collision, zone/type isolation, stale/recycled slots.
    ProjectileBoxPose.Length = -1
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,1,0,A,B)
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,257,0,A,B)
    if CollisionBoxPoseFind(DAMAGE_OBJECT_CHEST,1,0) = 0 then Passed = Passed+1
    if CollisionBoxPoseFind(DAMAGE_OBJECT_CHEST,257,0) = 1 then Passed = Passed+1
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,1,1,A,B)
    CollisionBoxPoseSave(DAMAGE_OBJECT_ORB,1,0,A,B)
    if CollisionBoxPoseFind(DAMAGE_OBJECT_CHEST,1,1) = 2 then Passed = Passed+1
    if CollisionBoxPoseFind(DAMAGE_OBJECT_ORB,1,0) = 3 then Passed = Passed+1
    ProjectileBoxPose.Length = -1
    CollisionBoxPoseSave(DAMAGE_OBJECT_CHEST,257,0,A,B)
    if CollisionBoxPoseFind(DAMAGE_OBJECT_CHEST,1,0) = -1 then Passed = Passed+1
    if CollisionBoxPoseFind(DAMAGE_OBJECT_CHEST,257,0) = 0 then Passed = Passed+1
    ProjectileFlarakPose.Length = -1
    F.FlameTargetId = 1
    ProjectileFlarakPose.Insert(F)
    F.FlameTargetId = 257
    ProjectileFlarakPose.Insert(F)
    if CollisionFlarakPoseFind(1) = 0 and CollisionFlarakPoseFind(257) = 1 then Passed = Passed+1
    ProjectileFlarakPose.Length = -1
    ProjectileFlarakPose.Insert(F)
    if CollisionFlarakPoseFind(1) = -1 and CollisionFlarakPoseFind(257) = 0 then Passed = Passed+1
    // 53-64: replay bounds, conservative invalidation whitelist, and
    // stable selection/reuse of actual candidates after a harmless event.
    ProjectileEventMode = 2
    ProjectileEventSource = 7
    if CollisionEventLoopFirst() = 7 and CollisionEventLoopLast(12) = 7 then Passed = Passed+1
    ProjectileEventMode = 1
    if CollisionEventLoopFirst() = 0 and CollisionEventLoopLast(12) = 12 then Passed = Passed+1
    if CollisionEventCanReuse(PROJECTILE_EVENT_PLAYER_BULLET,1) and CollisionEventCanReuse(PROJECTILE_EVENT_PLAYER_BULLET,5) then Passed = Passed+1
    if CollisionEventCanReuse(PROJECTILE_EVENT_ENEMY_BULLET,2) and CollisionEventCanReuse(PROJECTILE_EVENT_ENEMY_BULLET,4) then Passed = Passed+1
    if CollisionEventCanReuse(PROJECTILE_EVENT_ENEMY_BULLET,1) = FALSE then Passed = Passed+1
    if CollisionEventCanReuse(PROJECTILE_EVENT_PLAYER_BULLET,6) = FALSE and CollisionEventCanReuse(PROJECTILE_EVENT_PLAYER_BULLET,9) = FALSE then Passed = Passed+1
    if CollisionEventCanReuse(PROJECTILE_EVENT_GRENADE,4) = FALSE and CollisionEventCanReuse(PROJECTILE_EVENT_BOMB_IMPACT,2) = FALSE then Passed = Passed+1
    ProjectileEventCandidates.Length = -1
    ProjectileEventCollectCache = TRUE
    ProjectileEventCandidateIndex = -1
    ProjectileEventKind = 0
    Entry = CollisionEventAccept(PROJECTILE_EVENT_ENEMY_BULLET,1,0,2,100,200,0.4)
    Entry = CollisionEventAccept(PROJECTILE_EVENT_PLAYER_BULLET,2,0,1,100,200,0.2)
    Entry = CollisionEventAccept(PROJECTILE_EVENT_GRENADE,3,1,4,100,200,0.2)
    Entry = CollisionEventAccept(PROJECTILE_EVENT_PLAYER_BULLET,4,0,1,100,200,-1)
    ProjectileEventCollectCache = FALSE
    if ProjectileEventCandidates.Length = 2 then Passed = Passed+1
    if ProjectileEventKind = PROJECTILE_EVENT_PLAYER_BULLET and ProjectileEventCandidateIndex = 1 then Passed = Passed+1
    ProjectileEventCandidates[1].Enabled = FALSE
    CollisionEventPickCached()
    if ProjectileEventKind = PROJECTILE_EVENT_GRENADE and ProjectileEventCandidateIndex = 2 then Passed = Passed+1
    ProjectileEventCandidates[2].Enabled = FALSE
    CollisionEventPickCached()
    if ProjectileEventKind = PROJECTILE_EVENT_ENEMY_BULLET and ProjectileEventCandidateIndex = 0 then Passed = Passed+1
    ProjectileEventCandidates[0].Enabled = FALSE
    CollisionEventPickCached()
    if ProjectileEventKind = 0 and ProjectileEventCandidateIndex = -1 then Passed = Passed+1
    // 15 bomb impacts in one cache, deliberately out of time order.
    // All exact-time ties must preserve collection/slot order.
    ProjectileEventCandidates.Length = -1
    ProjectileEventCollectCache = TRUE
    ProjectileEventKind = 0
    ProjectileEventMode = 1
    for BombSlot = 0 to 14
        Entry = CollisionEventAccept(PROJECTILE_EVENT_BOMB_IMPACT,BombSlot,0,3,100,200,(2-Mod(BombSlot,3))*0.25)
    next BombSlot
    ProjectileEventCollectCache = FALSE
    CacheOrderOK = TRUE
    for BombSlot = 0 to 14
        CollisionEventPickCached()
        // Fractions 0, .25, .5; inside each group slots ascend.
        if ProjectileEventKind <> PROJECTILE_EVENT_BOMB_IMPACT or ProjectileEventSource <> 2-Floor(BombSlot/5.0)+Mod(BombSlot,5)*3
            CacheOrderOK = FALSE
            exit
        endif
        if ProjectileEventCandidateIndex < 0 or ProjectileEventCandidateIndex > ProjectileEventCandidates.Length
            CacheOrderOK = FALSE
            exit
        endif
        ProjectileEventCandidates[ProjectileEventCandidateIndex].Enabled = FALSE
    next BombSlot
    CollisionEventPickCached()
    if CacheOrderOK = TRUE and ProjectileEventKind = 0 then Passed = Passed+1
    ProjectileEventCandidates.Length = -1
    ProjectileEventCandidateIndex = -1
    ProjectileEventCollectCache = FALSE
    ProjectileFlarakPose = SavedFlarak
    ProjectileBoxPose = Saved
    ProjectileBoxStartMs = SavedStart
    ProjectileBoxEndMs = SavedEnd
    ProjectileEventMode = SavedMode
    ProjectileEventKind = SavedKind
    ProjectileEventSource = SavedSource
    ProjectileEventTarget = SavedTarget
    ProjectileEventZone = SavedZone
    ProjectileEventTime = SavedTime
    ProjectileEventApplied = SavedApplied
    if CollisionDebugPreparedPointTest(FLARAK_VARIANT_ROCKET) then Passed = Passed+1
    if CollisionDebugPreparedPointTest(FLARAK_VARIANT_FLAK) then Passed = Passed+1
    if CollisionDebugExplosionEligibleTest() then Passed = Passed+1
    if CollisionDebugPlacementTest(FALSE) then Passed = Passed+1
    if CollisionDebugPlacementTest(TRUE) then Passed = Passed+1
    if CollisionDebugWalkerPlacementTest() then Passed = Passed+1
    if CollisionDebugBombReuseGuardTest() then Passed = Passed+1
    CollisionDebugSummary = Str(Passed)+"/72"
endfunction


// F9 is handled in the outer gameplay input loop, including pause/countdown.
// Draw results explicitly after GameDraw; the manual Swap path does not
// rely on automatic Print rendering.
global ExplosionDebugResultText as integer
global ExplosionDebugEventText as integer

function ExplosionDebugStartSelfTests()
    FramePerfPreviousValid = FALSE
    ExplosionDebugRunSelfTests()
    CollisionDebugRunSelfTests()
    ExplosionDebugVisible = TRUE
endfunction

function ExplosionDebugDrawResults()
    if ExplosionDebugVisible = FALSE then exitfunction
    if ExplosionDebugResultText = 0
        ExplosionDebugResultText = CreateText("")
        SetTextSize(ExplosionDebugResultText,14)
        SetTextPosition(ExplosionDebugResultText,8,140)
        SetTextColor(ExplosionDebugResultText,255,255,255,255)
        ExplosionDebugEventText = CreateText("")
        SetTextSize(ExplosionDebugEventText,12)
        SetTextPosition(ExplosionDebugEventText,8,158)
        SetTextColor(ExplosionDebugEventText,255,255,255,255)
    endif
    if ExplosionDebugSummary = ""
        SetTextString(ExplosionDebugResultText,"M then 3: run B03 / B03e selftests")
    else
        SetTextString(ExplosionDebugResultText,"B03: "+ExplosionDebugSummary+" | B03e: "+CollisionDebugSummary)
    endif
    if ExplosionDebugSummary = "28/28"
        SetTextColor(ExplosionDebugResultText,100,255,100,255)
    else
        SetTextColor(ExplosionDebugResultText,255,255,255,255)
    endif
    SetTextString(ExplosionDebugEventText,"B03 CSV "+Str(ExplosionDebugTraceEnabled)+" | events "+Str(CollisionDebugApplied)+" scans "+Str(CollisionDebugScans)+" cached "+Str(CollisionDebugCacheReuses)+" replay errors "+Str(CollisionDebugReplayFailed)+" reverse "+Str(CollisionDebugReverse))
    DrawText(ExplosionDebugResultText)
    DrawText(ExplosionDebugEventText)
endfunction


// B03e performance sampling, enabled only with the existing debug overlay.
// Millisecond clock: aggregate average + max, no CSV or per-pair timer calls.
global CollisionPerfEnabled as integer
global CollisionPerfFrames as integer
global CollisionPerfStamp as integer
global CollisionPerfSum as float[3]
global CollisionPerfPeak as integer[3]
global CollisionPerfLast as integer[3]
global CollisionPerfText as integer
global CollisionPerfTextLastMs as integer
global CollisionPerfTextFrames as integer

function CollisionPerfFrameBegin()
    local i as integer
    if GAME_DEBUG_ENABLED = 0 or (ExplosionDebugVisible = FALSE and FramePerfEnabled = FALSE)
        CollisionPerfEnabled = FALSE
        exitfunction
    endif
    if CollisionPerfEnabled = FALSE
        CollisionPerfFrames = 0
        CollisionPerfTextFrames = 0
        for i = 0 to 3
            CollisionPerfSum[i] = 0
            CollisionPerfPeak[i] = 0
            CollisionPerfLast[i] = 0
        next i
    endif
    CollisionPerfEnabled = TRUE
endfunction

function CollisionPerfStart(Phase as integer)
    if CollisionPerfEnabled = TRUE then CollisionPerfStamp = GetMilliseconds()
endfunction

function CollisionPerfEnd(Phase as integer)
    local Elapsed as integer
    if CollisionPerfEnabled = FALSE then exitfunction
    Elapsed = GetMilliseconds()-CollisionPerfStamp
    if Elapsed < 0 then Elapsed = 0
    CollisionPerfLast[Phase] = Elapsed
    CollisionPerfSum[Phase] = CollisionPerfSum[Phase]+Elapsed
    if Elapsed > CollisionPerfPeak[Phase] then CollisionPerfPeak[Phase] = Elapsed
endfunction

function CollisionPerfFrameEnd()
    if CollisionPerfEnabled = TRUE then CollisionPerfFrames = CollisionPerfFrames+1
endfunction

function CollisionPerfDraw(Now as integer)
    local N as integer
    local Label$ as string
    if ExplosionDebugVisible = FALSE and FramePerfEnabled = FALSE then exitfunction
    if CollisionPerfFrames <= 0 then exitfunction
    N = CollisionPerfFrames
    if CollisionPerfText = 0
        CollisionPerfText = CreateText("")
        SetTextSize(CollisionPerfText,12)
        SetTextPosition(CollisionPerfText,8,176)
        SetTextColor(CollisionPerfText,255,255,255,255)
    endif
    if CollisionPerfTextFrames = 0 or N < CollisionPerfTextFrames or Now-CollisionPerfTextLastMs >= 250
    Label$ = "B03e ms avg/max ("+Str(N)+") pose "+Str(CollisionPerfSum[0]/N,2)+"/"+Str(CollisionPerfPeak[0])
    Label$ = Label$+" | events "+Str(CollisionPerfSum[1]/N,2)+"/"+Str(CollisionPerfPeak[1])
    Label$ = Label$+" | flame "+Str(CollisionPerfSum[2]/N,2)+"/"+Str(CollisionPerfPeak[2])
    Label$ = Label$+" | flak "+Str(CollisionPerfSum[3]/N,2)+"/"+Str(CollisionPerfPeak[3])
    SetTextString(CollisionPerfText,Label$)
        CollisionPerfTextFrames = N
        CollisionPerfTextLastMs = Now
    endif
    DrawText(CollisionPerfText)
endfunction

// All trace flags reset on each new round; file headers retain their existing
// per-app lifetime. Browser diagnostics never acquire CSV permission.
global DiagnosticCsvText as integer
function DiagnosticCsvReset()
    DamageTraceEnabled = FALSE
    ExplosionDebugTraceEnabled = FALSE
    SonecEdgeCsvEnabled = FALSE
    ExplosionMeasureEnabled = FALSE
    ExplosionMeasureSession = ExplosionMeasureSession+1
endfunction

function DiagnosticExplosionCsvToggle()
    ExplosionDebugVisible = TRUE
    if DiagnosticCsvAllowed = FALSE
        ExplosionDebugTraceEnabled = FALSE
        exitfunction
    endif
    ExplosionDebugTraceEnabled = 1-ExplosionDebugTraceEnabled
endfunction

function DiagnosticLegacyCsvToggle()
    ExplosionDebugVisible = TRUE
    if DiagnosticCsvAllowed = FALSE
        SonecEdgeCsvEnabled = FALSE
        ExplosionMeasureEnabled = FALSE
        exitfunction
    endif
    if SonecEdgeCsvEnabled = TRUE or ExplosionMeasureEnabled = TRUE
        SonecEdgeCsvEnabled = FALSE
        ExplosionMeasureEnabled = FALSE
    else
        SonecEdgeCsvEnabled = TRUE
        ExplosionMeasureEnabled = TRUE
        ExplosionMeasureSession = ExplosionMeasureSession+1
    endif
endfunction

function DiagnosticCsvDraw()
    local Label$ as string
    if ExplosionDebugVisible = FALSE and FramePerfEnabled = FALSE and DamageTraceEnabled = FALSE and ExplosionDebugTraceEnabled = FALSE and SonecEdgeCsvEnabled = FALSE and ExplosionMeasureEnabled = FALSE then exitfunction
    if DiagnosticCsvText = 0
        DiagnosticCsvText = CreateText("")
        SetTextSize(DiagnosticCsvText,12)
        SetTextPosition(DiagnosticCsvText,8,194)
        SetTextColor(DiagnosticCsvText,255,255,255,255)
    endif
    if DiagnosticCsvAllowed = FALSE
        Label$ = "CSV BLOCKED on this platform | selftests / profiler available"
    else
        Label$ = "CSV 0 (normal bank) damage "+Str(DamageTraceEnabled)+" | M bank 8 explosion/projectile "+Str(ExplosionDebugTraceEnabled)+" | 7 edge "+Str(SonecEdgeCsvEnabled)+" measure "+Str(ExplosionMeasureEnabled)
    endif
    SetTextString(DiagnosticCsvText,Label$)
    DrawText(DiagnosticCsvText)
endfunction


// Opt-in CPU-side gameplay loop profiler; fixed counters, no file I/O.
// Phase indices: input, GameDo, GameAnimate, GameDraw, HUD/other, Swap.
global FramePerfEnabled as integer
global FramePerfRounds as integer
global FramePerfRoundSeen as integer
global FramePerfActive as integer
global FramePerfPreviousValid as integer
global FramePerfPreviousStart as integer
global FramePerfStartMs as integer
global FramePerfStamp as integer
global FramePerfPhase as integer[5]
global FramePerfSum as float[5]
global FramePerfPeak as integer[5]
global FramePerfWorstPhase as integer[5]
global FramePerfCompleted as integer
global FramePerfIntervals as integer
global FramePerfIntervalSum as float
global FramePerfIntervalPeak as integer
global FramePerfGapSum as float
global FramePerfGapPeak as integer
global FramePerfWorstGap as integer
global FramePerfSlow20 as integer
global FramePerfSlow34 as integer
global FramePerfSlow50 as integer
global FramePerfLastHudMs as integer
global FramePerfHudFrames as integer
global FramePerfHudA as integer
global FramePerfHudB as integer
global FramePerfHudC as integer

// Separate real-game smoke A/B; never use the V3 fixture for this test.
global DiagnosticGameplaySmokeMode as integer
global DiagnosticGameplaySmokeBirths as integer
global DiagnosticGameplaySmokePreviousPerf as integer
global DiagnosticGameplaySmokePreviousCollision as integer
global DiagnosticGameplaySmokePreviousCloud as integer
global DiagnosticGameplaySmokePreviousSky as integer
global DiagnosticGameplaySmokePreviousParticles as integer
global DiagnosticGameplaySmokePreviousCull as integer

function FramePerfReset()
    local i as integer
    FramePerfActive = FALSE
    FramePerfPreviousValid = FALSE
    FramePerfCompleted = 0
    FramePerfRounds = 0
    FramePerfRoundSeen = FALSE
    FramePerfIntervals = 0
    FramePerfIntervalSum = 0
    FramePerfIntervalPeak = 0
    FramePerfGapSum = 0
    FramePerfGapPeak = 0
    FramePerfWorstGap = 0
    FramePerfSlow20 = 0
    FramePerfSlow34 = 0
    FramePerfSlow50 = 0
    FramePerfHudFrames = 0
    DiagnosticGameplaySmokeBirths = 0
    SimPerfReset()
    DetailPerfReset()
    for i = 0 to 5
        FramePerfPhase[i] = 0
        FramePerfSum[i] = 0
        FramePerfPeak[i] = 0
        FramePerfWorstPhase[i] = 0
    next i
endfunction

function FramePerfToggle()
    if GAME_DEBUG_ENABLED = 0 then exitfunction
    FramePerfEnabled = 1-FramePerfEnabled
    FramePerfReset()
    if FramePerfEnabled = TRUE then CollisionPerfEnabled = FALSE
endfunction

function FramePerfBegin(IsLost as integer,IsPause as integer,Now as integer,UntilMs as integer)
    local i as integer
    local Delta as integer
    local Gap as integer
    FramePerfActive = FALSE
    if FramePerfEnabled = FALSE or IsLost = TRUE or IsPause = TRUE or Now < UntilMs
        FramePerfPreviousValid = FALSE
        exitfunction
    endif
    FramePerfStartMs = GetMilliseconds()
    if FramePerfPreviousValid = TRUE
        Delta = FramePerfStartMs-FramePerfPreviousStart
        if Delta >= 0
            Gap = Delta
            for i = 0 to 5
                Gap = Gap-FramePerfPhase[i]
            next i
            if Gap < 0 then Gap = 0
            FramePerfIntervals = FramePerfIntervals+1
            FramePerfIntervalSum = FramePerfIntervalSum+Delta
            FramePerfGapSum = FramePerfGapSum+Gap
            if Gap > FramePerfGapPeak then FramePerfGapPeak = Gap
            if Delta > 20 then FramePerfSlow20 = FramePerfSlow20+1
            if Delta > 34 then FramePerfSlow34 = FramePerfSlow34+1
            if Delta > 50 then FramePerfSlow50 = FramePerfSlow50+1
            if Delta > FramePerfIntervalPeak
                FramePerfIntervalPeak = Delta
                FramePerfWorstGap = Gap
                DetailPerfSaveWorst()
                for i = 0 to 5
                    FramePerfWorstPhase[i] = FramePerfPhase[i]
                next i
            endif
        endif
    endif
    for i = 0 to 5
        FramePerfPhase[i] = 0
    next i
    FramePerfStamp = FramePerfStartMs
    FramePerfPreviousValid = FALSE
    FramePerfActive = TRUE
    DetailPerfBegin()
endfunction

function FramePerfMark(Phase as integer)
    local T as integer
    T = GetMilliseconds()
    FramePerfPhase[Phase] = T-FramePerfStamp
    if FramePerfPhase[Phase] < 0 then FramePerfPhase[Phase] = 0
    FramePerfStamp = T
endfunction

function FramePerfFinish(IsLost as integer,IsPause as integer)
    local i as integer
    if FramePerfActive = FALSE then exitfunction
    if IsPause = TRUE
        FramePerfActive = FALSE
        FramePerfPreviousValid = FALSE
        exitfunction
    endif
    FramePerfMark(5)
    FramePerfCompleted = FramePerfCompleted+1
    if FramePerfRoundSeen = FALSE
        FramePerfRounds = FramePerfRounds+1
        FramePerfRoundSeen = TRUE
    endif
    DetailPerfFinish()
    for i = 0 to 5
        FramePerfSum[i] = FramePerfSum[i]+FramePerfPhase[i]
        if FramePerfPhase[i] > FramePerfPeak[i] then FramePerfPeak[i] = FramePerfPhase[i]
    next i
    FramePerfPreviousStart = FramePerfStartMs
    FramePerfPreviousValid = TRUE
    if IsLost = TRUE then FramePerfPreviousValid = FALSE
    FramePerfActive = FALSE
endfunction

function FramePerfPhaseLabel(Phase as integer)
    local Label$ as string
    Label$ = Str(FramePerfSum[Phase]/FramePerfCompleted,2)+"/"+Str(FramePerfPeak[Phase])
endfunction Label$

function FramePerfDraw(Now as integer)
    local Label$ as string
    if FramePerfEnabled = FALSE or FramePerfCompleted <= 0 or FramePerfIntervals <= 0 then exitfunction
    if FramePerfHudA = 0
        FramePerfHudA = CreateText("")
        FramePerfHudB = CreateText("")
        FramePerfHudC = CreateText("")
        SetTextSize(FramePerfHudA,12)
        SetTextSize(FramePerfHudB,12)
        SetTextSize(FramePerfHudC,12)
        SetTextPosition(FramePerfHudA,8,212)
        SetTextPosition(FramePerfHudB,8,230)
        SetTextPosition(FramePerfHudC,8,248)
        SetTextColor(FramePerfHudA,255,255,255,255)
        SetTextColor(FramePerfHudB,255,255,255,255)
        SetTextColor(FramePerfHudC,255,255,255,255)
    endif
    if FramePerfHudFrames = 0 or Now-FramePerfLastHudMs >= 250
        Label$ = "P loop ("+Str(FramePerfIntervals)+") rounds "+Str(FramePerfRounds)+" frame ms avg/max "+Str(FramePerfIntervalSum/FramePerfIntervals,2)+"/"+Str(FramePerfIntervalPeak)
        Label$ = Label$+" | >20/34/50 ms "+Str(FramePerfSlow20)+"/"+Str(FramePerfSlow34)+"/"+Str(FramePerfSlow50)
        SetTextString(FramePerfHudA,Label$)
        Label$ = "ms avg/max input "+FramePerfPhaseLabel(0)+" sim "+FramePerfPhaseLabel(1)+" anim "+FramePerfPhaseLabel(2)
        Label$ = Label$+" draw "+FramePerfPhaseLabel(3)+" hud "+FramePerfPhaseLabel(4)+" swap "+FramePerfPhaseLabel(5)
        Label$ = Label$+" gap "+Str(FramePerfGapSum/FramePerfIntervals,2)+"/"+Str(FramePerfGapPeak)
        SetTextString(FramePerfHudB,Label$)
        Label$ = "Worst loop phases ms: input "+Str(FramePerfWorstPhase[0])+" sim "+Str(FramePerfWorstPhase[1])+" anim "+Str(FramePerfWorstPhase[2])
        Label$ = Label$+" draw "+Str(FramePerfWorstPhase[3])+" hud "+Str(FramePerfWorstPhase[4])+" swap "+Str(FramePerfWorstPhase[5])+" gap "+Str(FramePerfWorstGap)
        SetTextString(FramePerfHudC,Label$)
        FramePerfLastHudMs = Now
        FramePerfHudFrames = FramePerfCompleted
    endif
    DrawText(FramePerfHudA)
    DrawText(FramePerfHudB)
    DrawText(FramePerfHudC)
endfunction


// Persistent visual indication of the alternate bank, even when neither
// the geometry overlay nor the profiler is enabled.
// B03: deterministic diagnostic fixture, never armed during ordinary play.
// B in the M bank starts a fresh round and cycles light/medium/high/off.
global DiagnosticStressLevel as integer
global DiagnosticStressReady as integer
global DiagnosticStressFailed as integer
global DiagnosticStressDone as integer
global DiagnosticStressStartMs as integer
global DiagnosticStressSpawned as integer
global DiagnosticStressBombs as integer
global DiagnosticStressShots as integer
global DiagnosticStressSwitched as integer
global DiagnosticStressPreviousPerf as integer
global DiagnosticStressHudString as string

function DiagnosticStressResetRound()
    DiagnosticStressReady = FALSE
    DiagnosticStressFailed = FALSE
    DiagnosticStressDone = FALSE
    DiagnosticStressStartMs = 0
    DiagnosticStressSpawned = 0
    DiagnosticStressBombs = 0
    DiagnosticStressShots = 0
endfunction

function DiagnosticStressLeave()
    DiagnosticStressLevel = 0
    FramePerfEnabled = DiagnosticStressPreviousPerf
    FramePerfReset()
    DiagnosticStressResetRound()
endfunction

function DiagnosticStressCycle(Game ref as TGame,Now as integer)
    if GAME_DEBUG_ENABLED = 0 then exitfunction
    DiagnosticGameplaySmokeLeave()
    if DiagnosticStressLevel = 0 then DiagnosticStressPreviousPerf = FramePerfEnabled
    DiagnosticStressLevel = DiagnosticStressLevel+1
    if DiagnosticStressLevel > 3
        DiagnosticStressLeave()
    else
        FramePerfEnabled = TRUE
        CollisionPerfEnabled = FALSE
        FramePerfReset()
    endif
    GameInit(Game,Now)
    DiagnosticStressSwitched = TRUE
endfunction

// Create a real platform using the production initializer, then override
// only diagnostic geometry and motion. All collision/draw fields agree.
function DiagnosticStressPlate(Game ref as TGame,ProtoIndex as integer,CenterX as float,SurfaceY as integer,Now as integer)
    local Plate as TPlate
    local Slot as integer
    PlateNew(Plate,Game.ProtoPlate,Game.World,SurfaceY,Now)
    Plate.ProtoIndex = ProtoIndex
    Plate.ObjectData.Size.Width = GetImageWidth(Game.ProtoPlate.AnimPlate[ProtoIndex].Image.ID)
    Plate.ObjectData.Size.Height = GetImageHeight(Game.ProtoPlate.AnimPlate[ProtoIndex].Image.ID)
    Plate.ObjectData.Position.x = CenterX-Plate.ObjectData.Size.Width*0.5
    if Plate.ObjectData.Position.x < 0 then Plate.ObjectData.Position.x = 0
    if Plate.ObjectData.Position.x+Plate.ObjectData.Size.Width > Game.World.Size.Width then Plate.ObjectData.Position.x = Game.World.Size.Width-Plate.ObjectData.Size.Width
    Plate.ObjectData.Position.y = SurfaceY
    Plate.ObjectData.MoveSpeed.x = 0
    Plate.ObjectData.MoveSpeed.y = 0
    Plate.YShift.Enabled = FALSE
    Plate.CollisionMoveStart = Plate.ObjectData.Position
    Plate.CollisionData.Position1 = Plate.ObjectData.Position
    Plate.CollisionData.Position2.x = Plate.ObjectData.Position.x+Plate.ObjectData.Size.Width
    Plate.CollisionData.Position2.y = Plate.ObjectData.Position.y+Plate.ObjectData.Size.Height
    SpritePositionCalc(Plate.SpriteData.Position,Plate.ObjectData.Position,Game.World.Position)
    Game.PlateList.Plate.Insert(Plate)
    Slot = Game.PlateList.Plate.Length
    Game.PlateList.FirstFree = Slot+1
endfunction Slot

function DiagnosticStressPrepare(Game ref as TGame,Now as integer)
    local k as integer
    local ProtoIndex as integer
    local PlateWidth as float
    local BestWidth as float
    local Slot as integer
    local BeforeCount as integer
    local FlakSlot as integer
    local FlakCount as integer
    local SurfaceY as integer
    // Choose one actual loaded asset that fits both halves of the screen.
    ProtoIndex = -1
    BestWidth = Game.World.Size.Width
    for k = 0 to Game.ProtoPlate.AnimPlate.Length
        if Game.ProtoPlate.AnimPlate[k].Image.ID > 0
            PlateWidth = GetImageWidth(Game.ProtoPlate.AnimPlate[k].Image.ID)
            if PlateWidth >= FLARAK_TEST_CELL_W+20 and PlateWidth <= Game.World.Size.Width*0.45 and PlateWidth < BestWidth
                BestWidth = PlateWidth
                ProtoIndex = k
            endif
        endif
    next k
    if ProtoIndex < 0 or Game.ProtoBomber.Bomb.Sprite.ID <= 0 or Game.World.Size.Height < 500
        DiagnosticStressFailed = TRUE
        exitfunction
    endif
    GameTouchdownStart(Game,Now)
    // No unrelated randomly initialized clouds or scheduled spawns in fixture.
    Game.CloudList.Cloud.Length = -1
    Game.CloudList.FirstFree = 0
    FlakCount = DiagnosticStressLevel*2-1
    // Fixed support under the ordinary Sonec spawn, separate from targets.
    Slot = DiagnosticStressPlate(Game,ProtoIndex,Game.Screen.Width*0.25,180,Now)
    // Five identical target platforms at all three levels; vary only Flaks
    // and bombs. Vertical spacing keeps each bomb above its own platform.
    for k = 0 to 4
        SurfaceY = 100+k*80
        Slot = DiagnosticStressPlate(Game,ProtoIndex,Game.Screen.Width*0.75,SurfaceY,Now)
        if k < FlakCount
            BeforeCount = FlarakList.Length
            FlarakSpawn(Game.PlateList,Game.ChestList,Slot,Now)
            if FlarakList.Length <> BeforeCount+1
                DiagnosticStressFailed = TRUE
                exitfunction
            endif
            FlakSlot = FlarakList.Length
            FlarakList[FlakSlot].Variant = FLARAK_VARIANT_FLAK
            FlarakList[FlakSlot].CurrentFrame = 5
            FlarakList[FlakSlot].State = FLARAK_READY
            FlarakList[FlakSlot].FlakRiseStartMs = Now-FLARAK_FLAK_RISE_MS
            FlarakList[FlakSlot].FlakNextShotMs = Now+250
            FlarakList[FlakSlot].FlakShotsFired = 0
            FlarakList[FlakSlot].FlakVolleyAngle = -35
            FlarakList[FlakSlot].CurrentLauncherAngle = -35
            DiagnosticStressSpawned = DiagnosticStressSpawned+1
        endif
    next k
    Game.Bomber.FlameTargetId = FlameNewTargetId()
    DiagnosticStressStartMs = Now
    DiagnosticStressReady = TRUE
    // Setup is outside the sampled interval; use a fresh profiler session.
    FramePerfEnabled = TRUE
    FramePerfReset()
endfunction

function DiagnosticStressFlakDo(F ref as TFlarak,Game ref as TGame,Now as integer)
    F.NowMs = Now
    F.LastUpdateMs = Now
    if DiagnosticStressReady = FALSE or DiagnosticStressDone = TRUE then exitfunction
    // One synchronized four-shot burst per station. Use the real weapon
    // creation path, with its existing bullet motion, collision and fuses.
    if F.FlakShotsFired < 4 and Now >= F.FlakNextShotMs
        FlarakFireBullet(F,Game,Now)
        F.FlakShotsFired = F.FlakShotsFired+1
        F.FlakNextShotMs = Now+FLARAK_FLAK_SHOT_GAP_MS
    endif
endfunction

function DiagnosticStressRelease(Game ref as TGame,Now as integer)
    local k as integer
    local FlakSlot as integer
    local PlateSlot as integer
    local ShiftX as float
    if DiagnosticStressReady = FALSE or DiagnosticStressDone = TRUE or DiagnosticStressBombs > 0 then exitfunction
    if Now-DiagnosticStressStartMs < 250 then exitfunction
    // All requested bombs start on the same update, near each target.
    // Their test-only initial velocity is fixed; subsequent movement,
    // impact arbitration and explosion processing are the production code.
    for k = 0 to Game.Bomber.Bomb.Length
        FlakSlot = Mod(k,DiagnosticStressSpawned)
        PlateSlot = FlarakList[FlakSlot].PlateIndex
        ShiftX = (Floor(k*1.0/DiagnosticStressSpawned)-2)*12
        Game.Bomber.Bomb[k].Enabled = TRUE
        DamageOriginStart(Game.Bomber.Bomb[k].DamageOrigin,DAMAGE_OBJECT_BOMBER,Game.Bomber.FlameTargetId,DAMAGE_SOURCE_BOMB)
        Game.Bomber.Bomb[k].Position.x = FlarakList[FlakSlot].WorldX+ShiftX
        Game.Bomber.Bomb[k].Position.y = Game.PlateList.Plate[PlateSlot].CollisionData.Position1.y-48
        Game.Bomber.Bomb[k].PreviousPosition = Game.Bomber.Bomb[k].Position
        Game.Bomber.Bomb[k].Velocity.x = 0
        Game.Bomber.Bomb[k].Velocity.y = 0.12
        Game.Bomber.Bomb[k].LastMoveMs = Now
        Game.Bomber.Bomb[k].SweepStartMs = Now
        Game.Bomber.Bomb[k].SpriteData.Angle = 0
        DiagnosticStressBombs = DiagnosticStressBombs+1
    next k
    Game.Bomber.BombCount = DiagnosticStressBombs
endfunction

// Separate sustained-load fixture. B stress retains its original timing,
// target setup and bomb count. V starts a fresh, non-random-spawn round.
#constant DIAGNOSTIC_BASE_WARMUP_MS 5000
#constant DIAGNOSTIC_BASE_SAMPLE_MS 60000
#constant DIAGNOSTIC_BASE_CLOUD_COUNT 30
#constant DIAGNOSTIC_BASE_JET_GAP_MS 40
global DiagnosticBaseLevel as integer
global DiagnosticBaseReady as integer
global DiagnosticBaseFailed as integer
global DiagnosticBaseDone as integer
global DiagnosticBaseWarmupStart as integer
global DiagnosticBaseSampleStart as integer
global DiagnosticBaseElapsed as integer
global DiagnosticBaseMeasuring as integer
global DiagnosticBaseNextJet as integer
// V4/V5: controlled Flame workload, only in diagnostic rounds.
#constant DIAGNOSTIC_FLAME_ORBS 12
// F6 keeps 50/s; 338ms life yields ~17 active particles.
#constant DIAGNOSTIC_FLAME_INTERVAL_MS 20
#constant DIAGNOSTIC_FLAME_MAX_CATCHUP 12
global DiagnosticFlameEmitters as TFlameEmitter[7]
global DiagnosticFlameEmitterBirths as integer[7]
global DiagnosticFlameEmitterCount as integer
global DiagnosticFlameExpectedBirths as integer
global DiagnosticFlameOriginErrors as integer
global FlameSeriesMulti as integer
global DiagnosticFlameDropped as integer
global DiagnosticFlameTimingCases as integer
global DiagnosticFlameTimingFailures as integer
global DiagnosticFlameBirths as integer
global DiagnosticFlameActiveSum as float
global DiagnosticFlameActiveMin as integer
global DiagnosticFlameActiveMax as integer
global DiagnosticFlameSamples as integer
global DiagnosticFlameReadyChecks as integer
global DiagnosticFlameAcceptedHits as integer
global DiagnosticFlameCounting as integer
global DiagnosticFlameError as string
global FlameGateVisible as integer
global FlameGatePreviousPause as integer
global FlameGateLiveCount as integer
global FlameGateLiveOrder as integer
global FlameGateLiveFallbacks as integer
global FlameGateChecks as integer
global FlameGateFailures as integer
global FlameGateSteps as integer
global FlameGateRefHits as integer
global FlameGateOptHits as integer
global FlameGateNoHitSteps as integer
global FlameGateNegativeHP as integer
global FlameGateFirstFailure as string
global FlameOptimizationCases as integer
global FlameOptimizationFailures as integer
global FlameSeriesState as integer
global FlameSeriesIndex as integer
global FlameSeriesCompleted as integer
global FlameSeriesPreviousCollision as integer
global DiagnosticFlameSlotsSum as float
global DiagnosticFlameSlotsMax as integer
type TFlameSeriesResult
    SimAvg as float
    SimMax as integer
    OrbAvg as float
    OrbMax as integer
    LifeAvg as float
    MoveAvg as float
    DrawAvg as float
    FrameAvg as float
    FrameMax as integer
    Samples as integer
    ActiveAvg as float
    Births as integer
    Hits as integer
    Pairs as integer
    Rejects as integer
    Sweeps as integer
    Fallbacks as integer
    Sprites as integer
    BuildMs as integer
    SlotsAvg as float
    SlotsMax as integer
    Removes as integer
    MiddleRemoves as integer
    CullAvg as float
    EmitAvg as float
    EmitterCount as integer
    BirthsMin as integer
    BirthsMax as integer
endtype
global FlameSeriesResults as TFlameSeriesResult[7]
global DiagnosticBaseSmoke as TSmokeEmitter[2]
// Test-only initial cloud states. Never referenced by normal CloudMoveAll.
global DiagnosticBaseCloudSeed as TCloud[29]
global DiagnosticBaseCloudRecycles as integer
// Optional identical deterministic 20/30 active-load schedule for C and D.
global DiagnosticBaseCloudChurn as integer
// Persist across GameInit/FramePerfReset, reset only on explicit series start/exit.
type TTimerSeriesResult
    SimMs as float
    SimMax as integer
    DrawMs as float
    DrawMax as integer
    FrameMs as float
    FrameMax as integer
    Frames as integer
    Slow34 as integer
    Slow50 as integer
    FocusMs as float
    FocusMax as integer
    LoadA as integer
    LoadB as integer
    LoadC as integer
endtype
global TimerSeriesResult as TTimerSeriesResult[11]
global TimerSeriesState as integer
global TimerSeriesIndex as integer
global TimerSeriesCompleted as integer
global TimerSeriesText as integer[130]
global TimerSeriesPreviousPerf as integer
global TimerSeriesPreviousCollision as integer
global TimerSeriesPreviousCloud as integer
global TimerSeriesPreviousSky as integer
global TimerSeriesPreviousParticles as integer
global TimerSeriesPreviousCull as integer
global TimerSeriesError as string
global DiagnosticBaseCloudChurnHidden as integer
global DiagnosticBaseCloudChurnNext as integer
global DiagnosticBaseCloudDrops as integer
global DiagnosticBaseCloudAdds as integer
global DiagnosticBaseCloudMin as integer
global DiagnosticBaseCloudMax as integer
global DiagnosticBaseCloudSum as float
global DiagnosticBaseCloudDrawSum as float
global DiagnosticBaseCloudSkipSum as float
global DiagnosticBasePreviousPerf as integer
global DiagnosticBasePreviousCloud as integer
global DiagnosticBasePreviousSky as integer
global DiagnosticBasePreviousParticles as integer
global DiagnosticBasePreviousCull as integer

// Exit before entering other diagnostics. Their normal GameInit follows.
function DiagnosticGameplaySmokeLeave()
    if DiagnosticGameplaySmokeMode = 0 then exitfunction
    DiagnosticGameplaySmokeMode = 0
    FramePerfEnabled = DiagnosticGameplaySmokePreviousPerf
    CollisionPerfEnabled = DiagnosticGameplaySmokePreviousCollision
    RenderCloudHidden = DiagnosticGameplaySmokePreviousCloud
    RenderSkyHidden = DiagnosticGameplaySmokePreviousSky
    RenderParticlesHidden = DiagnosticGameplaySmokePreviousParticles
    RenderCloudCullDisabled = DiagnosticGameplaySmokePreviousCull
    FramePerfReset()
endfunction

// K in ordinary play: original -> Q -> off (production Q). Restart so no
// particles with old cache IDs or disabled slots enter the dense path.
function DiagnosticGameplaySmokeCycle(Game ref as TGame,Now as integer)
    if GAME_DEBUG_ENABLED = 0 or DiagnosticStressLevel > 0 or DiagnosticBaseLevel > 0 then exitfunction
    if DiagnosticGameplaySmokeMode = 0
        DiagnosticGameplaySmokePreviousPerf = FramePerfEnabled
        DiagnosticGameplaySmokePreviousCollision = CollisionPerfEnabled
        DiagnosticGameplaySmokePreviousCloud = RenderCloudHidden
        DiagnosticGameplaySmokePreviousSky = RenderSkyHidden
        DiagnosticGameplaySmokePreviousParticles = RenderParticlesHidden
        DiagnosticGameplaySmokePreviousCull = RenderCloudCullDisabled
        DiagnosticGameplaySmokeMode = 1
    else
        if DiagnosticGameplaySmokeMode = 1
            DiagnosticGameplaySmokeMode = 2
        else
            DiagnosticGameplaySmokeLeave()
        endif
    endif
    if DiagnosticGameplaySmokeMode > 0
        FramePerfEnabled = TRUE
        CollisionPerfEnabled = FALSE
        RenderPerfResetLayers()
        FramePerfReset()
    endif
    GameInit(Game,Now)
    DiagnosticStressSwitched = TRUE
endfunction

function DiagnosticBaseResetRound()
    FlameStageSpriteClear()
    CloudIndividualClear()
    CloudDenseRemoved.Length = -1
    DiagnosticBaseCloudChurnHidden = FALSE
    DiagnosticBaseCloudChurnNext = 0
    DiagnosticBaseReady = FALSE
    DiagnosticBaseFailed = FALSE
    DiagnosticBaseDone = FALSE
    DiagnosticBaseWarmupStart = 0
    DiagnosticBaseSampleStart = 0
    DiagnosticBaseElapsed = 0
    DiagnosticBaseMeasuring = FALSE
    DiagnosticBaseNextJet = 0
    DiagnosticFlameCounting = FALSE
    DiagnosticFlameEmitterCount = 0
    DiagnosticFlameExpectedBirths = 0
    DiagnosticFlameError = ""
endfunction

function DiagnosticBaseLeave()
    CloudBenchmarkMode = 0
    CloudDenseExperiment = FALSE
    DiagnosticBaseCloudChurn = FALSE
    CloudIndividualExperiment = FALSE
    CloudReferenceBounds = FALSE
    SmokeExperimentClear()
    DiagnosticBaseLevel = 0
    RenderCloudHidden = DiagnosticBasePreviousCloud
    RenderSkyHidden = DiagnosticBasePreviousSky
    RenderParticlesHidden = DiagnosticBasePreviousParticles
    RenderCloudCullDisabled = DiagnosticBasePreviousCull
    FramePerfEnabled = DiagnosticBasePreviousPerf
    FramePerfReset()
    DiagnosticBaseResetRound()
endfunction

function DiagnosticBaseRestart(Game ref as TGame,Now as integer)
    FramePerfEnabled = TRUE
    CollisionPerfEnabled = FALSE
    FramePerfReset()
    GameInit(Game,Now)
    // Shared guard against an accidental Start action on the switch frame.
    DiagnosticStressSwitched = TRUE
endfunction

function DiagnosticBaseCycle(Game ref as TGame,Now as integer)
    if GAME_DEBUG_ENABLED = 0 then exitfunction
    DiagnosticGameplaySmokeLeave()
    if DiagnosticStressLevel > 0 then DiagnosticStressLeave()
    if DiagnosticBaseLevel = 0
        DiagnosticBasePreviousPerf = FramePerfEnabled
        DiagnosticBasePreviousCloud = RenderCloudHidden
        DiagnosticBasePreviousSky = RenderSkyHidden
        DiagnosticBasePreviousParticles = RenderParticlesHidden
        DiagnosticBasePreviousCull = RenderCloudCullDisabled
    endif
    CloudBenchmarkMode = 0
    CloudDenseExperiment = FALSE
    DiagnosticBaseCloudChurn = FALSE
    CloudIndividualExperiment = FALSE
    CloudReferenceBounds = FALSE
    DiagnosticBaseLevel = DiagnosticBaseLevel+1
    if DiagnosticBaseLevel > 5
        DiagnosticBaseLeave()
        GameInit(Game,Now)
        DiagnosticStressSwitched = TRUE
    else
        // Every new scenario starts with all production render layers on.
        RenderPerfResetLayers()
        DiagnosticBaseRestart(Game,Now)
    endif
endfunction

function DiagnosticBaseCloudBoundsCycle(Game ref as TGame,Now as integer)
    if DiagnosticBaseLevel <> 2 or TimerSeriesState > 0 then exitfunction
    // B, C, D, E (flat/shared timer), historical A, back to B.
    if CloudDenseExperiment = TRUE
        if CloudBenchmarkMode < 1
            CloudBenchmarkMode = CloudBenchmarkMode+1
        else
            CloudBenchmarkMode = 0
            CloudDenseExperiment = FALSE
            DiagnosticBaseCloudChurn = FALSE
            CloudIndividualExperiment = FALSE
            CloudReferenceBounds = TRUE
        endif
    else
        if CloudIndividualExperiment = TRUE
            CloudBenchmarkMode = 0
            CloudDenseExperiment = TRUE
        else
            if CloudReferenceBounds = TRUE
                CloudReferenceBounds = FALSE
            else
                CloudIndividualExperiment = TRUE
            endif
        endif
    endif
    DiagnosticBaseRestart(Game,Now)
endfunction

function DiagnosticCloudModeName(Index as integer)
    if Index = 1 then exitfunction "E"
endfunction "D"

function DiagnosticTimerSeriesStageName(Index as integer)
    local Fixture as integer
    local LabelText as string
    Fixture = Floor(Index/2.0)+1
    if Fixture <= 3
        LabelText = "V"+Str(Fixture)
    else
        LabelText = "B"+Str(Fixture-3)
    endif
    if Mod(Index,2) = 0
        LabelText = LabelText+" old"
    else
        LabelText = LabelText+" int"
    endif
endfunction LabelText

// Every bank switch precedes GameInit. Never switch a live timer's state.
function DiagnosticTimerSeriesConfigure(Game ref as TGame,Now as integer)
    local Fixture as integer
    Fixture = Floor(TimerSeriesIndex/2.0)+1
    TimerLegacyMode = 1-Mod(TimerSeriesIndex,2)
    DiagnosticBaseLevel = 0
    DiagnosticStressLevel = 0
    CloudBenchmarkMode = 0
    CloudDenseExperiment = FALSE
    CloudIndividualExperiment = FALSE
    CloudReferenceBounds = FALSE
    DiagnosticBaseCloudChurn = FALSE
    if Fixture <= 3
        DiagnosticBaseLevel = Fixture
        if Fixture = 2
            CloudBenchmarkMode = 1
            CloudDenseExperiment = TRUE
            CloudIndividualExperiment = TRUE
            DiagnosticBaseCloudChurn = TRUE
        endif
        if Fixture = 3 then SmokeExperimentSet(Game.ProtoCloud,16)
    else
        DiagnosticStressLevel = Fixture-3
    endif
    RenderPerfResetLayers()
    DiagnosticBaseRestart(Game,Now)
endfunction

function DiagnosticTimerSeriesLeave()
    if TimerSeriesState = 0 then exitfunction
    TimerSeriesState = 0
    TimerLegacyMode = FALSE
    DiagnosticBaseLevel = 0
    DiagnosticStressLevel = 0
    CloudBenchmarkMode = 0
    CloudDenseExperiment = FALSE
    CloudIndividualExperiment = FALSE
    CloudReferenceBounds = FALSE
    DiagnosticBaseCloudChurn = FALSE
    SmokeExperimentClear()
    DiagnosticBaseResetRound()
    DiagnosticStressResetRound()
    FramePerfEnabled = TimerSeriesPreviousPerf
    CollisionPerfEnabled = TimerSeriesPreviousCollision
    RenderCloudHidden = TimerSeriesPreviousCloud
    RenderSkyHidden = TimerSeriesPreviousSky
    RenderParticlesHidden = TimerSeriesPreviousParticles
    RenderCloudCullDisabled = TimerSeriesPreviousCull
    FramePerfReset()
endfunction

function DiagnosticTimerSeriesToggle(Game ref as TGame,Now as integer)
    if TimerSeriesState > 0
        DiagnosticTimerSeriesLeave()
        GameInit(Game,Now)
        DiagnosticStressSwitched = TRUE
        exitfunction
    endif
    DiagnosticGameplaySmokeLeave()
    if DiagnosticBaseLevel > 0 then DiagnosticBaseLeave()
    if DiagnosticStressLevel > 0 then DiagnosticStressLeave()
    TimerSeriesPreviousPerf = FramePerfEnabled
    TimerSeriesPreviousCollision = CollisionPerfEnabled
    TimerSeriesPreviousCloud = RenderCloudHidden
    TimerSeriesPreviousSky = RenderSkyHidden
    TimerSeriesPreviousParticles = RenderParticlesHidden
    TimerSeriesPreviousCull = RenderCloudCullDisabled
    TimerSeriesState = 1
    TimerSeriesIndex = 0
    TimerSeriesCompleted = 0
    TimerSeriesError = ""
    TimerRunSelfTests()
    if TimerSelfTestFailures > 0
        TimerSeriesError = "Timer self-test"
        TimerSeriesState = 3
        Game.IsPause = TRUE
        exitfunction
    endif
    DiagnosticTimerSeriesConfigure(Game,Now)
endfunction

function DiagnosticTimerSeriesFail(Game ref as TGame,Reason as string)
    TimerSeriesError = Reason
    TimerSeriesState = 3
    Game.IsLost = FALSE
    Game.IsPause = TRUE
endfunction

// Both existing V and B fixtures own setup/time limits. Capture completed
// samples before the next GameInit/FramePerfReset, no partial row on failure.
function DiagnosticTimerSeriesUpdate(Game ref as TGame,Now as integer)
    local i as integer
    local Focus as integer
    if TimerSeriesState <> 1 then exitfunction
    if Game.IsLost = TRUE or DiagnosticBaseFailed = TRUE or DiagnosticStressFailed = TRUE
        DiagnosticTimerSeriesFail(Game,"Fixture or round failed")
        exitfunction
    endif
    if DiagnosticBaseLevel = 3 and SmokeExperimentFailed = TRUE
        DiagnosticTimerSeriesFail(Game,"Smoke Q setup failed")
        exitfunction
    endif
    if DiagnosticBaseDone = FALSE and DiagnosticStressDone = FALSE then exitfunction
    if FramePerfCompleted <= 0 or SimPerfFrames <= 0 or DetailPerfFrames <= 0 or FramePerfIntervals <= 0
        DiagnosticTimerSeriesFail(Game,"No complete samples")
        exitfunction
    endif
    i = TimerSeriesIndex
    Focus = 3
    if DiagnosticBaseLevel = 2
        if DiagnosticBaseCloudMin <> 20 or DiagnosticBaseCloudMax <> 30 or DiagnosticBaseCloudDrops <> 150 or DiagnosticBaseCloudAdds <> 150 or CloudIndividualIDs.Length <> 29
            DiagnosticTimerSeriesFail(Game,"Cloud load mismatch")
            exitfunction
        endif
        Focus = 1
        TimerSeriesResult[i].LoadA = DiagnosticBaseCloudDrops
        TimerSeriesResult[i].LoadB = DiagnosticBaseCloudAdds
        TimerSeriesResult[i].LoadC = DiagnosticBaseCloudRecycles
    else
        TimerSeriesResult[i].LoadA = 0
        TimerSeriesResult[i].LoadB = 0
        TimerSeriesResult[i].LoadC = 0
    endif
    if DiagnosticBaseLevel = 3 then Focus = 9
    if DiagnosticStressLevel > 0
        if DiagnosticStressSpawned <> DiagnosticStressLevel*2-1 or DiagnosticStressBombs <> DiagnosticStressLevel*5 or DiagnosticStressShots <> DiagnosticStressLevel*4
            DiagnosticTimerSeriesFail(Game,"Stress load mismatch")
            exitfunction
        endif
        Focus = 8
        TimerSeriesResult[i].LoadA = DiagnosticStressSpawned
        TimerSeriesResult[i].LoadB = DiagnosticStressBombs
        TimerSeriesResult[i].LoadC = DiagnosticStressShots
    endif
    TimerSeriesResult[i].SimMs = FramePerfSum[1]/FramePerfCompleted
    TimerSeriesResult[i].SimMax = FramePerfPeak[1]
    TimerSeriesResult[i].DrawMs = FramePerfSum[3]/FramePerfCompleted
    TimerSeriesResult[i].DrawMax = FramePerfPeak[3]
    TimerSeriesResult[i].FrameMs = FramePerfIntervalSum/FramePerfIntervals
    TimerSeriesResult[i].FrameMax = FramePerfIntervalPeak
    TimerSeriesResult[i].Frames = FramePerfIntervals
    TimerSeriesResult[i].Slow34 = FramePerfSlow34
    TimerSeriesResult[i].Slow50 = FramePerfSlow50
    TimerSeriesResult[i].FocusMs = SimPerfSum[Focus]/SimPerfFrames
    TimerSeriesResult[i].FocusMax = SimPerfPeak[Focus]
    TimerSeriesCompleted = i+1
    if i = 11
        TimerSeriesState = 2
        Game.IsPause = TRUE
        exitfunction
    endif
    TimerSeriesIndex = i+1
    DiagnosticTimerSeriesConfigure(Game,Now)
endfunction

function DiagnosticTimerSeriesCell(Index as integer,Value as string,X as float,Y as float,FontSize as float,Kind as integer,Alignment as integer)
    if TimerSeriesText[Index] = 0 then TimerSeriesText[Index] = CreateText("")
    SetTextString(TimerSeriesText[Index],Value)
    SetTextAlignment(TimerSeriesText[Index],Alignment)
    SetTextPosition(TimerSeriesText[Index],X,Y)
    SetTextSize(TimerSeriesText[Index],FontSize)
    SetTextColor(TimerSeriesText[Index],235,240,245,255)
    if Kind = 1 then SetTextColor(TimerSeriesText[Index],115,215,255,255)
    if Kind = 2 then SetTextColor(TimerSeriesText[Index],255,170,100,255)
    DrawText(TimerSeriesText[Index])
endfunction

// Exclusive render path: main skips scene, pause text, profiler and FPS.
function DiagnosticTimerSeriesDraw()
    local i as integer
    local Row as integer
    local Y as float
    local S as string
    local Gain as string
    local Kind as integer
    if TimerSeriesState < 2 then exitfunction
    S = "TIMER BENCHMARK | "+GetDeviceBaseName()+" | "+Str(TimerSeriesCompleted)+"/12"
    if TimerSeriesState = 2 then S = S+" | DONE"
    if TimerSeriesState = 3 then S = S+" | FAILED "+DiagnosticTimerSeriesStageName(TimerSeriesIndex)
    DiagnosticTimerSeriesCell(120,S,12,10,18,1,0)
    S = "Self-tests "+Str(TimerSelfTestCases-TimerSelfTestFailures)+"/"+Str(TimerSelfTestCases)+" | max old float error "+Str(TimerSelfTestMaxError,6)+" ms"
    DiagnosticTimerSeriesCell(121,S,12,34,12,0,0)
    DiagnosticTimerSeriesCell(0,"Fixture",12,58,12,1,0)
    DiagnosticTimerSeriesCell(1,"Sim avg/max",100,58,12,1,0)
    DiagnosticTimerSeriesCell(2,"Draw avg/max",226,58,12,1,0)
    DiagnosticTimerSeriesCell(3,"Frame avg/max",355,58,12,1,0)
    DiagnosticTimerSeriesCell(4,"N",488,58,12,1,0)
    DiagnosticTimerSeriesCell(5,">34/50",550,58,12,1,0)
    DiagnosticTimerSeriesCell(6,"Focus avg/max",624,58,12,1,0)
    DiagnosticTimerSeriesCell(7,"Sim gain %",752,58,12,1,0)
    DiagnosticTimerSeriesCell(8,"Load",835,58,11,1,0)
    for i = 0 to TimerSeriesCompleted-1
        Row = (i+1)*9
        Y = 78+i*24
        Kind = 0
        if Mod(i,2) = 1 then Kind = 1
        DiagnosticTimerSeriesCell(Row,DiagnosticTimerSeriesStageName(i),12,Y,12,Kind,0)
        S = Str(TimerSeriesResult[i].SimMs,3)+"/"+Str(TimerSeriesResult[i].SimMax)
        DiagnosticTimerSeriesCell(Row+1,S,100,Y,12,Kind,0)
        S = Str(TimerSeriesResult[i].DrawMs,3)+"/"+Str(TimerSeriesResult[i].DrawMax)
        DiagnosticTimerSeriesCell(Row+2,S,226,Y,12,Kind,0)
        S = Str(TimerSeriesResult[i].FrameMs,2)+"/"+Str(TimerSeriesResult[i].FrameMax)
        DiagnosticTimerSeriesCell(Row+3,S,355,Y,12,Kind,0)
        DiagnosticTimerSeriesCell(Row+4,Str(TimerSeriesResult[i].Frames),488,Y,12,Kind,0)
        S = Str(TimerSeriesResult[i].Slow34)+"/"+Str(TimerSeriesResult[i].Slow50)
        DiagnosticTimerSeriesCell(Row+5,S,550,Y,12,Kind,0)
        S = Str(TimerSeriesResult[i].FocusMs,3)+"/"+Str(TimerSeriesResult[i].FocusMax)
        DiagnosticTimerSeriesCell(Row+6,S,624,Y,12,Kind,0)
        Gain = "-"
        if Mod(i,2) = 1
            if TimerSeriesResult[i-1].SimMs > 0 then Gain = Str((TimerSeriesResult[i-1].SimMs-TimerSeriesResult[i].SimMs)*100.0/TimerSeriesResult[i-1].SimMs,1)
        endif
        DiagnosticTimerSeriesCell(Row+7,Gain,752,Y,12,Kind,0)
        S = "-"
        if TimerSeriesResult[i].LoadA > 0 then S = Str(TimerSeriesResult[i].LoadA)+"/"+Str(TimerSeriesResult[i].LoadB)+"/"+Str(TimerSeriesResult[i].LoadC)
        DiagnosticTimerSeriesCell(Row+8,S,813,Y,10,Kind,0)
    next i
    DiagnosticTimerSeriesCell(122,"V: 5s warmup + 60s | B: existing 5s stress | focus V1 world, V2 cloud, V3 effects, B explosions",12,377,11,0,0)
    DiagnosticTimerSeriesCell(123,"Load: V2 drop/add/recycle; B flak/bomb/shot | N intervals | times in ms | positive sim gain = faster",12,394,11,0,0)
    S = "Screenshot results | T: return to normal game | Back: debug menu"
    if TimerSeriesState = 3 then S = TimerSeriesError+" | completed rows retained | T: exit"
    DiagnosticTimerSeriesCell(124,S,12,415,13,1,0)
endfunction

function DiagnosticBaseCloudChurnToggle(Game ref as TGame,Now as integer)
    if DiagnosticBaseLevel <> 2 or CloudIndividualExperiment = FALSE or TimerSeriesState > 0 then exitfunction
    DiagnosticBaseCloudChurn = 1-DiagnosticBaseCloudChurn
    DiagnosticBaseRestart(Game,Now)
endfunction

function DiagnosticBaseSmokeCycle(Game ref as TGame,Now as integer)
    local ModeIndex as integer
    ModeIndex = Mod(SmokeExperimentMode+1,17)
    SmokeExperimentSet(Game.ProtoCloud,ModeIndex)
    RenderParticlesHidden = FALSE
    DiagnosticBaseRestart(Game,Now)
endfunction

function DiagnosticBaseRenderToggle(Game ref as TGame,Now as integer,Kind as integer)
    if TimerSeriesState > 0 or DiagnosticBaseLevel >= 4 then exitfunction
    RenderPerfToggle(Kind)
    // Same scene and full duration for each A/B configuration; no mixed
    // samples from the earlier visibility setting.
    if DiagnosticBaseLevel > 0 then DiagnosticBaseRestart(Game,Now)
endfunction

function DiagnosticBasePrepare(Game ref as TGame,Now as integer)
    local k as integer
    local ProtoIndex as integer
    local PlateWidth as float
    local BestWidth as float
    local Slot as integer
    local Pos as TPosition
    local CloudIndex as integer
    local AssetIndex as integer
    local ScaleValue as float
    ProtoIndex = -1
    BestWidth = Game.World.Size.Width
    for k = 0 to Game.ProtoPlate.AnimPlate.Length
        if Game.ProtoPlate.AnimPlate[k].Image.ID > 0
            PlateWidth = GetImageWidth(Game.ProtoPlate.AnimPlate[k].Image.ID)
            if PlateWidth >= FLARAK_TEST_CELL_W+20 and PlateWidth <= Game.World.Size.Width*0.45 and PlateWidth < BestWidth
                BestWidth = PlateWidth
                ProtoIndex = k
            endif
        endif
    next k
    if ProtoIndex < 0 or Game.World.Size.Height < 500
        DiagnosticBaseFailed = TRUE
        exitfunction
    endif
    if DiagnosticBaseLevel = 2
        if Game.ProtoCloud.AnimCloud.Length < 0
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
        for k = 0 to Game.ProtoCloud.AnimCloud.Length
            if Game.ProtoCloud.AnimCloud[k].Image.ID <= 0
                DiagnosticBaseFailed = TRUE
                exitfunction
            endif
        next k
    endif
    if DiagnosticBaseLevel = 3
        if SmokeLoadedCount <= 0 or Game.ProtoJetfire.AnimJetfire.Sprite.ID <= 0
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
    endif
    GameTouchdownStart(Game,Now)
    // Remove the old HUD-test overload only in BASE rounds.
    Game.Sonec.Energy.State = Game.Sonec.Energy.StateMax
    Game.CloudList.Cloud.Length = -1
    Game.CloudList.FirstFree = 0
    Slot = DiagnosticStressPlate(Game,ProtoIndex,Game.Screen.Width*0.25,180,Now)
    if DiagnosticBaseLevel = 2
        // Actual cloud assets in six columns and five rows, with fixed
        // starting poses. Preserve the production cloud movement and draw.
        for k = 0 to DIAGNOSTIC_BASE_CLOUD_COUNT-1
            Pos.x = Game.Screen.Width*(Mod(k,6)+0.5)/6.0
            Pos.y = Game.World.Position.y+Game.Screen.Height*(Floor(k/6.0)+0.5)/5.0
            CloudAdd(Game.CloudList,Game.ProtoCloud,Game.World,Pos,Now)
            CloudIndex = Game.CloudList.Cloud.Length
            Game.CloudList.Cloud[CloudIndex].FixtureSlot = k
            AssetIndex = Mod(k,Game.ProtoCloud.AnimCloud.Length+1)
            ScaleValue = 0.75
            if Mod(k,2) = 1 then ScaleValue = 1.25
            Game.CloudList.Cloud[CloudIndex].CloudType = AssetIndex
            Game.CloudList.Cloud[CloudIndex].SpriteData.Scale = ScaleValue
            Game.CloudList.Cloud[CloudIndex].SpriteData.Angle = Mod(k*37,360)
            ColorSet(Game.CloudList.Cloud[CloudIndex].SpriteData.Color,230,230,230,20)
            Game.CloudList.Cloud[CloudIndex].ObjectData.Size.Width = GetImageWidth(Game.ProtoCloud.AnimCloud[AssetIndex].Image.ID)*ScaleValue
            Game.CloudList.Cloud[CloudIndex].ObjectData.Size.Height = GetImageHeight(Game.ProtoCloud.AnimCloud[AssetIndex].Image.ID)*ScaleValue
            CloudCacheDeleteBounds(Game.CloudList.Cloud[CloudIndex])
            Game.CloudList.Cloud[CloudIndex].DrawRadius = Sqrt(Game.CloudList.Cloud[CloudIndex].ObjectData.Size.Width*Game.CloudList.Cloud[CloudIndex].ObjectData.Size.Width+Game.CloudList.Cloud[CloudIndex].ObjectData.Size.Height*Game.CloudList.Cloud[CloudIndex].ObjectData.Size.Height)*0.5+2.0
            Game.CloudList.Cloud[CloudIndex].ObjectData.MoveSpeedMax.x = 0.0025
            Game.CloudList.Cloud[CloudIndex].ObjectData.MoveSpeedMax.y = 0.0025
            Game.CloudList.Cloud[CloudIndex].ObjectData.MoveAcceleration.x = 0.0000375
            Game.CloudList.Cloud[CloudIndex].ObjectData.MoveAcceleration.y = 0.0000375
            Game.CloudList.Cloud[CloudIndex].ObjectData.MoveAlignment.x = Mod(k,2)
            Game.CloudList.Cloud[CloudIndex].ObjectData.MoveAlignment.y = Mod(k+1,2)
            Game.CloudList.Cloud[CloudIndex].ObjectData.RotationAlignment = Mod(k,2)
            Game.CloudList.Cloud[CloudIndex].ObjectData.Rotation = 0.005
            if CloudBenchmarkMode >= 1 then CloudFlatInit(Game.CloudList.Cloud[CloudIndex])
            DiagnosticBaseCloudSeed[k] = Game.CloudList.Cloud[CloudIndex]
        next k
        if CloudCountAll(Game.CloudList) <> DIAGNOSTIC_BASE_CLOUD_COUNT
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
        if CloudIndividualExperiment = TRUE
            if CloudIndividualBuild(Game.CloudList,Game.ProtoCloud) = FALSE
                DiagnosticBaseFailed = TRUE
                exitfunction
            endif
        endif
        if DiagnosticBaseCloudValidate(Game) = FALSE
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
    endif
    if DiagnosticBaseLevel >= 4
        if Game.ProtoFlame.AnimFlame.Image.ID <= 0 or Game.ProtoFlame.AnimFlame.Sprite.ID <= 0 or Game.ProtoOrb.AnimOrb.Image.ID <= 0
            DiagnosticFlameError = "Missing flame/orb asset"
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
        FlameStageTableInit()
        DiagnosticFlameOptimizationTests()
        DiagnosticFlameEmitterTests(Game,Now)
        if FlameOptimizationFailures > 0
            DiagnosticFlameError = "Flame optimization self-test failed"
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
        if FlameProductionSpriteReady = FALSE
            DiagnosticFlameError = "Flame sprite bank build failed"
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
        DiagnosticFlameTimingTests()
        if DiagnosticFlameTimingFailures > 0
            DiagnosticFlameError = "Flame timing self-test failed"
            DiagnosticBaseFailed = TRUE
            exitfunction
        endif
        DiagnosticFlamePrepare(Game,Now)
    endif
    if DiagnosticBaseLevel = 3
        for k = 0 to 2
            SmokeStartEmitter(DiagnosticBaseSmoke[k],Now)
        next k
        DiagnosticBaseNextJet = Now
    endif
    DiagnosticBaseWarmupStart = Now
    DiagnosticBaseReady = TRUE
endfunction

// Keep the visible load constant. Production movement and deletion run
// first; a departed cloud is then recycled into its original grid cell.
// Reset its velocity, angle and timer to avoid accumulated drift.
// Validate the active seed set, slot identity and owned sprite references.
function DiagnosticBaseCloudValidate(Game ref as TGame)
    local Seen as integer[29]
    local k as integer
    local SeedIndex as integer
    local Expected as integer
    for k = 0 to DIAGNOSTIC_BASE_CLOUD_COUNT-1
        Seen[k] = 0
    next k
    for k = 0 to Game.CloudList.Cloud.Length
        if CloudDenseExperiment = TRUE and Game.CloudList.Cloud[k].Enabled = FALSE then exitfunction FALSE
        if Game.CloudList.Cloud[k].Enabled = TRUE
            SeedIndex = Game.CloudList.Cloud[k].FixtureSlot
            if SeedIndex < 0 or SeedIndex >= DIAGNOSTIC_BASE_CLOUD_COUNT then exitfunction FALSE
            if CloudDenseExperiment = FALSE and SeedIndex <> k then exitfunction FALSE
            if Seen[SeedIndex] <> 0 then exitfunction FALSE
            Seen[SeedIndex] = 1
        endif
    next k
    if CloudIndividualExperiment = TRUE
        if CloudIndividualIDs.Length <> DIAGNOSTIC_BASE_CLOUD_COUNT-1 then exitfunction FALSE
    endif
    for k = 0 to DIAGNOSTIC_BASE_CLOUD_COUNT-1
        Expected = 1
        if DiagnosticBaseCloudChurnHidden = TRUE and Mod(k,3) = 0 then Expected = 0
        if Seen[k] <> Expected then exitfunction FALSE
        if CloudIndividualExperiment = TRUE
            if CloudIndividualIDs[k] <= 0 then exitfunction FALSE
        endif
    next k
endfunction TRUE

function DiagnosticBaseCloudRestore(Game ref as TGame,SeedIndex as integer,Now as integer)
    local Cloud as TCloud
    Cloud = DiagnosticBaseCloudSeed[SeedIndex]
    Cloud.ObjectData.Position.y = Game.World.Position.y+Game.Screen.Height*(Floor(SeedIndex/6.0)+0.5)/5.0
    TimeReset(Cloud.ObjectData.MoveTimer,Now)
    SpritePositionCalc(Cloud.SpriteData.Position,Cloud.ObjectData.Position,Game.World.Position)
    if CloudBenchmarkMode >= 1 then CloudFlatInit(Cloud)
    CloudInsertPrepared(Game.CloudList,Game.ProtoCloud,Cloud)
endfunction

// D collects world/screen departures first, then appends their original seeds.
// Surviving elements retain relative order and sprite identity; recycled ones move to the end.
function DiagnosticBaseRecycleDenseClouds(Game ref as TGame,Now as integer)
    local k as integer
    local ScreenY as float
    local Recycle as integer
    local PosX as float
    k = 0
    while k <= Game.CloudList.Cloud.Length
        Recycle = FALSE
        if CloudBenchmarkMode >= 1
            ScreenY = Game.CloudList.Cloud[k].FlatY-Game.World.Position.y
            PosX = Game.CloudList.Cloud[k].FlatX
        else
            ScreenY = Game.CloudList.Cloud[k].ObjectData.Position.y-Game.World.Position.y
            PosX = Game.CloudList.Cloud[k].ObjectData.Position.x
        endif
        if ScreenY < 0 or ScreenY > Game.Screen.Height then Recycle = TRUE
        if PosX < 0 or PosX > Game.Screen.Width then Recycle = TRUE
        if Recycle = TRUE
            CloudDenseRemoveAt(Game.CloudList,k)
        else
            k = k+1
        endif
    endwhile
    for k = 0 to CloudDenseRemoved.Length
        DiagnosticBaseCloudRestore(Game,CloudDenseRemoved[k],Now)
        if FramePerfActive = TRUE then DiagnosticBaseCloudRecycles = DiagnosticBaseCloudRecycles+1
    next k
    if CloudDenseRemoved.Length >= 0 then CloudDenseRemoved.Length = -1
endfunction

// C uses real CloudDelete/free-slot insertion; D uses real Remove/Insert.
// Every third seed is held out for two seconds, with no sprite allocation or RNG.
function DiagnosticBaseCloudChurnDo(Game ref as TGame,Now as integer)
    local k as integer
    local SeedIndex as integer
    if DiagnosticBaseCloudChurn = FALSE or DiagnosticBaseMeasuring = FALSE then exitfunction
    if Now < DiagnosticBaseCloudChurnNext then exitfunction
    DiagnosticBaseCloudChurnNext = DiagnosticBaseCloudChurnNext+2000
    if DiagnosticBaseCloudChurnHidden = FALSE
        DiagnosticBaseCloudChurnHidden = TRUE
        if CloudDenseExperiment = TRUE
            k = 0
            while k <= Game.CloudList.Cloud.Length
                SeedIndex = Game.CloudList.Cloud[k].FixtureSlot
                if Mod(SeedIndex,3) = 0
                    Game.CloudList.Cloud.Remove(k)
                    if FramePerfActive = TRUE then DiagnosticBaseCloudDrops = DiagnosticBaseCloudDrops+1
                else
                    k = k+1
                endif
            endwhile
        else
            for k = 0 to DIAGNOSTIC_BASE_CLOUD_COUNT-1
                if Mod(k,3) = 0
                    CloudDelete(Game.CloudList,k)
                    if FramePerfActive = TRUE then DiagnosticBaseCloudDrops = DiagnosticBaseCloudDrops+1
                endif
            next k
        endif
    else
        DiagnosticBaseCloudChurnHidden = FALSE
        for k = 0 to DIAGNOSTIC_BASE_CLOUD_COUNT-1
            if Mod(k,3) = 0
                DiagnosticBaseCloudRestore(Game,k,Now)
                if FramePerfActive = TRUE then DiagnosticBaseCloudAdds = DiagnosticBaseCloudAdds+1
            endif
        next k
    endif
    if DiagnosticBaseCloudValidate(Game) = FALSE
        DiagnosticBaseFailed = TRUE
        Game.IsPause = TRUE
    endif
endfunction

function DiagnosticBaseRecycleClouds(Game ref as TGame,Now as integer)
    local k as integer
    local ScreenY as float
    local Recycle as integer
    if DiagnosticBaseLevel <> 2 or DiagnosticBaseReady = FALSE then exitfunction
    if CloudDenseExperiment = TRUE
        DiagnosticBaseRecycleDenseClouds(Game,Now)
        DiagnosticBaseCloudChurnDo(Game,Now)
        exitfunction
    endif
    for k = 0 to DIAGNOSTIC_BASE_CLOUD_COUNT-1
        if DiagnosticBaseCloudChurnHidden = FALSE or Mod(k,3) <> 0
            Recycle = FALSE
            if Game.CloudList.Cloud[k].Enabled = FALSE then Recycle = TRUE
            ScreenY = Game.CloudList.Cloud[k].ObjectData.Position.y-Game.World.Position.y
            if ScreenY < 0 or ScreenY > Game.Screen.Height then Recycle = TRUE
            if Game.CloudList.Cloud[k].ObjectData.Position.x < 0 or Game.CloudList.Cloud[k].ObjectData.Position.x > Game.Screen.Width then Recycle = TRUE
            if Recycle = TRUE
                Game.CloudList.Cloud[k] = DiagnosticBaseCloudSeed[k]
                Game.CloudList.Cloud[k].ObjectData.Position.y = Game.World.Position.y+Game.Screen.Height*(Floor(k/6.0)+0.5)/5.0
                TimeReset(Game.CloudList.Cloud[k].ObjectData.MoveTimer,Now)
                SpritePositionCalc(Game.CloudList.Cloud[k].SpriteData.Position,Game.CloudList.Cloud[k].ObjectData.Position,Game.World.Position)
                if FramePerfActive = TRUE then DiagnosticBaseCloudRecycles = DiagnosticBaseCloudRecycles+1
            endif
        endif
    next k
    if DiagnosticBaseCloudChurn = TRUE then DiagnosticBaseCloudChurnDo(Game,Now)
endfunction

// Identical real orb/particle code, fixed target count. High diagnostic HP
// avoids destruction/reward/explosion churn changing the load mid-sample.
function DiagnosticFlamePrepare(Game ref as TGame,Now as integer)
    local k as integer
    local Orb as TOrb
    local PosY as float
    local IntervalMs as integer
    local PhaseMs as integer
    DiagnosticFlameEmitterCount = 1
    IntervalMs = DIAGNOSTIC_FLAME_INTERVAL_MS
    if DiagnosticBaseLevel >= 6
        IntervalMs = FLAME_FIRE_INTERVAL_MS
        if DiagnosticBaseLevel = 7 then DiagnosticFlameEmitterCount = 4
        if DiagnosticBaseLevel = 8 then DiagnosticFlameEmitterCount = 8
    endif
    DiagnosticFlameExpectedBirths = Floor(60000.0/IntervalMs)
    for k = 0 to DiagnosticFlameEmitterCount-1
        PhaseMs = Floor(k*1.0*IntervalMs/DiagnosticFlameEmitterCount)
        FlameEmitterInit(DiagnosticFlameEmitters[k],Now+PhaseMs,IntervalMs,DIAGNOSTIC_FLAME_MAX_CATCHUP,DAMAGE_OBJECT_SONEC,k,FLAME_TARGET_EXISTING)
        DiagnosticFlameEmitters[k].WasFiring = TRUE
    next k
    PosY = Game.World.Position.y+Game.Screen.Height*0.15
    if DiagnosticBaseLevel >= 5 then PosY = Game.World.Position.y+Game.Screen.Height*0.55
    for k = 0 to DIAGNOSTIC_FLAME_ORBS-1
        OrbNew(Orb,Game.ProtoOrb,Game.World,Floor(PosY),Now)
        Orb.ObjectData.Position.x = Game.Screen.Width*(0.46+Mod(k,6)*0.055)
        Orb.ObjectData.Position.y = PosY+Floor(k/6.0)*18
        Orb.ObjectData.MoveSpeed.x = 0
        Orb.ObjectData.MoveSpeed.y = 0
        Orb.YShift.Enabled = FALSE
        Orb.Health.State = 1000000
        Orb.Health.StateMax = 1000000
        SpritePositionCalc(Orb.SpriteData.Position,Orb.ObjectData.Position,Game.World.Position)
        Orb.CollisionData.Position1.x = Orb.ObjectData.Position.x-Orb.ObjectData.Size.Width*0.5
        Orb.CollisionData.Position1.y = Orb.ObjectData.Position.y-Orb.ObjectData.Size.Height*0.5
        Orb.CollisionData.Position2.x = Orb.ObjectData.Position.x+Orb.ObjectData.Size.Width*0.5
        Orb.CollisionData.Position2.y = Orb.ObjectData.Position.y+Orb.ObjectData.Size.Height*0.5
        Game.OrbList.Orb.Insert(Orb)
    next k
endfunction

function DiagnosticFlameEmit(Game ref as TGame,Now as integer)
    local Pos as TPosition
    local Speed as TSpeed
    local Depth as TWeaponDepth
    local Due as integer
    local k as integer
    local i as integer
    local Slot as integer
    if DiagnosticBaseReady = FALSE or DiagnosticBaseDone = TRUE then exitfunction
    Pos.x = Game.Screen.Width*0.40
    Speed.x = 0
    Speed.y = 0
    for i = 0 to DiagnosticFlameEmitterCount-1
        Pos.y = Game.World.Position.y+Game.Screen.Height*0.55
        // Stagger muzzle positions and clocks; all emit into the same list.
        if DiagnosticBaseLevel >= 6 then Pos.y = Pos.y+(Mod(i,4)-1.5)*12
        Due = FlameEmitterDue(DiagnosticFlameEmitters[i],Now,TRUE)
        if FramePerfActive = TRUE then DiagnosticFlameDropped = DiagnosticFlameDropped+DiagnosticFlameEmitters[i].Dropped
        for k = 1 to Due
            if FlameAdd(Game.FlameList,Game.ProtoFlame,Game.World,Speed,Pos,90,0,Now,Depth,DiagnosticFlameEmitters[i]) = TRUE
                if FramePerfActive = TRUE
                    DiagnosticFlameBirths = DiagnosticFlameBirths+1
                    DiagnosticFlameEmitterBirths[i] = DiagnosticFlameEmitterBirths[i]+1
                    Slot = Game.FlameList.Flame.Length
                    if Game.FlameList.Flame[Slot].DamageOrigin.OwnerKind <> DAMAGE_OBJECT_SONEC or Game.FlameList.Flame[Slot].DamageOrigin.OwnerId <> i or Game.FlameList.Flame[Slot].TargetPolicy <> FLAME_TARGET_EXISTING
                        DiagnosticFlameOriginErrors = DiagnosticFlameOriginErrors+1
                    endif
                endif
            endif
        next k
    next i
endfunction

function DiagnosticFlameTimingCheck(Condition as integer)
    DiagnosticFlameTimingCases = DiagnosticFlameTimingCases+1
    if Condition = FALSE then DiagnosticFlameTimingFailures = DiagnosticFlameTimingFailures+1
endfunction

function DiagnosticFlameTimingTests()
    local Rate as integer
    local i as integer
    local k as integer
    local NextMs as integer
    local Due as integer
    local NowMs as integer
    local Count as integer
    local IntervalMs as integer
    local Rates as integer[5]
    Rates[0] = 20
    Rates[1] = 30
    Rates[2] = 60
    Rates[3] = 75
    Rates[4] = 120
    Rates[5] = 144
    DiagnosticFlameTimingCases = 0
    DiagnosticFlameTimingFailures = 0
    for k = 0 to 1
        IntervalMs = FLAME_FIRE_INTERVAL_MS
        if k = 1 then IntervalMs = DIAGNOSTIC_FLAME_INTERVAL_MS
        for i = 0 to 5
            Rate = Rates[i]
            NextMs = IntervalMs
            Count = 0
            for NowMs = 1 to Rate*10
                Due = FlameDueCount(NextMs,Floor(NowMs*1000.0/Rate),IntervalMs)
                NextMs = NextMs+Due*IntervalMs
                Count = Count+Due
            next NowMs
            DiagnosticFlameTimingCheck(Count = Floor(10000.0/IntervalMs))
            DiagnosticFlameTimingCheck(NextMs = 10000+IntervalMs)
        next i
    next k
    DiagnosticFlameTimingCheck(FlameDueCount(50,49,50) = 0)
    DiagnosticFlameTimingCheck(FlameDueCount(50,50,50) = 1)
    DiagnosticFlameTimingCheck(FlameDueCount(50,151,50) = 3)
    DiagnosticFlameTimingCheck(FlameDueCount(50,1000,50) = 20)
    for i = 0 to FLAME_LIFE_MAX_STAGE
        DiagnosticFlameTimingCheck(FlameAgeStage(1000,1000+i*FLAME_LIFE_STAGE_MS) = i)
        DiagnosticFlameTimingCheck(FlameAgeStage(1000,1000+(i+1)*FLAME_LIFE_STAGE_MS-1) = i)
    next i
    DiagnosticFlameTimingCheck(FlameAgeStage(1000,1000+(FLAME_LIFE_MAX_STAGE+1)*FLAME_LIFE_STAGE_MS) = FLAME_LIFE_MAX_STAGE+1)
endfunction

function DiagnosticFlameOptimizationCheck(Condition as integer)
    FlameOptimizationCases = FlameOptimizationCases+1
    if Condition = FALSE then FlameOptimizationFailures = FlameOptimizationFailures+1
endfunction

// Compare the bool-only narrow phase against the unchanged common timed
// circle solver using stationary/moving, zero-duration and disjoint intervals.
function DiagnosticFlameOptimizationTests()
    local k as integer
    local A0 as TPosition
    local A1 as TPosition
    local Pose as TFlameOrbPose
    local R as float
    local AT0 as integer
    local AT1 as integer
    local Expected as integer
    local Actual as integer
    local DX as float
    local DY as float
    local MinX as float
    local MaxX as float
    local MinY as float
    local MaxY as float
    local BroadR as float
    local ScaleValue as float
    local TestColor as TColor
    local TestFlame as TFlame
    local HitSlot as integer
    FlameOptimizationCases = 0
    FlameOptimizationFailures = 0
    for k = 0 to 1023
        A0.x = Mod(k*13,87)-43
        A0.y = Mod(k*23,93)-46
        A1.x = A0.x+Mod(k*11,51)-25
        A1.y = A0.y+Mod(k*17,41)-20
        Pose.StartPos.x = Mod(k*7,67)-33
        Pose.StartPos.y = Mod(k*19,73)-36
        Pose.EndPos.x = Pose.StartPos.x+Mod(k*3,33)-16
        Pose.EndPos.y = Pose.StartPos.y+Mod(k*5,37)-18
        if Mod(k,3) = 0 then Pose.EndPos = Pose.StartPos
        AT0 = 100+Mod(k,19)
        AT1 = AT0+Mod(k*5,43)
        Pose.StartMs = 100+Mod(k*3,53)
        Pose.EndMs = Pose.StartMs+Mod(k*7,47)
        R = 1+Mod(k*11,50)
        FlameOrbPoseBounds(Pose)
        MinX = A0.x
        MaxX = A0.x
        MinY = A0.y
        MaxY = A0.y
        if A1.x < MinX then MinX = A1.x
        if A1.x > MaxX then MaxX = A1.x
        if A1.y < MinY then MinY = A1.y
        if A1.y > MaxY then MaxY = A1.y
        DX = 0
        DY = 0
        if MinX > Pose.MaxX then DX = MinX-Pose.MaxX
        if Pose.MinX > MaxX then DX = Pose.MinX-MaxX
        if MinY > Pose.MaxY then DY = MinY-Pose.MaxY
        if Pose.MinY > MaxY then DY = Pose.MinY-MaxY
        BroadR = R+0.01
        Actual = FALSE
        if DX*DX+DY*DY <= BroadR*BroadR then Actual = FlameOrbTimedHit(A0,A1,AT0,AT1,Pose,R)
        Expected = FALSE
        if CollisionTimedCircleEntry(A0,A1,AT0,AT1,Pose.StartPos,Pose.EndPos,Pose.StartMs,Pose.EndMs,R) >= 0 then Expected = TRUE
        DiagnosticFlameOptimizationCheck(Actual = Expected)
    next k
    // Explicit tangency and temporal boundary, not just sampled cases.
    A0.x = -10
    A0.y = 5
    A1.x = 10
    A1.y = 5
    Pose.StartPos.x = 0
    Pose.StartPos.y = 0
    Pose.EndPos = Pose.StartPos
    Pose.StartMs = 0
    Pose.EndMs = 10
    DiagnosticFlameOptimizationCheck(FlameOrbTimedHit(A0,A1,0,10,Pose,5) = TRUE)
    DiagnosticFlameOptimizationCheck(FlameOrbTimedHit(A0,A1,0,10,Pose,4.99) = FALSE)
    DiagnosticFlameOptimizationCheck(FlameOrbTimedHit(A0,A1,11,20,Pose,5) = FALSE)
    for k = 0 to FLAME_LIFE_MAX_STAGE
        ScaleValue = 0.15+0.85*sqrt(k)/sqrt(FLAME_LIFE_MAX_STAGE)
        ColorSet(TestColor,0,255,0,255-200*k/FLAME_LIFE_MAX_STAGE)
        DiagnosticFlameOptimizationCheck(FlameStageScale[k] = ScaleValue)
        DiagnosticFlameOptimizationCheck(FlameStageColor[k].Value = TestColor.Value)
        ScaleValue = (ScaleValue/0.15)*FLAME_RADIUS_FACTOR
        DiagnosticFlameOptimizationCheck(FlameStageRadiusFactor[k] = ScaleValue)
    next k
    TestFlame.HitList.Length = -1
    DiagnosticFlameOptimizationCheck(FlameOrbHitSlot(TestFlame,0,1000) = -2)
    HitSlot = FlameOrbHitSlot(TestFlame,1,1000)
    DiagnosticFlameOptimizationCheck(HitSlot = -1)
    DiagnosticFlameOptimizationCheck(TestFlame.HitList.Length = -1)
    FlameOrbHitCommit(TestFlame,1,1000,HitSlot)
    DiagnosticFlameOptimizationCheck(TestFlame.HitList.Length = 0)
    DiagnosticFlameOptimizationCheck(FlameOrbHitSlot(TestFlame,1,1099) = -2)
    DiagnosticFlameOptimizationCheck(FlameOrbHitSlot(TestFlame,1,1100) = 0)
    DiagnosticFlameOptimizationCheck(FlameOrbHitSlot(TestFlame,2,1001) = -1)
    HitSlot = FlameOrbHitSlot(TestFlame,1,1100)
    FlameOrbHitCommit(TestFlame,1,1100,HitSlot)
    DiagnosticFlameOptimizationCheck(TestFlame.HitList.Length = 0)
    DiagnosticFlameOptimizationCheck(TestFlame.HitList[0].NextHitMs = 1200)
    DiagnosticFlameDenseTests()
    DiagnosticFlameMotionTests()
endfunction

// Exercise actual stable Remove, adjacent expiry and middle/world culling.
// Nested per-particle attribution, target history and weapon depth must survive.
// F6 actual production motion at six update rates, alternating left/right.
// Exercise production clocks, the common particle constructor and policy.
function DiagnosticFlameEmitterTests(Game ref as TGame,Now as integer)
    local A as TFlameEmitter
    local B as TFlameEmitter
    local List as TFlameList
    local Pos as TPosition
    local Speed as TSpeed
    local Depth as TWeaponDepth
    local Due as integer
    local SavedSerial as integer
    FlameEmitterInit(A,1000,50,4,DAMAGE_OBJECT_SONEC,7,FLAME_TARGET_EXISTING)
    FlameEmitterInit(B,1025,100,2,DAMAGE_OBJECT_DRONE,8,FLAME_TARGET_EXISTING)
    Due = FlameEmitterDue(A,999,TRUE)
    DiagnosticFlameOptimizationCheck(Due = 0)
    Due = FlameEmitterDue(A,1000,TRUE)
    DiagnosticFlameOptimizationCheck(Due = 1)
    DiagnosticFlameOptimizationCheck(A.NextFireMs = 1050)
    DiagnosticFlameOptimizationCheck(B.NextFireMs = 1025)
    Due = FlameEmitterDue(B,1025,TRUE)
    DiagnosticFlameOptimizationCheck(Due = 1)
    DiagnosticFlameOptimizationCheck(B.NextFireMs = 1125)
    Due = FlameEmitterDue(A,1250,TRUE)
    DiagnosticFlameOptimizationCheck(Due = 4)
    DiagnosticFlameOptimizationCheck(A.Dropped = 1)
    DiagnosticFlameOptimizationCheck(A.NextFireMs = 1300)
    Due = FlameEmitterDue(A,1400,FALSE)
    DiagnosticFlameOptimizationCheck(Due = 0)
    Due = FlameEmitterDue(A,2000,TRUE)
    DiagnosticFlameOptimizationCheck(Due = 1 and A.Dropped = 0)
    DiagnosticFlameOptimizationCheck(A.NextFireMs = 2050)
    DiagnosticFlameOptimizationCheck(A.TargetPolicy = FLAME_TARGET_EXISTING)
    DiagnosticFlameOptimizationCheck(B.TargetPolicy = FLAME_TARGET_VISUAL)
    SavedSerial = DamageSourceSerial
    List.Flame.Length = -1
    Due = FlameAdd(List,Game.ProtoFlame,Game.World,Speed,Pos,90,0,Now,Depth,A)
    DiagnosticFlameOptimizationCheck(Due = TRUE)
    Due = FlameAdd(List,Game.ProtoFlame,Game.World,Speed,Pos,90,0,Now,Depth,B)
    DiagnosticFlameOptimizationCheck(Due = TRUE)
    DiagnosticFlameOptimizationCheck(List.Flame.Length = 1)
    if List.Flame.Length = 1
        DiagnosticFlameOptimizationCheck(List.Flame[0].DamageOrigin.OwnerKind = DAMAGE_OBJECT_SONEC and List.Flame[0].DamageOrigin.OwnerId = 7)
        DiagnosticFlameOptimizationCheck(List.Flame[1].DamageOrigin.OwnerKind = DAMAGE_OBJECT_DRONE and List.Flame[1].DamageOrigin.OwnerId = 8)
        DiagnosticFlameOptimizationCheck(List.Flame[0].DamageOrigin.SourceId <> List.Flame[1].DamageOrigin.SourceId)
        DiagnosticFlameOptimizationCheck(FlameDamageReady(List.Flame[0],1,Now) = TRUE)
        DiagnosticFlameOptimizationCheck(FlameDamageReady(List.Flame[1],1,Now) = FALSE)
        DiagnosticFlameOptimizationCheck(FlameCanDamage(List.Flame[1],1,Now) = FALSE and List.Flame[1].HitList.Length = -1)
        DiagnosticFlameOptimizationCheck(FlameDenseValid(List) = TRUE)
    endif
    DamageSourceSerial = SavedSerial
endfunction

function DiagnosticFlameMotionTests()
    local Rates as integer[5]
    local P as TFlame
    local World as TWorld
    local k as integer
    local i as integer
    local Age as integer
    local PreviousMs as integer
    local ExpectedDistance as float
    local ExpectedX as float
    local ExpectedY as float
    local Direction as float
    local TestDistance as float
    Rates[0] = 20
    Rates[1] = 30
    Rates[2] = 60
    Rates[3] = 75
    Rates[4] = 120
    Rates[5] = 144
    ExpectedDistance = 0.65*337+0.25*337.0*337.0/338.0
    for k = 0 to 5
        P.BirthMs = 1000
        P.SweepStartMs = 1000
        P.SweepEndMs = 1000
        P.BirthPosition.x = 100
        P.BirthPosition.y = 200
        P.Position = P.BirthPosition
        Direction = 1
        if Mod(k,2) = 1 then Direction = -1
        P.ForwardDirection.x = Direction
        P.ForwardDirection.y = 0
        P.InheritedSpeed.x = 0.2
        P.InheritedSpeed.y = -0.1
        for i = 1 to 50
            Age = Floor(i*1000.0/Rates[k])
            if Age < 337 then FlameMove(P,World,1000+Age)
        next i
        PreviousMs = P.SweepEndMs
        FlameMove(P,World,1337)
        ExpectedX = 100+0.2*337+Direction*ExpectedDistance
        ExpectedY = 200-0.1*337
        DiagnosticFlameOptimizationCheck(abs(P.Position.x-ExpectedX) < 0.001)
        DiagnosticFlameOptimizationCheck(abs(P.Position.y-ExpectedY) < 0.001)
        DiagnosticFlameOptimizationCheck(P.SweepEndMs = 1337)
        DiagnosticFlameOptimizationCheck(P.SweepStartMs = PreviousMs)
        FlameMove(P,World,1337)
        DiagnosticFlameOptimizationCheck(P.PreviousPosition.x = P.Position.x and P.PreviousPosition.y = P.Position.y)
        DiagnosticFlameOptimizationCheck(P.SweepStartMs = 1337 and P.SweepEndMs = 1337)
    next k
    TestDistance = FlameForwardDistance(0)
    DiagnosticFlameOptimizationCheck(TestDistance = 0)
    TestDistance = FlameForwardDistance(338)
    DiagnosticFlameOptimizationCheck(abs(TestDistance-304.2) < 0.001)
    P.BaseRadius = 10
    P.LifeCycle = 0
    DiagnosticFlameOptimizationCheck(abs(FlameCollisionRadius(P)-8.0) < 0.001)
    P.LifeCycle = 25
    DiagnosticFlameOptimizationCheck(abs(FlameCollisionRadius(P)-53.333333) < 0.001)
endfunction

function DiagnosticFlameDenseTests()
    local List as TFlameList
    local Particle as TFlame
    local Hit as TFlameHit
    local World as TWorld
    local k as integer
    List.Flame.Length = -1
    World.Size.Width = 100
    World.Size.Height = 100
    for k = 0 to 4
        Particle.BirthMs = 1000+k*100
        Particle.Position.x = 50
        Particle.Position.y = 50
        Particle.Size.Width = 10
        Particle.Size.Height = 10
        Particle.DamageOrigin.SourceId = 100+k
        Particle.WeaponDepth.ExcludedPlateIds.Length = -1
        Particle.WeaponDepth.ExcludedPlateIds.Insert(200+k)
        Particle.HitList.Length = -1
        Hit.TargetId = 300+k
        Hit.NextHitMs = 2000+k
        Particle.HitList.Insert(Hit)
        List.Flame.Insert(Particle)
    next k
    DiagnosticFlameOptimizationCheck(FlameDenseValid(List) = TRUE)
    FlameLifeCycle(List,1100+FLAME_LIFE_MS)
    DiagnosticFlameOptimizationCheck(List.Flame.Length = 2)
    if List.Flame.Length <> 2 then exitfunction
    DiagnosticFlameOptimizationCheck(List.Flame[0].BirthMs = 1200)
    DiagnosticFlameOptimizationCheck(List.Flame[1].BirthMs = 1300)
    DiagnosticFlameOptimizationCheck(List.Flame[2].BirthMs = 1400)
    List.Flame[1].Position.x = 111
    FlameCullAll(List,World)
    DiagnosticFlameOptimizationCheck(List.Flame.Length = 1)
    if List.Flame.Length <> 1 then exitfunction
    DiagnosticFlameOptimizationCheck(List.Flame[1].BirthMs = 1400)
    DiagnosticFlameOptimizationCheck(List.Flame[1].DamageOrigin.SourceId = 104)
    if List.Flame[1].WeaponDepth.ExcludedPlateIds.Length <> 0 or List.Flame[1].HitList.Length <> 0
        DiagnosticFlameOptimizationCheck(FALSE)
        exitfunction
    endif
    DiagnosticFlameOptimizationCheck(List.Flame[1].WeaponDepth.ExcludedPlateIds[0] = 204)
    DiagnosticFlameOptimizationCheck(List.Flame[1].HitList[0].TargetId = 304)
    DiagnosticFlameOptimizationCheck(List.Flame[1].HitList[0].NextHitMs = 2004)
    Particle.BirthMs = 1600
    List.Flame.Insert(Particle)
    if List.Flame.Length <> 2
        DiagnosticFlameOptimizationCheck(FALSE)
        exitfunction
    endif
    DiagnosticFlameOptimizationCheck(List.Flame[2].BirthMs = 1600)
    DiagnosticFlameOptimizationCheck(FlameDenseValid(List) = TRUE)
    FlameLifeCycle(List,1600+FLAME_LIFE_MS)
    DiagnosticFlameOptimizationCheck(List.Flame.Length = -1)
    DiagnosticFlameOptimizationCheck(FlameDenseValid(List) = TRUE)
endfunction


// F5a: compare complete production Orb paths on identical ordered inputs.
function DiagnosticFlameGateCheck(Condition as integer,Context as string)
    FlameGateChecks = FlameGateChecks+1
    if Condition = FALSE
        FlameGateFailures = FlameGateFailures+1
        if FlameGateFirstFailure = "" then FlameGateFirstFailure = Context
    endif
endfunction

function DiagnosticFlameGateOriginEqual(A ref as TDamageOrigin,B ref as TDamageOrigin)
    if A.OwnerKind <> B.OwnerKind or A.OwnerId <> B.OwnerId or A.SourceKind <> B.SourceKind or A.SourceId <> B.SourceId then exitfunction FALSE
    if A.DamageType <> B.DamageType or A.ArmorPenetration <> B.ArmorPenetration then exitfunction FALSE
endfunction TRUE

function DiagnosticFlameGateEventEqual(A ref as TDamageResult,B ref as TDamageResult)
    if DiagnosticFlameGateOriginEqual(A.Origin,B.Origin) = FALSE then exitfunction FALSE
    if A.TargetKind <> B.TargetKind or A.TargetId <> B.TargetId then exitfunction FALSE
    if A.RequestedDamage <> B.RequestedDamage or A.ShieldAbsorbed <> B.ShieldAbsorbed then exitfunction FALSE
    if A.ArmorType <> B.ArmorType or A.BaseResistance <> B.BaseResistance or A.EffectiveResistance <> B.EffectiveResistance then exitfunction FALSE
    if A.ResistancePrevented <> B.ResistancePrevented or A.HPDamage <> B.HPDamage then exitfunction FALSE
    if A.HealthBefore <> B.HealthBefore or A.HealthAfter <> B.HealthAfter or A.EffectiveHealthLoss <> B.EffectiveHealthLoss then exitfunction FALSE
endfunction TRUE

function DiagnosticFlameGateHealthEqual(A ref as TOrbList,B ref as TOrbList)
    local k as integer
    if A.Orb.Length <> B.Orb.Length then exitfunction FALSE
    for k = 0 to A.Orb.Length
        if A.Orb[k].Health.State <> B.Orb[k].Health.State or A.Orb[k].Health.StateMax <> B.Orb[k].Health.StateMax then exitfunction FALSE
        if A.Orb[k].FlameTargetId <> B.Orb[k].FlameTargetId or A.Orb[k].Enabled <> B.Orb[k].Enabled then exitfunction FALSE
        if A.Orb[k].SpriteData.Color.Value <> B.Orb[k].SpriteData.Color.Value then exitfunction FALSE
        if DiagnosticFlameGateOriginEqual(A.Orb[k].Health.PendingDamageOrigin,B.Orb[k].Health.PendingDamageOrigin) = FALSE then exitfunction FALSE
    next k
endfunction TRUE

function DiagnosticFlameGateHistoryEqual(A ref as TFlameList,B ref as TFlameList)
    local i as integer
    local k as integer
    if A.Flame.Length <> B.Flame.Length then exitfunction FALSE
    for i = 0 to A.Flame.Length
        if A.Flame[i].HitList.Length <> B.Flame[i].HitList.Length then exitfunction FALSE
        for k = 0 to A.Flame[i].HitList.Length
            if A.Flame[i].HitList[k].TargetId <> B.Flame[i].HitList[k].TargetId or A.Flame[i].HitList[k].NextHitMs <> B.Flame[i].HitList[k].NextHitMs then exitfunction FALSE
        next k
    next i
endfunction TRUE

function DiagnosticFlameGateSeed(Flames ref as TFlameList,Orbs ref as TOrbList)
    local i as integer
    local P as TFlame
    local O as TOrb
    local H as TFlameHit
    Flames.Flame.Length = -1
    Orbs.Orb.Length = -1
    for i = 0 to 7
        P.BaseRadius = 3+i*0.25
        P.Damage = 5+Mod(i,3)
        P.DamageOrigin.OwnerKind = DAMAGE_OBJECT_SONEC
        P.DamageOrigin.OwnerId = 0
        P.DamageOrigin.SourceKind = DAMAGE_SOURCE_FLAME
        P.DamageOrigin.SourceId = 100+i
        P.DamageOrigin.DamageType = DamageDefaultType(DAMAGE_SOURCE_FLAME)
        P.DamageOrigin.ArmorPenetration = Mod(i,3)*10
        P.HitList.Length = -1
        if i = 1 or i = 3
            H.TargetId = 1
            H.NextHitMs = 1100
            P.HitList.Insert(H)
        endif
        Flames.Flame.Insert(P)
    next i
    for i = 0 to 5
        O.Enabled = TRUE
        if i = 4 then O.Enabled = FALSE
        O.FlameTargetId = 1+i*256
        O.ObjectData.Radius = 8+i
        O.Health.State = 6+i
        O.Health.StateMax = O.Health.State
        ColorSet(O.SpriteData.Color,255,255,255,255)
        Orbs.Orb.Insert(O)
    next i
endfunction

// Scripted collision snapshots: no RNG, wall clock or live game mutations.
function DiagnosticFlameGateSnapshot(Flames ref as TFlameList,Orbs ref as TOrbList,Scenario as integer,TickIndex as integer,PreviousMs as integer,NowMs as integer)
    local i as integer
    local Stage as integer
    local A as TPosition
    local B as TPosition
    local X as float
    local Y as float
    local EmptyOrigin as TDamageOrigin
    ProjectileBoxPose.Length = -1
    ProjectileBoxStartMs = PreviousMs
    ProjectileBoxEndMs = NowMs
    for i = 0 to Orbs.Orb.Length
        if TickIndex = 24 and i = 2
            Orbs.Orb[i].FlameTargetId = 9001
            Orbs.Orb[i].Health.State = 8
            Orbs.Orb[i].Health.PendingDamageOrigin = EmptyOrigin
        endif
        X = i*22+Mod(TickIndex*3+i*7+Scenario*5,17)-8
        Y = Mod(i*13+TickIndex,19)-9
        if i = 5 then Y = Y+400
        A.x = X-Orbs.Orb[i].ObjectData.Radius
        A.y = Y-Orbs.Orb[i].ObjectData.Radius
        B.x = X+Orbs.Orb[i].ObjectData.Radius
        B.y = Y+Orbs.Orb[i].ObjectData.Radius
        if Orbs.Orb[i].Enabled = TRUE and i <> 3 then CollisionBoxPoseSave(DAMAGE_OBJECT_ORB,Orbs.Orb[i].FlameTargetId,0,A,B)
        Orbs.Orb[i].ObjectData.Position.x = X+Mod(TickIndex+i,11)-5
        Orbs.Orb[i].ObjectData.Position.y = Y+Mod(TickIndex*2+i,9)-4
    next i
    for i = 0 to Flames.Flame.Length
        Stage = Mod(TickIndex*3+i*7,26)
        Flames.Flame[i].LifeCycle = Stage
        Flames.Flame[i].PreviousPosition.x = i*14+Mod(TickIndex*11+i*5,41)-20
        Flames.Flame[i].PreviousPosition.y = Mod(TickIndex+i*3,23)-11
        if Mod(TickIndex,8) = 7 or i = 6 then Flames.Flame[i].PreviousPosition.y = 800
        Flames.Flame[i].Position.x = Flames.Flame[i].PreviousPosition.x+Mod(i*11+TickIndex*7,41)-20
        Flames.Flame[i].Position.y = Flames.Flame[i].PreviousPosition.y+Mod(i*7+TickIndex*3,17)-8
        Flames.Flame[i].SweepStartMs = PreviousMs
        Flames.Flame[i].SweepEndMs = NowMs
        if i = 5 then Flames.Flame[i].SweepStartMs = PreviousMs-15
        if i = 7 then Flames.Flame[i].SweepStartMs = NowMs
        if i = 0 and Mod(TickIndex,12) = 0
            Flames.Flame[i].HitList.Length = -1
            Flames.Flame[i].DamageOrigin.SourceId = 10000+Scenario*100+TickIndex
        endif
    next i
endfunction

function DiagnosticFlameOrbHits(Flame ref as TFlame,Orb ref as TOrb)
    local A as TPosition
    local B as TPosition
    local Slot as integer
    local k as integer
    local StartMs as integer
    local ScaleValue as float
    local Factor as float
    local Radius as float
    A = Orb.ObjectData.Position
    B = A
    StartMs = ProjectileBoxEndMs
    Slot = CollisionBoxPoseFind(DAMAGE_OBJECT_ORB,Orb.FlameTargetId,0)
    if Slot >= 0
        A.x = (ProjectileBoxPose[Slot].MinPos.x+ProjectileBoxPose[Slot].MaxPos.x)*0.5
        A.y = (ProjectileBoxPose[Slot].MinPos.y+ProjectileBoxPose[Slot].MaxPos.y)*0.5
        StartMs = ProjectileBoxStartMs
    endif
    ScaleValue = 0.15+0.85*sqrt(Flame.LifeCycle)/sqrt(FLAME_LIFE_MAX_STAGE)
    Factor = (ScaleValue/0.15)*FLAME_RADIUS_FACTOR
    Radius = Flame.BaseRadius*Factor
    if CollisionTimedCircleEntry(Flame.PreviousPosition,Flame.Position,Flame.SweepStartMs,Flame.SweepEndMs,A,B,StartMs,ProjectileBoxEndMs,Radius+Orb.ObjectData.Radius) >= 0 then exitfunction TRUE
endfunction FALSE

function DiagnosticFlameCollideOrbsReference(FlameList ref as TFlameList,OrbList ref as TOrbList,Now as integer)
	
	local i as integer
	local k as integer
	
	for i = 0 to FlameList.Flame.Length
			for k = 0 to OrbList.Orb.Length
				if OrbList.Orb[k].Enabled = TRUE
                    if DiagnosticFlameCounting = TRUE then FlameOrbPairs = FlameOrbPairs+1
					if FlameDamageReady(FlameList.Flame[i],OrbList.Orb[k].FlameTargetId,Now) = TRUE
                        if DiagnosticFlameCounting = TRUE then FlameOrbSweeps = FlameOrbSweeps+1
					    if DiagnosticFlameOrbHits(FlameList.Flame[i],OrbList.Orb[k])
					    	if FlameCanDamage(FlameList.Flame[i],OrbList.Orb[k].FlameTargetId,Now) = TRUE
					    		DamageApplyDelayedHealth(OrbList.Orb[k].Health,FlameList.Flame[i].Damage,FlameList.Flame[i].DamageOrigin,DAMAGE_OBJECT_ORB,OrbList.Orb[k].FlameTargetId)
					    		ColorSet(OrbList.Orb[k].SpriteData.Color,255,0,0,255)
					    	endif
					    endif
					endif
				endif
			next k
	next i
	
endfunction

function DiagnosticFlameGateRun()
    local RefFlames as TFlameList
    local OptFlames as TFlameList
    local RefOrbs as TOrbList
    local OptOrbs as TOrbList
    local RefHits as TDamageResult[-1]
    local SavedPoses as TProjectileBoxPose[-1]
    local SavedLookup as integer[255]
    local SavedStart as integer
    local SavedEnd as integer
    local SavedCounting as integer
    local Scenario as integer
    local ModeIndex as integer
    local TickIndex as integer
    local PreviousMs as integer
    local NowMs as integer
    local Dt as integer
    local k as integer
    local EqualEvents as integer
    local Context as string

    FlameGateChecks = 0
    FlameGateFailures = 0
    FlameGateSteps = 0
    FlameGateRefHits = 0
    FlameGateOptHits = 0
    FlameGateNoHitSteps = 0
    FlameGateNegativeHP = 0
    FlameGateFirstFailure = ""
    SavedCounting = DiagnosticFlameCounting
    SavedStart = ProjectileBoxStartMs
    SavedEnd = ProjectileBoxEndMs
    for k = 0 to ProjectileBoxPose.Length
        SavedPoses.Insert(ProjectileBoxPose[k])
    next k
    for k = 0 to 255
        SavedLookup[k] = ProjectileBoxLookup[k]
    next k
    DiagnosticFlameCounting = FALSE
    FlameStageTableInit()
    DamageDiagnosticCapture = TRUE
    for ModeIndex = 1 to 2
        for Scenario = 0 to 3
            DiagnosticFlameGateSeed(RefFlames,RefOrbs)
            DiagnosticFlameGateSeed(OptFlames,OptOrbs)
            NowMs = 1000
            for TickIndex = 0 to 47
                PreviousMs = NowMs
                Dt = 16
                if Scenario = 1 then Dt = 33
                if Scenario = 2 then Dt = Mod(TickIndex*37,81)
                if Scenario = 3 then Dt = 100
                NowMs = NowMs+Dt
                Context = "mode "+Str(ModeIndex)+" scenario "+Str(Scenario)+" step "+Str(TickIndex)
                DiagnosticFlameGateSnapshot(RefFlames,RefOrbs,Scenario+4*(ModeIndex-1),TickIndex,PreviousMs,NowMs)
                DamageDiagnosticHits.Length = -1
                DiagnosticFlameCollideOrbsReference(RefFlames,RefOrbs,NowMs)
                RefHits.Length = -1
                for k = 0 to DamageDiagnosticHits.Length
                    RefHits.Insert(DamageDiagnosticHits[k])
                next k
                FlameGateRefHits = FlameGateRefHits+RefHits.Length+1
                if RefHits.Length < 0 then FlameGateNoHitSteps = FlameGateNoHitSteps+1
                DiagnosticFlameGateSnapshot(OptFlames,OptOrbs,Scenario+4*(ModeIndex-1),TickIndex,PreviousMs,NowMs)
                DamageDiagnosticHits.Length = -1
                FlameCollideOrbs(OptFlames,OptOrbs,NowMs)
                FlameGateOptHits = FlameGateOptHits+DamageDiagnosticHits.Length+1
                EqualEvents = TRUE
                if RefHits.Length <> DamageDiagnosticHits.Length
                    EqualEvents = FALSE
                else
                    for k = 0 to RefHits.Length
                        if DiagnosticFlameGateEventEqual(RefHits[k],DamageDiagnosticHits[k]) = FALSE then EqualEvents = FALSE
                    next k
                endif
                DiagnosticFlameGateCheck(EqualEvents,Context+" ordered damage events")
                DiagnosticFlameGateCheck(DiagnosticFlameGateHealthEqual(RefOrbs,OptOrbs),Context+" HP/origin/flash")
                DiagnosticFlameGateCheck(DiagnosticFlameGateHistoryEqual(RefFlames,OptFlames),Context+" cooldown histories")
                for k = 0 to RefOrbs.Orb.Length
                    if RefOrbs.Orb[k].Health.State < 0 then FlameGateNegativeHP = FlameGateNegativeHP+1
                next k
                FlameGateSteps = FlameGateSteps+1
            next TickIndex
        next Scenario
    next ModeIndex
    DiagnosticFlameGateCheck(FlameGateSteps = 384,"step count")
    DiagnosticFlameGateCheck(FlameGateRefHits > 0,"hit coverage")
    DiagnosticFlameGateCheck(FlameGateNoHitSteps > 0,"miss coverage")
    DiagnosticFlameGateCheck(FlameGateNegativeHP > 0,"negative HP coverage")
    DamageDiagnosticCapture = FALSE
    DamageDiagnosticHits.Length = -1
    ProjectileBoxPose.Length = -1
    for k = 0 to SavedPoses.Length
        ProjectileBoxPose.Insert(SavedPoses[k])
    next k
    for k = 0 to 255
        ProjectileBoxLookup[k] = SavedLookup[k]
    next k
    ProjectileBoxStartMs = SavedStart
    ProjectileBoxEndMs = SavedEnd
    FlameOrbPoses.Length = -1
    FlameOrbPoseCount = 0
    DiagnosticFlameCounting = SavedCounting
endfunction

function DiagnosticFlameGateToggle(Game ref as TGame)
    if FlameGateVisible = TRUE
        FlameGateVisible = FALSE
        Game.IsPause = FlameGatePreviousPause
        exitfunction
    endif
    FlameGatePreviousPause = Game.IsPause
    Game.IsPause = TRUE
    FlameGateLiveCount = Game.FlameList.Flame.Length+1
    FlameGateLiveOrder = FlameDenseValid(Game.FlameList)
    FlameGateLiveFallbacks = FlameStageSpriteFallbacks
    DiagnosticFlameGateRun()
    FlameGateVisible = TRUE
endfunction

function DiagnosticFlameGateDraw()
    local S as string
    local Kind as integer
    Kind = 1
    S = "FLAME F5a | deterministic Orb damage | PASS"
    if FlameGateFailures > 0 or FlameGateChecks <> 1156
        Kind = 2
        S = "FLAME F5a | deterministic Orb damage | FAILED"
    endif
    DiagnosticTimerSeriesCell(120,S,12,10,18,Kind,0)
    S = "Checks "+Str(FlameGateChecks-FlameGateFailures)+"/"+Str(FlameGateChecks)+" | expected 1156"
    DiagnosticTimerSeriesCell(121,S,12,43,15,Kind,0)
    S = "Fixed input steps "+Str(FlameGateSteps)+"/384 | REF oracle vs production"
    DiagnosticTimerSeriesCell(122,S,12,75,13,0,0)
    S = "Ordered damage events REF / OPT: "+Str(FlameGateRefHits)+" / "+Str(FlameGateOptHits)
    DiagnosticTimerSeriesCell(0,S,12,106,13,0,0)
    S = "No-hit steps "+Str(FlameGateNoHitSteps)+" | negative HP observations "+Str(FlameGateNegativeHP)
    DiagnosticTimerSeriesCell(1,S,12,132,13,0,0)
    DiagnosticTimerSeriesCell(2,"Every step: ordered events, HP, pending origin, flash, per-flame cooldown history",12,166,12,0,0)
    DiagnosticTimerSeriesCell(3,"16ms / 33ms / irregular incl. zero / 100ms | moving targets, missing poses, recycled IDs",12,192,12,0,0)
    DiagnosticTimerSeriesCell(4,"Same particle order. DENSE tie order and optimized gameplay remain separate checks.",12,218,12,0,0)
    if FlameGateFirstFailure <> ""
        DiagnosticTimerSeriesCell(5,FlameGateFirstFailure,12,250,13,2,0)
    else
        S = "Live DENSE | sprites "+Str(FlameStageSprites.Length+1)+" | fallback "+Str(FlameGateLiveFallbacks)
        Kind = 0
        if FlameProductionSpriteReady = FALSE or FlameStageSprites.Length <> 25 or FlameGateLiveFallbacks <> 0 then Kind = 2
        DiagnosticTimerSeriesCell(5,S,12,243,13,Kind,0)
        S = "Live particles "+Str(FlameGateLiveCount)+" | dense order "
        Kind = 1
        if FlameGateLiveOrder = TRUE
            S = S+"OK"
        else
            S = S+"FAILED"
            Kind = 2
        endif
        DiagnosticTimerSeriesCell(7,S,12,265,13,Kind,0)
    endif
    DiagnosticTimerSeriesCell(6,"L: return | Back: debug menu | Screenshot",12,290,13,1,0)
endfunction

function DiagnosticFlameSample(Game ref as TGame)
    local Active as integer
    Active = FlameCountAll(Game.FlameList)
    if DiagnosticFlameSamples = 0 or Active < DiagnosticFlameActiveMin then DiagnosticFlameActiveMin = Active
    if Active > DiagnosticFlameActiveMax then DiagnosticFlameActiveMax = Active
    DiagnosticFlameActiveSum = DiagnosticFlameActiveSum+Active
    DiagnosticFlameSlotsSum = DiagnosticFlameSlotsSum+Game.FlameList.Flame.Length+1
    if Game.FlameList.Flame.Length+1 > DiagnosticFlameSlotsMax then DiagnosticFlameSlotsMax = Game.FlameList.Flame.Length+1
    DiagnosticFlameSamples = DiagnosticFlameSamples+1
endfunction

function DiagnosticFlameResultVisible()
    if DiagnosticBaseLevel >= 4 and (DiagnosticBaseDone = TRUE or DiagnosticBaseFailed = TRUE) then exitfunction TRUE
endfunction FALSE





function DiagnosticFlameSeriesFixture(Index as integer)
    local Fixture as integer
    Fixture = 4+Index
    if FlameSeriesMulti = TRUE then Fixture = 6+Index
endfunction Fixture



function DiagnosticFlameSeriesConfigure(Game ref as TGame,Now as integer)
    DiagnosticBaseLevel = DiagnosticFlameSeriesFixture(FlameSeriesIndex)
    RenderPerfResetLayers()
    DiagnosticBaseRestart(Game,Now)
endfunction

function DiagnosticFlameSeriesLeave()
    if FlameSeriesState = 0 then exitfunction
    FlameSeriesState = 0
    DiagnosticBaseLeave()
    CollisionPerfEnabled = FlameSeriesPreviousCollision
endfunction

function DiagnosticFlameSeriesToggle(Game ref as TGame,Now as integer,Multi as integer)
    if FlameSeriesState > 0
        DiagnosticFlameSeriesLeave()
        GameInit(Game,Now)
        DiagnosticStressSwitched = TRUE
        exitfunction
    endif
    DiagnosticGameplaySmokeLeave()
    if DiagnosticBaseLevel > 0 then DiagnosticBaseLeave()
    if DiagnosticStressLevel > 0 then DiagnosticStressLeave()
    DiagnosticBasePreviousPerf = FramePerfEnabled
    DiagnosticBasePreviousCloud = RenderCloudHidden
    DiagnosticBasePreviousSky = RenderSkyHidden
    DiagnosticBasePreviousParticles = RenderParticlesHidden
    DiagnosticBasePreviousCull = RenderCloudCullDisabled
    FlameSeriesPreviousCollision = CollisionPerfEnabled
    FlameSeriesMulti = Multi
    FlameSeriesState = 1
    FlameSeriesIndex = 0
    FlameSeriesCompleted = 0
    DiagnosticFlameSeriesConfigure(Game,Now)
endfunction

function DiagnosticFlameSeriesUpdate(Game ref as TGame,Now as integer)
    local k as integer
    local i as integer
    if FlameSeriesState <> 1 then exitfunction
    if DiagnosticBaseFailed = TRUE
        FlameSeriesState = 3
        Game.IsPause = TRUE
        exitfunction
    endif
    if DiagnosticBaseDone = FALSE then exitfunction
    if DetailPerfFrames <= 0 or FramePerfCompleted <= 0 or FramePerfIntervals <= 0 or DiagnosticFlameSamples <= 0
        DiagnosticFlameError = "No complete samples"
        DiagnosticBaseFailed = TRUE
        FlameSeriesState = 3
        exitfunction
    endif
    k = FlameSeriesIndex
    FlameSeriesResults[k].SimAvg = FramePerfSum[1]/FramePerfCompleted
    FlameSeriesResults[k].SimMax = FramePerfPeak[1]
    FlameSeriesResults[k].OrbAvg = DetailPerfSum[48]/DetailPerfFrames
    FlameSeriesResults[k].OrbMax = DetailPerfPeak[48]
    FlameSeriesResults[k].LifeAvg = DetailPerfSum[46]/DetailPerfFrames
    FlameSeriesResults[k].MoveAvg = DetailPerfSum[47]/DetailPerfFrames
    FlameSeriesResults[k].DrawAvg = DetailPerfSum[53]/DetailPerfFrames
    FlameSeriesResults[k].FrameAvg = FramePerfIntervalSum/FramePerfIntervals
    FlameSeriesResults[k].FrameMax = FramePerfIntervalPeak
    FlameSeriesResults[k].Samples = FramePerfIntervals
    FlameSeriesResults[k].ActiveAvg = DiagnosticFlameActiveSum/DiagnosticFlameSamples
    FlameSeriesResults[k].Births = DiagnosticFlameBirths
    FlameSeriesResults[k].Hits = DiagnosticFlameAcceptedHits
    FlameSeriesResults[k].Pairs = FlameOrbPairs
    FlameSeriesResults[k].Rejects = FlameOrbRejects
    FlameSeriesResults[k].Sweeps = FlameOrbSweeps
    FlameSeriesResults[k].Fallbacks = FlameStageSpriteFallbacks
    FlameSeriesResults[k].Sprites = FlameStageSprites.Length+1
    FlameSeriesResults[k].BuildMs = FlameStageSpriteBuildMs
    FlameSeriesResults[k].SlotsAvg = DiagnosticFlameSlotsSum/DiagnosticFlameSamples
    FlameSeriesResults[k].SlotsMax = DiagnosticFlameSlotsMax
    FlameSeriesResults[k].Removes = FlameDenseRemoves
    FlameSeriesResults[k].MiddleRemoves = FlameDenseMiddleRemoves
    FlameSeriesResults[k].CullAvg = DetailPerfSum[52]/DetailPerfFrames
    FlameSeriesResults[k].EmitAvg = DetailPerfSum[45]/DetailPerfFrames
    FlameSeriesResults[k].EmitterCount = DiagnosticFlameEmitterCount
    FlameSeriesResults[k].BirthsMin = DiagnosticFlameEmitterBirths[0]
    FlameSeriesResults[k].BirthsMax = DiagnosticFlameEmitterBirths[0]
    for i = 0 to DiagnosticFlameEmitterCount-1
        if DiagnosticFlameEmitterBirths[i] < FlameSeriesResults[k].BirthsMin then FlameSeriesResults[k].BirthsMin = DiagnosticFlameEmitterBirths[i]
        if DiagnosticFlameEmitterBirths[i] > FlameSeriesResults[k].BirthsMax then FlameSeriesResults[k].BirthsMax = DiagnosticFlameEmitterBirths[i]
    next i
    FlameSeriesCompleted = k+1
    if (FlameSeriesMulti = FALSE and FlameSeriesCompleted = 2) or (FlameSeriesMulti = TRUE and FlameSeriesCompleted = 3)
        FlameSeriesState = 2
        Game.IsPause = TRUE
        exitfunction
    endif
    FlameSeriesIndex = k+1
    DiagnosticFlameSeriesConfigure(Game,Now)
endfunction

function DiagnosticFlameSeriesDraw()
    local k as integer
    local Row as integer
    local Y as float
    local S as string
    local Kind as integer
    S = "FLAME PRODUCTION | "+GetDeviceBaseName()+" | "+Str(FlameSeriesCompleted)+"/2"
    if FlameSeriesMulti = TRUE then S = "FLAME F7 MULTI | "+GetDeviceBaseName()+" | "+Str(FlameSeriesCompleted)+"/3"
    if FlameSeriesState = 2 then S = S+" | DONE"
    if FlameSeriesState = 3 then S = S+" | FAILED V"+Str(DiagnosticFlameSeriesFixture(FlameSeriesIndex))
    DiagnosticTimerSeriesCell(120,S,12,10,18,1,0)
    S = "Timing "+Str(DiagnosticFlameTimingCases-DiagnosticFlameTimingFailures)+"/"+Str(DiagnosticFlameTimingCases)+" | Sweep/LUT/hit tests "+Str(FlameOptimizationCases-FlameOptimizationFailures)+"/"+Str(FlameOptimizationCases)+" | "+Str(FLAME_LIFE_MS)+"ms | F7"
    DiagnosticTimerSeriesCell(121,S,12,36,12,0,0)
    DiagnosticTimerSeriesCell(0,"Fixture",12,60,12,1,0)
    DiagnosticTimerSeriesCell(1,"Sim a/m",105,60,12,1,0)
    DiagnosticTimerSeriesCell(2,"Orb a/m",201,60,12,1,0)
    DiagnosticTimerSeriesCell(3,"Life",300,60,12,1,0)
    DiagnosticTimerSeriesCell(4,"Move",363,60,12,1,0)
    DiagnosticTimerSeriesCell(5,"FDraw",426,60,12,1,0)
    DiagnosticTimerSeriesCell(6,"Frame a/m",489,60,12,1,0)
    DiagnosticTimerSeriesCell(7,"N / active",590,60,12,1,0)
    DiagnosticTimerSeriesCell(8,"Births / hits",710,60,12,1,0)
    for k = 0 to FlameSeriesCompleted-1
        Row = (k+1)*9
        Y = 82+k*24
        Kind = 0
        Kind = 1
        S = "V"+Str(DiagnosticFlameSeriesFixture(k))+" DENSE"
        if FlameSeriesMulti = TRUE then S = Str(FlameSeriesResults[k].EmitterCount)+" emitters"
        DiagnosticTimerSeriesCell(Row,S,12,Y,12,Kind,0)
        S = Str(FlameSeriesResults[k].SimAvg,3)+"/"+Str(FlameSeriesResults[k].SimMax)
        DiagnosticTimerSeriesCell(Row+1,S,105,Y,12,Kind,0)
        S = Str(FlameSeriesResults[k].OrbAvg,3)+"/"+Str(FlameSeriesResults[k].OrbMax)
        DiagnosticTimerSeriesCell(Row+2,S,201,Y,12,Kind,0)
        DiagnosticTimerSeriesCell(Row+3,Str(FlameSeriesResults[k].LifeAvg,3),300,Y,12,Kind,0)
        DiagnosticTimerSeriesCell(Row+4,Str(FlameSeriesResults[k].MoveAvg,3),363,Y,12,Kind,0)
        DiagnosticTimerSeriesCell(Row+5,Str(FlameSeriesResults[k].DrawAvg,3),426,Y,12,Kind,0)
        S = Str(FlameSeriesResults[k].FrameAvg,2)+"/"+Str(FlameSeriesResults[k].FrameMax)
        DiagnosticTimerSeriesCell(Row+6,S,489,Y,12,Kind,0)
        S = Str(FlameSeriesResults[k].Samples)+"/"+Str(FlameSeriesResults[k].ActiveAvg,1)
        DiagnosticTimerSeriesCell(Row+7,S,590,Y,12,Kind,0)
        S = Str(FlameSeriesResults[k].Births)+"/"+Str(FlameSeriesResults[k].Hits)
        DiagnosticTimerSeriesCell(Row+8,S,710,Y,12,Kind,0)
    next k
    if FlameSeriesMulti = TRUE
        DiagnosticTimerSeriesCell(90,"20/s per emitter | 12 Orbs | shared DENSE list | 26 sprites | no drops/origin errors",12,158,12,1,0)
    else
        DiagnosticTimerSeriesCell(90,"Production DENSE | cached Orbs / stage LUT / 26 sprites | fixed 50/s",12,158,12,1,0)
    endif
    for k = 0 to FlameSeriesCompleted-1
        S = "V"+Str(DiagnosticFlameSeriesFixture(k))+" slots avg/max "+Str(FlameSeriesResults[k].SlotsAvg,1)+"/"+Str(FlameSeriesResults[k].SlotsMax)
        S = S+" | emit/cull "+Str(FlameSeriesResults[k].EmitAvg,3)+"/"+Str(FlameSeriesResults[k].CullAvg,3)
        if FlameSeriesMulti = TRUE then S = S+" | births/emitter min/max "+Str(FlameSeriesResults[k].BirthsMin)+"/"+Str(FlameSeriesResults[k].BirthsMax)
        DiagnosticTimerSeriesCell(91+k*2,S,12,183+k*50,12,0,0)
        S = "Pairs/reject/sweep "+Str(FlameSeriesResults[k].Pairs)+"/"+Str(FlameSeriesResults[k].Rejects)+"/"+Str(FlameSeriesResults[k].Sweeps)
        S = S+" | remove/non-head "+Str(FlameSeriesResults[k].Removes)+"/"+Str(FlameSeriesResults[k].MiddleRemoves)
        S = S+" | sprites/fallback "+Str(FlameSeriesResults[k].Sprites)+"/"+Str(FlameSeriesResults[k].Fallbacks)
        DiagnosticTimerSeriesCell(92+k*2,S,12,203+k*50,11,0,0)
    next k
    S = "Screenshot | F or G: exit | Back: debug menu | times in ms"
    if FlameSeriesState = 3 then S = DiagnosticFlameError+" | completed rows retained | F/G: exit"
    DiagnosticTimerSeriesCell(123,S,12,340,13,1,0)
endfunction

function DiagnosticFlameResultDraw()
    local k as integer
    local S as string
    local LabelText as string
    if FlameSeriesState >= 2
        DiagnosticFlameSeriesDraw()
        exitfunction
    endif
    S = "FLAME FIXED TIME V"+Str(DiagnosticBaseLevel)+" | "+GetDeviceBaseName()
    if DiagnosticBaseLevel = 4 then S = S+" | distant targets"
    if DiagnosticBaseLevel = 5 then S = S+" | overlapping targets"
    if DiagnosticBaseFailed = TRUE
        S = S+" | FAILED"
    else
        S = S+" | DONE 60s"
    endif
    DiagnosticTimerSeriesCell(100,S,12,10,18,1,0)
    if DiagnosticBaseFailed = TRUE
        DiagnosticTimerSeriesCell(101,DiagnosticFlameError,12,36,14,2,0)
    else
        DiagnosticTimerSeriesCell(101,"12 stationary orbs | production emission, lifecycle, movement, collisions and draw",12,36,12,0,0)
    endif
    if DetailPerfFrames > 0 and FramePerfCompleted > 0 and FramePerfIntervals > 0 and DiagnosticFlameSamples > 0
        DiagnosticTimerSeriesCell(102,"Phase",12,65,12,1,0)
        DiagnosticTimerSeriesCell(103,"avg/max ms",230,65,12,1,0)
        for k = 45 to 53
            LabelText = "Emission"
            if k = 46 then LabelText = "Lifecycle"
            if k = 47 then LabelText = "Movement"
            if k = 48 then LabelText = "Orb collision"
            if k = 49 then LabelText = "Other body collision"
            if k = 50 then LabelText = "Flak collision"
            if k = 51 then LabelText = "Bomber weapons (all)"
            if k = 52 then LabelText = "World cull"
            if k = 53 then LabelText = "Flame draw"
            DiagnosticTimerSeriesCell((k-45)*2,LabelText,12,88+(k-45)*24,13,0,0)
            S = Str(DetailPerfSum[k]/DetailPerfFrames,3)+"/"+Str(DetailPerfPeak[k])
            DiagnosticTimerSeriesCell((k-45)*2+1,S,230,88+(k-45)*24,13,0,0)
        next k
        S = "Sim "+Str(FramePerfSum[1]/FramePerfCompleted,3)+"/"+Str(FramePerfPeak[1])+" ms"
        DiagnosticTimerSeriesCell(104,S,420,65,13,1,0)
        S = "Draw "+Str(FramePerfSum[3]/FramePerfCompleted,3)+"/"+Str(FramePerfPeak[3])+" ms"
        DiagnosticTimerSeriesCell(105,S,420,90,13,0,0)
        S = "Frame "+Str(FramePerfIntervalSum/FramePerfIntervals,2)+"/"+Str(FramePerfIntervalPeak)+" ms | N "+Str(FramePerfIntervals)
        DiagnosticTimerSeriesCell(106,S,420,115,13,0,0)
        S = "Active min/avg/max "+Str(DiagnosticFlameActiveMin)+"/"+Str(DiagnosticFlameActiveSum/DiagnosticFlameSamples,1)+"/"+Str(DiagnosticFlameActiveMax)
        DiagnosticTimerSeriesCell(107,S,420,150,13,0,0)
        S = "Births "+Str(DiagnosticFlameBirths)+" / ~3000 | dropped "+Str(DiagnosticFlameDropped)
        DiagnosticTimerSeriesCell(108,S,420,175,13,0,0)
        S = "Cooldown probes "+Str(DiagnosticFlameReadyChecks)
        DiagnosticTimerSeriesCell(109,S,420,200,13,0,0)
        S = "Accepted damage "+Str(DiagnosticFlameAcceptedHits)
        DiagnosticTimerSeriesCell(110,S,420,225,13,0,0)
        S = ">34/50ms "+Str(FramePerfSlow34)+"/"+Str(FramePerfSlow50)
        DiagnosticTimerSeriesCell(111,S,420,250,13,0,0)
    endif
    S = "Timing self-tests "+Str(DiagnosticFlameTimingCases-DiagnosticFlameTimingFailures)+"/"+Str(DiagnosticFlameTimingCases)+" | 50/s | "+Str(FLAME_LIFE_MS)+"ms life"
    DiagnosticTimerSeriesCell(113,S,12,310,13,0,0)
    DiagnosticTimerSeriesCell(112,"Screenshot | V: next fixture / off | Back: debug menu",12,330,13,1,0)
endfunction

function DiagnosticBaseUpdate(Game ref as TGame,Now as integer)
    local EmitterIndex as integer
    if DiagnosticBaseReady = FALSE and DiagnosticBaseFailed = FALSE then DiagnosticBasePrepare(Game,Now)
    if DiagnosticBaseFailed = TRUE
        Game.IsPause = TRUE
        exitfunction
    endif
    if DiagnosticBaseDone = TRUE
        Game.IsPause = TRUE
        exitfunction
    endif
    if DiagnosticBaseMeasuring = FALSE
        DiagnosticBaseElapsed = Now-DiagnosticBaseWarmupStart
        if DiagnosticBaseElapsed >= DIAGNOSTIC_BASE_WARMUP_MS
            DiagnosticBaseMeasuring = TRUE
            DiagnosticBaseSampleStart = Now
            DiagnosticBaseCloudChurnNext = Now+1000
            DiagnosticBaseElapsed = 0
            FramePerfEnabled = TRUE
            FramePerfReset()
        endif
    else
        DiagnosticBaseElapsed = Now-DiagnosticBaseSampleStart
        if DiagnosticBaseElapsed >= DIAGNOSTIC_BASE_SAMPLE_MS
            DiagnosticBaseElapsed = DIAGNOSTIC_BASE_SAMPLE_MS
            if DiagnosticBaseLevel = 2
                if DiagnosticBaseCloudValidate(Game) = FALSE
                    DiagnosticBaseFailed = TRUE
                    Game.IsPause = TRUE
                    exitfunction
                endif
            endif
            if DiagnosticBaseLevel >= 4
                if DiagnosticFlameDropped <> 0 or DiagnosticFlameOriginErrors <> 0 or DiagnosticFlameBirths < (DiagnosticFlameExpectedBirths-30)*DiagnosticFlameEmitterCount or DiagnosticFlameBirths > (DiagnosticFlameExpectedBirths+30)*DiagnosticFlameEmitterCount
                    DiagnosticFlameError = "Emitter load/attribution mismatch or dropped births"
                    DiagnosticBaseFailed = TRUE
                    Game.IsPause = TRUE
                    exitfunction
                endif
                for EmitterIndex = 0 to DiagnosticFlameEmitterCount-1
                    if abs(DiagnosticFlameEmitterBirths[EmitterIndex]-DiagnosticFlameExpectedBirths) > 30
                        DiagnosticFlameError = "Individual emitter rate mismatch"
                        DiagnosticBaseFailed = TRUE
                        Game.IsPause = TRUE
                        exitfunction
                    endif
                next EmitterIndex
                if OrbCountAll(Game.OrbList) <> DIAGNOSTIC_FLAME_ORBS or DiagnosticFlameSamples <= 0 or DiagnosticFlameBirths <= 0 or DiagnosticFlameActiveMax <= 0 or FlameOrbPairs <= 0
                    DiagnosticFlameError = "Flame load or sample missing"
                    DiagnosticBaseFailed = TRUE
                    Game.IsPause = TRUE
                    exitfunction
                endif
                if FlameDenseValid(Game.FlameList) = FALSE or FlameDenseRemoves <= 0
                    DiagnosticFlameError = "Dense list order/remove mismatch"
                    DiagnosticBaseFailed = TRUE
                    Game.IsPause = TRUE
                    exitfunction
                endif
                if FlameStageSprites.Length <> 25 or FlameStageSpriteFallbacks <> 0
                    DiagnosticFlameError = "Sprite bank load/fallback mismatch"
                    DiagnosticBaseFailed = TRUE
                    Game.IsPause = TRUE
                    exitfunction
                endif
                if (DiagnosticBaseLevel = 4 and DiagnosticFlameAcceptedHits > 0) or (DiagnosticBaseLevel >= 5 and DiagnosticFlameAcceptedHits <= 0)
                    DiagnosticFlameError = "Expected distant/overlap hit load not met"
                    DiagnosticBaseFailed = TRUE
                    Game.IsPause = TRUE
                    exitfunction
                endif
            endif
            DiagnosticBaseDone = TRUE
            Game.IsPause = TRUE
        endif
    endif
endfunction

function DiagnosticBaseEmit(Game ref as TGame,Now as integer)
    local k as integer
    local Pos as TPosition
    if DiagnosticBaseReady = FALSE or DiagnosticBaseDone = TRUE then exitfunction
    // Three smoke emitters at the existing Flak density and two jet
    // nozzles at a fixed virtual-time cadence. No artificial enemy objects.
    for k = 0 to 2
        Pos.x = Game.Screen.Width*(k+1)/4.0
        Pos.y = 180
        SmokeAdd(DiagnosticBaseSmoke[k],Pos,SMOKE_DENSITY_FLAK,0,Now)
    next k
    if Now >= DiagnosticBaseNextJet
        for k = 0 to 1
            Pos.x = Game.Screen.Width*(k+1)/3.0
            Pos.y = 180+Mod(Floor(Now*0.025),8)*3
            JetfireInsertParticle(Game.JetfireList,Game.ProtoJetfire,Game.World,Pos,Now)
        next k
        // Do not burst-spawn missed particles after a slow frame.
        DiagnosticBaseNextJet = Now+DIAGNOSTIC_BASE_JET_GAP_MS
    endif
endfunction

function DiagnosticNumberBankDraw()
    local LabelText as string
    local StatusText as string
    if DiagnosticNumberBank = FALSE and DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and DiagnosticGameplaySmokeMode = 0 then exitfunction
    if DiagnosticNumberBankText = 0
        DiagnosticNumberBankText = CreateText("")
        SetTextSize(DiagnosticNumberBankText,12)
        SetTextPosition(DiagnosticNumberBankText,8,266)
        SetTextColor(DiagnosticNumberBankText,255,220,100,255)
    endif
    LabelText = "M bank ON | 1/P profiler | 2 geom | 3 tests | 4/5/6 blasts | 7/8 CSV | 9/0/N/C render | B stress | V base | K smoke A/B | F Flame production | G multi | L Flame gate | R Jetfire"
    if DiagnosticStressLevel > 0
        StatusText = "setup"
        if DiagnosticStressReady = TRUE then StatusText = "running"
        if DiagnosticStressDone = TRUE then StatusText = "done"
        if DiagnosticStressFailed = TRUE then StatusText = "setup FAILED"
        LabelText = "STRESS "+Str(DiagnosticStressLevel)+"/3 "+StatusText+" | flak "+Str(DiagnosticStressSpawned)+"/"+Str(DiagnosticStressLevel*2-1)
        LabelText = LabelText+" bombs "+Str(DiagnosticStressBombs)+"/"+Str(DiagnosticStressLevel*5)+" shots "+Str(DiagnosticStressShots)+" | M bank + B: next/off"
    endif
    if DiagnosticBaseLevel > 0
        StatusText = "setup"
        if DiagnosticBaseReady = TRUE then StatusText = "warmup "+Str(Floor(DiagnosticBaseElapsed/1000.0))+"/5s"
        if DiagnosticBaseMeasuring = TRUE then StatusText = Str(Floor(DiagnosticBaseElapsed/1000.0))+"/60s"
        if DiagnosticBaseDone = TRUE then StatusText = "done 60s"
        if DiagnosticBaseFailed = TRUE then StatusText = "setup FAILED"
        LabelText = "BASE "+Str(DiagnosticBaseLevel)+"/5 "+StatusText
        if DiagnosticBaseLevel >= 4 then LabelText = LabelText+" | Flame baseline | V next/off"
        if FlameSeriesState = 1
            LabelText = "FLAME PRODUCTION "+Str(FlameSeriesIndex+1)+"/2 V"+Str(DiagnosticBaseLevel)+" | "+StatusText+" | F abort"
            if FlameSeriesMulti = TRUE then LabelText = "FLAME F7 MULTI "+Str(FlameSeriesIndex+1)+"/3 | "+StatusText+" | G abort"
        endif
        if DiagnosticBaseLevel = 1 then LabelText = LabelText+" | sky"
        if DiagnosticBaseLevel = 2
            LabelText = LabelText+" | 30 clouds | B cached bounds | K next | T series"
            if CloudReferenceBounds = TRUE then LabelText = "BASE 2/3 "+StatusText+" | A reference bounds | K next | T series"
            if CloudIndividualExperiment = TRUE then LabelText = "BASE 2/3 "+StatusText+" | C individual | K next | H "+Str(DiagnosticBaseCloudChurn)+" | T series"
            if CloudDenseExperiment = TRUE then LabelText = "BASE 2/3 "+StatusText+" | "+DiagnosticCloudModeName(CloudBenchmarkMode)+" dense | K next | H "+Str(DiagnosticBaseCloudChurn)+" | T series"
        endif
        if DiagnosticBaseLevel = 3
            LabelText = LabelText+" | smoke original"
            if SmokeExperimentMode = 1 then LabelText = "BASE 3/3 "+StatusText+" | cloud exact"
            if SmokeExperimentMode = 2 then LabelText = "BASE 3/3 "+StatusText+" | pool "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
            if SmokeExperimentMode = 3 then LabelText = "BASE 3/3 "+StatusText+" | pool idle "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
            if SmokeExperimentMode = 4
                LabelText = "BASE 3/3 "+StatusText+" | lookup only "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 5
                LabelText = "BASE 3/3 "+StatusText+" | flat lookup "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 6
                LabelText = "BASE 3/3 "+StatusText+" | cached lookup "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 7
                LabelText = "BASE 3/3 "+StatusText+" | cached pool "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 8
                LabelText = "BASE 3/3 "+StatusText+" | step pool "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 9
                LabelText = "BASE 3/3 "+StatusText+" | lean step "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 10 then LabelText = "BASE 3/3 "+StatusText+" | lean exact "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
            if SmokeExperimentMode = 11
                LabelText = "BASE 3/3 "+StatusText+" | direct step "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 12
                LabelText = "BASE 3/3 "+StatusText+" | shared step "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 13
                LabelText = "BASE 3/3 "+StatusText+" | lean update "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 14
                LabelText = "BASE 3/3 "+StatusText+" | reciprocal update "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 15
                LabelText = "BASE 3/3 "+StatusText+" | flat motion "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentMode = 16
                LabelText = "BASE 3/3 "+StatusText+" | dense remove "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms"
                if DiagnosticBaseDone = TRUE then LabelText = LabelText+" ID "+Str(SmokeExperimentLookupID)
            endif
            if SmokeExperimentFailed = TRUE then LabelText = "BASE 3/3 "+StatusText+" | POOL/ASSET FAILED"
            LabelText = LabelText+" | K next | N draw | V off"
        else
            LabelText = LabelText+" | 9/0/N/C A/B restart | V next/off"
        endif
    endif
    if DiagnosticGameplaySmokeMode > 0
        LabelText = "GAME smoke original"
        if DiagnosticGameplaySmokeMode = 2
            LabelText = "GAME smoke Q "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms ID "+Str(SmokeExperimentLookupID)
            if SmokeExperimentFailed = TRUE then LabelText = "GAME smoke Q POOL FAILED (original fallback)"
        endif
        LabelText = LabelText+" | "+Str(FramePerfIntervalSum/1000.0,1)+"s | M bank + K next/off"
    endif
    if DiagnosticBaseLevel = 0 and DiagnosticStressLevel = 0 and DiagnosticGameplaySmokeMode = 0
        if SmokeExperimentMode = 16
            LabelText = "GAME standard Q "+Str(SmokeExperimentPoolCount)+" build "+Str(SmokeExperimentBuildMs)+"ms ID "+Str(SmokeExperimentLookupID)+" | K A/B | B stress | V base | T timer series"
        else
            if SmokeExperimentFailed = TRUE then LabelText = "GAME standard Q POOL FAILED (original fallback) | K A/B"
        endif
    endif
    if TimerSeriesState = 1 then LabelText = "TIMER SERIES "+Str(TimerSeriesIndex+1)+"/12 "+DiagnosticTimerSeriesStageName(TimerSeriesIndex)+" | "+StatusText+" | T abort"
    if LabelText <> DiagnosticStressHudString
        SetTextString(DiagnosticNumberBankText,LabelText)
        DiagnosticStressHudString = LabelText
    endif
    DrawText(DiagnosticNumberBankText)
endfunction


// Diagnostic render switches are draw-only; simulation and RNG are untouched.
global RenderCloudHidden as integer
global RenderSkyHidden as integer
global RenderParticlesHidden as integer
global RenderCloudCullDisabled as integer
global RenderViewWidth as float
global RenderViewHeight as float
global RenderCloudActive as integer
global RenderCloudDrawn as integer
global RenderCloudSkipped as integer
global SimPerfStamp as integer
global SimPerfFrames as integer
global SimPerfPhase as integer[9]
global SimPerfSum as float[9]
global SimPerfPeak as integer[9]
global SimPerfWorst as integer[9]
global SimPerfWorstTotal as integer
global SimPerfHudLastMs as integer
global SimPerfHudFrames as integer
global SimPerfHudA as integer
global SimPerfHudB as integer
global SimPerfHudC as integer
global SimPerfHudD as integer

function RenderPerfResetLayers()
    RenderCloudHidden = FALSE
    RenderSkyHidden = FALSE
    RenderParticlesHidden = FALSE
    RenderCloudCullDisabled = FALSE
    RenderCloudActive = 0
    RenderCloudDrawn = 0
    RenderCloudSkipped = 0
endfunction

function RenderPerfToggle(Kind as integer)
    if Kind = 0 then RenderCloudHidden = 1-RenderCloudHidden
    if Kind = 1 then RenderSkyHidden = 1-RenderSkyHidden
    if Kind = 2 then RenderParticlesHidden = 1-RenderParticlesHidden
    if Kind = 3 then RenderCloudCullDisabled = 1-RenderCloudCullDisabled
    // New A/B configuration gets a clean sample window.
    FramePerfReset()
    CollisionPerfEnabled = FALSE
endfunction

function SimPerfReset()
    local i as integer
    SimPerfFrames = 0
    SimPerfWorstTotal = 0
    SimPerfHudFrames = 0
    for i = 0 to 9
        SimPerfPhase[i] = 0
        SimPerfSum[i] = 0
        SimPerfPeak[i] = 0
        SimPerfWorst[i] = 0
    next i
endfunction

function SimPerfBegin()
    SimPerfStamp = GetMilliseconds()
endfunction

function SimPerfMark(Phase as integer)
    local T as integer
    T = GetMilliseconds()
    SimPerfPhase[Phase] = T-SimPerfStamp
    if SimPerfPhase[Phase] < 0 then SimPerfPhase[Phase] = 0
    SimPerfStamp = T
endfunction

function SimPerfFinish()
    local i as integer
    local Total as integer
    SimPerfMark(9)
    SimPerfFrames = SimPerfFrames+1
    for i = 0 to 9
        Total = Total+SimPerfPhase[i]
        SimPerfSum[i] = SimPerfSum[i]+SimPerfPhase[i]
        if SimPerfPhase[i] > SimPerfPeak[i] then SimPerfPeak[i] = SimPerfPhase[i]
    next i
    if Total > SimPerfWorstTotal
        SimPerfWorstTotal = Total
        for i = 0 to 9
            SimPerfWorst[i] = SimPerfPhase[i]
        next i
    endif
endfunction

function SimPerfLabel(Phase as integer)
    local S as string
    S = Str(SimPerfSum[Phase]/SimPerfFrames,2)+"/"+Str(SimPerfPeak[Phase])+"/"+Str(SimPerfWorst[Phase])
endfunction S

function SimPerfDraw(Now as integer)
    local S as string
    if FramePerfEnabled = FALSE or SimPerfFrames <= 0 then exitfunction
    if SimPerfHudA = 0
        SimPerfHudA = CreateText("")
        SimPerfHudB = CreateText("")
        SimPerfHudC = CreateText("")
        SimPerfHudD = CreateText("")
        SetTextSize(SimPerfHudA,12)
        SetTextSize(SimPerfHudB,12)
        SetTextSize(SimPerfHudC,12)
        SetTextSize(SimPerfHudD,12)
        SetTextPosition(SimPerfHudA,8,284)
        SetTextPosition(SimPerfHudB,8,302)
        SetTextPosition(SimPerfHudC,8,320)
        SetTextPosition(SimPerfHudD,8,338)
    endif
    if SimPerfHudFrames = 0 or Now-SimPerfHudLastMs >= 250
        S = "Sim ms avg/max/worst ("+Str(SimPerfFrames)+") worst total "+Str(SimPerfWorstTotal)
        S = S+" | prep "+SimPerfLabel(0)+" cloud "+SimPerfLabel(1)+" move "+SimPerfLabel(2)
        SetTextString(SimPerfHudA,S)
        S = "world "+SimPerfLabel(3)+" platform/AI "+SimPerfLabel(4)+" mech "+SimPerfLabel(5)+" shot move "+SimPerfLabel(6)
        SetTextString(SimPerfHudB,S)
        S = "weapon hits "+SimPerfLabel(7)+" explosions "+SimPerfLabel(8)+" effects "+SimPerfLabel(9)
        SetTextString(SimPerfHudC,S)
        S = "Render M bank: 9 cloud "+Str(1-RenderCloudHidden)+" 0 sky "+Str(1-RenderSkyHidden)+" N smoke/jet "+Str(1-RenderParticlesHidden)+" C cull "+Str(1-RenderCloudCullDisabled)
        S = S+" | clouds active/draw/skip "+Str(RenderCloudActive)+"/"+Str(RenderCloudDrawn)+"/"+Str(RenderCloudSkipped)
        if CloudProductionIndividual = TRUE then S = S+" | own "+Str(CloudProductionSpriteCount)+" reuse "+Str(CloudProductionReuses)+" replace "+Str(CloudProductionReplacements)+" fail "+Str(CloudProductionFailures)
        SetTextString(SimPerfHudD,S)
        SimPerfHudLastMs = Now
        SimPerfHudFrames = SimPerfFrames
    endif
    DrawText(SimPerfHudA)
    DrawText(SimPerfHudB)
    DrawText(SimPerfHudC)
    DrawText(SimPerfHudD)
endfunction


// Additional timings are accumulated per frame, even when a candidate
// pass repeats. Some categories are nested (new/insert within hits/world,
// flak within blast process); do not add them into a total.
global DetailPerfStamp as integer[53]
global DetailPerfPhase as integer[53]
global DetailPerfSum as float[53]
global DetailPerfPeak as integer[53]
global DetailPerfWorst as integer[53]
global DetailPerfBirths as integer
global DetailPerfBirthTotal as integer
global DetailPerfBirthFrames as integer
global DetailPerfBirthPeak as integer
global DetailPerfWorstBirths as integer
global DetailPerfFrames as integer
global DetailPerfHudFrames as integer
global DetailPerfLastMs as integer
global DetailPerfText as integer[10]
global DetailPerfTowerActive as integer
global DetailPerfPlateActive as integer
// Geometry calls and successful geometry results, not damage events.
// Per-type peak snapshots correspond to the most expensive measured type
// in one frame; worst snapshots use the slowest complete loop interval.
global DetailPerfBlastChecks as integer[2]
global DetailPerfBlastHits as integer[2]
global DetailPerfBlastPeakChecks as integer[2]
global DetailPerfBlastPeakHits as integer[2]
global DetailPerfBlastWorstChecks as integer[2]
global DetailPerfBlastWorstHits as integer[2]
// Per-frame successful Flak BulletAdd, active enemy bullets, Flak subset,
// other active bullets (at movement), full event scans, replay attempts.
global DetailPerfShotCounts as integer[5]
global DetailPerfShotPeak as integer[5]
global DetailPerfShotWorst as integer[5]

function DetailPerfReset()
    local i as integer
    DetailPerfFrames = 0
    DiagnosticFlameBirths = 0
    DiagnosticFlameDropped = 0
    DiagnosticFlameOriginErrors = 0
    for i = 0 to 7
        DiagnosticFlameEmitterBirths[i] = 0
    next i
    DiagnosticFlameActiveSum = 0
    DiagnosticFlameSlotsSum = 0
    DiagnosticFlameSlotsMax = 0
    FlameDenseRemoves = 0
    FlameDenseMiddleRemoves = 0
    DiagnosticFlameActiveMin = 0
    DiagnosticFlameActiveMax = 0
    DiagnosticFlameSamples = 0
    DiagnosticFlameReadyChecks = 0
    DiagnosticFlameAcceptedHits = 0
    FlameOrbPairs = 0
    FlameOrbRejects = 0
    FlameOrbSweeps = 0
    FlameStageSpriteFallbacks = 0
    DiagnosticBaseCloudRecycles = 0
    DiagnosticBaseCloudDrops = 0
    DiagnosticBaseCloudAdds = 0
    DiagnosticBaseCloudMin = 0
    DiagnosticBaseCloudMax = 0
    DiagnosticBaseCloudSum = 0
    DiagnosticBaseCloudDrawSum = 0
    DiagnosticBaseCloudSkipSum = 0
    DetailPerfBirths = 0
    DetailPerfBirthTotal = 0
    DetailPerfBirthFrames = 0
    DetailPerfBirthPeak = 0
    DetailPerfWorstBirths = 0
    DetailPerfHudFrames = 0
    DetailPerfTowerActive = 0
    DetailPerfPlateActive = 0
    for i = 0 to 5
        DetailPerfShotCounts[i] = 0
        DetailPerfShotPeak[i] = 0
        DetailPerfShotWorst[i] = 0
    next i
    for i = 0 to 2
        DetailPerfBlastChecks[i] = 0
        DetailPerfBlastHits[i] = 0
        DetailPerfBlastPeakChecks[i] = 0
        DetailPerfBlastPeakHits[i] = 0
        DetailPerfBlastWorstChecks[i] = 0
        DetailPerfBlastWorstHits[i] = 0
    next i
    for i = 0 to 53
        DetailPerfPhase[i] = 0
        DetailPerfSum[i] = 0
        DetailPerfPeak[i] = 0
        DetailPerfWorst[i] = 0
    next i
endfunction

function DetailPerfBegin()
    local i as integer
    DetailPerfBirths = 0
    for i = 0 to 5
        DetailPerfShotCounts[i] = 0
    next i
    for i = 0 to 2
        DetailPerfBlastChecks[i] = 0
        DetailPerfBlastHits[i] = 0
    next i
    for i = 0 to 53
        DetailPerfPhase[i] = 0
    next i
endfunction

function DetailPerfStart(Phase as integer)
    DetailPerfStamp[Phase] = GetMilliseconds()
endfunction

function DetailPerfEnd(Phase as integer)
    local Elapsed as integer
    Elapsed = GetMilliseconds()-DetailPerfStamp[Phase]
    if Elapsed >= 0 then DetailPerfPhase[Phase] = DetailPerfPhase[Phase]+Elapsed
endfunction

function DetailPerfSaveWorst()
    local i as integer
    DetailPerfWorstBirths = DetailPerfBirths
    for i = 0 to 5
        DetailPerfShotWorst[i] = DetailPerfShotCounts[i]
    next i
    for i = 0 to 2
        DetailPerfBlastWorstChecks[i] = DetailPerfBlastChecks[i]
        DetailPerfBlastWorstHits[i] = DetailPerfBlastHits[i]
    next i
    for i = 0 to 53
        DetailPerfWorst[i] = DetailPerfPhase[i]
    next i
endfunction

function DetailPerfFinish()
    local i as integer
    DetailPerfFrames = DetailPerfFrames+1
    if DiagnosticBaseLevel > 0
        if DetailPerfFrames = 1 or RenderCloudActive < DiagnosticBaseCloudMin then DiagnosticBaseCloudMin = RenderCloudActive
        if RenderCloudActive > DiagnosticBaseCloudMax then DiagnosticBaseCloudMax = RenderCloudActive
        DiagnosticBaseCloudSum = DiagnosticBaseCloudSum+RenderCloudActive
        DiagnosticBaseCloudDrawSum = DiagnosticBaseCloudDrawSum+RenderCloudDrawn
        DiagnosticBaseCloudSkipSum = DiagnosticBaseCloudSkipSum+RenderCloudSkipped
    endif
    DetailPerfBirthTotal = DetailPerfBirthTotal+DetailPerfBirths
    if DetailPerfBirths > 0 then DetailPerfBirthFrames = DetailPerfBirthFrames+1
    if DetailPerfBirths > DetailPerfBirthPeak then DetailPerfBirthPeak = DetailPerfBirths
    for i = 0 to 5
        if DetailPerfShotCounts[i] > DetailPerfShotPeak[i] then DetailPerfShotPeak[i] = DetailPerfShotCounts[i]
    next i
    // Save the counts before the timing peaks are updated below.
    for i = 0 to 2
        if DetailPerfPhase[26+i] > DetailPerfPeak[26+i] or (DetailPerfPhase[26+i] = DetailPerfPeak[26+i] and DetailPerfBlastChecks[i] > DetailPerfBlastPeakChecks[i])
            DetailPerfBlastPeakChecks[i] = DetailPerfBlastChecks[i]
            DetailPerfBlastPeakHits[i] = DetailPerfBlastHits[i]
        endif
    next i
    for i = 0 to 53
        DetailPerfSum[i] = DetailPerfSum[i]+DetailPerfPhase[i]
        if DetailPerfPhase[i] > DetailPerfPeak[i] then DetailPerfPeak[i] = DetailPerfPhase[i]
    next i
endfunction

function DetailPerfLabel(Phase as integer)
    local S as string
    S = Str(DetailPerfSum[Phase]/DetailPerfFrames,2)+"/"+Str(DetailPerfPeak[Phase])+"/"+Str(DetailPerfWorst[Phase])
endfunction S

function DetailPerfBlastPairLabel(Kind as integer)
    local S as string
    S = Str(DetailPerfBlastPeakChecks[Kind])+"/"+Str(DetailPerfBlastPeakHits[Kind])
    S = S+" | "+Str(DetailPerfBlastWorstChecks[Kind])+"/"+Str(DetailPerfBlastWorstHits[Kind])
endfunction S

function DetailPerfShotLabel(Kind as integer)
    local S as string
    S = Str(DetailPerfShotPeak[Kind])+"/"+Str(DetailPerfShotWorst[Kind])
endfunction S

function DetailPerfDraw(Now as integer)
    local i as integer
    local S as string
    if FramePerfEnabled = FALSE or DetailPerfFrames <= 0 then exitfunction
    if DetailPerfText[0] = 0
        for i = 0 to 10
            DetailPerfText[i] = CreateText("")
            SetTextSize(DetailPerfText[i],11)
            SetTextPosition(DetailPerfText[i],8,350+i*12)
            // Above the existing profiler, to keep the six bottom lines
            // and the FPS text in their previous positions.
            if i = 6 or i = 7 then SetTextPosition(DetailPerfText[i],8,84+(i-6)*14)
            if i >= 8 then SetTextPosition(DetailPerfText[i],8,42+(i-8)*14)
            SetTextColor(DetailPerfText[i],255,255,255,255)
        next i
    endif
    if DetailPerfHudFrames = 0 or Now-DetailPerfLastMs >= 250
        S = "World avg/max/worst frame: tower/platform "+DetailPerfLabel(0)+" pickups/orb "+DetailPerfLabel(1)
        SetTextString(DetailPerfText[0],S)
        S = "formation/air "+DetailPerfLabel(2)+" mines/orb "+DetailPerfLabel(3)+" energy "+DetailPerfLabel(4)
        SetTextString(DetailPerfText[1],S)
        S = "Grenade move "+DetailPerfLabel(5)+" scan "+DetailPerfLabel(6)+" replay "+DetailPerfLabel(7)+" draw "+DetailPerfLabel(12)
        SetTextString(DetailPerfText[2],S)
        S = "Blast new "+DetailPerfLabel(8)+" process "+DetailPerfLabel(9)+" flak "+DetailPerfLabel(10)+" draw "+DetailPerfLabel(11)
        S = S+" | born total/worst "+Str(DetailPerfBirthTotal)+"/"+Str(DetailPerfWorstBirths)
        SetTextString(DetailPerfText[3],S)
        S = "Spawn T/P "+Str(DetailPerfTowerActive)+"/"+Str(DetailPerfPlateActive)+" | tower "+DetailPerfLabel(13)+" move "+DetailPerfLabel(14)+" plate "+DetailPerfLabel(15)
        S = S+" chest "+DetailPerfLabel(16)+" flak "+DetailPerfLabel(17)+" pod "+DetailPerfLabel(18)+" walker "+DetailPerfLabel(19)
        SetTextString(DetailPerfText[4],S)
        S = "Platform run: move "+DetailPerfLabel(20)+" flak "+DetailPerfLabel(21)+" walker "+DetailPerfLabel(22)
        S = S+" chest/check "+DetailPerfLabel(23)+" pod/mech "+DetailPerfLabel(24)+" draw "+DetailPerfLabel(25)
        SetTextString(DetailPerfText[5],S)
        S = "Blast flak avg/max/worst: area "+DetailPerfLabel(26)+" clip "+DetailPerfLabel(27)+" wave "+DetailPerfLabel(28)
        SetTextString(DetailPerfText[6],S)
        S = "Pairs/hits (type peak | loop worst): A "+DetailPerfBlastPairLabel(0)+" ; C "+DetailPerfBlastPairLabel(1)+" ; W "+DetailPerfBlastPairLabel(2)
        SetTextString(DetailPerfText[7],S)
        S = "Bullet: flak new "+DetailPerfLabel(29)+" move "+DetailPerfLabel(30)+" fuse "+DetailPerfLabel(35)
        S = S+" | enemy scan "+DetailPerfLabel(31)+" replay "+DetailPerfLabel(33)
        SetTextString(DetailPerfText[8],S)
        S = "Events: scan "+DetailPerfLabel(36)+" replay "+DetailPerfLabel(37)+" cache pick "+DetailPerfLabel(38)
        S = S+" | player scan "+DetailPerfLabel(32)+" replay "+DetailPerfLabel(34)
        SetTextString(DetailPerfText[9],S)
        S = "Counts max/worst: flak new "+DetailPerfShotLabel(0)+" enemy "+DetailPerfShotLabel(1)+" flak "+DetailPerfShotLabel(2)
        S = S+" other "+DetailPerfShotLabel(3)+" scans "+DetailPerfShotLabel(4)+" replays "+DetailPerfShotLabel(5)
        SetTextString(DetailPerfText[10],S)
        // BASE has no combat. Reuse its three unused top rows instead of
        // growing the debug HUD; B stress and normal labels are unchanged.
        if DiagnosticBaseLevel > 0
            S = "Draw avg/max/worst: clouds "+DetailPerfLabel(39)+" smoke "+DetailPerfLabel(40)+" jet "+DetailPerfLabel(41)
            SetTextString(DetailPerfText[8],S)
            S = "Effects avg/max/worst: smoke update "+DetailPerfLabel(42)+" jet life "+DetailPerfLabel(43)+" emit "+DetailPerfLabel(44)
            SetTextString(DetailPerfText[9],S)
            S = "Clouds active min/avg/max "+Str(DiagnosticBaseCloudMin)+"/"+Str(DiagnosticBaseCloudSum/DetailPerfFrames,1)+"/"+Str(DiagnosticBaseCloudMax)
            S = S+" draw/skip avg "+Str(DiagnosticBaseCloudDrawSum/DetailPerfFrames,1)+"/"+Str(DiagnosticBaseCloudSkipSum/DetailPerfFrames,1)+" recycle "+Str(DiagnosticBaseCloudRecycles)
            if DiagnosticBaseLevel = 2 then S = S+" | own sprites "+Str(CloudIndividualIDs.Length+1)
            if DiagnosticBaseCloudChurn = TRUE then S = S+" | drop/add "+Str(DiagnosticBaseCloudDrops)+"/"+Str(DiagnosticBaseCloudAdds)
            SetTextString(DetailPerfText[10],S)
        endif
        if DiagnosticGameplaySmokeMode > 0
            S = "GAME smoke avg/max/worst: draw "+DetailPerfLabel(40)+" update "+DetailPerfLabel(42)
            SetTextString(DetailPerfText[8],S)
            S = "Smoke emit "+DetailPerfLabel(44)+" | born "+Str(DiagnosticGameplaySmokeBirths)+" slots "+Str(SmokeParticles.Length+1)
            SetTextString(DetailPerfText[9],S)
        endif
        DetailPerfLastMs = Now
        DetailPerfHudFrames = DetailPerfFrames
    endif
    for i = 0 to 10
        DrawText(DetailPerfText[i])
    next i
endfunction
