
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function SpriteLoad(ProtoData ref as TProtoData)
	
	local Value as integer
	
	Value = FALSE
	
	if ProtoData.Image.ID > 0
		ProtoData.Sprite.ID = CreateSprite(ProtoData.Image.ID)
		if ProtoData.Sprite.ID > 0
			Value = TRUE
		endif
	endif

endfunction Value

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function SpriteAngleCalc(Sprite ref as TSpriteData,Object ref as TObjectData)

	Sprite.Angle = NormalizeAngle(Object.Rotation)

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function SpritePositionCalc(Sprite ref as TPosition,Object ref as TPosition,World ref as TPosition)

	Sprite.x = Object.x
	Sprite.y = Object.y - World.y

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function SpriteRadiusCalc(ProtoData ref as TProtoData)
	
	ProtoData.Angle  = CalcAngle(ProtoData.Offset,ProtoData.Anchor)
	ProtoData.Radius = CalcRadius(ProtoData.Offset,ProtoData.Anchor)

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Optional A/B rendering experiment. 0 = original float; 1 = window-pixel snap.
// Used ONLY on temporary display data for platforms and skyscrapers.
global MotionRenderSnapEnabled as integer

function MotionRenderSnapPosition(Position ref as TPosition)
	local ScaleX as float
	local ScaleY as float

	if GetVirtualWidth() > 0 and GetVirtualHeight() > 0
		ScaleX = GetDeviceWidth()*(1.0/GetVirtualWidth())
		ScaleY = GetDeviceHeight()*(1.0/GetVirtualHeight())
		if ScaleX > 0
			Position.x = Floor(Position.x*ScaleX+0.5)*(1.0/ScaleX)
		endif
		if ScaleY > 0
			Position.y = Floor(Position.y*ScaleY+0.5)*(1.0/ScaleY)
		endif
	endif
endfunction

function SpriteDraw(Sprite ref as TSprite,Data ref as TSpriteData)
	
	if Sprite.ID > 0
		if Sprite.Data.Scale <> Data.Scale
			SetSpriteScaleByOffset(Sprite.ID,Data.Scale,Data.Scale)
		endif
		// Always apply the final pivot after scaling. Otherwise an unchanged scale
		// resets OffsetOn sprites to their unscaled pivot on the next draw.
		if Data.OffsetOn = TRUE
			SetSpriteOffset(Sprite.ID,Data.Offset.x*Data.Scale,Data.Offset.y*Data.Scale)
		else
			// Use float multiplication: AGK integer division may lose half pixels.
			SetSpriteOffset(Sprite.ID,GetSpriteWidth(Sprite.ID)*0.5,GetSpriteHeight(Sprite.ID)*0.5)
		endif
		if Sprite.Data.Angle <> Data.Angle
			SetSpriteAngle(Sprite.ID,Data.Angle)
		endif
		// Keep subpixel positions for rendering; compare visually with the former Floor() path.
		if Data.Center = TRUE
			SetSpritePositionByOffset(Sprite.ID,Data.Position.x,Data.Position.y)
		else
			SetSpritePosition(Sprite.ID,Data.Position.x,Data.Position.y)
		endif
		if Sprite.Data.Color.Value <> Data.Color.Value
			SetSpriteColor(Sprite.ID,Data.Color.Red,Data.Color.Green,Data.Color.Blue,Data.Color.Alpha)
		endif
		
		DrawSprite(Sprite.ID)
		Sprite.Data = Data
		
	endif

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Shared direct-index transform pool. All variants reference one loaded
// image; no resampled images, physics, or automatic rendering.
type TSpriteTransformPool
    SpriteIDs as integer[-1]
    FirstSize as float
    FineStep as float
    FineLastIndex as integer
    CoarseStep as float
    SizeLastIndex as integer
    AngleStep as float
    AngleCount as integer
    NativeSize as float
endtype

function SpriteTransformPoolClear(Pool ref as TSpriteTransformPool)
    local k as integer
    for k = 0 to Pool.SpriteIDs.Length
        if Pool.SpriteIDs[k] > 0 then DeleteSprite(Pool.SpriteIDs[k])
    next k
    Pool.SpriteIDs.Length = -1
endfunction

function SpriteTransformPoolBuild(Pool ref as TSpriteTransformPool,ImageID as integer,FirstSize as float,FineStep as float,FineLastIndex as integer,CoarseStep as float,SizeLastIndex as integer,AngleCount as integer)
    local SizeIndex as integer
    local AngleIndex as integer
    local SlotIndex as integer
    local SpriteID as integer
    local PixelSize as float
    local ScaleValue as float
    local PivotX as float
    local PivotY as float
    SpriteTransformPoolClear(Pool)
    if ImageID <= 0 or FirstSize <= 0 or FineStep <= 0 or CoarseStep <= 0 or FineLastIndex < 0 or SizeLastIndex < FineLastIndex or AngleCount <= 0 then exitfunction FALSE
    Pool.NativeSize = GetImageWidth(ImageID)
    if GetImageHeight(ImageID) > Pool.NativeSize then Pool.NativeSize = GetImageHeight(ImageID)
    if Pool.NativeSize <= 0 then exitfunction FALSE
    Pool.FirstSize = FirstSize
    Pool.FineStep = FineStep
    Pool.FineLastIndex = FineLastIndex
    Pool.CoarseStep = CoarseStep
    Pool.SizeLastIndex = SizeLastIndex
    Pool.AngleCount = AngleCount
    Pool.AngleStep = 360.0/AngleCount
    Pool.SpriteIDs.Length = (SizeLastIndex+1)*AngleCount-1
    for SizeIndex = 0 to SizeLastIndex
        PixelSize = FirstSize+SizeIndex*FineStep
        if SizeIndex > FineLastIndex then PixelSize = FirstSize+FineLastIndex*FineStep+(SizeIndex-FineLastIndex)*CoarseStep
        // Never upscale a pooled sprite. Out-of-range draws use exact path.
        if PixelSize <= Pool.NativeSize
            ScaleValue = PixelSize/Pool.NativeSize
            for AngleIndex = 0 to AngleCount-1
                SpriteID = CreateSprite(ImageID)
                if SpriteID <= 0
                    SpriteTransformPoolClear(Pool)
                    exitfunction FALSE
                endif
                SlotIndex = SizeIndex*AngleCount+AngleIndex
                Pool.SpriteIDs[SlotIndex] = SpriteID
                PivotX = GetSpriteWidth(SpriteID)*0.5
                PivotY = GetSpriteHeight(SpriteID)*0.5
                SetSpriteScaleByOffset(SpriteID,ScaleValue,ScaleValue)
                SetSpriteOffset(SpriteID,PivotX*ScaleValue,PivotY*ScaleValue)
                SetSpriteAngle(SpriteID,AngleIndex*Pool.AngleStep)
            next AngleIndex
        endif
    next SizeIndex
endfunction TRUE

function SpriteTransformPoolPick(Pool ref as TSpriteTransformPool,PixelSize as float,AngleDegrees as float)
    local SizeIndex as integer
    local AngleIndex as integer
    local FineEnd as float
    local SlotIndex as integer
    if Pool.SpriteIDs.Length < 0 or PixelSize < Pool.FirstSize or PixelSize > Pool.NativeSize then exitfunction 0
    FineEnd = Pool.FirstSize+Pool.FineLastIndex*Pool.FineStep
    if PixelSize <= FineEnd
        SizeIndex = Floor((PixelSize-Pool.FirstSize)/Pool.FineStep+0.5)
    else
        if PixelSize > FineEnd+(Pool.SizeLastIndex-Pool.FineLastIndex)*Pool.CoarseStep then exitfunction 0
        SizeIndex = Pool.FineLastIndex+Floor((PixelSize-FineEnd)/Pool.CoarseStep+0.5)
    endif
    AngleIndex = Floor(AngleDegrees/Pool.AngleStep+0.5)
    AngleIndex = AngleIndex-Pool.AngleCount*Floor(AngleIndex*1.0/Pool.AngleCount)
    SlotIndex = SizeIndex*Pool.AngleCount+AngleIndex
    if SlotIndex < 0 or SlotIndex > Pool.SpriteIDs.Length then exitfunction 0
endfunction Pool.SpriteIDs[SlotIndex]
