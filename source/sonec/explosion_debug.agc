// B03a/b: F10 toggles diagnostic geometry; F11 area, F12 platform bomb.
global ExplosionDebugVisible as integer
global ExplosionDebugLineSprite as integer
global ExplosionDebugText as integer

function ExplosionDebugInput(Game ref as TGame,Now as integer)
    local P as TPosition
    local Origin as TDamageOrigin
    local i as integer
    local Best as integer
    local Distance as float
    local BestDistance as float
    if GAME_DEBUG_ENABLED = 0 then exitfunction
    if GetRawKeyPressed(121) = 1
        ExplosionDebugVisible = 1-ExplosionDebugVisible
    endif
    if ExplosionDebugVisible = FALSE then exitfunction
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
