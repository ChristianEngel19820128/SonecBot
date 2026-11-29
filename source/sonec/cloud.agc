
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

#constant CLOUD_PRODUCTION_LIMIT 30
// Cached bounds are standard; V2 alone can opt into the historical reference.
global CloudReferenceBounds as integer
// D is a V2-only dense experiment; production C keeps its slot ownership.
global CloudDenseExperiment as integer
// 0=D, 1=E, 2=F, 3=G, 4=H, 5=I, 6=J; only V2 selects >0.
global CloudBenchmarkMode as integer
global CloudDenseRemoved as integer[-1]
// Slot table owns the sprites, never TCloud or its seed. V2 retains its historical modes.
global CloudIndividualExperiment as integer
global CloudIndividualIDs as integer[-1]
global CloudIndividualBuildMs as integer
// Production alone binds changing slot contents; V2 C keeps its fixed seed table.
global CloudProductionIndividual as integer
global CloudProductionImages as integer[-1]
// Free resource slots are independent of dense cloud array indices.
global CloudProductionFree as integer[-1]
global CloudProductionSpriteCount as integer
global CloudProductionReuses as integer
global CloudProductionReplacements as integer
global CloudProductionFailures as integer

function CloudIndividualClear()
    local i as integer
    for i = 0 to CloudIndividualIDs.Length
        if CloudIndividualIDs[i] > 0 then DeleteSprite(CloudIndividualIDs[i])
    next i
    CloudIndividualIDs.Length = -1
    CloudIndividualBuildMs = 0
    CloudProductionImages.Length = -1
    CloudProductionFree.Length = -1
    CloudProductionSpriteCount = 0
    CloudProductionReuses = 0
    CloudProductionReplacements = 0
    CloudProductionFailures = 0
endfunction

function CloudIndividualBuild(CloudList ref as TCloudList,ProtoCloud ref as TProtoCloud)
    local i as integer
    local SpriteID as integer
    local ImageID as integer
    local StartMs as integer
    CloudIndividualClear()
    if CloudList.Cloud.Length < 0 then exitfunction FALSE
    StartMs = GetMilliseconds()
    CloudIndividualIDs.Length = CloudList.Cloud.Length
    for i = 0 to CloudList.Cloud.Length
        ImageID = ProtoCloud.AnimCloud[CloudList.Cloud[i].CloudType].Image.ID
        if ImageID <= 0
            CloudIndividualClear()
            exitfunction FALSE
        endif
        SpriteID = CreateSprite(ImageID)
        if SpriteID <= 0
            CloudIndividualClear()
            exitfunction FALSE
        endif
        CloudIndividualIDs[i] = SpriteID
        SetSpriteScaleByOffset(SpriteID,CloudList.Cloud[i].SpriteData.Scale,CloudList.Cloud[i].SpriteData.Scale)
        SetSpriteOffset(SpriteID,GetSpriteWidth(SpriteID)*0.5,GetSpriteHeight(SpriteID)*0.5)
        SetSpriteColor(SpriteID,CloudList.Cloud[i].SpriteData.Color.Red,CloudList.Cloud[i].SpriteData.Color.Green,CloudList.Cloud[i].SpriteData.Color.Blue,CloudList.Cloud[i].SpriteData.Color.Alpha)
    next i
    CloudIndividualBuildMs = GetMilliseconds()-StartMs
endfunction TRUE

// Called only after CloudAdd has assigned the final slot and all static data.
function CloudProductionBind(Cloud ref as TCloud,ProtoCloud ref as TProtoCloud,Slot as integer)
    local SpriteID as integer
    local ImageID as integer
    if Slot > CloudIndividualIDs.Length
        CloudIndividualIDs.Length = Slot
        CloudProductionImages.Length = Slot
    endif
    SpriteID = CloudIndividualIDs[Slot]
    ImageID = ProtoCloud.AnimCloud[Cloud.CloudType].Image.ID
    // Reuse an existing sprite when its source image is identical. Recreate
    // when the image changes rather than relying on SetSpriteImage scale state.
    if SpriteID > 0
        if CloudProductionImages[Slot] <> ImageID or ImageID <= 0
            DeleteSprite(SpriteID)
            CloudIndividualIDs[Slot] = 0
            CloudProductionImages[Slot] = 0
            CloudProductionSpriteCount = CloudProductionSpriteCount-1
            CloudProductionReplacements = CloudProductionReplacements+1
            SpriteID = 0
        else
            CloudProductionReuses = CloudProductionReuses+1
        endif
    endif
    if ImageID <= 0
        CloudProductionFailures = CloudProductionFailures+1
        exitfunction
    endif
    if SpriteID <= 0
        SpriteID = CreateSprite(ImageID)
        if SpriteID <= 0
            CloudProductionFailures = CloudProductionFailures+1
            exitfunction
        endif
        CloudIndividualIDs[Slot] = SpriteID
        CloudProductionImages[Slot] = ImageID
        CloudProductionSpriteCount = CloudProductionSpriteCount+1
    endif
    SetSpriteScaleByOffset(SpriteID,Cloud.SpriteData.Scale,Cloud.SpriteData.Scale)
    SetSpriteOffset(SpriteID,GetSpriteWidth(SpriteID)*0.5,GetSpriteHeight(SpriteID)*0.5)
    SetSpriteColor(SpriteID,Cloud.SpriteData.Color.Red,Cloud.SpriteData.Color.Green,Cloud.SpriteData.Color.Blue,Cloud.SpriteData.Color.Alpha)
endfunction

function ProtoCloudLoad(ProtoCloud ref as TProtoCloud,File as TFilePath)
	
	local i as integer
	
	if FilePathSetAndCheck(File) = TRUE
		
		ProtoCloud.FromJson(ReadFileString(File))
		
		for i = 0 to ProtoCloud.AnimCloud.Length
			if ImageLoad(ProtoCloud.AnimCloud[i].Image) = TRUE
				SpriteLoad(ProtoCloud.AnimCloud[i])
			endif
		next i
		
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudInit(CloudList ref as TCloudList,ProtoCloud ref as TProtoCloud,World ref as TWorld,Now as integer)
	
	local i as integer
	local Position as TPosition
	
	TimeSet(CloudList.CreateTimer,1000,1)
	CloudList.Cloud.Length = -1
	CloudList.FirstFree = 0
	
	for i = 0 to random(1,35)
		if random(0,100) < 75 and CloudList.Cloud.Length < CLOUD_PRODUCTION_LIMIT-1
			Position.x = random(0,World.Size.Width)-World.Size.Width*0.25
			Position.y = random(0,World.Size.Height)
			CloudAdd(CloudList,ProtoCloud,World,Position,Now)
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Preserve the reference double scaling in the deletion margins.
function CloudCacheDeleteBounds(Cloud ref as TCloud)
	Cloud.DeleteMarginX = Cloud.ObjectData.Size.Width*Cloud.SpriteData.Scale
	Cloud.DeleteMarginY = Cloud.ObjectData.Size.Height*Cloud.SpriteData.Scale
endfunction

function CloudNew(Cloud ref as TCloud,ProtoCloud ref as TProtoCloud,World ref as TWorld,Position ref as TPosition,Now)
	
	Cloud.Enabled = TRUE
	TimeSet(Cloud.ObjectData.MoveTimer,10,10)
	TimeReset(Cloud.ObjectData.MoveTimer,Now)

	Cloud.ObjectData.MoveSpeedMax.x = random(1,101) * 0.00005
	Cloud.ObjectData.MoveSpeedMax.y = random(1,101) * 0.00005
	Cloud.ObjectData.MoveSpeed.x = 0
	Cloud.ObjectData.MoveSpeed.y = 0
	Cloud.ObjectData.MoveAcceleration.x = 0.00005 * random(1,101)*0.015
	Cloud.ObjectData.MoveAcceleration.y = 0.00005 * random(1,101)*0.015
	
	Cloud.ObjectData.MoveAlignment.x = random(0,1)
	Cloud.ObjectData.MoveAlignment.y = random(0,1)
	
	Cloud.ObjectData.RotationAlignment = random(0,1)
	Cloud.ObjectData.Rotation = random(0,100)*0.0001
	
	Cloud.SpriteData.Angle = random(0,360)
	Cloud.SpriteData.Center = TRUE
	Cloud.SpriteData.Scale = random(50,175)*0.01
	
	ColorSet(Cloud.SpriteData.Color,random(200,255),random(200,255),random(200,255),random(10,25))
	
	Cloud.CloudType = random(0,ProtoCloud.AnimCloud.Length)
	
	Cloud.ObjectData.Size.Width = GetImageWidth(ProtoCloud.AnimCloud[Cloud.CloudType].Image.ID)*Cloud.SpriteData.Scale
	Cloud.ObjectData.Size.Height = GetImageHeight(ProtoCloud.AnimCloud[Cloud.CloudType].Image.ID)*Cloud.SpriteData.Scale
	CloudCacheDeleteBounds(Cloud)
	// Half diagonal encloses the centered sprite at every rotation.
	Cloud.DrawRadius = sqrt(Cloud.ObjectData.Size.Width*Cloud.ObjectData.Size.Width+Cloud.ObjectData.Size.Height*Cloud.ObjectData.Size.Height)*0.5+2.0
	
	if Position.x = 0 and Position.y = 0
		Cloud.ObjectData.Position.x = World.Size.Width+(Cloud.ObjectData.Size.Width)
		Cloud.ObjectData.Position.y = World.Size.Height*0.5
	else
		Cloud.ObjectData.Position = Position
	endif	
	SpritePositionCalc(Cloud.SpriteData.Position,Cloud.ObjectData.Position,World.Position)
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudAdd(CloudList ref as TCloudList,ProtoCloud ref as TProtoCloud,World ref as TWorld,Position ref as TPosition,Now as integer)
    local Cloud as TCloud
    CloudNew(Cloud,ProtoCloud,World,Position,Now)
    CloudInsertPrepared(CloudList,ProtoCloud,Cloud)
endfunction

// Same reference insertion for production C and the controlled C churn.
// D inserts a prepared cloud directly, without a free-slot scan.
function CloudInsertPrepared(CloudList ref as TCloudList,ProtoCloud ref as TProtoCloud,Cloud ref as TCloud)
    local Found as integer
    local i as integer
    if CloudProductionIndividual = TRUE
        if CloudProductionFree.Length >= 0
            Cloud.FixtureSlot = CloudProductionFree[CloudProductionFree.Length]
            CloudProductionFree.Remove(CloudProductionFree.Length)
        else
            Cloud.FixtureSlot = CloudIndividualIDs.Length+1
        endif
        CloudList.Cloud.Insert(Cloud)
        i = CloudList.Cloud.Length
        CloudProductionBind(CloudList.Cloud[i],ProtoCloud,CloudList.Cloud[i].FixtureSlot)
        exitfunction
    endif
    if CloudDenseExperiment = TRUE
        CloudList.Cloud.Insert(Cloud)
        exitfunction
    endif
	Found = FALSE
	i = CloudList.FirstFree
	while Found = FALSE and i <= CloudList.Cloud.Length
		if CloudList.Cloud[i].Enabled = FALSE
			Found = TRUE
		else
			i = i+1
		endif
	endwhile
	
	if Found = FALSE
		CloudList.Cloud.Insert(Cloud)
		i = CloudList.Cloud.Length
		CloudList.FirstFree = i
	else
		CloudList.Cloud[i] = Cloud
		CloudList.FirstFree = i+1
	endif

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudCreate(CloudList ref as TCloudList,ProtoCloud ref as TProtoCloud,World ref as TWorld,Now as integer)
	
	local Value as integer
	local Found as integer
	local i as integer
	local k as integer
	local Cloud as TCloud
	local Position as TPosition
	local CloudType as integer
	local Remaining as integer
	local LastSpawn as integer
	
	Value = FALSE
	
	if TimeGetDelta(CloudList.CreateTimer,Now) > 0
		
		Position.x = 0
		Position.y = 0
		
		Remaining = CLOUD_PRODUCTION_LIMIT-CloudCountAll(CloudList)
		LastSpawn = random(1,5)
		if LastSpawn >= Remaining then LastSpawn = Remaining-1
		for k = 0 to LastSpawn
			
			CloudAdd(CloudList,ProtoCloud,World,Position,Now)
			Value = TRUE
		
		next k
		
		TimeReset(CloudList.CreateTimer,Now)
	
	endif
	
endfunction Value

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudDelete(CloudList ref as TCloudList,Index as integer)
	
	CloudList.Cloud[Index].Enabled = FALSE
	if CloudList.FirstFree > Index
		CloudList.FirstFree = Index
	endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudMove(Cloud ref as TCloud,World ref as TWorld,Now as integer)
	local TimerDeltaMs as integer
	local TimerStepRange as float

	if Cloud.Enabled = TRUE
		TimerDeltaMs = TimeGetDelta(Cloud.ObjectData.MoveTimer,Now)
		if TimerDeltaMs > 0
			TimerStepRange = TimerDeltaMs
			if TimerLegacyMode = TRUE then TimerStepRange = Cloud.ObjectData.MoveTimer.CalcRange

			if Cloud.ObjectData.RotationAlignment = 1
			Cloud.SpriteData.Angle = Cloud.SpriteData.Angle + Cloud.ObjectData.Rotation
			else
				Cloud.SpriteData.Angle = Cloud.SpriteData.Angle - Cloud.ObjectData.Rotation
			endif

			if Random(0,100) < 15
				Cloud.ObjectData.MoveAlignment.x = random(0,1)
			endif
			
			if Cloud.ObjectData.MoveAlignment.y = 0
				if Cloud.ObjectData.MoveSpeed.x < Cloud.ObjectData.MoveSpeedMax.x
					Cloud.ObjectData.MoveSpeed.x = Cloud.ObjectData.MoveSpeed.x - Cloud.ObjectData.MoveAcceleration.x
				endif
			else
				if Cloud.ObjectData.MoveSpeed.x > 0
					Cloud.ObjectData.MoveSpeed.x = Cloud.ObjectData.MoveSpeed.x + Cloud.ObjectData.MoveAcceleration.x
				endif
			endif
			
			Cloud.ObjectData.MoveSpeed.x = Cloud.ObjectData.MoveSpeed.x - Cloud.ObjectData.MoveAcceleration.x
			
			if Random(0,100) < 15
				Cloud.ObjectData.MoveAlignment.y = random(0,1)
			endif
			
			if Cloud.ObjectData.MoveAlignment.y = 0
				if Cloud.ObjectData.MoveSpeed.y < Cloud.ObjectData.MoveSpeedMax.y
					Cloud.ObjectData.MoveSpeed.y = Cloud.ObjectData.MoveSpeed.y - Cloud.ObjectData.MoveAcceleration.y
				endif
			else
				if Cloud.ObjectData.MoveSpeed.y > 0
					Cloud.ObjectData.MoveSpeed.y = Cloud.ObjectData.MoveSpeed.y + Cloud.ObjectData.MoveAcceleration.y
				endif
			endif
			
			Cloud.ObjectData.Position.x = Cloud.ObjectData.Position.x + Cloud.ObjectData.MoveSpeed.x * TimerStepRange
			Cloud.ObjectData.Position.y = Cloud.ObjectData.Position.y + Cloud.ObjectData.MoveSpeed.y * TimerStepRange
			
			SpritePositionCalc(Cloud.SpriteData.Position,Cloud.ObjectData.Position,World.Position)
			
			TimeReset(Cloud.ObjectData.MoveTimer,Now)
			
		endif
	endif

endfunction

// Identical motion body, with no Enabled test in dense D.
function CloudMoveDense(Cloud ref as TCloud,World ref as TWorld,Now as integer)
	local TimerDeltaMs as integer
	local TimerStepRange as float

		TimerDeltaMs = TimeGetDelta(Cloud.ObjectData.MoveTimer,Now)
		if TimerDeltaMs > 0
			TimerStepRange = TimerDeltaMs
			if TimerLegacyMode = TRUE then TimerStepRange = Cloud.ObjectData.MoveTimer.CalcRange

			if Cloud.ObjectData.RotationAlignment = 1
			Cloud.SpriteData.Angle = Cloud.SpriteData.Angle + Cloud.ObjectData.Rotation
			else
				Cloud.SpriteData.Angle = Cloud.SpriteData.Angle - Cloud.ObjectData.Rotation
			endif

			if Random(0,100) < 15
				Cloud.ObjectData.MoveAlignment.x = random(0,1)
			endif
			
			if Cloud.ObjectData.MoveAlignment.y = 0
				if Cloud.ObjectData.MoveSpeed.x < Cloud.ObjectData.MoveSpeedMax.x
					Cloud.ObjectData.MoveSpeed.x = Cloud.ObjectData.MoveSpeed.x - Cloud.ObjectData.MoveAcceleration.x
				endif
			else
				if Cloud.ObjectData.MoveSpeed.x > 0
					Cloud.ObjectData.MoveSpeed.x = Cloud.ObjectData.MoveSpeed.x + Cloud.ObjectData.MoveAcceleration.x
				endif
			endif
			
			Cloud.ObjectData.MoveSpeed.x = Cloud.ObjectData.MoveSpeed.x - Cloud.ObjectData.MoveAcceleration.x
			
			if Random(0,100) < 15
				Cloud.ObjectData.MoveAlignment.y = random(0,1)
			endif
			
			if Cloud.ObjectData.MoveAlignment.y = 0
				if Cloud.ObjectData.MoveSpeed.y < Cloud.ObjectData.MoveSpeedMax.y
					Cloud.ObjectData.MoveSpeed.y = Cloud.ObjectData.MoveSpeed.y - Cloud.ObjectData.MoveAcceleration.y
				endif
			else
				if Cloud.ObjectData.MoveSpeed.y > 0
					Cloud.ObjectData.MoveSpeed.y = Cloud.ObjectData.MoveSpeed.y + Cloud.ObjectData.MoveAcceleration.y
				endif
			endif
			
			Cloud.ObjectData.Position.x = Cloud.ObjectData.Position.x + Cloud.ObjectData.MoveSpeed.x * TimerStepRange
			Cloud.ObjectData.Position.y = Cloud.ObjectData.Position.y + Cloud.ObjectData.MoveSpeed.y * TimerStepRange
			
			SpritePositionCalc(Cloud.SpriteData.Position,Cloud.ObjectData.Position,World.Position)
			
			TimeReset(Cloud.ObjectData.MoveTimer,Now)
			
		endif

endfunction

function CloudFlatInit(Cloud ref as TCloud,World ref as TWorld)
    Cloud.FlatX = Cloud.ObjectData.Position.x
    Cloud.FlatY = Cloud.ObjectData.Position.y
    Cloud.FlatScreenY = Cloud.SpriteData.Position.y
    Cloud.FlatSpeedX = Cloud.ObjectData.MoveSpeed.x
    Cloud.FlatSpeedY = Cloud.ObjectData.MoveSpeed.y
    Cloud.FlatMaxX = Cloud.ObjectData.MoveSpeedMax.x
    Cloud.FlatMaxY = Cloud.ObjectData.MoveSpeedMax.y
    Cloud.FlatAccelX = Cloud.ObjectData.MoveAcceleration.x
    Cloud.FlatAccelY = Cloud.ObjectData.MoveAcceleration.y
    Cloud.FlatAlignX = Cloud.ObjectData.MoveAlignment.x
    Cloud.FlatAlignY = Cloud.ObjectData.MoveAlignment.y
    Cloud.FlatAngle = Cloud.SpriteData.Angle
    Cloud.FlatRotationAlign = Cloud.ObjectData.RotationAlignment
    Cloud.FlatRotation = Cloud.ObjectData.Rotation
    Cloud.FlatSignedRotation = Cloud.FlatRotation
    if Cloud.ObjectData.RotationAlignment <> 1 then Cloud.FlatSignedRotation = -Cloud.FlatRotation
    Cloud.FlatScale = Cloud.SpriteData.Scale
    Cloud.FlatLayer = 0
    if Cloud.FlatScale >= 0.25 and Cloud.FlatScale <= 1 then Cloud.FlatLayer = 1
    if Cloud.FlatScale >= 1 and Cloud.FlatScale <= 1.75 then Cloud.FlatLayer = Cloud.FlatLayer+2
    Cloud.FlatTimer = Cloud.ObjectData.MoveTimer
    Cloud.FlatStamp = Cloud.ObjectData.MoveTimer.Stamp
    Cloud.FlatDeleteMinX = -Cloud.DeleteMarginX
    Cloud.FlatDeleteMaxX = World.Size.Width+Cloud.DeleteMarginX
    Cloud.FlatDeleteMinY = -Cloud.DeleteMarginY
    Cloud.FlatDeleteMaxY = World.Size.Height+Cloud.DeleteMarginY
endfunction

function CloudMoveFlat(Cloud ref as TCloud,World ref as TWorld,Now as integer)
	local TimerDeltaMs as integer
	local TimerStepRange as float

		TimerDeltaMs = TimeGetDelta(Cloud.FlatTimer,Now)
		if TimerDeltaMs > 0
			TimerStepRange = TimerDeltaMs
			if TimerLegacyMode = TRUE then TimerStepRange = Cloud.FlatTimer.CalcRange

			if Cloud.FlatRotationAlign = 1
			Cloud.FlatAngle = Cloud.FlatAngle + Cloud.FlatRotation
			else
				Cloud.FlatAngle = Cloud.FlatAngle - Cloud.FlatRotation
			endif

			if Random(0,100) < 15
				Cloud.FlatAlignX = random(0,1)
			endif
			
			if Cloud.FlatAlignY = 0
				if Cloud.FlatSpeedX < Cloud.FlatMaxX
					Cloud.FlatSpeedX = Cloud.FlatSpeedX - Cloud.FlatAccelX
				endif
			else
				if Cloud.FlatSpeedX > 0
					Cloud.FlatSpeedX = Cloud.FlatSpeedX + Cloud.FlatAccelX
				endif
			endif
			
			Cloud.FlatSpeedX = Cloud.FlatSpeedX - Cloud.FlatAccelX
			
			if Random(0,100) < 15
				Cloud.FlatAlignY = random(0,1)
			endif
			
			if Cloud.FlatAlignY = 0
				if Cloud.FlatSpeedY < Cloud.FlatMaxY
					Cloud.FlatSpeedY = Cloud.FlatSpeedY - Cloud.FlatAccelY
				endif
			else
				if Cloud.FlatSpeedY > 0
					Cloud.FlatSpeedY = Cloud.FlatSpeedY + Cloud.FlatAccelY
				endif
			endif
			
			Cloud.FlatX = Cloud.FlatX + Cloud.FlatSpeedX * TimerStepRange
			Cloud.FlatY = Cloud.FlatY + Cloud.FlatSpeedY * TimerStepRange
			
			Cloud.FlatScreenY = Cloud.FlatY-World.Position.y
			
			TimeReset(Cloud.FlatTimer,Now)
			
		endif

endfunction

function CloudMoveFlatTimer(Cloud ref as TCloud,World ref as TWorld,Now as integer)

	local Delta as integer
	local CalcRange as float
	if Now > Cloud.FlatStamp+10
		Delta = Now-Cloud.FlatStamp
		CalcRange = Delta*0.001*10.0*100.0

			if Cloud.FlatRotationAlign = 1
			Cloud.FlatAngle = Cloud.FlatAngle + Cloud.FlatRotation
			else
				Cloud.FlatAngle = Cloud.FlatAngle - Cloud.FlatRotation
			endif

			if Random(0,100) < 15
				Cloud.FlatAlignX = random(0,1)
			endif
			
			if Cloud.FlatAlignY = 0
				if Cloud.FlatSpeedX < Cloud.FlatMaxX
					Cloud.FlatSpeedX = Cloud.FlatSpeedX - Cloud.FlatAccelX
				endif
			else
				if Cloud.FlatSpeedX > 0
					Cloud.FlatSpeedX = Cloud.FlatSpeedX + Cloud.FlatAccelX
				endif
			endif
			
			Cloud.FlatSpeedX = Cloud.FlatSpeedX - Cloud.FlatAccelX
			
			if Random(0,100) < 15
				Cloud.FlatAlignY = random(0,1)
			endif
			
			if Cloud.FlatAlignY = 0
				if Cloud.FlatSpeedY < Cloud.FlatMaxY
					Cloud.FlatSpeedY = Cloud.FlatSpeedY - Cloud.FlatAccelY
				endif
			else
				if Cloud.FlatSpeedY > 0
					Cloud.FlatSpeedY = Cloud.FlatSpeedY + Cloud.FlatAccelY
				endif
			endif
			
			Cloud.FlatX = Cloud.FlatX + Cloud.FlatSpeedX * CalcRange
			Cloud.FlatY = Cloud.FlatY + Cloud.FlatSpeedY * CalcRange
			
			Cloud.FlatScreenY = Cloud.FlatY-World.Position.y
			
			Cloud.FlatStamp = Now
			
		endif

endfunction

function CloudMoveFlatSigned(Cloud ref as TCloud,World ref as TWorld,Now as integer)

	local Delta as integer
	local CalcRange as float
	if Now > Cloud.FlatStamp+10
		Delta = Now-Cloud.FlatStamp
		CalcRange = Delta*0.001*10.0*100.0

			Cloud.FlatAngle = Cloud.FlatAngle + Cloud.FlatSignedRotation

			if Random(0,100) < 15
				Cloud.FlatAlignX = random(0,1)
			endif
			
			if Cloud.FlatAlignY = 0
				if Cloud.FlatSpeedX < Cloud.FlatMaxX
					Cloud.FlatSpeedX = Cloud.FlatSpeedX - Cloud.FlatAccelX
				endif
			else
				if Cloud.FlatSpeedX > 0
					Cloud.FlatSpeedX = Cloud.FlatSpeedX + Cloud.FlatAccelX
				endif
			endif
			
			Cloud.FlatSpeedX = Cloud.FlatSpeedX - Cloud.FlatAccelX
			
			if Random(0,100) < 15
				Cloud.FlatAlignY = random(0,1)
			endif
			
			if Cloud.FlatAlignY = 0
				if Cloud.FlatSpeedY < Cloud.FlatMaxY
					Cloud.FlatSpeedY = Cloud.FlatSpeedY - Cloud.FlatAccelY
				endif
			else
				if Cloud.FlatSpeedY > 0
					Cloud.FlatSpeedY = Cloud.FlatSpeedY + Cloud.FlatAccelY
				endif
			endif
			
			Cloud.FlatX = Cloud.FlatX + Cloud.FlatSpeedX * CalcRange
			Cloud.FlatY = Cloud.FlatY + Cloud.FlatSpeedY * CalcRange
			
			Cloud.FlatScreenY = Cloud.FlatY-World.Position.y
			
			Cloud.FlatStamp = Now
			
		endif

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudMoveAll(CloudList ref as TCloudList,World ref as TWorld,Now as integer)

	Local i as integer
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 4 and CloudIndividualIDs.Length >= 0
		CloudMoveAllFlatBounds(CloudList,World,Now)
		exitfunction
	endif
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 3 and CloudIndividualIDs.Length >= 0
		CloudMoveAllFlatSigned(CloudList,World,Now)
		exitfunction
	endif
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 2 and CloudIndividualIDs.Length >= 0
		CloudMoveAllFlatTimer(CloudList,World,Now)
		exitfunction
	endif
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 1 and CloudIndividualIDs.Length >= 0
		CloudMoveAllFlat(CloudList,World,Now)
		exitfunction
	endif
	if CloudProductionIndividual = TRUE or (CloudDenseExperiment = TRUE and CloudIndividualIDs.Length >= 0)
		CloudMoveAllDense(CloudList,World,Now)
		exitfunction
	endif
	if CloudReferenceBounds = FALSE
		CloudMoveAllCached(CloudList,World,Now)
		exitfunction
	endif
	
	for i = 0 to CloudList.Cloud.Length
		if CloudList.Cloud[i].Enabled = TRUE
			CloudMove(CloudList.Cloud[i],World,Now)
			if CloudList.Cloud[i].ObjectData.Position.y > World.Size.Height+CloudList.Cloud[i].ObjectData.Size.Height*CloudList.Cloud[i].SpriteData.Scale
				CloudDelete(CloudList,i)
			else
				if CloudList.Cloud[i].ObjectData.Position.y < -CloudList.Cloud[i].ObjectData.Size.Height*CloudList.Cloud[i].SpriteData.Scale
					CloudDelete(CloudList,i)
				else
					if CloudList.Cloud[i].ObjectData.Position.x > World.Size.Width+CloudList.Cloud[i].ObjectData.Size.Width*CloudList.Cloud[i].SpriteData.Scale
						CloudDelete(CloudList,i)
					else
						if CloudList.Cloud[i].ObjectData.Position.x < -CloudList.Cloud[i].ObjectData.Size.Width*CloudList.Cloud[i].SpriteData.Scale
							CloudDelete(CloudList,i)
						endif
					endif
				endif
			endif
		endif
	next i
	
endfunction

function CloudMoveAllCached(CloudList ref as TCloudList,World ref as TWorld,Now as integer)

	Local i as integer
	
	for i = 0 to CloudList.Cloud.Length
		if CloudList.Cloud[i].Enabled = TRUE
			CloudMove(CloudList.Cloud[i],World,Now)
			if CloudList.Cloud[i].ObjectData.Position.y > World.Size.Height+CloudList.Cloud[i].DeleteMarginY
				CloudDelete(CloudList,i)
			else
				if CloudList.Cloud[i].ObjectData.Position.y < -CloudList.Cloud[i].DeleteMarginY
					CloudDelete(CloudList,i)
				else
					if CloudList.Cloud[i].ObjectData.Position.x > World.Size.Width+CloudList.Cloud[i].DeleteMarginX
						CloudDelete(CloudList,i)
					else
						if CloudList.Cloud[i].ObjectData.Position.x < -CloudList.Cloud[i].DeleteMarginX
							CloudDelete(CloudList,i)
						endif
					endif
				endif
			endif
		endif
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// D removes in ascending order. Do not increment i after Remove shifts the next cloud down.
// The fixture consumes removed seed identities after the movement pass.
function CloudDenseRemoveAt(CloudList ref as TCloudList,Index as integer)
    if CloudProductionIndividual = TRUE
        CloudProductionFree.Insert(CloudList.Cloud[Index].FixtureSlot)
    else
        CloudDenseRemoved.Insert(CloudList.Cloud[Index].FixtureSlot)
    endif
    CloudList.Cloud.Remove(Index)
endfunction

function CloudMoveAllDense(CloudList ref as TCloudList,World ref as TWorld,Now as integer)
    local i as integer
    local RemoveCloud as integer
    i = 0
    while i <= CloudList.Cloud.Length
        CloudMoveDense(CloudList.Cloud[i],World,Now)
        RemoveCloud = FALSE
        if CloudList.Cloud[i].ObjectData.Position.y > World.Size.Height+CloudList.Cloud[i].DeleteMarginY
            RemoveCloud = TRUE
        else
            if CloudList.Cloud[i].ObjectData.Position.y < -CloudList.Cloud[i].DeleteMarginY
                RemoveCloud = TRUE
            else
                if CloudList.Cloud[i].ObjectData.Position.x > World.Size.Width+CloudList.Cloud[i].DeleteMarginX
                    RemoveCloud = TRUE
                else
                    if CloudList.Cloud[i].ObjectData.Position.x < -CloudList.Cloud[i].DeleteMarginX then RemoveCloud = TRUE
                endif
            endif
        endif
        if RemoveCloud = TRUE
            CloudDenseRemoveAt(CloudList,i)
        else
            i = i+1
        endif
    endwhile
endfunction

function CloudMoveAllFlat(CloudList ref as TCloudList,World ref as TWorld,Now as integer)
    local i as integer
    local RemoveCloud as integer
    i = 0
    while i <= CloudList.Cloud.Length
        CloudMoveFlat(CloudList.Cloud[i],World,Now)
        RemoveCloud = FALSE
        if CloudList.Cloud[i].FlatY > World.Size.Height+CloudList.Cloud[i].DeleteMarginY
            RemoveCloud = TRUE
        else
            if CloudList.Cloud[i].FlatY < -CloudList.Cloud[i].DeleteMarginY
                RemoveCloud = TRUE
            else
                if CloudList.Cloud[i].FlatX > World.Size.Width+CloudList.Cloud[i].DeleteMarginX
                    RemoveCloud = TRUE
                else
                    if CloudList.Cloud[i].FlatX < -CloudList.Cloud[i].DeleteMarginX then RemoveCloud = TRUE
                endif
            endif
        endif
        if RemoveCloud = TRUE
            CloudDenseRemoveAt(CloudList,i)
        else
            i = i+1
        endif
    endwhile
endfunction

function CloudMoveAllFlatTimer(CloudList ref as TCloudList,World ref as TWorld,Now as integer)
    local i as integer
    local RemoveCloud as integer
    i = 0
    while i <= CloudList.Cloud.Length
        CloudMoveFlatTimer(CloudList.Cloud[i],World,Now)
        RemoveCloud = FALSE
        if CloudList.Cloud[i].FlatY > World.Size.Height+CloudList.Cloud[i].DeleteMarginY
            RemoveCloud = TRUE
        else
            if CloudList.Cloud[i].FlatY < -CloudList.Cloud[i].DeleteMarginY
                RemoveCloud = TRUE
            else
                if CloudList.Cloud[i].FlatX > World.Size.Width+CloudList.Cloud[i].DeleteMarginX
                    RemoveCloud = TRUE
                else
                    if CloudList.Cloud[i].FlatX < -CloudList.Cloud[i].DeleteMarginX then RemoveCloud = TRUE
                endif
            endif
        endif
        if RemoveCloud = TRUE
            CloudDenseRemoveAt(CloudList,i)
        else
            i = i+1
        endif
    endwhile
endfunction

function CloudMoveAllFlatSigned(CloudList ref as TCloudList,World ref as TWorld,Now as integer)
    local i as integer
    local RemoveCloud as integer
    i = 0
    while i <= CloudList.Cloud.Length
        CloudMoveFlatSigned(CloudList.Cloud[i],World,Now)
        RemoveCloud = FALSE
        if CloudList.Cloud[i].FlatY > World.Size.Height+CloudList.Cloud[i].DeleteMarginY
            RemoveCloud = TRUE
        else
            if CloudList.Cloud[i].FlatY < -CloudList.Cloud[i].DeleteMarginY
                RemoveCloud = TRUE
            else
                if CloudList.Cloud[i].FlatX > World.Size.Width+CloudList.Cloud[i].DeleteMarginX
                    RemoveCloud = TRUE
                else
                    if CloudList.Cloud[i].FlatX < -CloudList.Cloud[i].DeleteMarginX then RemoveCloud = TRUE
                endif
            endif
        endif
        if RemoveCloud = TRUE
            CloudDenseRemoveAt(CloudList,i)
        else
            i = i+1
        endif
    endwhile
endfunction

function CloudMoveAllFlatBounds(CloudList ref as TCloudList,World ref as TWorld,Now as integer)
    local i as integer
    local RemoveCloud as integer
    i = 0
    while i <= CloudList.Cloud.Length
        CloudMoveFlatSigned(CloudList.Cloud[i],World,Now)
        RemoveCloud = FALSE
        if CloudList.Cloud[i].FlatY > CloudList.Cloud[i].FlatDeleteMaxY
            RemoveCloud = TRUE
        else
            if CloudList.Cloud[i].FlatY < CloudList.Cloud[i].FlatDeleteMinY
                RemoveCloud = TRUE
            else
                if CloudList.Cloud[i].FlatX > CloudList.Cloud[i].FlatDeleteMaxX
                    RemoveCloud = TRUE
                else
                    if CloudList.Cloud[i].FlatX < CloudList.Cloud[i].FlatDeleteMinX then RemoveCloud = TRUE
                endif
            endif
        endif
        if RemoveCloud = TRUE
            CloudDenseRemoveAt(CloudList,i)
        else
            i = i+1
        endif
    endwhile
endfunction

function CloudDraw(Cloud ref as TCloud,ProtoCloud ref as TProtoCloud,ScaleMin as float,ScaleMax as float)
	
	if Cloud.Enabled = TRUE
		if Cloud.SpriteData.Scale >= ScaleMin and Cloud.SpriteData.Scale <= ScaleMax
			if RenderCloudCullDisabled = FALSE
                if Cloud.SpriteData.Position.x+Cloud.DrawRadius < 0 or Cloud.SpriteData.Position.x-Cloud.DrawRadius > RenderViewWidth or Cloud.SpriteData.Position.y+Cloud.DrawRadius < 0 or Cloud.SpriteData.Position.y-Cloud.DrawRadius > RenderViewHeight
                    if FramePerfEnabled = TRUE then RenderCloudSkipped = RenderCloudSkipped+1
                    exitfunction
                endif
            endif
            if FramePerfEnabled = TRUE then RenderCloudDrawn = RenderCloudDrawn+1
			SpriteDraw(ProtoCloud.AnimCloud[Cloud.CloudType].Sprite,Cloud.SpriteData)
		endif
	endif
	
endfunction

// Same visibility, scale passes and order as CloudDraw; static state is pre-set.
function CloudDrawIndividual(Cloud ref as TCloud,SpriteID as integer,ScaleMin as float,ScaleMax as float)
	
	if Cloud.Enabled = TRUE
		if Cloud.SpriteData.Scale >= ScaleMin and Cloud.SpriteData.Scale <= ScaleMax
			if RenderCloudCullDisabled = FALSE
                if Cloud.SpriteData.Position.x+Cloud.DrawRadius < 0 or Cloud.SpriteData.Position.x-Cloud.DrawRadius > RenderViewWidth or Cloud.SpriteData.Position.y+Cloud.DrawRadius < 0 or Cloud.SpriteData.Position.y-Cloud.DrawRadius > RenderViewHeight
                    if FramePerfEnabled = TRUE then RenderCloudSkipped = RenderCloudSkipped+1
                    exitfunction
                endif
            endif
            if FramePerfEnabled = TRUE then RenderCloudDrawn = RenderCloudDrawn+1
			SetSpriteAngle(SpriteID,Cloud.SpriteData.Angle)
			SetSpritePositionByOffset(SpriteID,Cloud.SpriteData.Position.x,Cloud.SpriteData.Position.y)
			DrawSprite(SpriteID)
		endif
	endif
	
endfunction

// D is dense: every element is active; seed identity selects the fixed sprite.
function CloudDrawIndividualDense(Cloud ref as TCloud,SpriteID as integer,ScaleMin as float,ScaleMax as float)
	
		if Cloud.SpriteData.Scale >= ScaleMin and Cloud.SpriteData.Scale <= ScaleMax
			if RenderCloudCullDisabled = FALSE
                if Cloud.SpriteData.Position.x+Cloud.DrawRadius < 0 or Cloud.SpriteData.Position.x-Cloud.DrawRadius > RenderViewWidth or Cloud.SpriteData.Position.y+Cloud.DrawRadius < 0 or Cloud.SpriteData.Position.y-Cloud.DrawRadius > RenderViewHeight
                    if FramePerfEnabled = TRUE then RenderCloudSkipped = RenderCloudSkipped+1
                    exitfunction
                endif
            endif
            if FramePerfEnabled = TRUE then RenderCloudDrawn = RenderCloudDrawn+1
			SetSpriteAngle(SpriteID,Cloud.SpriteData.Angle)
			SetSpritePositionByOffset(SpriteID,Cloud.SpriteData.Position.x,Cloud.SpriteData.Position.y)
			DrawSprite(SpriteID)
		endif
	
endfunction

function CloudDrawIndividualFlat(Cloud ref as TCloud,SpriteID as integer,ScaleMin as float,ScaleMax as float)
	
		if Cloud.FlatScale >= ScaleMin and Cloud.FlatScale <= ScaleMax
			if RenderCloudCullDisabled = FALSE
                if Cloud.FlatX+Cloud.DrawRadius < 0 or Cloud.FlatX-Cloud.DrawRadius > RenderViewWidth or Cloud.FlatScreenY+Cloud.DrawRadius < 0 or Cloud.FlatScreenY-Cloud.DrawRadius > RenderViewHeight
                    if FramePerfEnabled = TRUE then RenderCloudSkipped = RenderCloudSkipped+1
                    exitfunction
                endif
            endif
            if FramePerfEnabled = TRUE then RenderCloudDrawn = RenderCloudDrawn+1
			SetSpriteAngle(SpriteID,Cloud.FlatAngle)
			SetSpritePositionByOffset(SpriteID,Cloud.FlatX,Cloud.FlatScreenY)
			DrawSprite(SpriteID)
		endif
	
endfunction

function CloudDrawIndividualLayer(Cloud ref as TCloud,SpriteID as integer,Layer as integer)
	
		if Cloud.FlatLayer = Layer or Cloud.FlatLayer = 3
			if RenderCloudCullDisabled = FALSE
                if Cloud.FlatX+Cloud.DrawRadius < 0 or Cloud.FlatX-Cloud.DrawRadius > RenderViewWidth or Cloud.FlatScreenY+Cloud.DrawRadius < 0 or Cloud.FlatScreenY-Cloud.DrawRadius > RenderViewHeight
                    if FramePerfEnabled = TRUE then RenderCloudSkipped = RenderCloudSkipped+1
                    exitfunction
                endif
            endif
            if FramePerfEnabled = TRUE then RenderCloudDrawn = RenderCloudDrawn+1
			SetSpriteAngle(SpriteID,Cloud.FlatAngle)
			SetSpritePositionByOffset(SpriteID,Cloud.FlatX,Cloud.FlatScreenY)
			DrawSprite(SpriteID)
		endif
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudDrawAll(CloudList ref as TCloudList,ProtoCloud ref as TProtoCloud,ScaleMin as float,ScaleMax as float)
	
	local i as integer
	local Layer as integer
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 6 and CloudIndividualIDs.Length >= 0
		Layer = 1
		if ScaleMin = 1 then Layer = 2
		for i = 0 to CloudList.Cloud.Length
			CloudDrawIndividualLayer(CloudList.Cloud[i],CloudList.Cloud[i].FlatSpriteID,Layer)
		next i
		exitfunction
	endif
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 5 and CloudIndividualIDs.Length >= 0
		for i = 0 to CloudList.Cloud.Length
			CloudDrawIndividualFlat(CloudList.Cloud[i],CloudList.Cloud[i].FlatSpriteID,ScaleMin,ScaleMax)
		next i
		exitfunction
	endif
	if CloudDenseExperiment = TRUE and CloudBenchmarkMode >= 1 and CloudIndividualIDs.Length >= 0
		for i = 0 to CloudList.Cloud.Length
			CloudDrawIndividualFlat(CloudList.Cloud[i],CloudIndividualIDs[CloudList.Cloud[i].FixtureSlot],ScaleMin,ScaleMax)
		next i
		exitfunction
	endif
	if CloudDenseExperiment = TRUE and CloudIndividualIDs.Length >= 0
		for i = 0 to CloudList.Cloud.Length
			CloudDrawIndividualDense(CloudList.Cloud[i],CloudIndividualIDs[CloudList.Cloud[i].FixtureSlot],ScaleMin,ScaleMax)
		next i
		exitfunction
	endif
	// Production D: resource slots survive array compaction; missing IDs fall back.
	if CloudProductionIndividual = TRUE
		for i = 0 to CloudList.Cloud.Length
			if CloudIndividualIDs[CloudList.Cloud[i].FixtureSlot] > 0
				CloudDrawIndividualDense(CloudList.Cloud[i],CloudIndividualIDs[CloudList.Cloud[i].FixtureSlot],ScaleMin,ScaleMax)
			else
				CloudDraw(CloudList.Cloud[i],ProtoCloud,ScaleMin,ScaleMax)
			endif
		next i
		exitfunction
	endif
	if CloudProductionIndividual = FALSE and CloudIndividualIDs.Length >= 0 and CloudIndividualIDs.Length = CloudList.Cloud.Length
		for i = 0 to CloudList.Cloud.Length
			CloudDrawIndividual(CloudList.Cloud[i],CloudIndividualIDs[i],ScaleMin,ScaleMax)
		next i
		exitfunction
	endif
	for i = 0 to CloudList.Cloud.Length
		CloudDraw(CloudList.Cloud[i],ProtoCloud,ScaleMin,ScaleMax)
	next i
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function CloudCountAll(CloudList ref as TCloudList)
	local i as integer
	local Count as integer
	if CloudProductionIndividual = TRUE or CloudDenseExperiment = TRUE then exitfunction CloudList.Cloud.Length+1
	
	Count = 0
	
	for i = 0 to CloudList.Cloud.Length
		if CloudList.Cloud[i].Enabled = TRUE
			Count = Count +1
		endif
	next i
	
endfunction Count

//----------------------------------------------------------------------
// 
//---------------------------------------------------------------------


