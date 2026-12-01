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
global JetBenchDroneNext as integer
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
    JetBenchDroneNext = 1000
    JetBenchBomber = EmptyBomber
    JetBenchBomber.Enabled = TRUE
    JetBenchBomber.NextJetMs = 1000
    JetBenchBomber.Position.x = Game.Screen.Width*0.68
    JetBenchBomber.LastJetX = JetBenchBomber.Position.x+GetSpriteWidth(Game.ProtoBomber.Body.Sprite.ID)*0.5-BOMBER_JET_UPPER_X_FROM_RIGHT
    for i = 0 to 7
        JetBenchRocket[i] = EmptyRocket
        JetBenchRocket[i].Active = TRUE
        JetBenchRocket[i].NextJetMs = 1000
    next i
    JetBenchFrame = 0
    JetBenchLastReal = GetMilliseconds()
endfunction

function JetBenchLeave()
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
    SetSpriteVisible(JetBenchProto.AnimJetfire.Sprite.ID,0)
    JetBenchSelfTests()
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
    local SavedDroneNext as integer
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
        if Fuel > 0
            Events = Events+1
            if Fuel <> COSTJETFIRE or SB < 1 or SB > SONEC_JETSTREAM_MAX_PER_EMISSION then Errors = Errors+1
        else
            if SB <> 0 then Errors = Errors+1
        endif
        Before = After
        SavedDroneNext = DroneNextJetMs
        SavedScan = DroneScanActive
        SavedCharge = DroneChargeActive
        DroneNextJetMs = JetBenchDroneNext
        DroneScanActive = FALSE
        DroneChargeActive = FALSE
        JetBenchDrone.Position.x = Game.Screen.Width*0.38+Travel
        JetBenchDrone.Position.y = 118
        Old = DroneNextJetMs
        DroneJetfireDo(JetBenchDrone,JetBenchList,JetBenchProto,JetBenchWorld,NowMs)
        JetBenchDroneNext = DroneNextJetMs
        DroneNextJetMs = SavedDroneNext
        DroneScanActive = SavedScan
        DroneChargeActive = SavedCharge
        After = JetfireCountAll(JetBenchList)
        DB = After-Before
        if JetBenchDroneNext <> Old
            Events = Events+1
            if DB <> 3 then Errors = Errors+1
        else
            if DB <> 0 then Errors = Errors+1
        endif
        Before = After
        JetBenchBomber.Position.x = Game.Screen.Width*0.68-Travel
        JetBenchBomber.Position.y = 145
        Old = JetBenchBomber.NextJetMs
        BomberJetfireDo(JetBenchBomber,Game.ProtoBomber,JetBenchList,JetBenchProto,JetBenchWorld,NowMs)
        After = JetfireCountAll(JetBenchList)
        BB = After-Before
        if JetBenchBomber.NextJetMs <> Old
            Events = Events+1
            if BB < 4 or BB > 32 or Mod(BB,2) <> 0 then Errors = Errors+1
        else
            if BB <> 0 then Errors = Errors+1
        endif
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
        Old = JetBenchRocket[i].NextJetMs
        FlarakRocketResolve(JetBenchRocket[i],Game,JetBenchList,JetBenchProto,JetBenchWorld,NowMs)
        if JetBenchRocket[i].NextJetMs <> Old then RE = RE+1
    next i
    After = JetfireCountAll(JetBenchList)
    RB = After-Before
    if RB <> RE*4 then Errors = Errors+1
    Events = Events+RE
    EmitMs = EmitMs+GetMilliseconds()-StartMs
    StartMs = GetMilliseconds()
    JetfireDrawAll(JetBenchList,JetBenchProto,JetBenchWorld)
    DrawMs = GetMilliseconds()-StartMs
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
        S = "Jetfire J2a | case "+Str(JetBenchCase+1)+"/6 | virtual "+Str(JetBenchFrame*1.0/JetBenchRows[JetBenchCase].Rate,1)+"/65s | INSERT: stop"
        DiagnosticTimerSeriesCell(120,S,12,10,16,1,0)
        DiagnosticTimerSeriesCell(121,"Fixed input frames | 5s warmup + 60s sample | display rate unchanged",12,34,12,0,0)
        S = "Events "+Str(JetBenchRows[JetBenchCase].Events)+" | errors "+Str(JetBenchRows[JetBenchCase].Errors)
        DiagnosticTimerSeriesCell(122,S,12,52,12,0,0)
    else
        DiagnosticTimerSeriesCell(120,"JETFIRE J2a | checks "+Str(JetBenchChecks-JetBenchFailures)+"/"+Str(JetBenchChecks)+" | INSERT / BACK: debug menu",12,8,16,1,0)
        if JetBenchError <> ""
            DiagnosticTimerSeriesCell(121,JetBenchError,12,32,14,2,0)
            exitfunction
        endif
        if JetBenchState = 3
            DiagnosticTimerSeriesCell(121,"Self tests only | fixed 183ms visual lifetime | no timed series",12,32,14,0,0)
            DiagnosticTimerSeriesCell(122,"Constructor, reuse, exact stages, alpha, skipped frames and expiry",12,56,12,0,0)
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
        DiagnosticTimerSeriesCell(122,"CPU emit includes counter scans; draw is submission, not GPU. Frame interval includes swap.",12,276,11,0,0)
    endif
endfunction

function JetBenchCheck(Condition as integer)
    JetBenchChecks = JetBenchChecks+1
    if Condition = FALSE then JetBenchFailures = JetBenchFailures+1
endfunction

function JetBenchSelfTests()
    local List as TJetfireList
    local RefParticle as TJetfire
    local Pos as TPosition
    local World as TWorld
    local Angle as float
    local Scale as float
    local i as integer
    local Slot as integer
    local ExpectedFirst as integer
    local Age as integer
    local ExpectedAlpha as integer
    JetBenchChecks = 0
    JetBenchFailures = 0
    JetfireInit(List)
    World.Position.y = 42
    for i = 0 to 11
        Pos.x = 12.25+i*3
        Pos.y = 100.5-i*2
        Angle = 0
        Scale = 1
        if Mod(i,3) = 1
            Angle = -90
            Scale = 0.6
        endif
        if Mod(i,3) = 2
            Angle = 37
            Scale = 0.37
        endif
        Slot = i
        if i >= 8
            Slot = (i-8)*2
            JetfireDelete(List,Slot)
        endif
        JetfireNew(RefParticle,JetBenchProto,World,Pos,1000+i)
        RefParticle.SpriteData.Angle = Angle
        RefParticle.SpriteData.Scale = Scale
        JetfireInsertParticleProfile(List,JetBenchProto,World,Pos,1000+i,Angle,Scale)
        JetBenchCheck(List.Jetfire[Slot].Enabled = TRUE)
        JetBenchCheck(List.Jetfire[Slot].ObjectData.Position.x = RefParticle.ObjectData.Position.x and List.Jetfire[Slot].ObjectData.Position.y = RefParticle.ObjectData.Position.y)
        JetBenchCheck(List.Jetfire[Slot].SpriteData.Position.x = RefParticle.SpriteData.Position.x and List.Jetfire[Slot].SpriteData.Position.y = RefParticle.SpriteData.Position.y)
        JetBenchCheck(List.Jetfire[Slot].ObjectData.Size.Width = RefParticle.ObjectData.Size.Width and List.Jetfire[Slot].ObjectData.Size.Height = RefParticle.ObjectData.Size.Height)
        JetBenchCheck(List.Jetfire[Slot].SpriteData.Scale = Scale and List.Jetfire[Slot].SpriteData.Angle = Angle)
        JetBenchCheck(List.Jetfire[Slot].SpriteData.Color.Alpha = 255 and List.Jetfire[Slot].SpriteData.Center = TRUE)
        JetBenchCheck(List.Jetfire[Slot].EffectData.LifeCycle = 0 and List.Jetfire[Slot].EffectData.LifeCycleMax = 10)
        JetBenchCheck(List.Jetfire[Slot].EffectData.LifeCycleTimer.Stamp = 1000+i and List.Jetfire[Slot].EffectData.LifeCycleTimer.Span = 10)
        JetBenchCheck(List.Jetfire[Slot].ObjectData.MoveTimer.Stamp = 1000+i and List.Jetfire[Slot].ObjectData.MoveTimer.Span = 10)
        ExpectedFirst = Slot
        if i >= 8 then ExpectedFirst = Slot+1
        JetBenchCheck(List.FirstFree = ExpectedFirst)
        JetBenchCheck(List.CreateTimer.Stamp = 0)
    next i
    JetBenchCheck(List.Jetfire.Length = 7)
    i = JetfireCountAll(List)
    JetBenchCheck(i = 8)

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
        JetBenchCheck(List.Jetfire[0].Enabled = TRUE and List.Jetfire[0].EffectData.LifeCycle = i and List.Jetfire[0].SpriteData.Color.Alpha = ExpectedAlpha and List.Jetfire[0].EffectData.LifeCycleTimer.Stamp = 1000)
    next i
    JetBenchCheck(JetfireAgeStage(-1) = 0)
    JetBenchCheck(JetfireAgeStage(183) = -1)
    JetBenchCheck(JetfireAgeStage(1000) = -1)
    JetfireLifeCycle(List,1182)
    JetBenchCheck(List.Jetfire[0].Enabled = TRUE and List.Jetfire[0].SpriteData.Color.Alpha = 13)
    JetfireLifeCycle(List,1183)
    JetBenchCheck(List.Jetfire[0].Enabled = FALSE)
    JetfireInit(List)
    JetfireInsertParticle(List,JetBenchProto,World,Pos,1000)
    JetfireLifeCycle(List,1100)
    JetBenchCheck(List.Jetfire[0].EffectData.LifeCycle = 6 and List.Jetfire[0].SpriteData.Color.Alpha = 45)
    JetfireLifeCycle(List,1100)
    JetBenchCheck(List.Jetfire[0].EffectData.LifeCycle = 6 and List.Jetfire[0].SpriteData.Color.Alpha = 45)
    JetfireLifeCycle(List,1166)
    JetBenchCheck(List.Jetfire[0].EffectData.LifeCycle = 10 and List.Jetfire[0].SpriteData.Color.Alpha = 13)
    JetfireLifeCycle(List,1500)
    JetBenchCheck(List.Jetfire[0].Enabled = FALSE)
endfunction
