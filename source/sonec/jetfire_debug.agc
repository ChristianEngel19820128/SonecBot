// J0/J2: isolated deterministic input, production emitters and lifecycle.
// Fixed virtual 30/60/120 Hz, one step per displayed frame (no VSync change).
type TJetBenchRow
    Rate as integer
    Sources as integer
    Samples as integer
    Events as integer
    SonecBirths as integer
    DroneBirths as integer
    BomberBirths as integer
    RocketBirths as integer
    Fuel as integer
    ActiveSum as integer
    ActiveMax as integer
    SlotsMax as integer
    EmitMs as integer
    EmitMax as integer
    LifeMs as integer
    LifeMax as integer
    DrawMs as integer
    DrawMax as integer
    FrameMs as integer
    FrameMax as integer
    Errors as integer
endtype
global JetBenchState as integer
global JetBenchPause as integer
global JetBenchCase as integer
global JetBenchFrame as integer
global JetBenchLastReal as integer
global JetBenchError as string
global JetBenchChecks as integer
global JetBenchFailures as integer
global JetBenchRows as TJetBenchRow[5]
global JetBenchList as TJetfireList
global JetBenchProto as TProtoJetfire
global JetBenchWorld as TWorld
global JetBenchSonec as TSonec
global JetBenchDrone as TDrone
global JetBenchBomber as TBomber
global JetBenchRocket as TFlarakTestRocket[7]

function JetBenchPrepare(Game ref as TGame)
    local EmptyRow as TJetBenchRow
    local EmptySonec as TSonec
    local EmptyDrone as TDrone
    local EmptyBomber as TBomber
    local EmptyRocket as TFlarakTestRocket
    local i as integer
    JetBenchRows[JetBenchCase] = EmptyRow
    JetBenchRows[JetBenchCase].Rate = 60
    JetBenchRows[JetBenchCase].Sources = 4
    if JetBenchCase = 0 then JetBenchRows[JetBenchCase].Sources = 1
    if JetBenchCase = 2 then JetBenchRows[JetBenchCase].Sources = 8
    if JetBenchCase = 4 then JetBenchRows[JetBenchCase].Rate = 30
    if JetBenchCase = 5 then JetBenchRows[JetBenchCase].Rate = 120
    JetfireInit(JetBenchList)
    JetBenchSonec = EmptySonec
    JetBenchSonec.Energy.State = 100000
    JetBenchDrone = EmptyDrone
    JetBenchDrone.Enabled = TRUE
    JetBenchDrone.Direction = MOVERIGHT
    JetBenchBomber = EmptyBomber
    JetBenchBomber.Enabled = TRUE
    JetBenchBomber.Position.x = Game.Screen.Width*0.68
    for i = 0 to 7
        JetBenchRocket[i] = EmptyRocket
        JetBenchRocket[i].Active = TRUE
    next i
    JetBenchFrame = 0
    JetBenchLastReal = GetMilliseconds()
endfunction

function JetBenchLeave()
    JetfireStageSpriteClear(JetBenchProto)
    if JetBenchProto.AnimJetfire.Sprite.ID > 0 then DeleteSprite(JetBenchProto.AnimJetfire.Sprite.ID)
    JetBenchProto.AnimJetfire.Sprite.ID = 0
    JetBenchList.Jetfire.Length = -1
    JetBenchState = 0
endfunction

function JetBenchToggle(Game ref as TGame)
    local EmptyRow as TJetBenchRow
    local EmptyProto as TProtoJetfire
    local i as integer
    if JetBenchState > 0
        JetBenchLeave()
        Game.IsPause = JetBenchPause
        exitfunction
    endif
    JetBenchPause = Game.IsPause
    Game.IsPause = TRUE
    JetBenchState = 2
    JetBenchError = ""
    for i = 0 to 5
        JetBenchRows[i] = EmptyRow
    next i
    JetBenchCase = 0
    if Game.ProtoJetfire.AnimJetfire.Image.ID <= 0 or Game.ProtoBomber.Body.Sprite.ID <= 0 or TimerLegacyMode = TRUE
        JetBenchError = "Missing assets or integer timer mode inactive"
        exitfunction
    endif
    JetBenchProto = EmptyProto
    JetBenchProto.AnimJetfire.Image.ID = Game.ProtoJetfire.AnimJetfire.Image.ID
    JetBenchProto.AnimJetfire.Sprite.ID = CreateSprite(JetBenchProto.AnimJetfire.Image.ID)
    if JetBenchProto.AnimJetfire.Sprite.ID <= 0
        JetBenchError = "Benchmark sprite creation failed"
        exitfunction
    endif
    SetSpriteVisible(JetBenchProto.AnimJetfire.Sprite.ID,1)
    if JetfireStageSpriteBuild(JetBenchProto) = FALSE
        JetBenchError = "Jetfire stage sprite build failed"
        exitfunction
    endif
    JetBenchSelfTests(Game)
    if JetBenchFailures > 0
        JetBenchError = "Jetfire self-test failed; series stopped"
        exitfunction
    endif
    JetBenchPrepare(Game)
    JetBenchState = 1
endfunction

function JetBenchStep(Game ref as TGame,Row ref as TJetBenchRow)
    local NowMs as integer
    local StartMs as integer
    local RealMs as integer
    local FrameDelta as integer
    local EmitMs as integer
    local LifeMs as integer
    local DrawMs as integer
    local Before as integer
    local After as integer
    local Old as integer
    local Fuel as integer
    local Events as integer
    local SB as integer
    local DB as integer
    local BB as integer
    local RB as integer
    local RE as integer
    local Errors as integer
    local Rockets as integer
    local Due as integer
    local SavedScan as integer
    local SavedCharge as integer
    local i as integer
    local Pos as TPosition
    local Travel as float
    Fuel = 0
    Events = 0
    SB = 0
    DB = 0
    BB = 0
    RB = 0
    RE = 0
    Errors = 0
    NowMs = 1000+Floor(JetBenchFrame*1000.0/Row.Rate)
    RealMs = GetMilliseconds()
    FrameDelta = RealMs-JetBenchLastReal
    JetBenchLastReal = RealMs
    Travel = 120-abs(Mod(NowMs-1000,1200)-600)*0.2
    StartMs = GetMilliseconds()
    if JetBenchCase >= 3
        Before = JetfireCountAll(JetBenchList)
        Pos.x = Game.Screen.Width*0.16+Travel
        Pos.y = 95
        JetBenchSonec.ObjectData.Position.x = Pos.x
        Old = JetBenchSonec.Energy.State
        SonecJetfireAdd(JetBenchSonec,JetBenchList,JetBenchProto,JetBenchWorld,Pos,NowMs)
        Fuel = Old-JetBenchSonec.Energy.State
        After = JetfireCountAll(JetBenchList)
        SB = After-Before
        Due = JetBenchSonec.JetVisualEmitter.Clock.LastCount
        Events = Events+Due
        if Fuel <> Due*COSTJETFIRE or SB < Due or SB > Due*SONEC_JETSTREAM_MAX_PER_EMISSION then Errors = Errors+1
        Before = After
        SavedScan = DroneScanActive
        SavedCharge = DroneChargeActive
        DroneScanActive = FALSE
        DroneChargeActive = FALSE
        JetBenchDrone.Position.x = Game.Screen.Width*0.38+Travel
        JetBenchDrone.Position.y = 118
        DroneJetfireDo(JetBenchDrone,JetBenchList,JetBenchProto,JetBenchWorld,NowMs)
        DroneScanActive = SavedScan
        DroneChargeActive = SavedCharge
        After = JetfireCountAll(JetBenchList)
        DB = After-Before
        Due = JetBenchDrone.JetEmitter.Clock.LastCount
        Events = Events+Due
        if DB <> Due*3 then Errors = Errors+1
        Before = After
        JetBenchBomber.Position.x = Game.Screen.Width*0.68-Travel
        JetBenchBomber.Position.y = 145
        BomberJetfireDo(JetBenchBomber,Game.ProtoBomber,JetBenchList,JetBenchProto,JetBenchWorld,NowMs)
        After = JetfireCountAll(JetBenchList)
        BB = After-Before
        Due = JetBenchBomber.JetEmitter.Clock.LastCount
        Events = Events+Due
        if BB < Due*4 or BB > Due*32 or Mod(BB,2) <> 0 then Errors = Errors+1
    endif
    EmitMs = GetMilliseconds()-StartMs
    StartMs = GetMilliseconds()
    JetfireLifeCycle(JetBenchList,NowMs)
    LifeMs = GetMilliseconds()-StartMs
    // Rockets resolve after the lifecycle, as in normal play.
    StartMs = GetMilliseconds()
    Before = JetfireCountAll(JetBenchList)
    Rockets = Row.Sources
    if JetBenchCase >= 3 then Rockets = 1
    for i = 0 to Rockets-1
        JetBenchRocket[i].PosX = Game.Screen.Width*(i+1)/(Rockets+1.0)
        JetBenchRocket[i].PosY = 175+Travel*0.15
        JetBenchRocket[i].Angle = 30+i*15
        FlarakRocketResolve(JetBenchRocket[i],Game,JetBenchList,JetBenchProto,JetBenchWorld,NowMs)
        RE = RE+JetBenchRocket[i].JetEmitter.Clock.LastCount
    next i
    After = JetfireCountAll(JetBenchList)
    RB = After-Before
    if RB <> RE*4 then Errors = Errors+1
    Events = Events+RE
    EmitMs = EmitMs+GetMilliseconds()-StartMs
    StartMs = GetMilliseconds()
    JetfireDrawAll(JetBenchList,JetBenchProto,JetBenchWorld)
    DrawMs = GetMilliseconds()-StartMs
    if JetBenchProto.StageFallbacks > 0 then Errors = Errors+1
    Row.Errors = Row.Errors+Errors
    if JetBenchFrame >= 5*Row.Rate
        Row.Samples = Row.Samples+1
        Row.Events = Row.Events+Events
        Row.SonecBirths = Row.SonecBirths+SB
        Row.DroneBirths = Row.DroneBirths+DB
        Row.BomberBirths = Row.BomberBirths+BB
        Row.RocketBirths = Row.RocketBirths+RB
        Row.Fuel = Row.Fuel+Fuel
        Row.ActiveSum = Row.ActiveSum+After
        if After > Row.ActiveMax then Row.ActiveMax = After
        if JetBenchList.Jetfire.Length+1 > Row.SlotsMax then Row.SlotsMax = JetBenchList.Jetfire.Length+1
        Row.EmitMs = Row.EmitMs+EmitMs
        if EmitMs > Row.EmitMax then Row.EmitMax = EmitMs
        Row.LifeMs = Row.LifeMs+LifeMs
        if LifeMs > Row.LifeMax then Row.LifeMax = LifeMs
        Row.DrawMs = Row.DrawMs+DrawMs
        if DrawMs > Row.DrawMax then Row.DrawMax = DrawMs
        Row.FrameMs = Row.FrameMs+FrameDelta
        if FrameDelta > Row.FrameMax then Row.FrameMax = FrameDelta
    endif
    // Measured interval is exactly 60 virtual seconds. Verify total workload.
    if JetBenchFrame = 65*Row.Rate-1
        if Row.RocketBirths <> Rockets*60*JETFIRE_ENEMY_RATE*4 then Row.Errors = Row.Errors+1
        if JetBenchCase >= 3
            if Row.Fuel <> 60*JETFIRE_SONEC_RATE*COSTJETFIRE then Row.Errors = Row.Errors+1
            if Row.DroneBirths <> 60*JETFIRE_ENEMY_RATE*3 then Row.Errors = Row.Errors+1
            if Row.Events <> 60*(JETFIRE_SONEC_RATE+3*JETFIRE_ENEMY_RATE) then Row.Errors = Row.Errors+1
        else
            if Row.Events <> Rockets*60*JETFIRE_ENEMY_RATE then Row.Errors = Row.Errors+1
        endif
    endif
    JetBenchFrame = JetBenchFrame+1
endfunction

function JetBenchDraw(Game ref as TGame)
    local i as integer
    local Y as integer
    local Name as string
    local S as string
    local N as float
    if JetBenchState = 1
        if JetBenchFrame >= 65*JetBenchRows[JetBenchCase].Rate
            if JetBenchCase = 5
                JetBenchState = 2
            else
                JetBenchCase = JetBenchCase+1
                JetBenchPrepare(Game)
            endif
        endif
    endif
    if JetBenchState = 1
        JetBenchStep(Game,JetBenchRows[JetBenchCase])
        S = "Jetfire J7.1 | case "+Str(JetBenchCase+1)+"/6 | virtual "+Str(JetBenchFrame*1.0/JetBenchRows[JetBenchCase].Rate,1)+"/65s | INSERT: stop"
        DiagnosticTimerSeriesCell(120,S,12,10,16,1,0)
        DiagnosticTimerSeriesCell(121,"Fixed input frames | 5s warmup + 60s sample | display rate unchanged",12,34,12,0,0)
        S = "Events "+Str(JetBenchRows[JetBenchCase].Events)+" | errors "+Str(JetBenchRows[JetBenchCase].Errors)
        DiagnosticTimerSeriesCell(122,S,12,52,12,0,0)
    else
        DiagnosticTimerSeriesCell(120,"JETFIRE J7.1 | checks "+Str(JetBenchChecks-JetBenchFailures)+"/"+Str(JetBenchChecks)+" | INSERT / BACK: debug menu",12,8,16,1,0)
        if JetBenchError <> ""
            DiagnosticTimerSeriesCell(121,JetBenchError,12,32,14,2,0)
            exitfunction
        endif
        if JetBenchState = 3
            DiagnosticTimerSeriesCell(121,"Self tests only | alpha LUT / shared sprite states / dense list",12,32,14,0,0)
            DiagnosticTimerSeriesCell(122,"Sprites "+Str(JetBenchProto.StageSprites.Length+1)+" | fallback "+Str(JetBenchProto.StageFallbacks)+" | no timed series",12,56,12,0,0)
            exitfunction
        endif
        DiagnosticTimerSeriesCell(121,"Virtual Hz | events / births S/D/B/R | gross fuel | active mean/max/slots | errors",12,30,11,0,0)
        for i = 0 to 5
            N = JetBenchRows[i].Samples
            if N < 1 then N = 1
            Name = Str(JetBenchRows[i].Sources)+" rockets"
            if i >= 3 then Name = "mixed"
            Y = 48+i*37
            S = Name+" "+Str(JetBenchRows[i].Rate)+" | "+Str(JetBenchRows[i].Events)+" / "+Str(JetBenchRows[i].SonecBirths)+"/"+Str(JetBenchRows[i].DroneBirths)+"/"+Str(JetBenchRows[i].BomberBirths)+"/"+Str(JetBenchRows[i].RocketBirths)
            S = S+" | "+Str(JetBenchRows[i].Fuel)+" | "+Str(JetBenchRows[i].ActiveSum/N,1)+"/"+Str(JetBenchRows[i].ActiveMax)+"/"+Str(JetBenchRows[i].SlotsMax)+" | "+Str(JetBenchRows[i].Errors)
            DiagnosticTimerSeriesCell(100+i*2,S,12,Y,12,0,0)
            S = "  n "+Str(JetBenchRows[i].Samples)+" | emit "+Str(JetBenchRows[i].EmitMs/N,3)+"/"+Str(JetBenchRows[i].EmitMax)+" life "+Str(JetBenchRows[i].LifeMs/N,3)+"/"+Str(JetBenchRows[i].LifeMax)+" draw "+Str(JetBenchRows[i].DrawMs/N,3)+"/"+Str(JetBenchRows[i].DrawMax)+" frame "+Str(JetBenchRows[i].FrameMs/N,2)+"/"+Str(JetBenchRows[i].FrameMax)+" ms avg/max"
            DiagnosticTimerSeriesCell(101+i*2,S,12,Y+16,11,0,0)
        next i
        DiagnosticTimerSeriesCell(122,"CPU draw is submission, not GPU. Frame interval includes swap.",12,276,11,0,0)
        DiagnosticTimerSeriesCell(123,"Shared sprites "+Str(JetBenchProto.StageSprites.Length+1)+" | fallback "+Str(JetBenchProto.StageFallbacks),12,294,11,0,0)
    endif
endfunction

function JetBenchCheck(Condition as integer)
    JetBenchChecks = JetBenchChecks+1
    if Condition = FALSE then JetBenchFailures = JetBenchFailures+1
endfunction

function JetBenchSelfTests(Game ref as TGame)
    local List as TJetfireList
    local Data as TSpriteData
    local Pos as TPosition
    local World as TWorld
    local Scale as float
    local i as integer
    local Age as integer
    local ExpectedAlpha as integer
    JetBenchChecks = 0
    JetBenchFailures = 0
    JetfireInit(List)
    World.Position.y = 42
    for i = 0 to 11
        Pos.x = 12.25+i*3
        Pos.y = 100.5-i*2
        Scale = 1
        if Mod(i,3) = 1
            Scale = 0.6
        endif
        if Mod(i,3) = 2
            Scale = 0.37
        endif
        JetfireInsertParticleProfile(List,JetBenchProto,World,Pos,1000+i,Scale)
        JetBenchCheck(List.Jetfire.Length = i)
        JetBenchCheck(List.Jetfire[i].Position.x = Pos.x and List.Jetfire[i].Position.y = Pos.y)
        JetBenchCheck(List.Jetfire[i].Scale = Scale)
        JetBenchCheck(List.Jetfire[i].BirthMs = 1000+i)
        JetBenchCheck(List.Jetfire[i].Stage = 0 and List.Jetfire[i].Alpha = 255)
        JetBenchCheck(JetfireCountAll(List) = i+1)
        JetfireDrawData(List.Jetfire[i],World,Data)
        JetBenchCheck(Data.Position.x = Pos.x and Data.Position.y = Pos.y-42)
        JetBenchCheck(Data.Scale = Scale and Data.Angle = 0)
        JetBenchCheck(Data.Center = TRUE and Data.OffsetOn = FALSE)
        JetBenchCheck(Data.Color.Red = 255 and Data.Color.Green = 255 and Data.Color.Blue = 255 and Data.Color.Alpha = 255 and Data.Color.Value = MakeColor(255,255,255,255))
        World.Position.y = 84
        JetfireDrawData(List.Jetfire[i],World,Data)
        JetBenchCheck(Data.Position.y = Pos.y-84 and List.Jetfire[i].Position.y = Pos.y)
        World.Position.y = 42
    next i
    JetBenchCheck(List.Jetfire.Length = 11)
    JetBenchCheck(JetfireCountAll(List) = 12)

    // J3: expiry can occur in the middle because scheduled births interleave.
    JetfireInit(List)
    JetBenchCheck(JetfireCountAll(List) = 0)
    Pos.x = 10
    JetfireInsertParticle(List,JetBenchProto,World,Pos,1000)
    Pos.x = 20
    JetfireInsertParticle(List,JetBenchProto,World,Pos,900)
    Pos.x = 30
    JetfireInsertParticle(List,JetBenchProto,World,Pos,1100)
    Pos.x = 40
    JetfireInsertParticle(List,JetBenchProto,World,Pos,950)
    Pos.x = 50
    JetfireInsertParticle(List,JetBenchProto,World,Pos,910)
    JetBenchCheck(JetfireCountAll(List) = 5)
    JetfireLifeCycle(List,1100)
    JetBenchCheck(List.Jetfire.Length = 2 and JetfireCountAll(List) = 3)
    JetBenchCheck(List.Jetfire[0].Position.x = 10 and List.Jetfire[1].Position.x = 30 and List.Jetfire[2].Position.x = 40)
    JetBenchCheck(List.Jetfire[0].Stage = 6 and List.Jetfire[0].Alpha = 45 and List.Jetfire[1].Alpha = 255 and List.Jetfire[2].Stage = 9 and List.Jetfire[2].Alpha = 18)
    Pos.x = 60
    JetfireInsertParticle(List,JetBenchProto,World,Pos,1100)
    JetBenchCheck(JetfireCountAll(List) = 4 and List.Jetfire[3].Position.x = 60)
    JetfireLifeCycle(List,1100)
    JetBenchCheck(JetfireCountAll(List) = 4 and List.Jetfire[2].Position.x = 40 and List.Jetfire[3].BirthMs = 1100)
    JetfireLifeCycle(List,1283)
    JetBenchCheck(List.Jetfire.Length = -1 and JetfireCountAll(List) = 0)

    // J2a: compare against nominal 60Hz boundaries and legacy alpha recurrence.
    JetfireInit(List)
    JetfireInsertParticle(List,JetBenchProto,World,Pos,1000)
    ExpectedAlpha = 255
    for i = 0 to 10
        Age = Floor(i*1000.0/60.0)
        JetBenchCheck(JetfireAgeStage(Age) = i)
        if i > 0
            JetBenchCheck(JetfireAgeStage(Age-1) = i-1)
            ExpectedAlpha = Floor(ExpectedAlpha*0.75)
        endif
        JetfireLifeCycle(List,1000+Age)
        JetBenchCheck(List.Jetfire[0].Stage = i and List.Jetfire[0].Alpha = ExpectedAlpha and List.Jetfire[0].BirthMs = 1000)
    next i
    JetBenchCheck(JetfireAgeStage(-1) = 0)
    JetBenchCheck(JetfireAgeStage(183) = -1)
    JetBenchCheck(JetfireAgeStage(1000) = -1)
    JetfireLifeCycle(List,1182)
    JetBenchCheck(List.Jetfire[0].Alpha = 13)
    JetfireLifeCycle(List,1183)
    JetBenchCheck(JetfireCountAll(List) = 0)
    JetfireInit(List)
    JetfireInsertParticle(List,JetBenchProto,World,Pos,1000)
    JetfireLifeCycle(List,1100)
    JetBenchCheck(List.Jetfire[0].Stage = 6 and List.Jetfire[0].Alpha = 45)
    JetfireLifeCycle(List,1100)
    JetBenchCheck(List.Jetfire[0].Stage = 6 and List.Jetfire[0].Alpha = 45)
    JetfireLifeCycle(List,1166)
    JetBenchCheck(List.Jetfire[0].Stage = 10 and List.Jetfire[0].Alpha = 13)
    JetfireLifeCycle(List,1500)
    JetBenchCheck(JetfireCountAll(List) = 0)
    JetBenchClockTests(Game)
    JetBenchSpriteTests(Game)
endfunction

// Check actual pool ownership, scale mapping, exact alpha, and rebuild.
function JetBenchSpriteVisible(SpriteID as integer)
    local Result as integer
    if SpriteID <= 0 then exitfunction FALSE
    if GetSpriteExists(SpriteID) = 0 then exitfunction FALSE
    Result = GetSpriteVisible(SpriteID)
endfunction Result

function JetBenchSpriteAngleZero(SpriteID as integer)
    local Angle as float
    if SpriteID <= 0 then exitfunction FALSE
    if GetSpriteExists(SpriteID) = 0 then exitfunction FALSE
    Angle = GetSpriteAngle(SpriteID)
    local Result as integer
    Result = abs(Angle) < 0.001
endfunction Result

function JetBenchSpriteTests(Game ref as TGame)
    local Profile as integer
    local Stage as integer
    local i as integer
    local SpriteID as integer
    local ExpectedAlpha as integer
    local Scale as float
    local List as TJetfireList
    local Pos as TPosition
    local World as TWorld
    local EmptyProto as TProtoJetfire
    ExpectedAlpha = 255
    for Stage = 0 to 10
        JetBenchCheck(JetfireAlphaTable[Stage] = ExpectedAlpha)
        ExpectedAlpha = Floor(ExpectedAlpha*0.75)
    next Stage
    JetBenchCheck(JetBenchProto.StageSprites.Length = 32)
    JetBenchCheck(Game.ProtoJetfire.StageSprites.Length = 32)
    JetBenchCheck(JetBenchSpriteVisible(JetBenchProto.AnimJetfire.Sprite.ID) = TRUE)
    JetBenchCheck(JetBenchSpriteVisible(Game.ProtoJetfire.AnimJetfire.Sprite.ID) = TRUE)
    for Profile = 0 to 2
        Scale = JetfireProfileScale(Profile)
        JetBenchCheck(JetfireProfileIndex(Scale) = Profile)
        for Stage = 0 to 10
            SpriteID = JetfireStageSpriteID(JetBenchProto,Scale,Stage)
            JetBenchCheck(JetBenchSpriteVisible(SpriteID) = TRUE)
            JetBenchCheck(JetBenchSpriteVisible(JetfireStageSpriteID(Game.ProtoJetfire,Scale,Stage)) = TRUE)
            JetBenchCheck(SpriteID > 0 and SpriteID = JetBenchProto.StageSprites[Profile*11+Stage])
            if SpriteID > 0
                JetBenchCheck(GetSpriteExists(SpriteID) = 1)
            else
                JetBenchCheck(FALSE)
            endif
        next Stage
    next Profile
    JetBenchCheck(JetfireStageSpriteID(JetBenchProto,0.5,0) = 0)
    JetBenchCheck(JetfireStageSpriteID(JetBenchProto,1,-1) = 0)
    JetBenchCheck(JetfireStageSpriteID(JetBenchProto,1,11) = 0)
    JetBenchCheck(JetfireStageSpriteID(EmptyProto,1,0) = 0)
    JetfireStageSpriteClear(JetBenchProto)
    JetBenchCheck(JetBenchProto.StageSprites.Length = -1 and JetBenchProto.StageFallbacks = 0)
    JetBenchCheck(JetfireStageSpriteID(JetBenchProto,1,0) = 0)
    JetBenchCheck(JetfireStageSpriteBuild(JetBenchProto) = TRUE)
    JetBenchCheck(JetBenchProto.StageSprites.Length = 32)
    JetfireInit(List)
    JetfireInsertParticleProfile(List,JetBenchProto,World,Pos,1000,0.5)
    JetfireDrawAll(List,JetBenchProto,World)
    JetBenchCheck(JetBenchProto.StageFallbacks = 1)
    JetBenchCheck(JetBenchSpriteAngleZero(JetBenchProto.AnimJetfire.Sprite.ID) = TRUE)
    JetfireInit(List)
    JetfireInsertParticleProfile(List,JetBenchProto,World,Pos,1000,0.37)
    JetfireDrawAll(List,JetBenchProto,World)
    JetBenchCheck(JetBenchProto.StageFallbacks = 1)
    JetBenchCheck(JetBenchSpriteAngleZero(JetfireStageSpriteID(JetBenchProto,0.37,0)) = TRUE)
    JetBenchProto.StageFallbacks = 0
endfunction

// Fast actual AGK emission checks: all four profiles, inclusive 1s endpoints,
// and duplicate input calls. No timed render series or live gameplay mutation.
function JetBenchClockTests(Game ref as TGame)
    local List as TJetfireList
    local World as TWorld
    local Player as TSonec
    local Drone as TDrone
    local Bomber as TBomber
    local Rocket as TFlarakTestRocket
    local Emitter as TJetfireEmitter
    local MissingProto as TProtoJetfire
    local Pos as TPosition
    local Sample as TPosition
    local Rate as integer
    local CaseIndex as integer
    local i as integer
    local NowMs as integer
    local Before as integer
    local After as integer
    local FuelBefore as integer
    local DuplicateErrors as integer
    local SonecEvents as integer
    local DroneEvents as integer
    local BomberEvents as integer
    local RocketEvents as integer
    local SonecBirths as integer
    local DroneBirths as integer
    local BomberBirths as integer
    local RocketBirths as integer
    local SavedScan as integer
    local SavedCharge as integer
    local Due as integer
    local Birth as integer
    local Fraction as float
    local Total as integer
    SavedScan = DroneScanActive
    SavedCharge = DroneChargeActive
    DroneScanActive = FALSE
    DroneChargeActive = FALSE
    Drone.Enabled = TRUE
    Drone.Direction = MOVERIGHT
    Bomber.Enabled = TRUE
    Rocket.Active = TRUE
    Rocket.Angle = 30
    for CaseIndex = 0 to 5
        Rate = 20
        if CaseIndex = 1 then Rate = 30
        if CaseIndex = 2 then Rate = 60
        if CaseIndex = 3 then Rate = 75
        if CaseIndex = 4 then Rate = 120
        if CaseIndex = 5 then Rate = 144
        JetfireInit(List)
        SonecJetfireStop(Player)
        JetfireEmitterReset(Drone.JetEmitter)
        JetfireEmitterReset(Bomber.JetEmitter)
        JetfireEmitterReset(Rocket.JetEmitter)
        Player.Energy.State = 10000
        SonecEvents = 0
        DroneEvents = 0
        BomberEvents = 0
        RocketEvents = 0
        SonecBirths = 0
        DroneBirths = 0
        BomberBirths = 0
        RocketBirths = 0
        DuplicateErrors = 0
        for i = 0 to Rate
            NowMs = 1000+Floor(i*1000.0/Rate)
            Pos.x = 10+(NowMs-1000)*0.1
            Pos.y = 95
            Player.ObjectData.Position.x = Pos.x+12
            Before = JetfireCountAll(List)
            SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,NowMs)
            After = JetfireCountAll(List)
            SonecBirths = SonecBirths+After-Before
            SonecEvents = SonecEvents+Player.JetVisualEmitter.Clock.LastCount
            FuelBefore = Player.Energy.State
            SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,NowMs)
            Before = JetfireCountAll(List)
            if Player.Energy.State <> FuelBefore or Before <> After then DuplicateErrors = DuplicateErrors+1
            Drone.Position.x = Pos.x
            Drone.Position.y = 118
            DroneJetfireDo(Drone,List,JetBenchProto,World,NowMs)
            After = JetfireCountAll(List)
            DroneBirths = DroneBirths+After-Before
            DroneEvents = DroneEvents+Drone.JetEmitter.Clock.LastCount
            Before = After
            Bomber.Position.x = 1000-(NowMs-1000)*0.1
            Bomber.Position.y = 145
            BomberJetfireDo(Bomber,Game.ProtoBomber,List,JetBenchProto,World,NowMs)
            After = JetfireCountAll(List)
            BomberBirths = BomberBirths+After-Before
            BomberEvents = BomberEvents+Bomber.JetEmitter.Clock.LastCount
            JetfireLifeCycle(List,NowMs)
            Before = JetfireCountAll(List)
            Rocket.PosX = Pos.x
            Rocket.PosY = 175
            FlarakRocketResolve(Rocket,Game,List,JetBenchProto,World,NowMs)
            After = JetfireCountAll(List)
            RocketBirths = RocketBirths+After-Before
            RocketEvents = RocketEvents+Rocket.JetEmitter.Clock.LastCount
        next i
        JetBenchCheck(Player.Energy.State = 10000-61*COSTJETFIRE)
        JetBenchCheck(DuplicateErrors = 0)
        JetBenchCheck(SonecEvents = 61 and SonecBirths = 61)
        JetBenchCheck(DroneEvents = 31 and DroneBirths = 93)
        JetBenchCheck(BomberEvents = 31 and BomberBirths = 124)
        JetBenchCheck(RocketEvents = 31 and RocketBirths = 124)
    next CaseIndex
    DroneScanActive = SavedScan
    DroneChargeActive = SavedCharge

    JetfireInit(List)
    SonecJetfireStop(Player)
    Player.Energy.State = 3
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,4000)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,4000)
    JetBenchCheck(Player.Energy.State = 1 and JetfireCountAll(List) = 1)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,4017)
    JetBenchCheck(Player.Energy.State = 1 and Player.JetFuelClock.Active = FALSE)
    SonecJetfireStop(Player)
    Player.Energy.State = 5
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,5000)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,5100)
    JetBenchCheck(Player.Energy.State = 1 and Player.JetVisualEmitter.Clock.LastCount = 1)

    JetfireInit(List)
    SonecJetfireStop(Player)
    Player.Energy.State = 100
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,6000)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,6300)
    JetBenchCheck(Player.Energy.State = 86 and Player.JetVisualEmitter.Clock.LastCount = 1)
    JetBenchCheck(Player.JetstreamPreviousMs = 6300)
    SonecJetfireStop(Player)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,8000)
    JetBenchCheck(Player.Energy.State = 84 and Player.JetVisualEmitter.Clock.LastCount = 1)
    Pos.x = Pos.x+200
    Player.ObjectData.Position.x = Pos.x+12
    Before = JetfireCountAll(List)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,8034)
    JetBenchCheck(Player.Energy.State = 80 and JetfireCountAll(List)-Before = 1)
    Player.ObjectData.Position.x = Pos.x-12
    Before = JetfireCountAll(List)
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,8050)
    JetBenchCheck(Player.Energy.State = 78 and JetfireCountAll(List)-Before = 1)

    // Interpolate scheduled births and the shortest angular path.
    Pos.x = 0
    Pos.y = 0
    JetfireEmitterReset(Emitter)
    Due = JetfireEmitterStep(Emitter,Pos,1000,60)
    JetBenchCheck(Due = 1)
    JetfireEmitterSave(Emitter,Pos,350,1000)
    Pos.x = 50
    Due = JetfireEmitterStep(Emitter,Pos,1050,60)
    JetBenchCheck(Due = 3)
    Birth = JetfireClockBirth(Emitter.Clock,1050,60,1,Due)
    JetBenchCheck(Birth = 1017)
    Fraction = JetfireEmitterFraction(Emitter,Birth,1050)
    JetfireEmitterPosition(Emitter,Pos,Fraction,Sample)
    JetBenchCheck(abs(Sample.x-17.0) < 0.001)
    JetBenchCheck(abs(JetfireEmitterAngle(Emitter,10,0.5)-360.0) < 0.001)
    JetfireInit(List)
    JetfireInsertScheduled(List,JetBenchProto,World,Sample,1017,1050,1)
    JetBenchCheck(List.Jetfire[0].Stage = 2 and List.Jetfire[0].Alpha = 143)
    JetfireEmitterSave(Emitter,Pos,10,1050)
    Due = JetfireEmitterStep(Emitter,Pos,1050,60)
    JetBenchCheck(Due = 0)
    JetfireEmitterReset(Emitter)
    Due = JetfireEmitterStep(Emitter,Pos,9000,60)
    JetBenchCheck(Due = 1 and Emitter.Clock.Credit = 0)

    // Visual resources do not decide gameplay fuel cost.
    JetfireInit(List)
    SonecJetfireStop(Player)
    Player.Energy.State = 100
    SonecJetfireAdd(Player,List,MissingProto,World,Pos,9000)
    SonecJetfireAdd(Player,List,MissingProto,World,Pos,9100)
    JetBenchCheck(Player.Energy.State = 86 and JetfireCountAll(List) = 0)

    // Extra spatial samples cost no fuel and do not duplicate endpoints.
    JetfireInit(List)
    SonecJetfireStop(Player)
    Player.Energy.State = 100
    Pos.x = 0
    Player.ObjectData.Position.x = 12
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,10000)
    Pos.x = 12
    Player.ObjectData.Position.x = 24
    SonecJetfireAdd(Player,List,JetBenchProto,World,Pos,10017)
    JetBenchCheck(Player.Energy.State = 96 and JetfireCountAll(List) = 4)
    JetBenchCheck(abs(List.Jetfire[1].Position.x-12.0) < 0.001 and abs(List.Jetfire[2].Position.x-4.0) < 0.001 and abs(List.Jetfire[3].Position.x-8.0) < 0.001)

    for CaseIndex = 0 to 1
        Rate = 60
        if CaseIndex = 1 then Rate = 30
        JetfireClockReset(Emitter.Clock)
        Total = JetfireClockStep(Emitter.Clock,1000,Rate)
        for i = 0 to 19
            Due = JetfireClockStep(Emitter.Clock,1000+i*50+13,Rate)
            Total = Total+Due
            Due = JetfireClockStep(Emitter.Clock,1000+(i+1)*50,Rate)
            Total = Total+Due
        next i
        JetBenchCheck(Total = Rate+1 and Emitter.Clock.Credit = 0)
    next CaseIndex
endfunction
