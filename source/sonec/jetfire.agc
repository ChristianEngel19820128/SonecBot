
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ProtoJetfireLoad(ProtoJetfire ref as TProtoJetfire,File ref as TFilePath)
	
	local i as integer
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoJetfire.FromJson(ReadFileString(File))
		
		if ImageLoad(ProtoJetfire.AnimJetfire.Image) = TRUE
			SpriteLoad(ProtoJetfire.AnimJetfire)
		endif
		
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

#constant JETFIRE_SONEC_RATE 60
#constant JETFIRE_ENEMY_RATE 30
#constant JETFIRE_MAX_CATCHUP_MS 100
#constant JETFIRE_MAX_BRIDGE_PX 64.0

function JetfireClockReset(Clock ref as TJetfireClock)
    Clock.Active = FALSE
    Clock.LastMs = 0
    Clock.Credit = 0
    Clock.LastCount = 0
endfunction

// Immediate first event, then accumulate integer milliseconds * events/s.
// A discontinuity drops old visual debt; no accumulation while inactive.
function JetfireClockStep(Clock ref as TJetfireClock,Now as integer,Rate as integer)
    local Delta as integer
    local Units as integer
    Clock.LastCount = 0
    if Rate <= 0 then exitfunction 0
    Delta = Now-Clock.LastMs
    if Clock.Active = FALSE or Delta < 0 or Delta > JETFIRE_MAX_CATCHUP_MS
        Clock.Active = TRUE
        Clock.LastMs = Now
        Clock.Credit = 0
        Clock.LastCount = 1
        exitfunction 1
    endif
    if Delta = 0 then exitfunction 0
    Units = Clock.Credit+Delta*Rate
    Clock.LastCount = Floor(Units/1000.0)
    Clock.Credit = Units-Clock.LastCount*1000
    Clock.LastMs = Now
endfunction Clock.LastCount

// Index is one-based. Backdate to the scheduled integer-ms birth.
function JetfireClockBirth(Clock ref as TJetfireClock,Now as integer,Rate as integer,Index as integer,Count as integer)
    local Age as integer
    Age = Floor((Clock.Credit+(Count-Index)*1000)*1.0/Rate)
endfunction Now-Age

function JetfireEmitterReset(Emitter ref as TJetfireEmitter)
    JetfireClockReset(Emitter.Clock)
    Emitter.PreviousValid = FALSE
endfunction

function JetfireEmitterStep(Emitter ref as TJetfireEmitter,Position ref as TPosition,Now as integer,Rate as integer)
    local DX as float
    local DY as float
    local Count as integer
    if Emitter.PreviousValid = TRUE
        DX = Position.x-Emitter.PreviousPosition.x
        DY = Position.y-Emitter.PreviousPosition.y
        if Now-Emitter.PreviousMs > JETFIRE_MAX_CATCHUP_MS or Now < Emitter.PreviousMs or DX*DX+DY*DY > JETFIRE_MAX_BRIDGE_PX*JETFIRE_MAX_BRIDGE_PX
            JetfireEmitterReset(Emitter)
        endif
    else
        JetfireClockReset(Emitter.Clock)
    endif
    Count = JetfireClockStep(Emitter.Clock,Now,Rate)
endfunction Count

function JetfireEmitterFraction(Emitter ref as TJetfireEmitter,Birth as integer,Now as integer)
    local Fraction as float
    Fraction = 1.0
    if Emitter.PreviousValid = TRUE and Now > Emitter.PreviousMs
        Fraction = (Birth-Emitter.PreviousMs)*1.0/(Now-Emitter.PreviousMs)
        if Fraction < 0 then Fraction = 0
        if Fraction > 1 then Fraction = 1
    endif
endfunction Fraction

function JetfireEmitterPosition(Emitter ref as TJetfireEmitter,Position ref as TPosition,Fraction as float,Result ref as TPosition)
    Result = Position
    if Emitter.PreviousValid = TRUE
        Result.x = Emitter.PreviousPosition.x+(Position.x-Emitter.PreviousPosition.x)*Fraction
        Result.y = Emitter.PreviousPosition.y+(Position.y-Emitter.PreviousPosition.y)*Fraction
    endif
endfunction

function JetfireEmitterAngle(Emitter ref as TJetfireEmitter,Angle as float,Fraction as float)
    local Delta as float
    if Emitter.PreviousValid = FALSE then exitfunction Angle
    Delta = Angle-Emitter.PreviousAngle
    while Delta > 180
        Delta = Delta-360
    endwhile
    while Delta < -180
        Delta = Delta+360
    endwhile
endfunction Emitter.PreviousAngle+Delta*Fraction

function JetfireEmitterSave(Emitter ref as TJetfireEmitter,Position ref as TPosition,Angle as float,Now as integer)
    Emitter.PreviousPosition = Position
    Emitter.PreviousAngle = Angle
    Emitter.PreviousMs = Now
    Emitter.PreviousValid = TRUE
endfunction

function JetfireInit(JetfireList ref as TJetfireList)
    JetfireList.Jetfire.Length = -1
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireNew(Jetfire ref as TJetfire,Position ref as TPosition,Birth as integer,Angle as float,Scale as float)
    Jetfire.Position = Position
    Jetfire.Angle = Angle
    Jetfire.Scale = Scale
    Jetfire.BirthMs = Birth
    Jetfire.Stage = 0
    Jetfire.Alpha = 255
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Insert one visual particle. Scheduled births receive the correct alpha
// immediately, even when inserted after this frame's lifecycle pass.
function JetfireInsertScheduled(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Birth as integer,Now as integer,Angle as float,Scale as float)
    local Jetfire as TJetfire
    JetfireNew(Jetfire,Position,Birth,Angle,Scale)
    if JetfireApplyAge(Jetfire,Now) = TRUE
        JetfireList.Jetfire.Insert(Jetfire)
    endif
endfunction

function JetfireInsertParticleProfile(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Now as integer,Angle as float,Scale as float)
    JetfireInsertScheduled(JetfireList,ProtoJetfire,World,Position,Now,Now,Angle,Scale)
endfunction

function JetfireInsertParticle(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Now as integer)
	JetfireInsertParticleProfile(JetfireList,ProtoJetfire,World,Position,Now,0,1)
endfunction



//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------



//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// J2a: 11 legacy visual stages at nominal 60 Hz, fixed age in game time.
// BirthMs is immutable; the compact record retains the exact legacy alpha recurrence.
#constant JETFIRE_LIFETIME_MS 183

function JetfireAgeStage(Age as integer)
    local Stage as integer
    if Age >= JETFIRE_LIFETIME_MS then exitfunction -1
    if Age < 0 then Age = 0
    // Integer millisecond boundaries match floor(n*1000/60).
    Stage = Floor(((Age+1)*60-1)/1000.0)
    if Stage > 10 then Stage = 10
endfunction Stage

function JetfireApplyAge(Jetfire ref as TJetfire,Now as integer)
    local Stage as integer
    Stage = JetfireAgeStage(Now-Jetfire.BirthMs)
    if Stage < 0 then exitfunction FALSE
    while Jetfire.Stage < Stage
        Jetfire.Alpha = Floor(Jetfire.Alpha*0.75)
        Jetfire.Stage = Jetfire.Stage+1
    endwhile
endfunction TRUE

// Stable in-place compaction: each surviving record is visited once.
function JetfireLifeCycle(JetfireList ref as TJetfireList,Now as integer)
    local i as integer
    local WriteIndex as integer
    WriteIndex = 0
    for i = 0 to JetfireList.Jetfire.Length
        if JetfireApplyAge(JetfireList.Jetfire[i],Now) = TRUE
            if WriteIndex <> i then JetfireList.Jetfire[WriteIndex] = JetfireList.Jetfire[i]
            WriteIndex = WriteIndex+1
        endif
    next i
    if WriteIndex <> JetfireList.Jetfire.Length+1 then JetfireList.Jetfire.Length = WriteIndex-1
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Keep the existing renderer and camera transform until J4.
function JetfireDrawData(Jetfire ref as TJetfire,World ref as TWorld,Data ref as TSpriteData)
    SpritePositionCalc(Data.Position,Jetfire.Position,World.Position)
    Data.Angle = Jetfire.Angle
    Data.Scale = Jetfire.Scale
    Data.Center = TRUE
    Data.OffsetOn = FALSE
    Data.Offset.x = 0
    Data.Offset.y = 0
    ColorSet(Data.Color,255,255,255,Jetfire.Alpha)
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireDrawAll(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld)
    local i as integer
    local Data as TSpriteData
    if ProtoJetfire.AnimJetfire.Sprite.ID <= 0 then exitfunction
    for i = 0 to JetfireList.Jetfire.Length
        JetfireDrawData(JetfireList.Jetfire[i],World,Data)
        SpriteDraw(ProtoJetfire.AnimJetfire.Sprite,Data)
    next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireCountAll(JetfireList ref as TJetfireList)
endfunction JetfireList.Jetfire.Length+1

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

