// A5/J4: reusable world-space smoke; no gameplay collision or RNG calls.
// All owners share one set of particle parameters; only density differs.
#constant SMOKE_IMAGE_COUNT 6
#constant SMOKE_EMISSION_INTERVAL_MS 180
#constant SMOKE_EMISSION_JITTER_MS 40
#constant SMOKE_RAMP_MS 2200
#constant SMOKE_RAMP_START 0.15
#constant SMOKE_LIFE_MIN_MS 1800
#constant SMOKE_LIFE_MAX_MS 2700
#constant SMOKE_DRIFT_MIN_PX_S 12
#constant SMOKE_DRIFT_MAX_PX_S 28
#constant SMOKE_RISE_MIN_PX_S 24
#constant SMOKE_RISE_MAX_PX_S 42
#constant SMOKE_ROTATE_MIN_DEG_S -30
#constant SMOKE_ROTATE_MAX_DEG_S 30
#constant SMOKE_ALPHA_MIN 35
#constant SMOKE_ALPHA_MAX 75
#constant SMOKE_SIZE_MIN_PX 5
#constant SMOKE_SIZE_MAX_PX 25
#constant SMOKE_END_SIZE_FACTOR 7.5
#constant SMOKE_DENSITY_JUMPPOD 2
#constant SMOKE_DENSITY_LANDMINE 4
#constant SMOKE_DENSITY_FLAK 5
#constant SMOKE_DENSITY_FLARAK 5

type TSmokeParticle
    Enabled as integer
    ImageIndex as integer
    BirthMs as integer
    LifetimeMs as integer
    Origin as TPosition
    Velocity as TSpeed
    InitialAngle as float
    AngularSpeed as float
    InitialAlpha as integer
    InitialSize as float
    AgeFraction as float
    Position as TPosition
    Angle as float
    // G/H/I/J cached pool selection; no ownership of engine sprites.
    CacheSpriteID as integer
    CacheNextFraction as float
    // I/J precomputed animation intervals in normalized lifetime units.
    StepSizeIndex as integer
    StepAngleIndex as integer
    StepAngleDirection as integer
    StepNextSize as float
    StepNextAngle as float
    StepFine as float
    StepCoarse as float
    StepRotation as float
    // O/P reciprocal of the immutable lifetime in milliseconds.
    InvLifetimeMs as float
    // P-only flat copies of immutable motion inputs.
    OriginX as float
    OriginY as float
    VelocityX as float
    VelocityY as float
endtype

global SmokeParticles as TSmokeParticle[-1]
global SmokeSprites as integer[-1]
// Unscaled maximum image dimension; retain the source aspect ratio.
global SmokeSpriteNativeSize as float[-1]
// Center of the unscaled engine sprite, in virtual coordinates.
global SmokeSpritePivotX as float[-1]
global SmokeSpritePivotY as float[-1]
global SmokeLoadedCount as integer
global SmokeSessionID as integer
global SmokeVisualSeed as integer

// Smoke resource/draw modes: 0 old smoke images, 1 exact cloud textures,
// 2 same cloud textures with a quantized transform pool,
// 3 exact cloud textures with the identical pool allocated but unused,
// 4 exact cloud draw with the full pool lookup performed but not drawn,
// 5 identical exact draw, with a flat lookup of the same pooled sprite IDs,
// 6 identical exact draw, with a cached pool ID and next age threshold,
// 7 draw the actual cached pool sprite, retaining the exact fallback,
// 8 draw the same pool with precomputed incremental animation steps,
// 9 same step animation with a dedicated lean draw loop,
// 10 dedicated lean exact draw, retaining the same idle pool as mode 9,
// 11 direct-load single smoke image pool, same lean step draw as mode 9,
// 12 shared-image single smoke pool, otherwise identical to mode 11,
// 13 same cloud step pool as mode 9, without continuous angle updates,
// 14 same as mode 13, with a precomputed reciprocal lifetime,
// 15 same as mode 14, with flat motion input fields,
// 16 ordered dense particle array (Q, also the ordinary game default).
global SmokeExperimentMode as integer
global SmokeExperimentFailed as integer
global SmokeExperimentCount as integer
global SmokeExperimentPoolCount as integer
global SmokeExperimentBuildMs as integer
global SmokeExperimentLookupID as integer
global SmokeCloudSprites as integer[-1]
global SmokeCloudNative as float[-1]
global SmokeCloudPivotX as float[-1]
global SmokeCloudPivotY as float[-1]
global SmokeCloudPools as TSpriteTransformPool[-1]
// Non-owning ID table for modes 5 through 16. The pools above own the sprites.
global SmokePoolFlatIDs as integer[-1]
// Owned only by mode 12; release after all referencing sprites.
global SmokeExperimentSharedImageID as integer

function SmokeExperimentClear()
    local k as integer
    for k = 0 to SmokeCloudSprites.Length
        if SmokeCloudSprites[k] > 0 then DeleteSprite(SmokeCloudSprites[k])
    next k
    for k = 0 to SmokeCloudPools.Length
        SpriteTransformPoolClear(SmokeCloudPools[k])
    next k
    if SmokeExperimentSharedImageID > 0 then DeleteImage(SmokeExperimentSharedImageID)
    SmokeExperimentSharedImageID = 0
    SmokeCloudSprites.Length = -1
    SmokeCloudPools.Length = -1
    SmokePoolFlatIDs.Length = -1
    SmokeCloudNative.Length = -1
    SmokeCloudPivotX.Length = -1
    SmokeCloudPivotY.Length = -1
    SmokeExperimentMode = 0
    SmokeExperimentFailed = FALSE
    SmokeExperimentCount = 0
    SmokeExperimentPoolCount = 0
    SmokeExperimentBuildMs = 0
    SmokeExperimentLookupID = 0
endfunction

// L: separate ownership path. Load each small sprite directly from PNG.
// Retain all 528 slots, including upscaled sizes, for comparable geometry.
// The existing pool clear deletes each owned sprite exactly once.
function SmokeExperimentDirectSet()
    local StartMs as integer
    local SpriteID as integer
    local SizeIndex as integer
    local AngleIndex as integer
    local SlotIndex as integer
    local PixelSize as float
    local ScaleValue as float
    local PivotX as float
    local PivotY as float
    local FileName as string
    StartMs = GetMilliseconds()
    FileName = "/media/gfx/effects/smoke/smoke_1.png"
    if GetFileExists(FileName) = FALSE
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    SmokeCloudSprites.Length = 0
    SmokeCloudNative.Length = 0
    SmokeCloudPivotX.Length = 0
    SmokeCloudPivotY.Length = 0
    SmokeCloudPools.Length = 0
    SmokeCloudPools[0].SpriteIDs.Length = 527
    SmokePoolFlatIDs.Length = 527
    // Native pixel dimension is the developer's 100x100 test asset.
    SpriteID = LoadSprite(FileName)
    if SpriteID <= 0
        SmokeExperimentClear()
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    SmokeCloudSprites[0] = SpriteID
    SmokeCloudNative[0] = 100.0
    SmokeCloudPivotX[0] = GetSpriteWidth(SpriteID)*0.5
    SmokeCloudPivotY[0] = GetSpriteHeight(SpriteID)*0.5
    for SizeIndex = 0 to 43
        PixelSize = 5.0+SizeIndex*2.0
        if SizeIndex > 10 then PixelSize = 25.0+(SizeIndex-10)*5.0
        ScaleValue = PixelSize/100.0
        for AngleIndex = 0 to 11
            SpriteID = LoadSprite(FileName)
            if SpriteID <= 0
                SmokeExperimentClear()
                SmokeExperimentFailed = TRUE
                exitfunction
            endif
            SlotIndex = SizeIndex*12+AngleIndex
            SmokeCloudPools[0].SpriteIDs[SlotIndex] = SpriteID
            SmokePoolFlatIDs[SlotIndex] = SpriteID
            PivotX = GetSpriteWidth(SpriteID)*0.5
            PivotY = GetSpriteHeight(SpriteID)*0.5
            SetSpriteScaleByOffset(SpriteID,ScaleValue,ScaleValue)
            SetSpriteOffset(SpriteID,PivotX*ScaleValue,PivotY*ScaleValue)
            SetSpriteAngle(SpriteID,AngleIndex*30.0)
            SmokeExperimentPoolCount = SmokeExperimentPoolCount+1
        next AngleIndex
    next SizeIndex
    SmokeExperimentCount = 1
    SmokeExperimentMode = 11
    SmokeExperimentBuildMs = GetMilliseconds()-StartMs
endfunction

// M: repeat L with one explicitly owned shared image.
function SmokeExperimentSharedSet()
    local StartMs as integer
    local SpriteID as integer
    local SizeIndex as integer
    local AngleIndex as integer
    local SlotIndex as integer
    local PixelSize as float
    local ScaleValue as float
    local PivotX as float
    local PivotY as float
    local FileName as string
    StartMs = GetMilliseconds()
    FileName = "/media/gfx/effects/smoke/smoke_1.png"
    if GetFileExists(FileName) = FALSE
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    SmokeExperimentSharedImageID = LoadImage(FileName)
    if SmokeExperimentSharedImageID <= 0
        SmokeExperimentClear()
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    if GetImageWidth(SmokeExperimentSharedImageID) <> 100 or GetImageHeight(SmokeExperimentSharedImageID) <> 100
        SmokeExperimentClear()
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    SmokeCloudSprites.Length = 0
    SmokeCloudNative.Length = 0
    SmokeCloudPivotX.Length = 0
    SmokeCloudPivotY.Length = 0
    SmokeCloudPools.Length = 0
    SmokeCloudPools[0].SpriteIDs.Length = 527
    SmokePoolFlatIDs.Length = 527
    // Native pixel dimension is the developer's 100x100 test asset.
    SpriteID = CreateSprite(SmokeExperimentSharedImageID)
    if SpriteID <= 0
        SmokeExperimentClear()
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    SmokeCloudSprites[0] = SpriteID
    SmokeCloudNative[0] = 100.0
    SmokeCloudPivotX[0] = GetSpriteWidth(SpriteID)*0.5
    SmokeCloudPivotY[0] = GetSpriteHeight(SpriteID)*0.5
    for SizeIndex = 0 to 43
        PixelSize = 5.0+SizeIndex*2.0
        if SizeIndex > 10 then PixelSize = 25.0+(SizeIndex-10)*5.0
        ScaleValue = PixelSize/100.0
        for AngleIndex = 0 to 11
            SpriteID = CreateSprite(SmokeExperimentSharedImageID)
            if SpriteID <= 0
                SmokeExperimentClear()
                SmokeExperimentFailed = TRUE
                exitfunction
            endif
            SlotIndex = SizeIndex*12+AngleIndex
            SmokeCloudPools[0].SpriteIDs[SlotIndex] = SpriteID
            SmokePoolFlatIDs[SlotIndex] = SpriteID
            PivotX = GetSpriteWidth(SpriteID)*0.5
            PivotY = GetSpriteHeight(SpriteID)*0.5
            SetSpriteScaleByOffset(SpriteID,ScaleValue,ScaleValue)
            SetSpriteOffset(SpriteID,PivotX*ScaleValue,PivotY*ScaleValue)
            SetSpriteAngle(SpriteID,AngleIndex*30.0)
            SmokeExperimentPoolCount = SmokeExperimentPoolCount+1
        next AngleIndex
    next SizeIndex
    SmokeExperimentCount = 1
    SmokeExperimentMode = 12
    SmokeExperimentBuildMs = GetMilliseconds()-StartMs
endfunction

function SmokeExperimentSet(ProtoCloud ref as TProtoCloud,ModeIndex as integer)
    local k as integer
    local j as integer
    local ImageID as integer
    local SpriteID as integer
    local StartMs as integer
    SmokeExperimentClear()
    if ModeIndex = 0 then exitfunction
    if ModeIndex = 11
        SmokeExperimentDirectSet()
        exitfunction
    endif
    if ModeIndex = 12
        SmokeExperimentSharedSet()
        exitfunction
    endif
    StartMs = GetMilliseconds()
    SmokeCloudSprites.Length = ProtoCloud.AnimCloud.Length
    SmokeCloudNative.Length = ProtoCloud.AnimCloud.Length
    SmokeCloudPivotX.Length = ProtoCloud.AnimCloud.Length
    SmokeCloudPivotY.Length = ProtoCloud.AnimCloud.Length
    if ModeIndex = 2 or ModeIndex = 3 or ModeIndex = 4 or ModeIndex = 5 or ModeIndex = 6 or ModeIndex = 7 or ModeIndex = 8 or ModeIndex = 9 or ModeIndex = 10 or ModeIndex = 13 or ModeIndex = 14 or ModeIndex = 15 or ModeIndex = 16 then SmokeCloudPools.Length = ProtoCloud.AnimCloud.Length
    if ModeIndex = 5 or ModeIndex = 6 or ModeIndex = 7 or ModeIndex = 8 or ModeIndex = 9 or ModeIndex = 10 or ModeIndex = 13 or ModeIndex = 14 or ModeIndex = 15 or ModeIndex = 16 then SmokePoolFlatIDs.Length = (ProtoCloud.AnimCloud.Length+1)*528-1
    for k = 0 to ProtoCloud.AnimCloud.Length
        ImageID = ProtoCloud.AnimCloud[k].Image.ID
        if ImageID <= 0
            SmokeExperimentClear()
            SmokeExperimentFailed = TRUE
            exitfunction
        endif
        SpriteID = CreateSprite(ImageID)
        if SpriteID <= 0
            SmokeExperimentClear()
            SmokeExperimentFailed = TRUE
            exitfunction
        endif
        SmokeCloudSprites[k] = SpriteID
        SmokeCloudNative[k] = GetImageWidth(ImageID)
        if GetImageHeight(ImageID) > SmokeCloudNative[k] then SmokeCloudNative[k] = GetImageHeight(ImageID)
        if SmokeCloudNative[k] <= 0
            SmokeExperimentClear()
            SmokeExperimentFailed = TRUE
            exitfunction
        endif
        SmokeCloudPivotX[k] = GetSpriteWidth(SpriteID)*0.5
        SmokeCloudPivotY[k] = GetSpriteHeight(SpriteID)*0.5
        if ModeIndex = 2 or ModeIndex = 3 or ModeIndex = 4 or ModeIndex = 5 or ModeIndex = 6 or ModeIndex = 7 or ModeIndex = 8 or ModeIndex = 9 or ModeIndex = 10 or ModeIndex = 13 or ModeIndex = 14 or ModeIndex = 15 or ModeIndex = 16
            if SpriteTransformPoolBuild(SmokeCloudPools[k],ImageID,5,2,10,5,43,12) = FALSE
                SmokeExperimentClear()
                SmokeExperimentFailed = TRUE
                exitfunction
            endif
            if ModeIndex >= 5 and SmokeCloudPools[k].SpriteIDs.Length <> 527
                SmokeExperimentClear()
                SmokeExperimentFailed = TRUE
                exitfunction
            endif
            for j = 0 to SmokeCloudPools[k].SpriteIDs.Length
                if SmokeCloudPools[k].SpriteIDs[j] > 0 then SmokeExperimentPoolCount = SmokeExperimentPoolCount+1
                if ModeIndex >= 5 then SmokePoolFlatIDs[k*528+j] = SmokeCloudPools[k].SpriteIDs[j]
            next j
        endif
        SmokeExperimentCount = SmokeExperimentCount+1
    next k
    if SmokeExperimentCount <= 0
        SmokeExperimentClear()
        SmokeExperimentFailed = TRUE
        exitfunction
    endif
    SmokeExperimentMode = ModeIndex
    SmokeExperimentBuildMs = GetMilliseconds()-StartMs
endfunction

// Select the shared smoke resource bank only at a round boundary, after
// SmokeInit has removed all particles holding IDs from the previous bank.
// Keep a successful Q bank across ordinary restarts. A failed Q allocation
// falls back to the original bank until an explicit switch away and back.
function SmokePrepareRound(ProtoCloud ref as TProtoCloud,ModeIndex as integer)
    if ModeIndex = 0
        if SmokeExperimentMode <> 0 or SmokeExperimentFailed = TRUE then SmokeExperimentClear()
        exitfunction
    endif
    if SmokeExperimentMode = ModeIndex then exitfunction
    if SmokeExperimentMode = 0 and SmokeExperimentFailed = TRUE then exitfunction
    SmokeExperimentSet(ProtoCloud,ModeIndex)
endfunction

// Dedicated 16-bit full-period visual PRNG, with exact integer intermediates
// below 2^24. It never advances AGK's gameplay Random() sequence.
function SmokeRandomInt(MinValue as integer,MaxValue as integer)
    local Sample as integer
    Sample = SmokeVisualSeed*253+13849
    SmokeVisualSeed = Sample-65536*Floor(Sample/65536.0)
    Sample = MinValue+Floor(SmokeVisualSeed*(1.0/65536.0)*(MaxValue-MinValue+1))
endfunction Sample

function ProtoSmokeLoad()
    local Image as TImage
    local i as integer
    local SpriteID as integer
    local NativeSize as float
    SmokeLoadedCount = 0
    SmokeSprites.Length = SMOKE_IMAGE_COUNT-1
    SmokeSpriteNativeSize.Length = SMOKE_IMAGE_COUNT-1
    SmokeSpritePivotX.Length = SMOKE_IMAGE_COUNT-1
    SmokeSpritePivotY.Length = SMOKE_IMAGE_COUNT-1
    for i = 1 to SMOKE_IMAGE_COUNT
        Image.ID = 0
        Image.File.Path = "/media/gfx/effects/smoke"
        Image.File.Name = "smoke_"+Str(i)+".png"
        if ImageLoad(Image) = TRUE
            SpriteID = CreateSprite(Image.ID)
            if SpriteID > 0
                NativeSize = GetImageWidth(Image.ID)
                if GetImageHeight(Image.ID) > NativeSize then NativeSize = GetImageHeight(Image.ID)
                if NativeSize > 0
                    SmokeSprites[SmokeLoadedCount] = SpriteID
                    SmokeSpriteNativeSize[SmokeLoadedCount] = NativeSize
                    // Query the actual unscaled sprite dimensions once.
                    // Image pixel size is still used for the old DrawScale.
                    SmokeSpritePivotX[SmokeLoadedCount] = GetSpriteWidth(SpriteID)*0.5
                    SmokeSpritePivotY[SmokeLoadedCount] = GetSpriteHeight(SpriteID)*0.5
                    SetSpriteOffset(SpriteID,SmokeSpritePivotX[SmokeLoadedCount],SmokeSpritePivotY[SmokeLoadedCount])
                    SmokeLoadedCount = SmokeLoadedCount+1
                else
                    DeleteSprite(SpriteID)
                endif
            endif
        endif
    next i
endfunction

// Shared prototypes remain loaded. No particle owns an engine sprite.
function SmokeDeleteAll()
    SmokeParticles.Length = -1
    // Invalidate every existing owner even if its own reset is incomplete.
    SmokeSessionID = SmokeSessionID+1
endfunction

function SmokeInit()
    SmokeDeleteAll()
    SmokeVisualSeed = 12345
    SmokeExperimentLookupID = 0
endfunction

// Called once at the source's destruction event, not on each update.
function SmokeStartEmitter(Emitter ref as TSmokeEmitter,Now as integer)
    Emitter.Active = TRUE
    Emitter.SessionID = SmokeSessionID
    Emitter.StartMs = Now
    Emitter.NextMs = Now
    Emitter.ParticleCredit = 0.85
endfunction

// Convert the carrier's signed vertical rate to the particle's px/s basis.
// PlateMove uses MoveSpeed.y * elapsedSeconds * Range * Multiplier.
// Use its current travel direction (including a just-completed turn), not
// a frame-dependent displacement or a stale timer CalcRange.
function SmokePlateVelocityY(Plate ref as TPlate)
    local CarrierY as float
    CarrierY = 0
    if Plate.Enabled = TRUE and Plate.YShift.Enabled = TRUE and Plate.YShift.Min < Plate.YShift.Max
        CarrierY = Plate.ObjectData.MoveSpeed.y*Plate.ObjectData.MoveTimer.Range*Plate.ObjectData.MoveTimer.Multiplier
        if Plate.YShift.Alignment = MOVEUP then CarrierY = -CarrierY
    endif
endfunction CarrierY

// I: prepare time intervals once at particle birth. Unsupported assets or
// parameters use the unchanged H cache, not a partially populated timeline.
function SmokePoolStepInit(Particle ref as TSmokeParticle)
    local Growth as float
    local Travel as float
    local SizeEdge as float
    local AngleEdge as float
    Particle.CacheSpriteID = 0
    Particle.CacheNextFraction = 0.0
    Particle.StepSizeIndex = -1
    if SmokeCloudNative[Particle.ImageIndex] < 190.0 then exitfunction
    if Particle.InitialSize < 5.0 or Particle.InitialSize > 25.0 or Particle.LifetimeMs <= 0 then exitfunction
    Growth = Particle.InitialSize*(SMOKE_END_SIZE_FACTOR-1.0)
    if Growth <= 0.0 or Particle.InitialSize*SMOKE_END_SIZE_FACTOR > 190.0 then exitfunction
    Particle.StepSizeIndex = Floor((Particle.InitialSize-5.0)/2.0+0.5)
    Particle.StepAngleIndex = Floor(Particle.InitialAngle/30.0+0.5)
    Particle.StepFine = 2.0/Growth
    Particle.StepCoarse = 5.0/Growth
    if Particle.StepSizeIndex < 10
        SizeEdge = 6.0+Particle.StepSizeIndex*2.0
    else
        SizeEdge = 27.5
    endif
    Particle.StepNextSize = (SizeEdge-Particle.InitialSize)/Growth
    Particle.StepNextAngle = 2.0
    Particle.StepRotation = 0.0
    Particle.StepAngleDirection = 0
    Travel = Particle.AngularSpeed*(Particle.LifetimeMs*0.001)
    if Travel > 0.0
        Particle.StepAngleDirection = 1
        Particle.StepRotation = 30.0/Travel
        AngleEdge = (Particle.StepAngleIndex+0.5)*30.0
        Particle.StepNextAngle = (AngleEdge-Particle.InitialAngle)/Travel
    endif
    if Travel < 0.0
        Particle.StepAngleDirection = -1
        Particle.StepRotation = -30.0/Travel
        AngleEdge = (Particle.StepAngleIndex-0.5)*30.0
        Particle.StepNextAngle = (AngleEdge-Particle.InitialAngle)/Travel
    endif
    Particle.StepAngleIndex = Particle.StepAngleIndex-12*Floor(Particle.StepAngleIndex*1.0/12)
    Particle.CacheSpriteID = SmokePoolFlatIDs[Particle.ImageIndex*528+Particle.StepSizeIndex*12+Particle.StepAngleIndex]
    Particle.CacheNextFraction = Particle.StepNextSize
    if Particle.StepNextAngle < Particle.CacheNextFraction then Particle.CacheNextFraction = Particle.StepNextAngle
endfunction

// L uses J's step schedule, allowing the explicitly upscaled direct PNG pool.
function SmokePoolDirectStepInit(Particle ref as TSmokeParticle)
    local Growth as float
    local Travel as float
    local SizeEdge as float
    local AngleEdge as float
    Particle.CacheSpriteID = 0
    Particle.CacheNextFraction = 0.0
    Particle.StepSizeIndex = -1
    if SmokeCloudNative[Particle.ImageIndex] <> 100.0 then exitfunction
    if Particle.InitialSize < 5.0 or Particle.InitialSize > 25.0 or Particle.LifetimeMs <= 0 then exitfunction
    Growth = Particle.InitialSize*(SMOKE_END_SIZE_FACTOR-1.0)
    if Growth <= 0.0 or Particle.InitialSize*SMOKE_END_SIZE_FACTOR > 190.0 then exitfunction
    Particle.StepSizeIndex = Floor((Particle.InitialSize-5.0)/2.0+0.5)
    Particle.StepAngleIndex = Floor(Particle.InitialAngle/30.0+0.5)
    Particle.StepFine = 2.0/Growth
    Particle.StepCoarse = 5.0/Growth
    if Particle.StepSizeIndex < 10
        SizeEdge = 6.0+Particle.StepSizeIndex*2.0
    else
        SizeEdge = 27.5
    endif
    Particle.StepNextSize = (SizeEdge-Particle.InitialSize)/Growth
    Particle.StepNextAngle = 2.0
    Particle.StepRotation = 0.0
    Particle.StepAngleDirection = 0
    Travel = Particle.AngularSpeed*(Particle.LifetimeMs*0.001)
    if Travel > 0.0
        Particle.StepAngleDirection = 1
        Particle.StepRotation = 30.0/Travel
        AngleEdge = (Particle.StepAngleIndex+0.5)*30.0
        Particle.StepNextAngle = (AngleEdge-Particle.InitialAngle)/Travel
    endif
    if Travel < 0.0
        Particle.StepAngleDirection = -1
        Particle.StepRotation = -30.0/Travel
        AngleEdge = (Particle.StepAngleIndex-0.5)*30.0
        Particle.StepNextAngle = (AngleEdge-Particle.InitialAngle)/Travel
    endif
    Particle.StepAngleIndex = Particle.StepAngleIndex-12*Floor(Particle.StepAngleIndex*1.0/12)
    Particle.CacheSpriteID = SmokePoolFlatIDs[Particle.ImageIndex*528+Particle.StepSizeIndex*12+Particle.StepAngleIndex]
    Particle.CacheNextFraction = Particle.StepNextSize
    if Particle.StepNextAngle < Particle.CacheNextFraction then Particle.CacheNextFraction = Particle.StepNextAngle
endfunction

function SmokeInsertParticle(Position as TPosition,CarrierY as float,Now as integer)
    local P as TSmokeParticle
    local i as integer
    if SmokeLoadedCount <= 0 then exitfunction
    P.Enabled = TRUE
    if SmokeExperimentMode > 0
        P.ImageIndex = SmokeRandomInt(0,SmokeExperimentCount-1)
    else
        P.ImageIndex = SmokeRandomInt(0,SmokeLoadedCount-1)
    endif
    P.BirthMs = Now
    P.LifetimeMs = SmokeRandomInt(SMOKE_LIFE_MIN_MS,SMOKE_LIFE_MAX_MS)
    if SmokeExperimentMode = 14 or SmokeExperimentMode = 15 or SmokeExperimentMode = 16 then P.InvLifetimeMs = 1.0/P.LifetimeMs
    P.Origin = Position
    P.Position = Position
    P.Velocity.x = SmokeRandomInt(SMOKE_DRIFT_MIN_PX_S,SMOKE_DRIFT_MAX_PX_S)
    // Inherit the emitter's vertical velocity once; relative rise stays intact.
    P.Velocity.y = CarrierY-SmokeRandomInt(SMOKE_RISE_MIN_PX_S,SMOKE_RISE_MAX_PX_S)
    if SmokeExperimentMode = 15 or SmokeExperimentMode = 16
        P.OriginX = P.Origin.x
        P.OriginY = P.Origin.y
        P.VelocityX = P.Velocity.x
        P.VelocityY = P.Velocity.y
    endif
    P.InitialAngle = SmokeRandomInt(0,359)
    P.Angle = P.InitialAngle
    P.AngularSpeed = SmokeRandomInt(SMOKE_ROTATE_MIN_DEG_S,SMOKE_ROTATE_MAX_DEG_S)
    P.InitialAlpha = SmokeRandomInt(SMOKE_ALPHA_MIN,SMOKE_ALPHA_MAX)
    P.InitialSize = SmokeRandomInt(SMOKE_SIZE_MIN_PX,SMOKE_SIZE_MAX_PX)
    if SmokeExperimentMode = 6 or SmokeExperimentMode = 7
        P.CacheSpriteID = 0
        P.CacheNextFraction = 0.0
    endif
    if SmokeExperimentMode = 8 or SmokeExperimentMode = 9 or SmokeExperimentMode = 13 or SmokeExperimentMode = 14 or SmokeExperimentMode = 15 or SmokeExperimentMode = 16 then SmokePoolStepInit(P)
    if SmokeExperimentMode = 11 or SmokeExperimentMode = 12 then SmokePoolDirectStepInit(P)
    if SmokeExperimentMode = 16
        SmokeParticles.Insert(P)
        exitfunction
    endif
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = FALSE
            SmokeParticles[i] = P
            exitfunction
        endif
    next i
    SmokeParticles.Insert(P)
endfunction

// Submit the source's current world position each active game tick.
// Density affects only particle count. Fractional credit smoothly ramps
// emission; no backlog burst after an interrupted or slow frame.
function SmokeAdd(Emitter ref as TSmokeEmitter,Position as TPosition,Density as integer,CarrierY as float,Now as integer)
    local Ramp as float
    local ParticleCount as integer
    local i as integer
    local RandomPosition as TPosition
    if Emitter.Active = FALSE or Emitter.SessionID <> SmokeSessionID or Density <= 0 or SmokeLoadedCount <= 0 then exitfunction
    if Now < Emitter.NextMs then exitfunction
    if DiagnosticGameplaySmokeMode > 0 and FramePerfActive = TRUE then DetailPerfStart(44)
    Ramp = (Now-Emitter.StartMs)/(SMOKE_RAMP_MS*1.0)
    if Ramp < 0 then Ramp = 0
    if Ramp > 1 then Ramp = 1
    Ramp = SMOKE_RAMP_START+(1.0-SMOKE_RAMP_START)*Ramp
    Emitter.ParticleCredit = Emitter.ParticleCredit+Density*Ramp
    ParticleCount = Floor(Emitter.ParticleCredit)
    Emitter.ParticleCredit = Emitter.ParticleCredit-ParticleCount
    Emitter.NextMs = Now+SmokeRandomInt(SMOKE_EMISSION_INTERVAL_MS-SMOKE_EMISSION_JITTER_MS,SMOKE_EMISSION_INTERVAL_MS+SMOKE_EMISSION_JITTER_MS)
    for i = 1 to ParticleCount
        RandomPosition = Position
        RandomPosition.x = RandomPosition.x - 5.0 + random(0,1000)/100
        SmokeInsertParticle(RandomPosition,CarrierY,Now)
    next i
    if DiagnosticGameplaySmokeMode > 0 and FramePerfActive = TRUE
        DetailPerfEnd(44)
        DiagnosticGameplaySmokeBirths = DiagnosticGameplaySmokeBirths+ParticleCount
    endif
endfunction

// Absolute age in virtual game milliseconds: independent of frame rate,
// frozen by pause. Emitted particles do not track their former owner.
// N: the incremental pool schedule does not consume the continuous angle.
function SmokeDoAllNoAngle(Now as integer)
    local i as integer
    local AgeMs as integer
    local AgeSeconds as float
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            AgeMs = Now-SmokeParticles[i].BirthMs
            if AgeMs < 0 then AgeMs = 0
            if AgeMs >= SmokeParticles[i].LifetimeMs
                SmokeParticles[i].Enabled = FALSE
            else
                AgeSeconds = AgeMs*0.001
                SmokeParticles[i].AgeFraction = AgeMs/(SmokeParticles[i].LifetimeMs*1.0)
                SmokeParticles[i].Position.x = SmokeParticles[i].Origin.x+SmokeParticles[i].Velocity.x*AgeSeconds
                SmokeParticles[i].Position.y = SmokeParticles[i].Origin.y+SmokeParticles[i].Velocity.y*AgeSeconds
            endif
        endif
    next i
endfunction

// O: same absolute-age update as N, without the per-particle division.
function SmokeDoAllReciprocal(Now as integer)
    local i as integer
    local AgeMs as integer
    local AgeSeconds as float
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            AgeMs = Now-SmokeParticles[i].BirthMs
            if AgeMs < 0 then AgeMs = 0
            if AgeMs >= SmokeParticles[i].LifetimeMs
                SmokeParticles[i].Enabled = FALSE
            else
                AgeSeconds = AgeMs*0.001
                SmokeParticles[i].AgeFraction = AgeMs*SmokeParticles[i].InvLifetimeMs
                SmokeParticles[i].Position.x = SmokeParticles[i].Origin.x+SmokeParticles[i].Velocity.x*AgeSeconds
                SmokeParticles[i].Position.y = SmokeParticles[i].Origin.y+SmokeParticles[i].Velocity.y*AgeSeconds
            endif
        endif
    next i
endfunction

// P: same reciprocal update, reading flat immutable motion inputs.
function SmokeDoAllFlatMotion(Now as integer)
    local i as integer
    local AgeMs as integer
    local AgeSeconds as float
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            AgeMs = Now-SmokeParticles[i].BirthMs
            if AgeMs < 0 then AgeMs = 0
            if AgeMs >= SmokeParticles[i].LifetimeMs
                SmokeParticles[i].Enabled = FALSE
            else
                AgeSeconds = AgeMs*0.001
                SmokeParticles[i].AgeFraction = AgeMs*SmokeParticles[i].InvLifetimeMs
                SmokeParticles[i].Position.x = SmokeParticles[i].OriginX+SmokeParticles[i].VelocityX*AgeSeconds
                SmokeParticles[i].Position.y = SmokeParticles[i].OriginY+SmokeParticles[i].VelocityY*AgeSeconds
            endif
        endif
    next i
endfunction

// Q: remove expired entries in order. Revisit the shifted index after Remove.
function SmokeDoAllDenseRemove(Now as integer)
    local i as integer
    local AgeMs as integer
    local AgeSeconds as float
    i = 0
    while i <= SmokeParticles.Length
        AgeMs = Now-SmokeParticles[i].BirthMs
        if AgeMs < 0 then AgeMs = 0
        if AgeMs >= SmokeParticles[i].LifetimeMs
            SmokeParticles.Remove(i)
        else
            AgeSeconds = AgeMs*0.001
            SmokeParticles[i].AgeFraction = AgeMs*SmokeParticles[i].InvLifetimeMs
            SmokeParticles[i].Position.x = SmokeParticles[i].OriginX+SmokeParticles[i].VelocityX*AgeSeconds
            SmokeParticles[i].Position.y = SmokeParticles[i].OriginY+SmokeParticles[i].VelocityY*AgeSeconds
            i = i+1
        endif
    endwhile
endfunction

function SmokeDoAll(Now as integer)
    local i as integer
    local AgeMs as integer
    local AgeSeconds as float
    if SmokeExperimentMode = 13
        SmokeDoAllNoAngle(Now)
        exitfunction
    endif
    if SmokeExperimentMode = 14
        SmokeDoAllReciprocal(Now)
        exitfunction
    endif
    if SmokeExperimentMode = 15
        SmokeDoAllFlatMotion(Now)
        exitfunction
    endif
    if SmokeExperimentMode = 16
        SmokeDoAllDenseRemove(Now)
        exitfunction
    endif
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            AgeMs = Now-SmokeParticles[i].BirthMs
            if AgeMs < 0 then AgeMs = 0
            if AgeMs >= SmokeParticles[i].LifetimeMs
                SmokeParticles[i].Enabled = FALSE
            else
                AgeSeconds = AgeMs*0.001
                SmokeParticles[i].AgeFraction = AgeMs/(SmokeParticles[i].LifetimeMs*1.0)
                SmokeParticles[i].Position.x = SmokeParticles[i].Origin.x+SmokeParticles[i].Velocity.x*AgeSeconds
                SmokeParticles[i].Position.y = SmokeParticles[i].Origin.y+SmokeParticles[i].Velocity.y*AgeSeconds
                SmokeParticles[i].Angle = SmokeParticles[i].InitialAngle+SmokeParticles[i].AngularSpeed*AgeSeconds
            endif
        endif
    next i
endfunction

// Same quantization as SpriteTransformPoolPick for the fixed smoke build
// (5,2,10,5,43,12); retain range checks, wrapping and zero-slot fallback.
function SmokePoolFlatPick(ImageIndex as integer,PixelSize as float,AngleDegrees as float)
    local SizeIndex as integer
    local AngleIndex as integer
    local SlotIndex as integer
    if SmokePoolFlatIDs.Length < 0 or PixelSize < 5.0 or PixelSize > SmokeCloudNative[ImageIndex] then exitfunction 0
    if PixelSize <= 25.0
        SizeIndex = Floor((PixelSize-5.0)/2.0+0.5)
    else
        if PixelSize > 190.0 then exitfunction 0
        SizeIndex = 10+Floor((PixelSize-25.0)/5.0+0.5)
    endif
    AngleIndex = Floor(AngleDegrees/30.0+0.5)
    AngleIndex = AngleIndex-12*Floor(AngleIndex*1.0/12)
    SlotIndex = SizeIndex*12+AngleIndex
    if SlotIndex < 0 or SlotIndex > 527 then exitfunction 0
    SlotIndex = ImageIndex*528+SlotIndex
endfunction SmokePoolFlatIDs[SlotIndex]

// G: recalculate only at an age threshold, not on every draw.
// Actual ID selection retains F's Float32 quantization. The next threshold
// is conservative (0.001 lifetime early), so a rounding-edge frame can
// refresh early but must not retain the old ID past the quantized boundary.
// Size grows monotonically for the current positive smoke parameters.
function SmokePoolCacheRefresh(Particle ref as TSmokeParticle,PixelSize as float)
    local SizeIndex as integer
    local AngleIndex as integer
    local WrappedAngle as integer
    local SlotIndex as integer
    local SizeEdge as float
    local AngleEdge as float
    local NextFraction as float
    local AngleFraction as float
    local NativeSize as float
    Particle.CacheSpriteID = 0
    Particle.CacheNextFraction = 2.0
    if SmokePoolFlatIDs.Length < 0 then exitfunction
    if PixelSize < 5.0
        Particle.CacheNextFraction = Particle.AgeFraction
        exitfunction
    endif
    NativeSize = SmokeCloudNative[Particle.ImageIndex]
    if PixelSize > NativeSize or PixelSize > 190.0 then exitfunction
    if PixelSize <= 25.0
        SizeIndex = Floor((PixelSize-5.0)/2.0+0.5)
    else
        SizeIndex = 10+Floor((PixelSize-25.0)/5.0+0.5)
    endif
    AngleIndex = Floor(Particle.Angle/30.0+0.5)
    WrappedAngle = AngleIndex-12*Floor(AngleIndex*1.0/12)
    SlotIndex = SizeIndex*12+WrappedAngle
    if SlotIndex < 0 or SlotIndex > 527 then exitfunction
    Particle.CacheSpriteID = SmokePoolFlatIDs[Particle.ImageIndex*528+SlotIndex]
    // Missing upper size slots stay missing as this particle grows.
    if Particle.CacheSpriteID <= 0 then exitfunction
    if SizeIndex < 10
        SizeEdge = 6.0+SizeIndex*2.0
    else
        SizeEdge = 27.5+(SizeIndex-10)*5.0
    endif
    if SizeEdge > NativeSize then SizeEdge = NativeSize
    if SizeEdge > 190.0 then SizeEdge = 190.0
    NextFraction = (SizeEdge/Particle.InitialSize-1.0)/(SMOKE_END_SIZE_FACTOR-1.0)
    if Particle.AngularSpeed <> 0.0
        if Particle.AngularSpeed > 0.0
            AngleEdge = (AngleIndex+0.5)*30.0
        else
            AngleEdge = (AngleIndex-0.5)*30.0
        endif
        AngleFraction = (AngleEdge-Particle.InitialAngle)/(Particle.AngularSpeed*(Particle.LifetimeMs*0.001))
        if AngleFraction < NextFraction then NextFraction = AngleFraction
    endif
    NextFraction = NextFraction-0.001
    if NextFraction < Particle.AgeFraction then NextFraction = Particle.AgeFraction
    Particle.CacheNextFraction = NextFraction
endfunction

// I: advance only crossed animation steps; no repeated quantization.
// Long frames may cross several steps. Use virtual age, not draw count.
function SmokePoolStepRefresh(Particle ref as TSmokeParticle,PixelSize as float)
    if Particle.StepSizeIndex < 0
        SmokePoolCacheRefresh(Particle,PixelSize)
        exitfunction
    endif
    while Particle.StepSizeIndex < 43 and Particle.AgeFraction >= Particle.StepNextSize
        Particle.StepSizeIndex = Particle.StepSizeIndex+1
        if Particle.StepSizeIndex = 43
            Particle.StepNextSize = 2.0
        else
            if Particle.StepSizeIndex = 10
                // From the 24px threshold to 27.5px (3.5px).
                Particle.StepNextSize = Particle.StepNextSize+(Particle.StepFine+Particle.StepCoarse)*0.5
            else
                if Particle.StepSizeIndex < 10
                    Particle.StepNextSize = Particle.StepNextSize+Particle.StepFine
                else
                    Particle.StepNextSize = Particle.StepNextSize+Particle.StepCoarse
                endif
            endif
        endif
    endwhile
    while Particle.StepAngleDirection <> 0 and Particle.AgeFraction >= Particle.StepNextAngle
        Particle.StepAngleIndex = Particle.StepAngleIndex+Particle.StepAngleDirection
        if Particle.StepAngleIndex = 12 then Particle.StepAngleIndex = 0
        if Particle.StepAngleIndex < 0 then Particle.StepAngleIndex = 11
        Particle.StepNextAngle = Particle.StepNextAngle+Particle.StepRotation
    endwhile
    Particle.CacheSpriteID = SmokePoolFlatIDs[Particle.ImageIndex*528+Particle.StepSizeIndex*12+Particle.StepAngleIndex]
    Particle.CacheNextFraction = Particle.StepNextSize
    if Particle.StepNextAngle < Particle.CacheNextFraction then Particle.CacheNextFraction = Particle.StepNextAngle
endfunction

// J: same step selection as I, without per-particle diagnostic dispatch.
// The step refresh only needs PixelSize on its H-cache fallback branch.
// N only: recover the integer virtual age for the rare continuous fallback.
// With the current 1800..2700ms lifetimes the normalized Float32 age can
// be rounded back to the original millisecond without ambiguity.
function SmokeRestoreExactAngle(Particle ref as TSmokeParticle)
    local AgeMs as integer
    local AgeSeconds as float
    AgeMs = Floor(Particle.AgeFraction*(Particle.LifetimeMs*1.0)+0.5)
    AgeSeconds = AgeMs*0.001
    Particle.Angle = Particle.InitialAngle+Particle.AngularSpeed*AgeSeconds
endfunction

function SmokeDrawStepLean(World ref as TWorld)
    local i as integer
    local SpriteID as integer
    local DrawSize as float
    local DrawScale as float
    local DrawAlpha as integer
    local ImageIndex as integer
    local LastLookupID as integer
    LastLookupID = 0
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            if SmokeParticles[i].AgeFraction >= SmokeParticles[i].CacheNextFraction
                if SmokeParticles[i].StepSizeIndex < 0
                    if SmokeExperimentMode = 13 or SmokeExperimentMode = 14 or SmokeExperimentMode = 15 then SmokeRestoreExactAngle(SmokeParticles[i])
                    DrawSize = SmokeParticles[i].InitialSize*(1.0-(1.0-SMOKE_END_SIZE_FACTOR)*SmokeParticles[i].AgeFraction)
                    SmokePoolStepRefresh(SmokeParticles[i],DrawSize)
                else
                    SmokePoolStepRefresh(SmokeParticles[i],0.0)
                endif
            endif
            SpriteID = SmokeParticles[i].CacheSpriteID
            LastLookupID = SpriteID
            if SpriteID <= 0
                ImageIndex = SmokeParticles[i].ImageIndex
                SpriteID = SmokeCloudSprites[ImageIndex]
                DrawSize = SmokeParticles[i].InitialSize*(1.0-(1.0-SMOKE_END_SIZE_FACTOR)*SmokeParticles[i].AgeFraction)
                DrawScale = DrawSize/SmokeCloudNative[ImageIndex]
                SetSpriteScaleByOffset(SpriteID,DrawScale,DrawScale)
                SetSpriteOffset(SpriteID,SmokeCloudPivotX[ImageIndex]*DrawScale,SmokeCloudPivotY[ImageIndex]*DrawScale)
                if SmokeExperimentMode = 13 or SmokeExperimentMode = 14 or SmokeExperimentMode = 15 then SmokeRestoreExactAngle(SmokeParticles[i])
                SetSpriteAngle(SpriteID,SmokeParticles[i].Angle)
            endif
            DrawAlpha = Floor(SmokeParticles[i].InitialAlpha*(1.0-SmokeParticles[i].AgeFraction))
            SetSpriteColor(SpriteID,55+random(0,55),125,55+random(0,55),DrawAlpha)
            SetSpritePositionByOffset(SpriteID,SmokeParticles[i].Position.x-World.Position.x,SmokeParticles[i].Position.y-World.Position.y)
            DrawSprite(SpriteID)
        endif
    next i
    SmokeExperimentLookupID = LastLookupID
endfunction

// K: continuous cloud transforms without per-particle diagnostic dispatch.
// Allocate the same pool as J for the control, but never use its IDs here.
function SmokeDrawExactLean(World ref as TWorld)
    local i as integer
    local SpriteID as integer
    local DrawSize as float
    local DrawScale as float
    local DrawAlpha as integer
    local ImageIndex as integer
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            ImageIndex = SmokeParticles[i].ImageIndex
            SpriteID = SmokeCloudSprites[ImageIndex]
            DrawSize = SmokeParticles[i].InitialSize*(1.0-(1.0-SMOKE_END_SIZE_FACTOR)*SmokeParticles[i].AgeFraction)
            DrawAlpha = Floor(SmokeParticles[i].InitialAlpha*(1.0-SmokeParticles[i].AgeFraction))
            DrawScale = DrawSize/SmokeCloudNative[ImageIndex]
            SetSpriteScaleByOffset(SpriteID,DrawScale,DrawScale)
            SetSpriteOffset(SpriteID,SmokeCloudPivotX[ImageIndex]*DrawScale,SmokeCloudPivotY[ImageIndex]*DrawScale)
            SetSpriteAngle(SpriteID,SmokeParticles[i].Angle)
            SetSpriteColor(SpriteID,55+random(0,55),125,55+random(0,55),DrawAlpha)
            SetSpritePositionByOffset(SpriteID,SmokeParticles[i].Position.x-World.Position.x,SmokeParticles[i].Position.y-World.Position.y)
            DrawSprite(SpriteID)
        endif
    next i
endfunction

// Q-only dense draw; no inactive slot checks.
function SmokeDrawStepDense(World ref as TWorld)
    local i as integer
    local SpriteID as integer
    local DrawSize as float
    local DrawScale as float
    local DrawAlpha as integer
    local ImageIndex as integer
    local LastLookupID as integer
    LastLookupID = 0
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].AgeFraction >= SmokeParticles[i].CacheNextFraction
            if SmokeParticles[i].StepSizeIndex < 0
                SmokeRestoreExactAngle(SmokeParticles[i])
                DrawSize = SmokeParticles[i].InitialSize*(1.0-(1.0-SMOKE_END_SIZE_FACTOR)*SmokeParticles[i].AgeFraction)
                SmokePoolStepRefresh(SmokeParticles[i],DrawSize)
            else
                SmokePoolStepRefresh(SmokeParticles[i],0.0)
            endif
        endif
        SpriteID = SmokeParticles[i].CacheSpriteID
        LastLookupID = SpriteID
        if SpriteID <= 0
            ImageIndex = SmokeParticles[i].ImageIndex
            SpriteID = SmokeCloudSprites[ImageIndex]
            DrawSize = SmokeParticles[i].InitialSize*(1.0-(1.0-SMOKE_END_SIZE_FACTOR)*SmokeParticles[i].AgeFraction)
            DrawScale = DrawSize/SmokeCloudNative[ImageIndex]
            SetSpriteScaleByOffset(SpriteID,DrawScale,DrawScale)
            SetSpriteOffset(SpriteID,SmokeCloudPivotX[ImageIndex]*DrawScale,SmokeCloudPivotY[ImageIndex]*DrawScale)
            SmokeRestoreExactAngle(SmokeParticles[i])
            SetSpriteAngle(SpriteID,SmokeParticles[i].Angle)
        endif
        DrawAlpha = Floor(SmokeParticles[i].InitialAlpha*(1.0-SmokeParticles[i].AgeFraction))
        SetSpriteColor(SpriteID,55+random(0,55),125,55+random(0,55),DrawAlpha)
        SetSpritePositionByOffset(SpriteID,SmokeParticles[i].Position.x-World.Position.x,SmokeParticles[i].Position.y-World.Position.y)
        DrawSprite(SpriteID)
    next i
    SmokeExperimentLookupID = LastLookupID
endfunction

function SmokeDrawAll(World ref as TWorld)
    local i as integer
    local SpriteID as integer
    local DrawSize as float
    local DrawScale as float
    local DrawAlpha as integer
    local ImageIndex as integer
    local PoolSpriteID as integer
    local LastLookupID as integer
    if SmokeExperimentMode = 16
        SmokeDrawStepDense(World)
        exitfunction
    endif
    if SmokeExperimentMode = 9 or SmokeExperimentMode = 11 or SmokeExperimentMode = 12 or SmokeExperimentMode = 13 or SmokeExperimentMode = 14 or SmokeExperimentMode = 15
        SmokeDrawStepLean(World)
        exitfunction
    endif
    if SmokeExperimentMode = 10
        SmokeDrawExactLean(World)
        exitfunction
    endif
    LastLookupID = 0
    for i = 0 to SmokeParticles.Length
        if SmokeParticles[i].Enabled = TRUE
            ImageIndex = SmokeParticles[i].ImageIndex
            SpriteID = SmokeSprites[ImageIndex]
            DrawSize = SmokeParticles[i].InitialSize*(1.0-(1.0-SMOKE_END_SIZE_FACTOR)*SmokeParticles[i].AgeFraction)
            DrawAlpha = Floor(SmokeParticles[i].InitialAlpha*(1.0-SmokeParticles[i].AgeFraction))
            if SmokeExperimentMode > 0
                PoolSpriteID = 0
                if SmokeExperimentMode = 2
                    PoolSpriteID = SpriteTransformPoolPick(SmokeCloudPools[ImageIndex],DrawSize,SmokeParticles[i].Angle)
                else
                    if SmokeExperimentMode = 4
                        LastLookupID = SpriteTransformPoolPick(SmokeCloudPools[ImageIndex],DrawSize,SmokeParticles[i].Angle)
                    else
                        if SmokeExperimentMode = 5
                            LastLookupID = SmokePoolFlatPick(ImageIndex,DrawSize,SmokeParticles[i].Angle)
                        else
                            if SmokeExperimentMode = 6 or SmokeExperimentMode = 7
                                if SmokeParticles[i].AgeFraction >= SmokeParticles[i].CacheNextFraction then SmokePoolCacheRefresh(SmokeParticles[i],DrawSize)
                                LastLookupID = SmokeParticles[i].CacheSpriteID
                                if SmokeExperimentMode = 7 then PoolSpriteID = LastLookupID
                            else
                                if SmokeExperimentMode = 8
                                    if SmokeParticles[i].AgeFraction >= SmokeParticles[i].CacheNextFraction then SmokePoolStepRefresh(SmokeParticles[i],DrawSize)
                                    LastLookupID = SmokeParticles[i].CacheSpriteID
                                    PoolSpriteID = LastLookupID
                                endif
                            endif
                        endif
                    endif
                endif
                if PoolSpriteID > 0
                    SpriteID = PoolSpriteID
                else
                    SpriteID = SmokeCloudSprites[ImageIndex]
                    DrawScale = DrawSize/SmokeCloudNative[ImageIndex]
                    SetSpriteScaleByOffset(SpriteID,DrawScale,DrawScale)
                    SetSpriteOffset(SpriteID,SmokeCloudPivotX[ImageIndex]*DrawScale,SmokeCloudPivotY[ImageIndex]*DrawScale)
                    SetSpriteAngle(SpriteID,SmokeParticles[i].Angle)
                endif
            else
                DrawScale = DrawSize/SmokeSpriteNativeSize[ImageIndex]
                SetSpriteScaleByOffset(SpriteID,DrawScale,DrawScale)
                SetSpriteOffset(SpriteID,SmokeSpritePivotX[ImageIndex]*DrawScale,SmokeSpritePivotY[ImageIndex]*DrawScale)
                SetSpriteAngle(SpriteID,SmokeParticles[i].Angle)
            endif
            SetSpriteColor(SpriteID,55+random(0,55),125,55+random(0,55),DrawAlpha)
            SetSpritePositionByOffset(SpriteID,SmokeParticles[i].Position.x-World.Position.x,SmokeParticles[i].Position.y-World.Position.y)
            DrawSprite(SpriteID)
        endif
    next i
    if SmokeExperimentMode = 4 or SmokeExperimentMode = 5 or SmokeExperimentMode = 6 or SmokeExperimentMode = 7 or SmokeExperimentMode = 8 then SmokeExperimentLookupID = LastLookupID
endfunction
