
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

global ExplosionBombShader as integer

function ProtoExplosionLoad(ProtoExplosion ref as TProtoExplosion)
	
	local File as TFilePath
	local Anim as TProtoData
	local i as integer
	local k as integer
	local ten as string
	local min as integer
	local max as integer
	
	ProtoExplosion.AnimExplosion.length = 5
    if ExplosionBombShader = 0
        ExplosionBombShader = LoadSpriteShader("/media/shaders/explosion_bomb.ps")
    endif
	
	for k = 0 to ProtoExplosion.AnimExplosion.length
		select k
			case 0
				File.Path = "/media/gfx/explosions/BlueFlash"
				File.Name = "DebrisExplode00"
				min = 6
				max = 49
			endcase
			case 1
				File.Path = "/media/gfx/explosions/RedExplode"
				File.Name = "redexplode00"
				min = 4
				max = 35
			endcase
			case 2
				File.Path = "/media/gfx/explosions/WhiteExplode"
				File.Name = "explodewhite00"
				min = 3
				max = 46
			endcase
			case 3
				File.Path = "/media/gfx/explosions/RedSmall"
				File.Name = "RedSmall00"
				min = 1
				max = 5
			endcase
			case 4
				File.Path = "/media/gfx/explosions/shiphit"
				File.Name = "shiphit00"
				min = 5
				max = 44
			endcase
            case 5
                File.Path = "/media/gfx/explosions/wave"
                File.Name = "wave00"
                min = 1
                max = 15
            endcase
		endselect
		
		for i = min to max
			
			Anim.Image.File.Path = File.Path
			
			if i < 10
                ten = "0"
            else
                ten = ""
            endif
			
			Anim.Image.File.Name = File.Name + ten + str(i) + ".png"
			
			if FilePathSetAndCheck(Anim.Image.File) = TRUE
				if ImageLoad(Anim.Image) = TRUE
					if SpriteLoad(Anim) = TRUE
                        ProtoExplosion.AnimExplosion[k].Insert(Anim)
                    endif
				endif
			endif
		
		next i
	next k

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ExplosionInit(ExplosionList ref as TExplosionList)
	
	ExplosionList.Explosion.Length = -1
	ExplosionList.FirstFree = 0
    ExplosionUpdateSerial = 0
    ExplosionPreviousPose.Length = -1
    ExplosionPreviousFlarak.Length = -1
    ExplosionDebugVisible = FALSE
    ExplosionDebugTraceEnabled = FALSE
    ExplosionDebugSummary = "not run"
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Measurement switch: only Windows, and only when explicitly enabled.
#constant EXPLOSION_DAMAGE_TYPE_MAX 4
#constant EXPLOSION_MODE_NONE 0
#constant EXPLOSION_MODE_AREA 1
#constant EXPLOSION_MODE_WAVE 2
#constant EXPLOSION_MODE_BOMB 3

global ExplosionConfig as TExplosionConfig
global ExplosionConfigLoaded as integer
global ExplosionConfigFallbacks as integer
global ExplosionUpdateSerial as integer
global ExplosionPreviousPose as TExplosionPose[-1]
global ExplosionPreviousFlarak as TFlarak[-1]

// Zero radius/duration/scale means use the legacy visual-derived default.
function ExplosionProfileDefaults(P ref as TExplosionProfile,Mode as integer)
    P.DamageMode = Mode
    P.Graphic = -1
    P.SoundKind = -1
    P.Damage = 30
    P.DamageType = DAMAGE_TYPE_EXPLOSION
    P.ArmorPenetration = 0
    P.HitIntervalMs = 100
    P.MaxRadius = 0
    P.EffectDurationMs = 0
    P.AnimationDurationMs = 0
    P.VisualScale = 0
    P.WaveWidth = 0
    P.EdgePercent = 25
    if Mode = EXPLOSION_MODE_WAVE
        P.Graphic = 5
        P.Damage = 100
        P.MaxRadius = 200
        P.EffectDurationMs = 400
        P.WaveWidth = 20
    endif
endfunction

function ExplosionProfileMerge(P ref as TExplosionProfile,C ref as TExplosionProfile)
    if C.Damage >= 0
        P.Damage = C.Damage
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.DamageType >= 1 and C.DamageType <= 4
        P.DamageType = C.DamageType
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.ArmorPenetration >= 0 and C.ArmorPenetration <= 100
        P.ArmorPenetration = C.ArmorPenetration
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.HitIntervalMs > 0
        P.HitIntervalMs = C.HitIntervalMs
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.MaxRadius >= 0
        P.MaxRadius = C.MaxRadius
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.EffectDurationMs >= 0
        P.EffectDurationMs = C.EffectDurationMs
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.AnimationDurationMs >= 0
        P.AnimationDurationMs = C.AnimationDurationMs
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.VisualScale >= 0
        P.VisualScale = C.VisualScale
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.WaveWidth >= 0
        P.WaveWidth = C.WaveWidth
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.EdgePercent > 0 and C.EdgePercent <= 100
        P.EdgePercent = C.EdgePercent
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.Graphic >= -1 and C.Graphic <= 5
        P.Graphic = C.Graphic
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
    if C.SoundKind >= -1 and C.SoundKind <= 3
        P.SoundKind = C.SoundKind
    else
        ExplosionConfigFallbacks = ExplosionConfigFallbacks+1
    endif
endfunction

function ExplosionProfileMissing(P ref as TExplosionProfile)
    P.Graphic = -2
    P.SoundKind = -2
    P.Damage = -1
    P.DamageType = -1
    P.ArmorPenetration = -1
    P.HitIntervalMs = -1
    P.MaxRadius = -1
    P.EffectDurationMs = -1
    P.AnimationDurationMs = -1
    P.VisualScale = -1
    P.WaveWidth = -1
    P.EdgePercent = -1
endfunction

function ExplosionConfigLoad()
    local File as TFilePath
    local C as TExplosionConfig
    ExplosionConfig.Version = 1
    ExplosionProfileDefaults(ExplosionConfig.Area,EXPLOSION_MODE_AREA)
    ExplosionProfileDefaults(ExplosionConfig.Grenade,EXPLOSION_MODE_AREA)
    ExplosionProfileDefaults(ExplosionConfig.Flak,EXPLOSION_MODE_AREA)
    ExplosionProfileDefaults(ExplosionConfig.Flarak,EXPLOSION_MODE_AREA)
    ExplosionProfileDefaults(ExplosionConfig.Mine,EXPLOSION_MODE_AREA)
    ExplosionProfileDefaults(ExplosionConfig.Destruction,EXPLOSION_MODE_AREA)
    ExplosionProfileDefaults(ExplosionConfig.Bomb,EXPLOSION_MODE_BOMB)
    ExplosionProfileDefaults(ExplosionConfig.Wave,EXPLOSION_MODE_WAVE)
    ExplosionConfigLoaded = FALSE
    ExplosionConfigFallbacks = 0
    File.Path = "/media/data"
    File.Name = "explosions.json"
    if FilePathSetAndCheck(File) = FALSE then exitfunction
    C.Version = -1
    ExplosionProfileMissing(C.Area)
    ExplosionProfileMissing(C.Grenade)
    ExplosionProfileMissing(C.Flak)
    ExplosionProfileMissing(C.Flarak)
    ExplosionProfileMissing(C.Mine)
    ExplosionProfileMissing(C.Destruction)
    ExplosionProfileMissing(C.Bomb)
    ExplosionProfileMissing(C.Wave)
    C.FromJson(ReadFileString(File))
    if C.Version <> 1 then exitfunction
    ExplosionProfileMerge(ExplosionConfig.Area,C.Area)
    ExplosionProfileMerge(ExplosionConfig.Grenade,C.Grenade)
    ExplosionProfileMerge(ExplosionConfig.Flak,C.Flak)
    ExplosionProfileMerge(ExplosionConfig.Flarak,C.Flarak)
    ExplosionProfileMerge(ExplosionConfig.Mine,C.Mine)
    ExplosionProfileMerge(ExplosionConfig.Destruction,C.Destruction)
    ExplosionProfileMerge(ExplosionConfig.Bomb,C.Bomb)
    ExplosionProfileMerge(ExplosionConfig.Wave,C.Wave)
    ExplosionConfigLoaded = TRUE
endfunction
#constant EXPLOSION_TIMED_DAMAGE 1
#constant EXPLOSION_DAMAGE_INTERVAL_MS 100
#constant EXPLOSION_TIMED_DAMAGE_AMOUNT 30

function ExplosionMeasureSave(Explosion ref as TExplosion)
	if DiagnosticCsvAllowed = FALSE or ExplosionMeasureEnabled = FALSE then exitfunction
	if Explosion.MeasureSession = ExplosionMeasureSession
		local fileID as integer
		local filename as string
		local isNew as integer
		SetFolder("/")
		filename = "explosion_measurements.csv"
		isNew = GetFileExists(filename) = 0
		fileID = OpenToWrite(filename,1)
		if fileID = 0
			ExplosionMeasureEnabled = FALSE
			exitfunction
		endif
		if isNew
			WriteLine(fileID,"StartMs,ExplosionType,DurationMs,CollisionChecks,HitCount,TotalDamage,ChestHits,OrbHits,MineHits")
		endif
		WriteLine(fileID,str(Explosion.MeasureStartMs)+","+str(Explosion.ExplosionType)+","+str(GetMilliseconds()-Explosion.MeasureStartMs)+","+str(Explosion.MeasureChecks)+","+str(Explosion.MeasureHits)+","+str(Explosion.MeasureDamage)+","+str(Explosion.MeasureChestHits)+","+str(Explosion.MeasureOrbHits)+","+str(Explosion.MeasureMineHits))
		CloseFile(fileID)
	endif
endfunction

function ExplosionNew(Explosion ref as TExplosion,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,ExplosionType as integer,Position ref as TPosition,Now as integer,Profile ref as TExplosionProfile)

    if FramePerfActive = TRUE
        DetailPerfStart(8)
        DetailPerfBirths = DetailPerfBirths+1
    endif
	Explosion.Enabled = TRUE
    Explosion.Profile = Profile
    local SoundKind as integer
    SoundKind = Profile.SoundKind
    if SoundKind = -1
        SoundKind = 0
        if ExplosionType <= 2 then SoundKind = ExplosionType+1
    endif
    if Profile.Graphic >= 0 then ExplosionType = Profile.Graphic
    if ExplosionType = 5 and ProtoExplosion.AnimExplosion[5].Length < 0 then ExplosionType = 1
    DamageOriginStart(Explosion.BulletData.DamageOrigin,DAMAGE_OBJECT_UNKNOWN,0,DAMAGE_SOURCE_EXPLOSION)
    Explosion.CompositeUpperVisual = FALSE
    Explosion.ImpactPlateIndex = -1
    Explosion.ImpactPlateLastX = 0
    Explosion.ImpactPlateLastY = 0
    Explosion.ImpactPlateLeftX = 0
    Explosion.ImpactPlateRightX = 0
    Explosion.LimitDamageBelowY = FALSE
    Explosion.DamageMaxY = 0
	Explosion.MeasureSession = -1
	if ExplosionMeasureEnabled = TRUE
		Explosion.MeasureSession = ExplosionMeasureSession
		Explosion.MeasureStartMs = GetMilliseconds()
	endif
    Explosion.Hits.Length = -1
    Explosion.BornUpdate = ExplosionUpdateSerial
    Explosion.StartMs = Now
    Explosion.WavePreviousRadius = 0
    Explosion.WaveInnerRadius = 0
    Explosion.WaveFinalStep = FALSE
    Explosion.ContactDistance = 0
    Explosion.VisualActive = TRUE
    Explosion.DamageActive = TRUE
    Explosion.ImpactPlateId = 0
	Explosion.MeasureChecks = 0
	Explosion.MeasureHits = 0
	Explosion.MeasureDamage = 0
	Explosion.MeasureChestHits = 0
	Explosion.MeasureOrbHits = 0
	Explosion.MeasureMineHits = 0
	
	if ExplosionType = 3
        // RedSmall: five frames at a steady 60 ms each.
        TimeSet(Explosion.AnimationData.AnimTimer,60,1)
    else
        TimeSet(Explosion.AnimationData.AnimTimer,random(20,30),1)
    endif
	TimeReset(Explosion.AnimationData.AnimTimer,Now)
	
	Explosion.AnimationData.Frame = 0
	
	Explosion.ExplosionType = ExplosionType
	
	Explosion.ObjectData.Size.Width = GetImageWidth(ProtoExplosion.AnimExplosion[Explosion.ExplosionType,0].Image.ID)
	Explosion.ObjectData.Size.Height = GetImageHeight(ProtoExplosion.AnimExplosion[Explosion.ExplosionType,0].Image.ID)
	
	if Explosion.ObjectData.Size.Width > Explosion.ObjectData.Size.Height
		Explosion.ObjectData.Radius = Explosion.ObjectData.Size.Width * 0.5
	else
		Explosion.ObjectData.Radius = Explosion.ObjectData.Size.Height * 0.5
	endif
	
	Explosion.ObjectData.Position = Position
	
	Explosion.SpriteData.Angle  = random(0,360)
	Explosion.SpriteData.Center = TRUE
	// One random visual scale per blast; collision radius uses the same scale.
	Explosion.SpriteData.Scale  = Random(85,115) * 0.01
    Explosion.DefaultVisualScale = Explosion.SpriteData.Scale
    // All explosion types use the same damage eligibility limit; bomb platform protection is separate.
	
	// The blast starts at zero and reaches the design radius halfway through the animation.
	Explosion.ObjectData.Radius = 0
	
	select Explosion.ExplosionType
		case 0
			ColorSet(Explosion.SpriteData.Color,0,255,0,200)//0,255,55,200)
		endcase
		case 1
			ColorSet(Explosion.SpriteData.Color,0,255,0,200)//255,155,0,200)
		endcase
		case 2
			ColorSet(Explosion.SpriteData.Color,0,255,0,200)
		endcase
        case 3
            ColorSet(Explosion.SpriteData.Color,0,255,0,255)
        endcase
        case 4
            ColorSet(Explosion.SpriteData.Color,0,255,0,255)
        endcase
        case 5
            // Preserve artist-supplied color and transparency, no random rotation.
            ColorSet(Explosion.SpriteData.Color,255,255,255,255)
            Explosion.SpriteData.Angle = 0
            Explosion.SpriteData.Scale = 1.0
            Explosion.DefaultVisualScale = 1.0
        endcase
	endselect
	
	SpritePositionCalc(Explosion.SpriteData.Position,Explosion.ObjectData.Position,Game.World.Position)

	Explosion.BulletData.BulletType = 1
    ExplosionApplyProfile(Explosion,Profile)
    ExplosionResolveLifetime(Explosion,ProtoExplosion)

	Explosion.CollisionData.Position1.x = Explosion.ObjectData.Position.x - Explosion.ObjectData.Size.Width  * 0.5
	Explosion.CollisionData.Position1.y = Explosion.ObjectData.Position.y - Explosion.ObjectData.Size.Height * 0.5
	Explosion.CollisionData.Position2.x = Explosion.ObjectData.Position.x + Explosion.ObjectData.Size.Width  * 0.5
	Explosion.CollisionData.Position2.y = Explosion.ObjectData.Position.y + Explosion.ObjectData.Size.Height * 0.5
	
	select SoundKind
		case 1
			PlaySound(Game.Sound.ImpactSound)
		endcase
		case 2
			PlaySound(Game.Sound.ExplodeSound)
		endcase
		case 3
			PlaySound(Game.Sound.ExplosionSound)
		endcase
	endselect
	    if FramePerfActive = TRUE then DetailPerfEnd(8)
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Snapshot profile values independently of the original owner.
function ExplosionApplyProfile(E ref as TExplosion,P ref as TExplosionProfile)
    E.Profile = P
    E.BulletData.Damage = P.Damage
    E.BulletData.DamageOrigin.DamageType = P.DamageType
    E.BulletData.DamageOrigin.ArmorPenetration = P.ArmorPenetration
endfunction

// Resolve legacy-derived defaults once per instance. Animation and effect
// subsequently use independent elapsed-time clocks, not render frame counts.
function ExplosionResolveLifetime(E ref as TExplosion,Proto ref as TProtoExplosion)
    local Frames as integer
    local SpanMs as integer
    local k as integer
    local TotalMs as integer
    Frames = Proto.AnimExplosion[E.ExplosionType].Length+1
    SpanMs = E.AnimationData.AnimTimer.Span
    for k = 1 to Frames
        TotalMs = TotalMs+SpanMs
        if E.ExplosionType <> 3 and SpanMs > 15 then SpanMs = floor(SpanMs*0.9)
    next k
    if TotalMs < 1 then TotalMs = 1
    E.VisualDurationMs = TotalMs
    if E.Profile.AnimationDurationMs > 0 then E.VisualDurationMs = E.Profile.AnimationDurationMs
    if E.ExplosionType = 5 and E.Profile.AnimationDurationMs = 0 and E.Profile.EffectDurationMs > 0 then E.VisualDurationMs = E.Profile.EffectDurationMs
    E.DamageDurationMs = TotalMs
    if E.Profile.EffectDurationMs > 0 then E.DamageDurationMs = E.Profile.EffectDurationMs
    // Preserve the original random scale for the default damage radius,
    // regardless of an explicit override of the visual scale.
    E.DesignRadius = E.ObjectData.Size.Width*0.5*E.DefaultVisualScale
    if E.ObjectData.Size.Height > E.ObjectData.Size.Width then E.DesignRadius = E.ObjectData.Size.Height*0.5*E.DefaultVisualScale
    if E.Profile.MaxRadius > 0 then E.DesignRadius = E.Profile.MaxRadius
    E.SpriteData.Scale = E.DefaultVisualScale
    if E.Profile.VisualScale > 0 then E.SpriteData.Scale = E.Profile.VisualScale
    if E.ExplosionType = 5 and E.Profile.VisualScale = 0
        // Fit the image canvas diameter to the configured maximum radius.
        E.SpriteData.Scale = E.DesignRadius*2.0/ExplosionMaxFloat(E.ObjectData.Size.Width,E.ObjectData.Size.Height)
    endif
    E.DamageActive = TRUE
    if E.Profile.DamageMode = EXPLOSION_MODE_NONE or E.Profile.Damage <= 0 then E.DamageActive = FALSE
endfunction

// A zero timestamp is valid; entry presence, not time, identifies a first hit.
// Read-only eligibility; the actual acceptance and trace remain unchanged.
function ExplosionHitEligible(E ref as TExplosion,Kind as integer,Id as integer,Zone as integer,Now as integer)
    local k as integer
    for k = 0 to E.Hits.Length
        if E.Hits[k].TargetKind = Kind and E.Hits[k].TargetId = Id and E.Hits[k].Zone = Zone
            if E.Profile.DamageMode = EXPLOSION_MODE_WAVE then exitfunction FALSE
            if Now-E.Hits[k].LastMs < E.Profile.HitIntervalMs then exitfunction FALSE
            exitfunction TRUE
        endif
    next k
endfunction TRUE

function ExplosionAcceptHit(E ref as TExplosion,Kind as integer,Id as integer,Zone as integer,Now as integer)
    local k as integer
    local H as TExplosionHit
    local DeltaMs as integer
    for k = 0 to E.Hits.Length
        if E.Hits[k].TargetKind = Kind and E.Hits[k].TargetId = Id and E.Hits[k].Zone = Zone
            if E.Profile.DamageMode = EXPLOSION_MODE_WAVE then exitfunction FALSE
            if Now-E.Hits[k].LastMs < E.Profile.HitIntervalMs then exitfunction FALSE
            DeltaMs = Now-E.Hits[k].LastMs
            E.Hits[k].LastMs = Now
            ExplosionDebugTraceHit(E,Kind,Id,Zone,Now,DeltaMs)
            exitfunction TRUE
        endif
    next k
    H.TargetKind = Kind
    H.TargetId = Id
    H.Zone = Zone
    H.LastMs = Now
    E.Hits.Insert(H)
    ExplosionDebugTraceHit(E,Kind,Id,Zone,Now,-1)
endfunction TRUE

function ExplosionActiveArea(E ref as TExplosion)
    if E.Enabled = FALSE or E.BornUpdate >= ExplosionUpdateSerial then exitfunction FALSE
    if E.DamageActive = FALSE or E.Profile.Damage <= 0 or E.ObjectData.Radius <= 0 then exitfunction FALSE
    if E.Profile.DamageMode = EXPLOSION_MODE_AREA or E.Profile.DamageMode = EXPLOSION_MODE_BOMB or E.Profile.DamageMode = EXPLOSION_MODE_WAVE then exitfunction TRUE
endfunction FALSE

function ExplosionInsert(ExplosionList ref as TExplosionList,Explosion ref as TExplosion)
    local Found as integer
    local i as integer
    if FramePerfActive = TRUE then DetailPerfStart(8)
    Found = FALSE
    i = ExplosionList.FirstFree
    while Found = FALSE and i <= ExplosionList.Explosion.Length
        if ExplosionList.Explosion[i].Enabled = FALSE
            Found = TRUE
        else
            i = i+1
        endif
    endwhile
    if Found = FALSE
        ExplosionList.Explosion.Insert(Explosion)
        ExplosionList.FirstFree = ExplosionList.Explosion.Length
    else
        ExplosionList.Explosion[i] = Explosion
        ExplosionList.FirstFree = i+1
    endif
    if FramePerfActive = TRUE then DetailPerfEnd(8)
endfunction

function ExplosionAdd(ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,ExplosionType as integer,Position ref as TPosition,Now as integer)
    local UnknownOrigin as TDamageOrigin
    ExplosionAddAttributed(ExplosionList,ProtoExplosion,Game,ExplosionType,Position,Now,UnknownOrigin)
endfunction

function ExplosionAddAttributed(ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,ExplosionType as integer,Position ref as TPosition,Now as integer,Origin ref as TDamageOrigin)
    local Explosion as TExplosion
    local P as TExplosionProfile
    P = ExplosionConfig.Area
    if Origin.SourceKind = DAMAGE_SOURCE_GRENADE then P = ExplosionConfig.Grenade
    if Origin.SourceKind = DAMAGE_SOURCE_ROCKET then P = ExplosionConfig.Flarak
    if ExplosionType = 3 and Origin.SourceKind = DAMAGE_SOURCE_BULLET then P = ExplosionConfig.Flak
    ExplosionNew(Explosion,ProtoExplosion,Game,ExplosionType,Position,Now,P)
    Explosion.BulletData.DamageOrigin.OwnerKind = Origin.OwnerKind
    Explosion.BulletData.DamageOrigin.OwnerId = Origin.OwnerId
    ExplosionInsert(ExplosionList,Explosion)
endfunction

function ExplosionAddProfile(Game ref as TGame,Graphic as integer,Position ref as TPosition,Now as integer,Origin ref as TDamageOrigin,P ref as TExplosionProfile)
    local E as TExplosion
    ExplosionNew(E,Game.ProtoExplosion,Game,Graphic,Position,Now,P)
    E.BulletData.DamageOrigin.OwnerKind = Origin.OwnerKind
    E.BulletData.DamageOrigin.OwnerId = Origin.OwnerId
    ExplosionInsert(Game.ExplosionList,E)
endfunction

// Only bomb impacts opt into this world-space damage boundary.
function ExplosionAddAboveY(ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,ExplosionType as integer,Position ref as TPosition,MaxY as float,PlateLeftX as float,PlateRightX as float,PlateIndex as integer,Now as integer)
    local UnknownOrigin as TDamageOrigin
    ExplosionAddAboveYAttributed(ExplosionList,ProtoExplosion,Game,ExplosionType,Position,MaxY,PlateLeftX,PlateRightX,PlateIndex,Now,UnknownOrigin)
endfunction

function ExplosionAddAboveYAttributed(ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Game ref as TGame,ExplosionType as integer,Position ref as TPosition,MaxY as float,PlateLeftX as float,PlateRightX as float,PlateIndex as integer,Now as integer,Origin ref as TDamageOrigin)
    local Explosion as TExplosion
    local P as TExplosionProfile
    P = ExplosionConfig.Bomb
    // Composite red/white uses fixed source frames; keep its primary graphic valid.
    P.Graphic = 1
    ExplosionNew(Explosion,ProtoExplosion,Game,1,Position,Now,P)
    Explosion.LimitDamageBelowY = TRUE
    Explosion.DamageMaxY = MaxY
    Explosion.CompositeUpperVisual = TRUE
    Explosion.ImpactPlateLeftX = PlateLeftX
    Explosion.ImpactPlateRightX = PlateRightX
    Explosion.ImpactPlateIndex = PlateIndex
    if PlateIndex >= 0 and PlateIndex <= Game.PlateList.Plate.Length
        Explosion.ImpactPlateId = Game.PlateList.Plate[PlateIndex].WeaponDepthId
    endif
    Explosion.ImpactPlateLastX = PlateLeftX
    Explosion.ImpactPlateLastY = MaxY
    Explosion.SpriteData.Angle = 0
    // Bomb-platform composite only: tint both existing layers green.
    ColorSet(Explosion.SpriteData.Color,0,255,0,200)
    Explosion.BulletData.DamageOrigin.OwnerKind = Origin.OwnerKind
    Explosion.BulletData.DamageOrigin.OwnerId = Origin.OwnerId
    ExplosionInsert(ExplosionList,Explosion)
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ExplosionDelete(ExplosionList ref as TExplosionList,Index as integer)
	
		if ExplosionList.Explosion[Index].Enabled = TRUE
		if ExplosionMeasureEnabled = TRUE then ExplosionMeasureSave(ExplosionList.Explosion[Index])
	endif
	ExplosionList.Explosion[Index].Enabled = FALSE
    ExplosionList.Explosion[Index].Hits.Length = -1
	if ExplosionList.FirstFree > Index
		ExplosionList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ExplosionAdvanceAll(ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion,Now as integer)
    local i as integer
    local Elapsed as integer
    local FrameCount as integer
    local Progress as float
    for i = 0 to ExplosionList.Explosion.Length
        if ExplosionList.Explosion[i].Enabled = TRUE
            Elapsed = Now-ExplosionList.Explosion[i].StartMs
            if Elapsed < 0 then Elapsed = 0
            if Elapsed >= ExplosionList.Explosion[i].VisualDurationMs
                ExplosionList.Explosion[i].VisualActive = FALSE
            else
                FrameCount = ProtoExplosion.AnimExplosion[ExplosionList.Explosion[i].ExplosionType].Length+1
                ExplosionList.Explosion[i].AnimationData.Frame = floor(Elapsed*1.0*FrameCount/ExplosionList.Explosion[i].VisualDurationMs)
            endif
            if ExplosionList.Explosion[i].DamageActive = TRUE
                if ExplosionList.Explosion[i].Profile.DamageMode = EXPLOSION_MODE_WAVE
                    if ExplosionList.Explosion[i].WaveFinalStep = TRUE
                        ExplosionList.Explosion[i].DamageActive = FALSE
                        ExplosionList.Explosion[i].ObjectData.Radius = 0
                    else
                        ExplosionList.Explosion[i].WavePreviousRadius = ExplosionList.Explosion[i].ObjectData.Radius
                        Progress = ExplosionMinFloat(1.0,Elapsed*1.0/ExplosionList.Explosion[i].DamageDurationMs)
                        ExplosionList.Explosion[i].ObjectData.Radius = ExplosionList.Explosion[i].DesignRadius*Progress
                        ExplosionList.Explosion[i].WaveInnerRadius = ExplosionMaxFloat(0.0,ExplosionList.Explosion[i].ObjectData.Radius-ExplosionList.Explosion[i].Profile.WaveWidth)
                        if Progress >= 1.0 then ExplosionList.Explosion[i].WaveFinalStep = TRUE
                    endif
                else
                    if Elapsed >= ExplosionList.Explosion[i].DamageDurationMs
                        ExplosionList.Explosion[i].DamageActive = FALSE
                        ExplosionList.Explosion[i].ObjectData.Radius = 0
                    else
                        Progress = Elapsed*1.0/ExplosionList.Explosion[i].DamageDurationMs
                        ExplosionList.Explosion[i].ObjectData.Radius = ExplosionList.Explosion[i].DesignRadius*(1.0-abs(2.0*Progress-1.0))
                    endif
                endif
            endif
            if ExplosionList.Explosion[i].VisualActive = FALSE and ExplosionList.Explosion[i].DamageActive = FALSE
                ExplosionDelete(ExplosionList,i)
            endif
        endif
    next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Common shape queries: exact nearest point for unrestricted blasts;
// for clipped blasts also inspect the exposed part of the target footprint.
function ExplosionMinFloat(A as float,B as float)
    local Value as float
    Value = A
    if B < A then Value = B
endfunction Value

function ExplosionMaxFloat(A as float,B as float)
    local Value as float
    Value = A
    if B > A then Value = B
endfunction Value

// Radial interval of a target footprint intersects the swept annulus.
// Include the previous inner boundary so fast expansion cannot skip stationary targets.
// Snapshot actual target shapes before movement; instance identity excludes reused slots.
function ExplosionPoseSave(Kind as integer,Id as integer,Zone as integer,A ref as TPosition,B ref as TPosition,R as float)
    local P as TExplosionPose
    P.Kind = Kind
    P.TargetId = Id
    P.Zone = Zone
    P.MinPos = A
    P.MaxPos = B
    P.CircleRadius = R
    ExplosionPreviousPose.Insert(P)
endfunction

function ExplosionPoseFind(Kind as integer,Id as integer,Zone as integer)
    local k as integer
    for k = 0 to ExplosionPreviousPose.Length
        if ExplosionPreviousPose[k].Kind = Kind and ExplosionPreviousPose[k].TargetId = Id and ExplosionPreviousPose[k].Zone = Zone then exitfunction k
    next k
endfunction -1

function ExplosionCapturePoses(Game ref as TGame)
    local k as integer
    local A as TPosition
    local B as TPosition
    ExplosionPreviousPose.Length = -1
    ExplosionPreviousFlarak.Length = -1
    // No snapshot overhead in rounds with no active pressure wave.
    local HasWave as integer
    for k = 0 to Game.ExplosionList.Explosion.Length
        if Game.ExplosionList.Explosion[k].Enabled = TRUE and Game.ExplosionList.Explosion[k].DamageActive = TRUE and Game.ExplosionList.Explosion[k].Profile.DamageMode = EXPLOSION_MODE_WAVE then HasWave = TRUE
    next k
    if HasWave = FALSE then exitfunction
    for k = 0 to FlarakList.Length
        if FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE then ExplosionPreviousFlarak.Insert(FlarakList[k])
    next k
    A.x = Game.Sonec.ObjectData.Position.x
    for k = 0 to 1
        A.y = SonecHitCircleY(Game.Sonec,k)
        ExplosionPoseSave(DAMAGE_OBJECT_SONEC,0,k,A,A,SonecHitCircleRadius(Game.Sonec))
    next k
    for k = 0 to Game.ChestList.Chest.Length
        if Game.ChestList.Chest[k].Enabled = TRUE
            ExplosionPoseSave(DAMAGE_OBJECT_CHEST,Game.ChestList.Chest[k].FlameTargetId,0,Game.ChestList.Chest[k].CollisionData.Position1,Game.ChestList.Chest[k].CollisionData.Position2,-1)
        endif
    next k
    for k = 0 to Game.OrbList.Orb.Length
        if Game.OrbList.Orb[k].Enabled = TRUE
            ExplosionPoseSave(DAMAGE_OBJECT_ORB,Game.OrbList.Orb[k].FlameTargetId,0,Game.OrbList.Orb[k].CollisionData.Position1,Game.OrbList.Orb[k].CollisionData.Position2,-1)
        endif
    next k
    for k = 0 to Game.MineList.Mine.Length
        if Game.MineList.Mine[k].Enabled = TRUE
            ExplosionPoseSave(DAMAGE_OBJECT_SMART_MINE,Game.MineList.Mine[k].FlameTargetId,0,Game.MineList.Mine[k].ObjectData.Position,Game.MineList.Mine[k].ObjectData.Position,Game.MineList.Mine[k].ObjectData.Radius)
        endif
    next k
    for k = 0 to Game.SimpleMineList.Mine.Length
        if Game.SimpleMineList.Mine[k].Enabled = TRUE
            ExplosionPoseSave(DAMAGE_OBJECT_SIMPLE_MINE,Game.SimpleMineList.Mine[k].FlameTargetId,0,Game.SimpleMineList.Mine[k].ObjectData.Position,Game.SimpleMineList.Mine[k].ObjectData.Position,Game.SimpleMineList.Mine[k].ObjectData.Radius)
        endif
    next k
    for k = 0 to Game.WalkerList.Walker.Length
        if Game.WalkerList.Walker[k].Enabled = TRUE
            ExplosionPoseSave(DAMAGE_OBJECT_WALKER,Game.WalkerList.Walker[k].FlameTargetId,0,Game.WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,Game.WalkerList.Walker[k].WalkerCollisionData.Tower.Position2,-1)
        endif
    next k
    if Game.Drone.Enabled = TRUE
        A.x = Game.Drone.Position.x-23
        A.y = Game.Drone.Position.y-15
        B.x = Game.Drone.Position.x+23
        B.y = Game.Drone.Position.y+15
        ExplosionPoseSave(DAMAGE_OBJECT_DRONE,Game.Drone.FlameTargetId,0,A,B,-1)
    endif
    if Game.Bomber.Enabled = TRUE
        A.x = Game.Bomber.Position.x-BOMBER_HIT_HALF_WIDTH
        A.y = Game.Bomber.Position.y-BOMBER_HIT_HALF_HEIGHT
        B.x = Game.Bomber.Position.x+BOMBER_HIT_HALF_WIDTH
        B.y = Game.Bomber.Position.y+BOMBER_HIT_HALF_HEIGHT
        ExplosionPoseSave(DAMAGE_OBJECT_BOMBER,Game.Bomber.FlameTargetId,0,A,B,-1)
    endif
    for k = 0 to JumppodList.Length
        if JumppodList[k].Enabled = TRUE and JumppodList[k].Destroyed = FALSE
            ExplosionPoseSave(DAMAGE_OBJECT_JUMPPOD,JumppodList[k].FlameTargetId,0,JumppodList[k].Lower.CollisionData.Position1,JumppodList[k].Lower.CollisionData.Position2,-1)
            ExplosionPoseSave(DAMAGE_OBJECT_JUMPPOD,JumppodList[k].FlameTargetId,1,JumppodList[k].Upper.CollisionData.Position1,JumppodList[k].Upper.CollisionData.Position2,-1)
        endif
    next k
endfunction

// Interpolate the footprint and wave at the same instant. Subdivide by
// relative travel, not frame count. Radial swept interval per substep also
// handles a zero-width front crossing between samples.
function ExplosionWaveShape(E ref as TExplosion,A ref as TPosition,B ref as TPosition,R as float)
    local k as integer
    local n as integer
    local Slot as integer
    local T as float
    local PrevT as float
    local P as TPosition
    local Q as TPosition
    local OldA as TPosition
    local OldB as TPosition
    local OldR as float
    local Radius as float
    local Outer as float
    local Inner as float
    local NearD as float
    local FarD as float
    local PrevNear as float
    local PrevFar as float
    local PrevOuter as float
    local PrevInner as float
    local DX as float
    local DY as float
    local MoveDist as float
    local NearGap as float
    local FarGap as float
    local PrevNearGap as float
    local PrevFarGap as float
    local Entry as float
    local Leave as float
    local Alpha as float
    local ContactNear as float
    Slot = ExplosionPoseFind(E.TargetKind,E.TargetId,E.TargetZone)
    OldA = A
    OldB = B
    OldR = R
    if Slot >= 0
        OldA = ExplosionPreviousPose[Slot].MinPos
        OldB = ExplosionPreviousPose[Slot].MaxPos
        OldR = ExplosionPreviousPose[Slot].CircleRadius
    endif
    MoveDist = ExplosionMaxFloat(CalcRadius(OldA,A),CalcRadius(OldB,B))
    if R >= 0 then MoveDist = MoveDist+abs(R-OldR)
    n = ceil((MoveDist+E.ObjectData.Radius-E.WavePreviousRadius)/2.0)
    if n < 1 then n = 1
    // Newly spawned target has no historical path: only current annulus.
    if Slot < 0 then n = 1
    for k = 0 to n
        T = k*1.0/n
        if Slot < 0 then T = 1
        P.x = OldA.x+(A.x-OldA.x)*T
        P.y = OldA.y+(A.y-OldA.y)*T
        Q.x = OldB.x+(B.x-OldB.x)*T
        Q.y = OldB.y+(B.y-OldB.y)*T
        Outer = E.WavePreviousRadius+(E.ObjectData.Radius-E.WavePreviousRadius)*T
        Inner = ExplosionMaxFloat(0.0,Outer-E.Profile.WaveWidth)
        if R >= 0
            Radius = OldR+(R-OldR)*T
            NearD = CalcRadius(E.ObjectData.Position,P)
            FarD = NearD+Radius
            NearD = ExplosionMaxFloat(0.0,NearD-Radius)
        else
            DX = ExplosionMaxFloat(0.0,ExplosionMaxFloat(P.x-E.ObjectData.Position.x,E.ObjectData.Position.x-Q.x))
            DY = ExplosionMaxFloat(0.0,ExplosionMaxFloat(P.y-E.ObjectData.Position.y,E.ObjectData.Position.y-Q.y))
            NearD = sqrt(DX*DX+DY*DY)
            DX = ExplosionMaxFloat(abs(P.x-E.ObjectData.Position.x),abs(Q.x-E.ObjectData.Position.x))
            DY = ExplosionMaxFloat(abs(P.y-E.ObjectData.Position.y),abs(Q.y-E.ObjectData.Position.y))
            FarD = sqrt(DX*DX+DY*DY)
        endif
        NearGap = NearD-Outer
        FarGap = Inner-FarD
        if k = 0
            if NearGap <= 0 and FarGap <= 0
                E.ContactDistance = ExplosionMaxFloat(NearD,Inner)
                E.ContactTime = T
                exitfunction TRUE
            endif
        else
            // Intersect both linearized inequalities within this substep.
            Entry = 0
            Leave = 1
            if PrevNearGap > 0
                if NearGap > 0
                    Entry = 2
                else
                    Entry = PrevNearGap/(PrevNearGap-NearGap)
                endif
            else
                if NearGap > 0 then Leave = -PrevNearGap/(NearGap-PrevNearGap)
            endif
            if PrevFarGap > 0
                if FarGap > 0
                    Entry = 2
                else
                    Alpha = PrevFarGap/(PrevFarGap-FarGap)
                    Entry = ExplosionMaxFloat(Entry,Alpha)
                endif
            else
                if FarGap > 0
                    Alpha = -PrevFarGap/(FarGap-PrevFarGap)
                    Leave = ExplosionMinFloat(Leave,Alpha)
                endif
            endif
            if Entry <= Leave
                ContactNear = PrevNear+(NearD-PrevNear)*Entry
                E.ContactDistance = ExplosionMaxFloat(ContactNear,PrevInner+(Inner-PrevInner)*Entry)
                E.ContactTime = PrevT+(T-PrevT)*Entry
                exitfunction TRUE
            endif
        endif
        PrevT = T
        PrevNear = NearD
        PrevFar = FarD
        PrevOuter = Outer
        PrevInner = Inner
        PrevNearGap = NearGap
        PrevFarGap = FarGap
    next k
endfunction FALSE

function ExplosionWaveInterval(E ref as TExplosion,NearDist as float,FarDist as float)
    local Inner as float
    Inner = ExplosionMaxFloat(0.0,E.WavePreviousRadius-E.Profile.WaveWidth)
    if NearDist > E.ObjectData.Radius or FarDist < Inner then exitfunction FALSE
    E.ContactDistance = ExplosionMaxFloat(NearDist,Inner)
endfunction TRUE

function ExplosionContactDamage(E ref as TExplosion)
    local Amount as integer
    local Q as float
    local D as float
    Amount = E.Profile.Damage
    if E.Profile.DamageMode = EXPLOSION_MODE_WAVE and E.DesignRadius > 0
        Q = E.Profile.EdgePercent*0.01
        D = ExplosionMinFloat(E.DesignRadius,ExplosionMaxFloat(0.0,E.ContactDistance))
        Amount = floor(E.Profile.Damage/(1.0+(1.0/Q-1.0)*D/E.DesignRadius)+0.5)
        if E.Profile.Damage > 0 and Amount < 1 then Amount = 1
    endif
endfunction Amount

function ExplosionPointHits(E ref as TExplosion,P ref as TPosition)
    local Allowed as integer
    local D as float
    if E.Profile.DamageMode = EXPLOSION_MODE_WAVE
        D = CalcRadius(E.ObjectData.Position,P)
        Allowed = ExplosionWaveInterval(E,D,D)
        exitfunction Allowed
    endif
    if CalcRadius(E.ObjectData.Position,P) > E.ObjectData.Radius then exitfunction FALSE
    Allowed = ExplosionDamageAllowed(E,P)
endfunction Allowed

function ExplosionBoxHits(E ref as TExplosion,MinPos ref as TPosition,MaxPos ref as TPosition)
    local P as TPosition
    local X as float
    local Y as float
    local LeftX as float
    local RightX as float
    local TopY as float
    local BottomY as float
    local NearDist as float
    local FarX as float
    local FarY as float
    local FarDist as float
    local Hit as integer
    P = E.ObjectData.Position
    if P.x < MinPos.x then P.x = MinPos.x
    if P.x > MaxPos.x then P.x = MaxPos.x
    if P.y < MinPos.y then P.y = MinPos.y
    if P.y > MaxPos.y then P.y = MaxPos.y
    NearDist = CalcRadius(E.ObjectData.Position,P)
    if E.Profile.DamageMode = EXPLOSION_MODE_WAVE
        FarX = ExplosionMaxFloat(abs(MinPos.x-E.ObjectData.Position.x),abs(MaxPos.x-E.ObjectData.Position.x))
        FarY = ExplosionMaxFloat(abs(MinPos.y-E.ObjectData.Position.y),abs(MaxPos.y-E.ObjectData.Position.y))
        FarDist = sqrt(FarX*FarX+FarY*FarY)
        Hit = ExplosionWaveShape(E,MinPos,MaxPos,-1)
        exitfunction Hit
    endif
    if NearDist > E.ObjectData.Radius then exitfunction FALSE
    if ExplosionDamageAllowed(E,P) then exitfunction TRUE
    LeftX = ExplosionMaxFloat(MinPos.x,E.ObjectData.Position.x-E.ObjectData.Radius)
    RightX = ExplosionMinFloat(MaxPos.x,E.ObjectData.Position.x+E.ObjectData.Radius)
    TopY = ExplosionMaxFloat(MinPos.y,E.ObjectData.Position.y-E.ObjectData.Radius)
    BottomY = ExplosionMinFloat(MaxPos.y,E.ObjectData.Position.y+E.ObjectData.Radius)
    Y = TopY
    repeat
        X = LeftX
        repeat
            P.x = X
            P.y = Y
            if ExplosionPointHits(E,P) then exitfunction TRUE
            if X >= RightX then exit
            X = ExplosionMinFloat(X+2,RightX)
        until X > RightX
        if Y >= BottomY then exit
        Y = ExplosionMinFloat(Y+2,BottomY)
    until Y > BottomY
endfunction FALSE

function ExplosionCircleHits(E ref as TExplosion,C ref as TPosition,R as float)
    local D as float
    local P as TPosition
    local X as float
    local Y as float
    local LeftX as float
    local RightX as float
    local TopY as float
    local BottomY as float
    local Hit as integer
    D = CalcRadius(E.ObjectData.Position,C)
    if E.Profile.DamageMode = EXPLOSION_MODE_WAVE
        Hit = ExplosionWaveShape(E,C,C,R)
        exitfunction Hit
    endif
    if D > E.ObjectData.Radius+R then exitfunction FALSE
    P = E.ObjectData.Position
    if D > R and D > 0
        P.x = C.x+(E.ObjectData.Position.x-C.x)*R/D
        P.y = C.y+(E.ObjectData.Position.y-C.y)*R/D
    endif
    if ExplosionPointHits(E,P) then exitfunction TRUE
    LeftX = ExplosionMaxFloat(C.x-R,E.ObjectData.Position.x-E.ObjectData.Radius)
    RightX = ExplosionMinFloat(C.x+R,E.ObjectData.Position.x+E.ObjectData.Radius)
    TopY = ExplosionMaxFloat(C.y-R,E.ObjectData.Position.y-E.ObjectData.Radius)
    BottomY = ExplosionMinFloat(C.y+R,E.ObjectData.Position.y+E.ObjectData.Radius)
    Y = TopY
    repeat
        X = LeftX
        repeat
            P.x = X
            P.y = Y
            if (X-C.x)*(X-C.x)+(Y-C.y)*(Y-C.y) <= R*R
                if ExplosionPointHits(E,P) then exitfunction TRUE
            endif
            if X >= RightX then exit
            X = ExplosionMinFloat(X+2,RightX)
        until X > RightX
        if Y >= BottomY then exit
        Y = ExplosionMinFloat(Y+2,BottomY)
    until Y > BottomY
endfunction FALSE

// Use the existing deployed-component point predicate at interpolated poses.
// Sample the radial distance of the actual exposed footprint, not its bounding box.
function ExplosionFlarakRadial(E ref as TExplosion,F ref as TFlarak,World ref as TWorld,Bounds ref as TExplosionRadialBounds)
    local IX as integer
    local IY as integer
    local P as TPosition
    local D as float
    local Found as integer
    local G as TFlarakPointGeometry
    Bounds.NearDistance = 999999
    Bounds.FarDistance = 0
    FlarakPreparePointGeometry(F,G)
    if G.Active = FALSE then exitfunction FALSE
    for IX = -23 to 23
        P.x = F.WorldX+IX*2
        for IY = -28 to 20
            P.y = F.WorldY+IY*2
            if FlarakPreparedPointHits(G,P.x,P.y)
                D = CalcRadius(E.ObjectData.Position,P)
                Bounds.NearDistance = ExplosionMinFloat(Bounds.NearDistance,D)
                Bounds.FarDistance = ExplosionMaxFloat(Bounds.FarDistance,D)
                Found = TRUE
            endif
        next IY
    next IX
endfunction Found

function ExplosionWaveFlarak(E ref as TExplosion,F ref as TFlarak,World ref as TWorld)
    local Old as TFlarak
    local Pose as TFlarak
    local k as integer
    local Slot as integer
    local n as integer
    local T as float
    local AngleDelta as float
    local Travel as float
    local Outer as float
    local Inner as float
    local Bounds as TExplosionRadialBounds
    local PrevNearGap as float
    local PrevFarGap as float
    local NearGap as float
    local FarGap as float
    local PrevNear as float
    local PrevInner as float
    local PrevValid as integer
    local Entry as float
    local Leave as float
    local Alpha as float
    Slot = -1
    Old = F
    for k = 0 to ExplosionPreviousFlarak.Length
        if ExplosionPreviousFlarak[k].FlameTargetId = F.FlameTargetId
            Slot = k
            Old = ExplosionPreviousFlarak[k]
            exit
        endif
    next k
    // Conservative broad phase for the entire translated footprint.
    if E.ObjectData.Position.x+E.ObjectData.Radius < ExplosionMinFloat(Old.WorldX,F.WorldX)-46 then exitfunction FALSE
    if E.ObjectData.Position.x-E.ObjectData.Radius > ExplosionMaxFloat(Old.WorldX,F.WorldX)+46 then exitfunction FALSE
    if E.ObjectData.Position.y+E.ObjectData.Radius < ExplosionMinFloat(Old.WorldY,F.WorldY)-56 then exitfunction FALSE
    if E.ObjectData.Position.y-E.ObjectData.Radius > ExplosionMaxFloat(Old.WorldY,F.WorldY)+40 then exitfunction FALSE
    AngleDelta = F.CurrentLauncherAngle-Old.CurrentLauncherAngle
    while AngleDelta > 180
        AngleDelta = AngleDelta-360
    endwhile
    while AngleDelta < -180
        AngleDelta = AngleDelta+360
    endwhile
    Travel = abs(F.WorldX-Old.WorldX)+abs(F.WorldY-Old.WorldY)+abs(AngleDelta)*0.8+abs(F.CurrentFrame-Old.CurrentFrame)*4
    n = ceil((Travel+E.ObjectData.Radius-E.WavePreviousRadius)/2.0)
    if n < 1 then n = 1
    if Slot < 0 then n = 1
    for k = 0 to n
        T = k*1.0/n
        if Slot < 0 then T = 1
        Pose = F
        Pose.WorldX = Old.WorldX+(F.WorldX-Old.WorldX)*T
        Pose.WorldY = Old.WorldY+(F.WorldY-Old.WorldY)*T
        Pose.CurrentLauncherAngle = Old.CurrentLauncherAngle+AngleDelta*T
        Pose.CurrentFrame = floor(Old.CurrentFrame+(F.CurrentFrame-Old.CurrentFrame)*T+0.5)
        Pose.NowMs = floor(Old.NowMs+(F.NowMs-Old.NowMs)*T+0.5)
        Outer = E.WavePreviousRadius+(E.ObjectData.Radius-E.WavePreviousRadius)*T
        Inner = ExplosionMaxFloat(0.0,Outer-E.Profile.WaveWidth)
        if ExplosionFlarakRadial(E,Pose,World,Bounds)
            NearGap = Bounds.NearDistance-Outer
            FarGap = Inner-Bounds.FarDistance
            if PrevValid = TRUE
                Entry = 0
                Leave = 1
                if PrevNearGap > 0
                    if NearGap > 0
                        Entry = 2
                    else
                        Entry = PrevNearGap/(PrevNearGap-NearGap)
                    endif
                else
                    if NearGap > 0 then Leave = -PrevNearGap/(NearGap-PrevNearGap)
                endif
                if PrevFarGap > 0
                    if FarGap > 0
                        Entry = 2
                    else
                        Alpha = PrevFarGap/(PrevFarGap-FarGap)
                        Entry = ExplosionMaxFloat(Entry,Alpha)
                    endif
                else
                    if FarGap > 0 then Leave = ExplosionMinFloat(Leave,-PrevFarGap/(FarGap-PrevFarGap))
                endif
                if Entry <= Leave
                    E.ContactDistance = ExplosionMaxFloat(PrevNear+(Bounds.NearDistance-PrevNear)*Entry,PrevInner+(Inner-PrevInner)*Entry)
                    E.ContactTime = (k-1+Entry)*1.0/n
                    if Slot < 0 then E.ContactTime = 1
                    exitfunction TRUE
                endif
            else
                if NearGap <= 0 and FarGap <= 0
                    E.ContactDistance = ExplosionMaxFloat(Bounds.NearDistance,Inner)
                    E.ContactTime = T
                    exitfunction TRUE
                endif
            endif
            PrevValid = TRUE
            PrevNearGap = NearGap
            PrevFarGap = FarGap
            PrevNear = Bounds.NearDistance
            PrevInner = Inner
        else
            PrevValid = FALSE
        endif
    next k
endfunction FALSE

// Keep both legacy predicates independently: squared-distance area gate
// and CalcRadius/platform protection can round differently at the edge.
// Exact, target-relative 2px samples, in the existing four-pass order.
// A cache belongs to one Flak slot in one ExplosionCollideFlaraks call.
// Never cache a damage decision, hit eligibility or explosion state.
type TExplosionRasterSample
    IX as integer
    IY as integer
    Point as TPosition
endtype

type TExplosionFlarakRasterCache
    Seen as integer
    Built as integer
    TargetId as integer
    FrameIndex as integer
    Variant as integer
    PoseX as float
    PoseY as float
    PoseAngle as float
    PoseNowMs as integer
    PoseRiseMs as integer
    FlakSpriteId as integer
    Samples as TExplosionRasterSample[-1]
endtype

function ExplosionRasterPoseMatches(Cache ref as TExplosionFlarakRasterCache,F ref as TFlarak)
    if Cache.Seen = FALSE then exitfunction FALSE
    if Cache.TargetId <> F.FlameTargetId or Cache.FrameIndex <> F.CurrentFrame or Cache.Variant <> F.Variant then exitfunction FALSE
    if Cache.PoseX <> F.WorldX or Cache.PoseY <> F.WorldY or Cache.PoseAngle <> F.CurrentLauncherAngle then exitfunction FALSE
    if Cache.PoseNowMs <> F.NowMs or Cache.PoseRiseMs <> F.FlakRiseStartMs or Cache.FlakSpriteId <> ProtoFlarak.FlakSprite then exitfunction FALSE
endfunction TRUE

function ExplosionRasterRememberPose(Cache ref as TExplosionFlarakRasterCache,F ref as TFlarak)
    Cache.Seen = TRUE
    Cache.Built = FALSE
    Cache.TargetId = F.FlameTargetId
    Cache.FrameIndex = F.CurrentFrame
    Cache.Variant = F.Variant
    Cache.PoseX = F.WorldX
    Cache.PoseY = F.WorldY
    Cache.PoseAngle = F.CurrentLauncherAngle
    Cache.PoseNowMs = F.NowMs
    Cache.PoseRiseMs = F.FlakRiseStartMs
    Cache.FlakSpriteId = ProtoFlarak.FlakSprite
    Cache.Samples.Length = -1
endfunction

function ExplosionRasterBuild(Cache ref as TExplosionFlarakRasterCache,F ref as TFlarak,MinIX as integer,MaxIX as integer,MinIY as integer,MaxIY as integer)
    local G as TFlarakPointGeometry
    local Sample as TExplosionRasterSample
    local PassIndex as integer
    local OffsetX as integer
    local OffsetY as integer
    local GridX as integer
    local GridY as integer
    local LastGridX as integer
    local LastGridY as integer
    FlarakPreparePointGeometry(F,G)
    Cache.Samples.Length = -1
    for PassIndex = 0 to 3
        OffsetX = Floor(PassIndex/2.0)
        OffsetY = PassIndex-OffsetX*2
        LastGridX = Floor((MaxIX-MinIX-OffsetX)/2.0)
        LastGridY = Floor((MaxIY-MinIY-OffsetY)/2.0)
        for GridX = 0 to LastGridX
            Sample.IX = MinIX+OffsetX+GridX*2
            Sample.Point.x = F.WorldX+Sample.IX*2
            for GridY = 0 to LastGridY
                Sample.IY = MinIY+OffsetY+GridY*2
                Sample.Point.y = F.WorldY+Sample.IY*2
                if FlarakPreparedPointHits(G,Sample.Point.x,Sample.Point.y)
                    Cache.Samples.Insert(Sample)
                endif
            next GridY
        next GridX
    next PassIndex
    Cache.Built = TRUE
endfunction

// Area/clip Flak damage witness only. Both predicates are pure.
// Reject a platform-shadowed point before the expensive legacy radius
// calculation; retain the exact old comparison and distance expression.
// Wave processing and the independent area witness are unchanged.
function ExplosionFlarakDamagePointHits(E ref as TExplosion,P ref as TPosition)
    if ExplosionDamageAllowed(E,P) = FALSE then exitfunction FALSE
    if CalcRadius(E.ObjectData.Position,P) > E.ObjectData.Radius then exitfunction FALSE
endfunction TRUE

function ExplosionRasterSamplesHit(E ref as TExplosion,Cache ref as TExplosionFlarakRasterCache,XWindow ref as TRasterAxisWindow2,YWindow ref as TRasterAxisWindow2)
    local k as integer
    local P as TPosition
    local R as float
    local CX as float
    local CY as float
    local RadiusSquared as float
    local AreaFound as integer
    local DamageFound as integer
    R = E.ObjectData.Radius
    CX = E.ObjectData.Position.x
    CY = E.ObjectData.Position.y
    RadiusSquared = R*R
    if E.LimitDamageBelowY = FALSE then DamageFound = TRUE
    for k = 0 to Cache.Samples.Length
        if Cache.Samples[k].IX >= XWindow.FirstIndex and Cache.Samples[k].IX <= XWindow.LastIndex and Cache.Samples[k].IY >= YWindow.FirstIndex and Cache.Samples[k].IY <= YWindow.LastIndex
            P.x = Cache.Samples[k].Point.x
            P.y = Cache.Samples[k].Point.y
            // Preserve both independent legacy witnesses, including their
            // different squared-radius vs CalcRadius rounding.
            if AreaFound = FALSE
                if P.x >= CX-R and P.x <= CX+R and P.y >= CY-R and P.y <= CY+R
                    if (P.x-CX)*(P.x-CX)+(P.y-CY)*(P.y-CY) <= RadiusSquared then AreaFound = TRUE
                endif
            endif
            if DamageFound = FALSE
                if ExplosionFlarakDamagePointHits(E,P) then DamageFound = TRUE
            endif
            if AreaFound = TRUE and DamageFound = TRUE then exitfunction TRUE
        endif
    next k
endfunction FALSE

function ExplosionAreaFlarakHitsCached(E ref as TExplosion,F ref as TFlarak,Cache ref as TExplosionFlarakRasterCache)
    local IX as integer
    local IY as integer
    local PassIndex as integer
    local OffsetX as integer
    local OffsetY as integer
    local GridX as integer
    local GridY as integer
    local StartIX as integer
    local StartIY as integer
    local LastGridX as integer
    local LastGridY as integer
    local BaseIX as integer
    local BaseIY as integer
    local FullMaxIX as integer
    local FullMaxIY as integer
    local XWindow as TRasterAxisWindow2
    local YWindow as TRasterAxisWindow2
    local ClipRadius as float
    local MinIX as integer
    local MaxIX as integer
    local MinIY as integer
    local MaxIY as integer
    local P as TPosition
    local R as float
    local CX as float
    local CY as float
    local RadiusSquared as float
    local AreaFound as integer
    local DamageFound as integer
    local G as TFlarakPointGeometry
    R = E.ObjectData.Radius
    CX = E.ObjectData.Position.x
    CY = E.ObjectData.Position.y
    if R <= 0 then exitfunction FALSE
    // Same broad phase as FlarakAreaHits.
    if CX+R < F.WorldX-45 or CX-R > F.WorldX+45 then exitfunction FALSE
    if CY+R < F.WorldY-55 or CY-R > F.WorldY+40 then exitfunction FALSE
    if F.Enabled = FALSE or F.Destroyed = TRUE or F.CurrentFrame <= 1 then exitfunction FALSE
    RadiusSquared = R*R
    // An unclipped explosion only needs the original area predicate.
    if E.LimitDamageBelowY = FALSE then DamageFound = TRUE
    MinIX = -23
    MaxIX = 23
    MinIY = -28
    MaxIY = 20
    // All deployed shapes lie within 26px of the pivot (see FlarakCircleHits).
    // Keep an extra lattice step and use the full old bounds for unusual
    // poses/coordinates. The partially exposed stem is even smaller.
    if Abs(F.WorldX) < 1000000 and Abs(F.WorldY) < 1000000
        if F.CurrentFrame = 5
            MinIX = -14
            MaxIX = 14
            MinIY = -14
            MaxIY = 14
        endif
        if F.CurrentFrame >= 2 and F.CurrentFrame <= 4
            MinIX = -4
            MaxIX = 4
            MinIY = -1
            MaxIY = 8
        endif
    endif
    BaseIX = MinIX
    BaseIY = MinIY
    FullMaxIX = MaxIX
    FullMaxIY = MaxIY
    XWindow.FirstIndex = MinIX
    XWindow.LastIndex = MaxIX
    YWindow.FirstIndex = MinIY
    YWindow.LastIndex = MaxIY
    // Area uses the exact old AABB. Clipped explosions also need the
    // independent CalcRadius witness; allow a conservative 2px margin
    // for its sqrt/power rounding. Outside the bounded coordinate regime,
    // leave that path's original window unchanged.
    if E.LimitDamageBelowY = FALSE
        RasterClipAxis2(XWindow,F.WorldX,CX-R,CX+R)
        RasterClipAxis2(YWindow,F.WorldY,CY-R,CY+R)
    else
        if Abs(F.WorldX) < 1000000 and Abs(F.WorldY) < 1000000 and Abs(CX) < 1000000 and Abs(CY) < 1000000 and R < 1000000
            ClipRadius = R+2.0
            RasterClipAxis2(XWindow,F.WorldX,CX-ClipRadius,CX+ClipRadius)
            RasterClipAxis2(YWindow,F.WorldY,CY-ClipRadius,CY+ClipRadius)
        endif
    endif
    MinIX = XWindow.FirstIndex
    MaxIX = XWindow.LastIndex
    MinIY = YWindow.FirstIndex
    MaxIY = YWindow.LastIndex
    if MinIX > MaxIX or MinIY > MaxIY then exitfunction FALSE
    // Do not pay for a complete mask on the first relevant pair.
    // The second relevant pair for this exact pose builds it lazily.
    if ExplosionRasterPoseMatches(Cache,F)
        if Cache.Built = FALSE then ExplosionRasterBuild(Cache,F,BaseIX,FullMaxIX,BaseIY,FullMaxIY)
        if ExplosionRasterSamplesHit(E,Cache,XWindow,YWindow) then exitfunction TRUE
        exitfunction FALSE
    endif
    ExplosionRasterRememberPose(Cache,F)
    FlarakPreparePointGeometry(F,G)
    if G.Active = FALSE then exitfunction FALSE
    // Four disjoint 4px sublattices exactly partition the old 2px raster.
    // First try the coarse grid. A miss is never final until all remaining
    // points have been checked. Keep independent witnesses across passes.
    for PassIndex = 0 to 3
        OffsetX = floor(PassIndex/2.0)
        OffsetY = PassIndex-OffsetX*2
        // Retain the old coarse-grid parity after clipping the window.
        StartIX = BaseIX+OffsetX+2*Ceil((MinIX-BaseIX-OffsetX)/2.0)
        StartIY = BaseIY+OffsetY+2*Ceil((MinIY-BaseIY-OffsetY)/2.0)
        LastGridX = floor((MaxIX-StartIX)/2.0)
        LastGridY = floor((MaxIY-StartIY)/2.0)
        for GridX = 0 to LastGridX
            IX = StartIX+GridX*2
            P.x = F.WorldX+IX*2
            for GridY = 0 to LastGridY
                IY = StartIY+GridY*2
                P.y = F.WorldY+IY*2
                if DamageFound = TRUE
                    // Normal explosion, or clipped damage already proven.
                    // Preserve the original AABB and squared-radius checks.
                    if P.x >= CX-R and P.x <= CX+R and P.y >= CY-R and P.y <= CY+R
                        if (P.x-CX)*(P.x-CX)+(P.y-CY)*(P.y-CY) <= RadiusSquared
                            if FlarakPreparedPointHits(G,P.x,P.y) then exitfunction TRUE
                        endif
                    endif
                else
                    if FlarakPreparedPointHits(G,P.x,P.y)
                        if AreaFound = FALSE
                            if P.x >= CX-R and P.x <= CX+R and P.y >= CY-R and P.y <= CY+R
                                if (P.x-CX)*(P.x-CX)+(P.y-CY)*(P.y-CY) <= RadiusSquared then AreaFound = TRUE
                            endif
                        endif
                        if ExplosionFlarakDamagePointHits(E,P) then DamageFound = TRUE
                        if AreaFound = TRUE and DamageFound = TRUE then exitfunction TRUE
                    endif
                endif
            next GridY
        next GridX
    next PassIndex
endfunction FALSE

// Standalone callers use the original single-pair adaptive path.
function ExplosionAreaFlarakHits(E ref as TExplosion,F ref as TFlarak)
    local Cache as TExplosionFlarakRasterCache
    local Found as integer
    Found = ExplosionAreaFlarakHitsCached(E,F,Cache)
endfunction Found

function ExplosionFlarakHits(E ref as TExplosion,F ref as TFlarak,World ref as TWorld)
    local R as float
    local Found as integer
    R = E.ObjectData.Radius
    if E.Profile.DamageMode = EXPLOSION_MODE_WAVE
        Found = ExplosionWaveFlarak(E,F,World)
        exitfunction Found
    endif
    Found = ExplosionAreaFlarakHits(E,F)
endfunction Found

function ExplosionCollideSonec(ExplosionList ref as TExplosionList,Sonec ref as TSonec,Shield ref as TShield,Now as integer)

    local i as integer
    local CircleIndex as integer
    local C as TPosition
    local Hit as integer
    local BestDistance as float
    local BestTime as float

    for i = 0 to ExplosionList.Explosion.Length
        if Sonec.Health.State > 0 and ExplosionActiveArea(ExplosionList.Explosion[i])
            if ExplosionMeasureEnabled = TRUE and ExplosionList.Explosion[i].MeasureSession = ExplosionMeasureSession
                ExplosionList.Explosion[i].MeasureChecks = ExplosionList.Explosion[i].MeasureChecks + 1
            endif
            Hit = FALSE
            BestDistance = ExplosionList.Explosion[i].DesignRadius+1
            BestTime = 2
            C.x = Sonec.ObjectData.Position.x
            for CircleIndex = 0 to 1
                C.y = SonecHitCircleY(Sonec,CircleIndex)
                ExplosionList.Explosion[i].TargetKind = DAMAGE_OBJECT_SONEC
                ExplosionList.Explosion[i].TargetId = 0
                ExplosionList.Explosion[i].TargetZone = CircleIndex
                if ExplosionCircleHits(ExplosionList.Explosion[i],C,SonecHitCircleRadius(Sonec))
                    Hit = TRUE
                    if ExplosionList.Explosion[i].ContactTime < BestTime
                        BestTime = ExplosionList.Explosion[i].ContactTime
                        BestDistance = ExplosionList.Explosion[i].ContactDistance
                    endif
                endif
            next CircleIndex
            if Hit = TRUE
                ExplosionList.Explosion[i].ContactDistance = BestDistance
                ExplosionList.Explosion[i].ContactTime = BestTime
                if ExplosionAcceptHit(ExplosionList.Explosion[i],DAMAGE_OBJECT_SONEC,0,0,Now)
                    if ExplosionMeasureEnabled = TRUE and ExplosionList.Explosion[i].MeasureSession = ExplosionMeasureSession
                        ExplosionList.Explosion[i].MeasureHits = ExplosionList.Explosion[i].MeasureHits + 1
                    endif
                    if ExplosionMeasureEnabled = TRUE and ExplosionList.Explosion[i].MeasureSession = ExplosionMeasureSession
                        ExplosionList.Explosion[i].MeasureDamage = ExplosionList.Explosion[i].MeasureDamage + ExplosionContactDamage(ExplosionList.Explosion[i])
                    endif
                    local HealthBeforeHit as integer
    local DamageResult as TDamageResult
                    HealthBeforeHit = Sonec.Health.State
                    DamageApplySonec(Sonec,Shield,ExplosionContactDamage(ExplosionList.Explosion[i]),ExplosionList.Explosion[i].BulletData.DamageOrigin,0,Now,DamageResult)
                    if Sonec.Health.State < HealthBeforeHit then SonecHitFlashUntil = Now + SONEC_HIT_FLASH_MS
                endif
            endif
        endif
    next i

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ExplosionCollideChest(ExplosionList ref as TExplosionList,ChestList ref as TChestList,Now as integer)
	
	local i as integer
	local k as integer
	local Radius as float

	for i = 0 to ExplosionList.Explosion.Length
		if ExplosionActiveArea(ExplosionList.Explosion[i])
			for k = 0 to ChestList.Chest.Length
				if ChestList.Chest[k].Enabled = TRUE and ChestList.Chest[k].Health.State > 0
					ExplosionList.Explosion[i].TargetKind = DAMAGE_OBJECT_CHEST
					ExplosionList.Explosion[i].TargetId = ChestList.Chest[k].FlameTargetId
					ExplosionList.Explosion[i].TargetZone = 0
					if ExplosionBoxHits(ExplosionList.Explosion[i],ChestList.Chest[k].CollisionData.Position1,ChestList.Chest[k].CollisionData.Position2)
						if ExplosionAcceptHit(ExplosionList.Explosion[i],DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId,0,Now)
							if ExplosionMeasureEnabled = TRUE and ExplosionList.Explosion[i].MeasureSession = ExplosionMeasureSession
							    ExplosionList.Explosion[i].MeasureChestHits = ExplosionList.Explosion[i].MeasureChestHits + 1
							endif
							DamageApplyDelayedHealth(ChestList.Chest[k].Health,ExplosionContactDamage(ExplosionList.Explosion[i]),ExplosionList.Explosion[i].BulletData.DamageOrigin,DAMAGE_OBJECT_CHEST,ChestList.Chest[k].FlameTargetId)
						endif
					endif
				endif
			next k
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ExplosionCollideOrb(ExplosionList ref as TExplosionList,OrbList ref as TOrbList,Now as integer)
	
	local i as integer
	local k as integer
	local Radius as float

	for i = 0 to ExplosionList.Explosion.Length
		if ExplosionActiveArea(ExplosionList.Explosion[i])
			for k = 0 to OrbList.Orb.Length
				if OrbList.Orb[k].Enabled = TRUE and OrbList.Orb[k].Health.State > 0
					ExplosionList.Explosion[i].TargetKind = DAMAGE_OBJECT_ORB
					ExplosionList.Explosion[i].TargetId = OrbList.Orb[k].FlameTargetId
					ExplosionList.Explosion[i].TargetZone = 0
					if ExplosionBoxHits(ExplosionList.Explosion[i],OrbList.Orb[k].CollisionData.Position1,OrbList.Orb[k].CollisionData.Position2)
						if ExplosionAcceptHit(ExplosionList.Explosion[i],DAMAGE_OBJECT_ORB,OrbList.Orb[k].FlameTargetId,0,Now)
							if ExplosionMeasureEnabled = TRUE and ExplosionList.Explosion[i].MeasureSession = ExplosionMeasureSession
							    ExplosionList.Explosion[i].MeasureOrbHits = ExplosionList.Explosion[i].MeasureOrbHits + 1
							endif
							DamageApplyDelayedHealth(OrbList.Orb[k].Health,ExplosionContactDamage(ExplosionList.Explosion[i]),ExplosionList.Explosion[i].BulletData.DamageOrigin,DAMAGE_OBJECT_ORB,OrbList.Orb[k].FlameTargetId)
						endif
					endif
				endif
			next k
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// E1b: mine pools use independent per-explosion hit cooldowns.
// IsSimpleMine = 0 for intelligent mines, 1 for simple mine formations.
function ExplosionCollideMine(ExplosionList ref as TExplosionList,MineList ref as TMineList,IsSimpleMine as integer,Now as integer)
    local DamageTargetKind as integer
    DamageTargetKind = DAMAGE_OBJECT_SMART_MINE
    if IsSimpleMine = 1 then DamageTargetKind = DAMAGE_OBJECT_SIMPLE_MINE

	local i as integer
	local k as integer
	local Radius as float
	local HitAllowed as integer
	local HitNow as integer

	for i = 0 to ExplosionList.Explosion.Length
		if ExplosionActiveArea(ExplosionList.Explosion[i])
			for k = 0 to MineList.Mine.Length
				if MineList.Mine[k].Enabled = TRUE and MineList.Mine[k].Health.State > 0
					ExplosionList.Explosion[i].TargetKind = DamageTargetKind
					ExplosionList.Explosion[i].TargetId = MineList.Mine[k].FlameTargetId
					ExplosionList.Explosion[i].TargetZone = 0
					if ExplosionCircleHits(ExplosionList.Explosion[i],MineList.Mine[k].ObjectData.Position,MineList.Mine[k].ObjectData.Radius)
						if ExplosionAcceptHit(ExplosionList.Explosion[i],DamageTargetKind,MineList.Mine[k].FlameTargetId,0,Now)
							if ExplosionMeasureEnabled = TRUE and ExplosionList.Explosion[i].MeasureSession = ExplosionMeasureSession
							    ExplosionList.Explosion[i].MeasureMineHits = ExplosionList.Explosion[i].MeasureMineHits + 1
							endif
							DamageApplyDelayedHealth(MineList.Mine[k].Health,ExplosionContactDamage(ExplosionList.Explosion[i]),ExplosionList.Explosion[i].BulletData.DamageOrigin,DamageTargetKind,MineList.Mine[k].FlameTargetId)
						endif
					endif
				endif
			next k
		endif
	next i

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Explosion circle against the established Walker turret hit box.
// Each Walker has its own damage interval for this explosion.
function ExplosionCollideWalkers(ExplosionList ref as TExplosionList,WalkerList ref as TWalkerList,Now as integer)

	local i as integer
	local k as integer
	local NearestPoint as TPosition

	for i = 0 to ExplosionList.Explosion.Length
		if ExplosionActiveArea(ExplosionList.Explosion[i])
			for k = 0 to WalkerList.Walker.Length
				if WalkerList.Walker[k].Enabled = TRUE and WalkerList.Walker[k].Health.State > 0
					ExplosionList.Explosion[i].TargetKind = DAMAGE_OBJECT_WALKER
					ExplosionList.Explosion[i].TargetId = WalkerList.Walker[k].FlameTargetId
					ExplosionList.Explosion[i].TargetZone = 0
					if ExplosionBoxHits(ExplosionList.Explosion[i],WalkerList.Walker[k].WalkerCollisionData.Tower.Position1,WalkerList.Walker[k].WalkerCollisionData.Tower.Position2)
						if ExplosionAcceptHit(ExplosionList.Explosion[i],DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId,0,Now)
							DamageApplyDelayedHealth(WalkerList.Walker[k].Health,ExplosionContactDamage(ExplosionList.Explosion[i]),ExplosionList.Explosion[i].BulletData.DamageOrigin,DAMAGE_OBJECT_WALKER,WalkerList.Walker[k].FlameTargetId)
							WalkerList.Walker[k].HitFlashUntil = Now + 150
							ColorSet(WalkerList.Walker[k].WalkerSpriteData.Tower.Color,255,0,0,255)
						endif
					endif
				endif
			next k
		endif
	next i

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// D5b: each blast has its own cooldown for the single active drone.
// One independent cooldown per explosion and Flarak/Flak instance.
function ExplosionCollideFlaraks(ExplosionList ref as TExplosionList,Game ref as TGame,Now as integer)
    local i as integer
    local k as integer
    local R as float
    local Impact as TPosition
    local PerfKind as integer
    local Found as integer
    local RasterCaches as TExplosionFlarakRasterCache[-1]
    for i = 0 to ExplosionList.Explosion.Length
        if ExplosionActiveArea(ExplosionList.Explosion[i])
            R = ExplosionList.Explosion[i].ObjectData.Radius
            if R > 0
                if FramePerfActive = TRUE
                    // Classify by the actual geometry path, not the visual type.
                    PerfKind = 0
                    if ExplosionList.Explosion[i].LimitDamageBelowY = TRUE then PerfKind = 1
                    if ExplosionList.Explosion[i].Profile.DamageMode = EXPLOSION_MODE_WAVE then PerfKind = 2
                    DetailPerfStart(26+PerfKind)
                endif
                for k = 0 to FlarakList.Length
                    if FlarakList[k].Enabled = TRUE and FlarakList[k].Destroyed = FALSE
                        if ExplosionHitEligible(ExplosionList.Explosion[i],DAMAGE_OBJECT_FLARAK,FlarakList[k].FlameTargetId,0,Now)
                            if FramePerfActive = TRUE then DetailPerfBlastChecks[PerfKind] = DetailPerfBlastChecks[PerfKind]+1
                            if ExplosionList.Explosion[i].Profile.DamageMode = EXPLOSION_MODE_WAVE
                                Found = ExplosionFlarakHits(ExplosionList.Explosion[i],FlarakList[k],Game.World)
                            else
                                // Per-pass, per-slot lifetime: no persistent stale masks.
                                if RasterCaches.Length < FlarakList.Length then RasterCaches.Length = FlarakList.Length
                                Found = ExplosionAreaFlarakHitsCached(ExplosionList.Explosion[i],FlarakList[k],RasterCaches[k])
                            endif
                            if Found
                                if FramePerfActive = TRUE then DetailPerfBlastHits[PerfKind] = DetailPerfBlastHits[PerfKind]+1
                                if ExplosionAcceptHit(ExplosionList.Explosion[i],DAMAGE_OBJECT_FLARAK,FlarakList[k].FlameTargetId,0,Now)
                                    FlarakApplyDamage(FlarakList[k],Game,ExplosionContactDamage(ExplosionList.Explosion[i]),Now,ExplosionList.Explosion[i].BulletData.DamageOrigin)
                                endif
                            endif
                        endif
                    endif
                next k
                if FramePerfActive = TRUE then DetailPerfEnd(26+PerfKind)
            endif
        endif
    next i
endfunction

function ExplosionCollideDrone(ExplosionList ref as TExplosionList,Drone ref as TDrone,Now as integer)
    local i as integer
    local MinPos as TPosition
    local MaxPos as TPosition
    for i = 0 to ExplosionList.Explosion.Length
        if Drone.Enabled = TRUE and ExplosionActiveArea(ExplosionList.Explosion[i])
            MinPos.x = Drone.Position.x-23
            MinPos.y = Drone.Position.y-15
            MaxPos.x = Drone.Position.x+23
            MaxPos.y = Drone.Position.y+15
            ExplosionList.Explosion[i].TargetKind = DAMAGE_OBJECT_DRONE
            ExplosionList.Explosion[i].TargetId = Drone.FlameTargetId
            ExplosionList.Explosion[i].TargetZone = 0
            if ExplosionBoxHits(ExplosionList.Explosion[i],MinPos,MaxPos)
                if ExplosionAcceptHit(ExplosionList.Explosion[i],DAMAGE_OBJECT_DRONE,Drone.FlameTargetId,0,Now)
                    DroneTakeDamage(Drone,ExplosionContactDamage(ExplosionList.Explosion[i]),ExplosionList.Explosion[i].BulletData.DamageOrigin)
                endif
            endif
        endif
    next i
endfunction

function ExplosionCollideBomber(Game ref as TGame,Now as integer)
    local i as integer
    local MinPos as TPosition
    local MaxPos as TPosition
    for i = 0 to Game.ExplosionList.Explosion.Length
        if Game.Bomber.Enabled = TRUE and ExplosionActiveArea(Game.ExplosionList.Explosion[i])
            MinPos.x = Game.Bomber.Position.x-BOMBER_HIT_HALF_WIDTH
            MinPos.y = Game.Bomber.Position.y-BOMBER_HIT_HALF_HEIGHT
            MaxPos.x = Game.Bomber.Position.x+BOMBER_HIT_HALF_WIDTH
            MaxPos.y = Game.Bomber.Position.y+BOMBER_HIT_HALF_HEIGHT
            Game.ExplosionList.Explosion[i].TargetKind = DAMAGE_OBJECT_BOMBER
            Game.ExplosionList.Explosion[i].TargetId = Game.Bomber.FlameTargetId
            Game.ExplosionList.Explosion[i].TargetZone = 0
            if ExplosionBoxHits(Game.ExplosionList.Explosion[i],MinPos,MaxPos)
                if ExplosionAcceptHit(Game.ExplosionList.Explosion[i],DAMAGE_OBJECT_BOMBER,Game.Bomber.FlameTargetId,0,Now)
                    BomberTakeDamage(Game.Bomber,Game,ExplosionContactDamage(Game.ExplosionList.Explosion[i]),Now,Game.ExplosionList.Explosion[i].BulletData.DamageOrigin)
                endif
            endif
        endif
    next i
endfunction

function ExplosionProcessAll(Game ref as TGame,Now as integer)
    if FramePerfActive = TRUE then DetailPerfStart(9)
    ExplosionAdvanceAll(Game.ExplosionList,Game.ProtoExplosion,Now)
    ExplosionFollowPlates(Game.ExplosionList,Game.PlateList,Game.World)
    ExplosionMoveAll(Game.ExplosionList,Game.World,Now)
    ShieldShapeTest(Game.Shield,Game.ProtoShield,Game.ExplosionList,Game.ProtoExplosion,Game.DebugText[0])
    ExplosionCollideSonec(Game.ExplosionList,Game.Sonec,Game.Shield,Now)
    ExplosionCollideChest(Game.ExplosionList,Game.ChestList,Now)
    ExplosionCollideOrb(Game.ExplosionList,Game.OrbList,Now)
    ExplosionCollideMine(Game.ExplosionList,Game.MineList,0,Now)
    ExplosionCollideMine(Game.ExplosionList,Game.SimpleMineList,1,Now)
    ExplosionCollideWalkers(Game.ExplosionList,Game.WalkerList,Now)
    ExplosionCollideDrone(Game.ExplosionList,Game.Drone,Now)
    if FramePerfActive = TRUE then DetailPerfStart(10)
    ExplosionCollideFlaraks(Game.ExplosionList,Game,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(10)
    JumppodCollideExplosions(Game,Now)
    ExplosionCollideBomber(Game,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(9)
endfunction

function ExplosionMove(Explosion ref as TExplosion,World ref as TWorld,Now as integer)
	
	if Explosion.Enabled = TRUE
		if TimeGetDelta(Explosion.ObjectData.MoveTimer,Now) > 0
			
			SpritePositionCalc(Explosion.SpriteData.Position,Explosion.ObjectData.Position,World.Position)
			
			Explosion.CollisionData.Position1.x = Explosion.ObjectData.Position.x - (Explosion.ObjectData.Size.Width  * 0.5)
			Explosion.CollisionData.Position1.y = Explosion.ObjectData.Position.y - (Explosion.ObjectData.Size.Height * 0.5)
			Explosion.CollisionData.Position2.x = Explosion.ObjectData.Position.x + (Explosion.ObjectData.Size.Width  * 0.5)
			Explosion.CollisionData.Position2.y = Explosion.ObjectData.Position.y + (Explosion.ObjectData.Size.Height * 0.5)
			
			TimeReset(Explosion.ObjectData.MoveTimer,Now)
			
		endif
	endif
		
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// B2f: keep a platform bomb blast attached to its moving impact platform.
// If the platform disappears, retain the last position rather than follow a reused slot.
function ExplosionFollowPlates(ExplosionList ref as TExplosionList,PlateList ref as TPlateList,World ref as TWorld)
    local i as integer
    local k as integer
    local DeltaX as float
    local DeltaY as float

    for i = 0 to ExplosionList.Explosion.Length
        if ExplosionList.Explosion[i].Enabled = TRUE and ExplosionList.Explosion[i].ImpactPlateIndex >= 0
            k = ExplosionList.Explosion[i].ImpactPlateIndex
            if k <= PlateList.Plate.Length and PlateList.Plate[k].Enabled = TRUE and PlateList.Plate[k].WeaponDepthId = ExplosionList.Explosion[i].ImpactPlateId
                DeltaX = PlateList.Plate[k].CollisionData.Position1.x-ExplosionList.Explosion[i].ImpactPlateLastX
                DeltaY = PlateList.Plate[k].CollisionData.Position1.y-ExplosionList.Explosion[i].ImpactPlateLastY
                ExplosionList.Explosion[i].ObjectData.Position.x = ExplosionList.Explosion[i].ObjectData.Position.x+DeltaX
                ExplosionList.Explosion[i].ObjectData.Position.y = ExplosionList.Explosion[i].ObjectData.Position.y+DeltaY
                ExplosionList.Explosion[i].ImpactPlateLeftX = ExplosionList.Explosion[i].ImpactPlateLeftX+DeltaX
                ExplosionList.Explosion[i].ImpactPlateRightX = ExplosionList.Explosion[i].ImpactPlateRightX+DeltaX
                ExplosionList.Explosion[i].DamageMaxY = ExplosionList.Explosion[i].DamageMaxY+DeltaY
                ExplosionList.Explosion[i].ImpactPlateLastX = PlateList.Plate[k].CollisionData.Position1.x
                ExplosionList.Explosion[i].ImpactPlateLastY = PlateList.Plate[k].CollisionData.Position1.y
                SpritePositionCalc(ExplosionList.Explosion[i].SpriteData.Position,ExplosionList.Explosion[i].ObjectData.Position,World.Position)
            else
                ExplosionList.Explosion[i].ImpactPlateIndex = -1
            endif
        endif
    next i
endfunction

// Ray from the blast center to target crosses the platform top.
// For a center on the top use a 1px limiting height to avoid division by zero.
function ExplosionDamageAllowed(Explosion ref as TExplosion,Target ref as TPosition)
    local Height as float
    local Fraction as float
    local CrossX as float
    if Explosion.LimitDamageBelowY = FALSE or Target.y <= Explosion.DamageMaxY then exitfunction TRUE
    Height = ExplosionMaxFloat(1.0,Explosion.DamageMaxY-Explosion.ObjectData.Position.y)
    Fraction = Height/(Height+Target.y-Explosion.DamageMaxY)
    CrossX = Explosion.ObjectData.Position.x+(Target.x-Explosion.ObjectData.Position.x)*Fraction
    if CrossX < Explosion.ImpactPlateLeftX or CrossX > Explosion.ImpactPlateRightX then exitfunction TRUE
endfunction FALSE

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function ExplosionMoveAll(ExplosionList ref as TExplosionList,World ref as TWorld,Now as integer)
    local i as integer
    local Reach as float
    local VisualReach as float
    for i = 0 to ExplosionList.Explosion.Length
        if ExplosionList.Explosion[i].Enabled = TRUE
            ExplosionMove(ExplosionList.Explosion[i],World,Now)
            // Visual bound is conservative for rotated rectangular sprites.
            Reach = 0
            if ExplosionList.Explosion[i].VisualActive = TRUE
                VisualReach = (ExplosionList.Explosion[i].ObjectData.Size.Width+ExplosionList.Explosion[i].ObjectData.Size.Height)*ExplosionList.Explosion[i].SpriteData.Scale
                Reach = VisualReach
            endif
            if ExplosionList.Explosion[i].DamageActive = TRUE and ExplosionList.Explosion[i].DesignRadius > Reach then Reach = ExplosionList.Explosion[i].DesignRadius
            if ExplosionList.Explosion[i].ObjectData.Position.x+Reach < World.Position.x then ExplosionDelete(ExplosionList,i)
        endif
    next i
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Both bomb layers use the same world-space shadow cone as damage.
function ExplosionDrawBombLayer(Sprite ref as TSprite,Explosion ref as TExplosion)
    local Height as float
    if Sprite.ID <= 0 then exitfunction
    if ExplosionBombShader > 0
        Height = ExplosionMaxFloat(1.0,Explosion.DamageMaxY-Explosion.ObjectData.Position.y)
        // Bomb sprites are centered and unrotated. UV coordinates reconstruct
        // the local pixel position without relying on framebuffer coordinates.
        SetShaderConstantByName(ExplosionBombShader,"bombGeometry",Explosion.ImpactPlateLeftX-Explosion.ObjectData.Position.x,Explosion.ImpactPlateRightX-Explosion.ObjectData.Position.x,Explosion.DamageMaxY-Explosion.ObjectData.Position.y,Height)
        // SpriteDraw applies the scale afterwards; supply original image size
        // through the sprite's tracked current scale.
        local W as float
        local H as float
        W = GetSpriteWidth(Sprite.ID)
        H = GetSpriteHeight(Sprite.ID)
        if Sprite.Data.Scale > 0
            W = W/Sprite.Data.Scale
            H = H/Sprite.Data.Scale
        endif
        SetShaderConstantByName(ExplosionBombShader,"bombVisual",W*Explosion.SpriteData.Scale,H*Explosion.SpriteData.Scale,8.0,0.0)
        SetSpriteShader(Sprite.ID,ExplosionBombShader)
        SpriteDraw(Sprite,Explosion.SpriteData)
        SetSpriteShader(Sprite.ID,0)
    else
        // A missing shader must not crash or mutate shared sprite state.
        SpriteDraw(Sprite,Explosion.SpriteData)
    endif
endfunction

function ExplosionDraw(Explosion ref as TExplosion,ProtoExplosion ref as TProtoExplosion)
    local WhiteFrame as integer
    local WhiteFrames as integer
    local RedFrames as integer
    if Explosion.Enabled = TRUE and Explosion.VisualActive = TRUE
        if Explosion.CompositeUpperVisual = TRUE
            WhiteFrames = ProtoExplosion.AnimExplosion[2].Length+1
            RedFrames = ProtoExplosion.AnimExplosion[1].Length+1
            WhiteFrame = floor(Explosion.AnimationData.Frame*WhiteFrames*1.0/RedFrames)
            if WhiteFrame >= WhiteFrames then WhiteFrame = WhiteFrames-1
            ExplosionDrawBombLayer(ProtoExplosion.AnimExplosion[1,Explosion.AnimationData.Frame].Sprite,Explosion)
            ExplosionDrawBombLayer(ProtoExplosion.AnimExplosion[2,WhiteFrame].Sprite,Explosion)
        else
            SpriteDraw(ProtoExplosion.AnimExplosion[Explosion.ExplosionType,Explosion.AnimationData.Frame].Sprite,Explosion.SpriteData)
        endif
    endif
endfunction

function ExplosionDrawAll(ExplosionList ref as TExplosionList,ProtoExplosion ref as TProtoExplosion)
	
	local i as integer
	
	for i = 0 to ExplosionList.Explosion.Length
		ExplosionDraw(ExplosionList.Explosion[i],ProtoExplosion)
	next i
	
endfunction
	
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

