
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
	
	TimeSet(JetfireList.CreateTimer,10,1)
	JetfireList.Jetfire.Length = -1
	JetfireList.FirstFree = 0
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireNew(Jetfire ref as TJetfire,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Now)
	
	Jetfire.Enabled = TRUE
	TimeSet(Jetfire.ObjectData.MoveTimer,10,10)
	TimeReset(Jetfire.ObjectData.MoveTimer,Now)
	
	Jetfire.ObjectData.Position.x = Position.x
	Jetfire.ObjectData.Position.y = Position.y
	
	Jetfire.ObjectData.Size.Width = GetSpriteWidth(ProtoJetfire.AnimJetfire.Sprite.ID)
	Jetfire.ObjectData.Size.Height = GetSpriteHeight(ProtoJetfire.AnimJetfire.Sprite.ID)
	
	TimeSet(Jetfire.EffectData.LifeCycleTimer,10,1)
	TimeReset(Jetfire.EffectData.LifeCycleTimer,Now)
	
	Jetfire.EffectData.LifeCycle = 0
	Jetfire.EffectData.LifeCycleMax = 10
	
	Jetfire.SpriteData.Angle = 0
	Jetfire.SpriteData.Center = TRUE
	Jetfire.SpriteData.Scale = 1
	
	ColorSet(Jetfire.SpriteData.Color,255,255,255,255)
	
	SpritePositionCalc(Jetfire.SpriteData.Position,Jetfire.ObjectData.Position,World.Position)
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Insert one visual particle. Scheduled births receive the correct alpha
// immediately, even when inserted after this frame's lifecycle pass.
function JetfireInsertScheduled(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Birth as integer,Now as integer,Angle as float,Scale as float)
	local Found as integer
	local i as integer
	local Jetfire as TJetfire
	JetfireNew(Jetfire,ProtoJetfire,World,Position,Birth)
	Jetfire.SpriteData.Angle = Angle
	Jetfire.SpriteData.Scale = Scale
	JetfireApplyAge(Jetfire,Now)
	if Jetfire.Enabled = FALSE then exitfunction
	
	Found = FALSE
	i = JetfireList.FirstFree
	while Found = FALSE and i <= JetfireList.Jetfire.Length
		if JetfireList.Jetfire[i].Enabled = FALSE
			Found = TRUE
		else
			i = i+1
		endif
	endwhile
	
	if Found = FALSE
		JetfireList.Jetfire.Insert(Jetfire)
		JetfireList.FirstFree = JetfireList.Jetfire.Length
	else
		JetfireList.Jetfire[i] = Jetfire
		JetfireList.FirstFree = i+1
	endif
	
endfunction

function JetfireInsertParticleProfile(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Now as integer,Angle as float,Scale as float)
    JetfireInsertScheduled(JetfireList,ProtoJetfire,World,Position,Now,Now,Angle,Scale)
endfunction

function JetfireInsertParticle(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Now as integer)
	JetfireInsertParticleProfile(JetfireList,ProtoJetfire,World,Position,Now,0,1)
endfunction

function JetfireAdd(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld,Position ref as TPosition,Now as integer)
	
	local Value as integer
	
	Value = FALSE
	
	if TimeGetDelta(JetfireList.CreateTimer,Now) > 0
		
		JetfireInsertParticle(JetfireList,ProtoJetfire,World,Position,Now)

		Value = TRUE
		
		TimeReset(JetfireList.CreateTimer,Now)
	
	endif
	
endfunction Value

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireDelete(JetfireList ref as TJetfireList,Index as integer)
	
	JetfireList.Jetfire[Index].Enabled = FALSE
	if JetfireList.FirstFree > Index
		JetfireList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// J2a: 11 legacy visual stages at nominal 60 Hz, fixed age in game time.
// The original LifeCycleTimer.Stamp is the immutable birth timestamp until J3.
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
    local Alpha as integer
    Stage = JetfireAgeStage(Now-Jetfire.EffectData.LifeCycleTimer.Stamp)
    if Stage < 0
        Jetfire.Enabled = FALSE
        exitfunction
    endif
    if Stage > Jetfire.EffectData.LifeCycle
        Alpha = Jetfire.SpriteData.Color.Alpha
        while Jetfire.EffectData.LifeCycle < Stage
            Alpha = Floor(Alpha*0.75)
            Jetfire.EffectData.LifeCycle = Jetfire.EffectData.LifeCycle+1
        endwhile
        ColorSet(Jetfire.SpriteData.Color,255,255,255,Alpha)
    endif
endfunction

function JetfireLifeCycle(JetfireList ref as TJetfireList,Now as integer)
    local i as integer
    for i = 0 to JetfireList.Jetfire.Length
        if JetfireList.Jetfire[i].Enabled = TRUE
            JetfireApplyAge(JetfireList.Jetfire[i],Now)
            if JetfireList.Jetfire[i].Enabled = FALSE then JetfireDelete(JetfireList,i)
        endif
    next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireDraw(Jetfire ref as TJetfire,ProtoJetfire ref as TProtoJetfire,World ref as TWorld)
	
	if Jetfire.Enabled = TRUE
		// Recalculate from world coordinates each frame as the camera moves.
		SpritePositionCalc(Jetfire.SpriteData.Position,Jetfire.ObjectData.Position,World.Position)
		SpriteDraw(ProtoJetfire.AnimJetfire.Sprite,Jetfire.SpriteData)
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireDrawAll(JetfireList ref as TJetfireList,ProtoJetfire ref as TProtoJetfire,World ref as TWorld)
	
	local i as integer
	
	for i = 0 to JetfireList.Jetfire.Length
		JetfireDraw(JetfireList.Jetfire[i],ProtoJetfire,World)
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function JetfireCountAll(JetfireList ref as TJetfireList)
	
	local i as integer
	local Count as integer
	
	Count = 0
	
	for i = 0 to JetfireList.Jetfire.Length
		if JetfireList.Jetfire[i].Enabled = TRUE
			Count = Count +1
		endif
	next i
	
endfunction Count

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

