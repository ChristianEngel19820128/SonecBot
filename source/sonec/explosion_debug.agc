// B03a/b: F10 toggles diagnostic geometry; F11 area, F12 platform bomb.
global ExplosionDebugVisible as integer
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
    if GAME_DEBUG_ENABLED = 0 then exitfunction
    if GetRawKeyPressed(121) = 1
        if GetRawKeyState(16) = 1
            ExplosionDebugRunSelfTests()
            ExplosionDebugTraceEnabled = 1-ExplosionDebugTraceEnabled
            ExplosionDebugVisible = TRUE
        else
            ExplosionDebugVisible = 1-ExplosionDebugVisible
        endif
    endif
    if ExplosionDebugVisible = FALSE then exitfunction
    // Shift+F10 is handled separately from the plain geometry toggle.
    P.x = GetPointerX()
    P.y = GetPointerY()+Game.World.Position.y
    if GetRawKeyPressed(122) = 1
        if GetRawKeyState(16) = 1
            ExplosionAddProfile(Game,5,P,Now,Origin,ExplosionConfig.Wave)
        else
            ExplosionAddProfile(Game,1,P,Now,Origin,ExplosionConfig.Area)
        endif
    endif
    if GetRawKeyPressed(123) = 1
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
    SetTextString(ExplosionDebugText,"B03 F10 geometry | F11 area | Shift+F11 wave | F12 bomb | JSON "+Str(ExplosionConfigLoaded)+" fallback "+Str(ExplosionConfigFallbacks)+" | wave frames "+Str(Game.ProtoExplosion.AnimExplosion[5].Length+1)+" graphic "+Str(ExplosionConfig.Wave.Graphic))
    DrawText(ExplosionDebugText)
    Print("B03 Shift+F10 CSV "+Str(ExplosionDebugTraceEnabled)+" #"+Str(ExplosionDebugTraceSequence)+" | selftest "+ExplosionDebugSummary)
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
    if GAME_DEBUG_ENABLED = 0 or ExplosionDebugTraceEnabled = FALSE or ExplosionDebugTesting = TRUE then exitfunction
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

// Local synthetic geometry and histories; no live HP or explosion insertion.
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
    ExplosionDebugSummary = Str(Passed)+"/18"
endfunction
