
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

#constant JETFIRE_STAGE_COUNT 11
#constant JETFIRE_PROFILE_COUNT 3
global JetfireAlphaTable as integer[10]
global JetfireAlphaReady as integer

function JetfireAlphaInit()
    local i as integer
    JetfireAlphaTable[0] = 255
    for i = 1 to 10
        JetfireAlphaTable[i] = Floor(JetfireAlphaTable[i-1]*0.75)
    next i
    JetfireAlphaReady = TRUE
endfunction

function JetfireProfileScale(Profile as integer)
    local Scale as float
    Scale = 1.0
    if Profile = 1 then Scale = 0.6
    if Profile = 2 then Scale = 0.37
endfunction Scale

function JetfireProfileIndex(Scale as float)
    if Scale = 1.0 then exitfunction 0
    if Scale = 0.6 then exitfunction 1
    if Scale = 0.37 then exitfunction 2
endfunction -1

function JetfireStageSpriteClear(ProtoJetfire ref as TProtoJetfire)
    local i as integer
    for i = 0 to ProtoJetfire.StageSprites.Length
        if ProtoJetfire.StageSprites[i] > 0 then DeleteSprite(ProtoJetfire.StageSprites[i])
    next i
    ProtoJetfire.StageSprites.Length = -1
    ProtoJetfire.StageFallbacks = 0
endfunction

// Owned sprite states share the loaded image. No image copies or angle quantization.
function JetfireStageSpriteBuild(ProtoJetfire ref as TProtoJetfire)
    local Profile as integer
    local Stage as integer
    local SpriteID as integer
    local Scale as float
    JetfireStageSpriteClear(ProtoJetfire)
    if JetfireAlphaReady = FALSE then JetfireAlphaInit()
    if ProtoJetfire.AnimJetfire.Image.ID <= 0 then exitfunction FALSE
    for Profile = 0 to JETFIRE_PROFILE_COUNT-1
        Scale = JetfireProfileScale(Profile)
        for Stage = 0 to JETFIRE_STAGE_COUNT-1
            SpriteID = CreateSprite(ProtoJetfire.AnimJetfire.Image.ID)
            if SpriteID <= 0
                JetfireStageSpriteClear(ProtoJetfire)
                exitfunction FALSE
            endif
            ProtoJetfire.StageSprites.Insert(SpriteID)
            // Manual DrawSprite still needs a visible sprite (same as Flame).
            SetSpriteVisible(SpriteID,1)
            SetSpriteScaleByOffset(SpriteID,Scale,Scale)
            SetSpriteOffset(SpriteID,GetSpriteWidth(SpriteID)*0.5,GetSpriteHeight(SpriteID)*0.5)
            SetSpriteColor(SpriteID,255,255,255,JetfireAlphaTable[Stage])
        next Stage
    next Profile
endfunction TRUE

function JetfireStageSpriteID(ProtoJetfire ref as TProtoJetfire,Scale as float,Stage as integer)
    local Profile as integer
    local Index as integer
    if Stage < 0 or Stage >= JETFIRE_STAGE_COUNT then exitfunction 0
    Profile = JetfireProfileIndex(Scale)
    if Profile < 0 then exitfunction 0
    Index = Profile*JETFIRE_STAGE_COUNT+Stage
    if Index > ProtoJetfire.StageSprites.Length then exitfunction 0
endfunction ProtoJetfire.StageSprites[Index]

function ProtoJetfireLoad(ProtoJetfire ref as TProtoJetfire,File ref as TFilePath)
	
	JetfireStageSpriteClear(ProtoJetfire)
	if JetfireAlphaReady = FALSE then JetfireAlphaInit()
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoJetfire.FromJson(ReadFileString(File))
		
		if ImageLoad(ProtoJetfire.AnimJetfire.Image) = TRUE
			SpriteLoad(ProtoJetfire.AnimJetfire)
            if ProtoJetfire.AnimJetfire.Sprite.ID > 0 then JetfireStageSpriteBuild(ProtoJetfire)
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
    if JetfireAlphaReady = FALSE then JetfireAlphaInit()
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
    if Stage > Jetfire.Stage
        if JetfireAlphaReady = FALSE then JetfireAlphaInit()
        Jetfire.Stage = Stage
        Jetfire.Alpha = JetfireAlphaTable[Stage]
    endif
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

// Exact J3 fallback for missing pool or a nonstandard scale.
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
    local SpriteID as integer
    local Data as TSpriteData
    if ProtoJetfire.AnimJetfire.Sprite.ID <= 0 then exitfunction
    for i = 0 to JetfireList.Jetfire.Length
        SpriteID = JetfireStageSpriteID(ProtoJetfire,JetfireList.Jetfire[i].Scale,JetfireList.Jetfire[i].Stage)
        if SpriteID > 0
            SetSpriteAngle(SpriteID,JetfireList.Jetfire[i].Angle)
            SetSpritePositionByOffset(SpriteID,JetfireList.Jetfire[i].Position.x,JetfireList.Jetfire[i].Position.y-World.Position.y)
            DrawSprite(SpriteID)
        else
            ProtoJetfire.StageFallbacks = ProtoJetfire.StageFallbacks+1
            JetfireDrawData(JetfireList.Jetfire[i],World,Data)
            SpriteDraw(ProtoJetfire.AnimJetfire.Sprite,Data)
        endif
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

