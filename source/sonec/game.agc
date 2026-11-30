
#constant TOUCHDOWN_COUNTDOWN_MS 3000

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GameCreate(Game ref as TGame,vx as integer,vy as integer)
	
	Game.Screen.Width = vx
	Game.Screen.Height = vy
	
	GameProtoLoad(Game)
	DamageArmorLoad()
    ExplosionConfigLoad()
	FlarakProtoLoad()
	ProtoJumppodLoad()
	ProtoSmokeLoad()
	WarningCreate(Game.Warning,Game.Screen)
	
	SetJoystickIndex(Game)
	
	SoundLoad(Game.Sound)
	
	Game.DebugText.Length = 1
	Game.DebugText[0] = CreateText("")
	SetTextPosition(Game.DebugText[0],10,35)
	SetTextSize(Game.DebugText[0],16)
	SetTextColor(Game.DebugText[0],255,255,255,255)
	Game.DebugText[1] = CreateText("")
	SetTextPosition(Game.DebugText[1],10,55)
	SetTextSize(Game.DebugText[1],16)
	SetTextColor(Game.DebugText[1],255,255,255,255)
	Game.IsLost = TRUE
	Game.IsPause = FALSE
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GameProtoLoad(Game ref as TGame)

	local File as TFilePath

	File.Path = "/media/data"
	
	File.Name = "protobackground.json"
	ProtoBackgroundLoad(Game.ProtoBackground,File)
	
	File.Name = "protocloud.json"
	ProtoCloudLoad(Game.ProtoCloud,File)
	
	File.Name = "prototower.json"
	ProtoTowerLoad(Game.ProtoTower,File)
	
	File.Name = "protoplate.json"
	ProtoPlateLoad(Game.ProtoPlate,File)
	
	File.Name = "protochest.json"
	ProtoChestLoad(Game.ProtoChest,File)
	
	File.Name = "protosonec.json"
	ProtoSonecLoad(Game.ProtoSonec,File)

	File.Name = "protojetfire.json"
	ProtoJetfireLoad(Game.ProtoJetfire,File)
	
	File.Name = "protoenergie.json"
	ProtoEnergieLoad(Game.ProtoEnergie,File)
	
	File.Name = "protoflame.json"
	ProtoFlameLoad(Game.ProtoFlame,File)
	
	File.Name = "protobullet.json"
	ProtoBulletLoad(Game.ProtoBullet,File)
	
	File.Name = "protogrenade.json"
	ProtoGrenadeLoad(Game.ProtoGrenade,File)
	
	File.Name = "protoplasmablitz.json"
	ProtoPlasmaBlitzLoad(Game.ProtoPlasmaBlitz,File)
	
	File.Name = "protoflash.json"
	ProtoFlashLoad(Game.ProtoFlash,File)
	
	File.Name = "protoshield.json"
	ProtoShieldLoad(Game.ProtoShield,File)
	
	File.Name = "protoinenergie.json"
	ProtoInenergieLoad(Game.ProtoInenergie,File)
	
	File.Name = "protoorb.json"
	ProtoOrbLoad(Game.ProtoOrb,File)
	
	File.Name = "protomine.json"
	ProtoMineLoad(Game.ProtoMine,File)
	
	File.Name = "protosimplemine.json"
	ProtoMineLoad(Game.ProtoSimpleMine,File)
	
	// D1: three equally sized 46x30 px drone views, stored as colored art.
	DroneProtoLoad(Game.ProtoDrone)
	BomberProtoLoad(Game.ProtoBomber)
	
	File.Name = "protowalker.json"
	ProtoWalkerLoad(Game.ProtoWalker,File)
	
	GuiImagesLoad(Game.Gui)
	
	ProtoExplosionLoad(Game.ProtoExplosion)
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GameInit(Game ref as TGame,Now as integer)

	local Position as TPosition

	DiagnosticCsvReset()
    DiagnosticStressResetRound()
    DiagnosticBaseResetRound()
    // Continue the active profiling session and render A/B settings.
    FramePerfActive = FALSE
    FramePerfPreviousValid = FALSE
    FramePerfRoundSeen = FALSE
    RenderCloudActive = 0
    RenderCloudDrawn = 0
    RenderCloudSkipped = 0
	DamageReset()
	Game.IsPause = FALSE
	Game.IsLost = FALSE
    Game.TouchdownUntilMs = Now+TOUCHDOWN_COUNTDOWN_MS
    Game.TouchdownNowMs = Now
    Game.TouchdownStarted = FALSE

	WorldInit(Game.World,Game.ProtoBackground,Game.Screen)
	TowerInit(Game.TowerList)
	BackgroundInit(Game.Background,Game.Screen)
    CloudProductionIndividual = FALSE
    if DiagnosticBaseLevel = 0 and DiagnosticStressLevel = 0 then CloudProductionIndividual = TRUE
	CloudInit(Game.CloudList,Game.ProtoCloud,Game.World,Now)
	PlateInit(Game.PlateList)
	FlarakInit()
	ChestInit(Game.ChestList)
	JumppodInit(Now)
	SmokeInit()
    // V3 owns its selected A-Q bank. Other fixtures retain the original
    // baseline; ordinary play and the Q comparison use the production bank.
    if DiagnosticBaseLevel <> 3
        if DiagnosticBaseLevel > 0 or DiagnosticStressLevel > 0 or DiagnosticGameplaySmokeMode = 1
            SmokePrepareRound(Game.ProtoCloud,0)
        else
            SmokePrepareRound(Game.ProtoCloud,16)
        endif
    endif
	JetfireInit(Game.JetfireList)
	EnergieInit(Game.EnergieList)
	SonecInit(Game.Sonec,Game.ProtoSonec,Game.World,Game.Screen,Now)
	ShieldReset(Game.Shield,250,Now)
	ShieldRefresh(Game.Shield,Game.World,Game.Sonec.ObjectData.Position,Now)
	InenergieReset(Game.Inenergie,Now)
	InenergieRefresh(Game.Inenergie,Game.World,Game.Sonec.ObjectData.Position,Now)
	OrbInit(Game.OrbList)
	MineInit(Game.MineList)
	MineInit(Game.SimpleMineList)
	// S3: first automatic spawn attempt occurs after 18-30 seconds of active game time.
	SimpleMineSpawnInit(Game,Now)
	DroneInit(Game.Drone,Game.Screen,Game.World,Now)
	// Discard any deferred destruction event from the previous round.
	DroneDeathEffectPending = FALSE
    local EmptyDroneDeathOrigin as TDamageOrigin
    DroneDeathDamageOrigin = EmptyDroneDeathOrigin
    DroneDeathTargetId = 0
	DroneDeathPosition.x = 0
	DroneDeathPosition.y = 0
	BomberInit(Game.Bomber,Now)
	WarningReset(Game.Warning)
	WalkerInit(Game.WalkerList)
	ExplosionInit(Game.ExplosionList)
	FlashInit(Game.FlashList)
	BulletInit(Game.BulletList)
	GrenadeInit(Game.GrenadeList)
	FlameInit(Game.FlameList)
    // Select the list policy only after clearing the previous round.
    // F/G own their explicit reference/experimental modes; historical
    // BASE and stress fixtures keep their original Flame reference.
    FlamePrepareRound(Game.ProtoFlame)
	PlasmaBlitzInit(Game.PlasmaBlitzList)
	
	//Position.x = 200
	//Position.y = 200
		
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// Initialize Sonec at the countdown boundary, before the first gameplay input.
function GameTouchdownStart(Game ref as TGame,Now as integer)
    if Game.TouchdownStarted = FALSE and Now >= Game.TouchdownUntilMs
        SonecInit(Game.Sonec,Game.ProtoSonec,Game.World,Game.Screen,Now)
        ShieldRefresh(Game.Shield,Game.World,Game.Sonec.ObjectData.Position,Now)
        InenergieRefresh(Game.Inenergie,Game.World,Game.Sonec.ObjectData.Position,Now)
        WarningReset(Game.Warning)
        Game.TouchdownStarted = TRUE
    endif
endfunction

function GameInput(Game ref as TGame,Keys ref as TKeys,Options ref as TGameOptions,Now as integer)

	if Now < Game.TouchdownUntilMs then exitfunction
    GameTouchdownStart(Game,Now)
	if Game.Sonec.SpawnEntering = TRUE or Game.Sonec.IsLost = TRUE then exitfunction
	SonecInput(Game.Sonec,Game.JetfireList,Game.ProtoJetfire,Game.World,Keys,Options,Game.JoystickIndex,Now)
	// Back/Select is handled only while paused in main.agc.

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GameActionInput(Game ref as TGame,Keys ref as TKeys,Now as integer)
    local Depth as TWeaponDepth

	if Now < Game.TouchdownUntilMs then exitfunction
    GameTouchdownStart(Game,Now)
	if Game.Sonec.SpawnEntering = TRUE or Game.Sonec.IsLost = TRUE then exitfunction
    WeaponDepthCaptureSonec(Depth,Game.Sonec,Game.PlateList,Game.ChestList)
	SonecFlameGunInput(Game.Sonec,Game.FlameList,Game.ProtoFlame,Game.World,Game.Sound,Keys,Game.JoystickIndex,Now,Depth)
	SonecPlasmaBlitzGunInput(Game.Sonec,Game.FlashList,Game.ProtoFlash,Game.PlasmaBlitzList,Game.ProtoPlasmaBlitz,Game.World,Keys,Game.JoystickIndex,Now,Depth)
	SonecMGunInput(Game.Sonec,Game.FlashList,Game.ProtoFlash,Game.BulletList,Game.ProtoBullet,Game.World,Game.Sound,Keys,Game.JoystickIndex,Now,Depth)
	SonecGrenadeLauncherInput(Game.Sonec,Game.GrenadeList,Game.ProtoGrenade,Game.World,Game.Sound,Keys,Game.JoystickIndex,Now,Depth)
	SonecShieldInput(Game.Sonec,Game.Shield,Game.World,Keys,Game.JoystickIndex,Now)
	SonecInenergieInput(Game.Sonec,Game.Inenergie,Game.EnergieList,Game.World,Keys,Game.JoystickIndex,Now)

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// D-R3 temporary diagnostic: append one simulation frame to the AGK app-local CSV.
function SonecEdgeCsvWrite(Game ref as TGame,Now as integer)
	local FileID as integer
	local CsvPath as TFilePath
	local EventCode as integer
	local ChestIndex as integer
	local ChestX as float
	local ChestVx as float
	local CsvRow as string
	local PlateX as float
	local PlateVx as float
	local PlateIndex as integer

	if DiagnosticCsvAllowed = FALSE or SonecEdgeCsvEnabled = FALSE then exitfunction

	// FilePathSetAndCheck sets the app-local root even for a new file.
	CsvPath.Path = "/"
	CsvPath.Name = ""
	FilePathSetAndCheck(CsvPath)

	if SonecEdgeCsvStarted = FALSE
		FileID = OpenToWrite("sonec_edge_diagnostics.csv",0)
		if FileID = 0
			SonecEdgeCsvEnabled = FALSE
			exitfunction
		endif
		WriteLine(FileID,"time_ms,event,x,y,vx,vy,carry_x,balance_active,balance_target_x,balance_dx,collision_start_x,collision_end_x,chest_index,chest_x,chest_vx,stand,fall,fly,move,ground_contact,linked_plate,support_type,support_index,hop_impulse_y,move_start_x,move_start_y,pre_collision_vx,pre_collision_vy,post_collision_vx,post_collision_vy,hop_pre_vx,hop_pre_vy,hop_post_vx,hop_post_vy,hop_chest_index,hop_chest_left,hop_chest_right,alignment,world_x,screen_x,plate_x,plate_vx,move_start_vx,after_horizontal_vx,normal_jump,air_thrust_direction,top_contact_trace")
		CloseFile(FileID)
		SonecEdgeCsvStarted = TRUE
	endif

	EventCode = 0
	if Game.Sonec.DebugEdgePending = TRUE
		EventCode = Game.Sonec.DebugEdgeEvent
	endif

	ChestIndex = -1
	ChestX = 0
	ChestVx = 0
	if Game.Sonec.CollisionData.ListType = TYPECHEST
		ChestIndex = Game.Sonec.CollisionData.Index
	endif
	if ChestIndex >= 0 and ChestIndex <= SonecMechanicalList.Chest.Length
		if SonecMechanicalList.Chest[ChestIndex].Enabled = TRUE
			ChestX = SonecMechanicalList.Chest[ChestIndex].ObjectData.Position.x
			ChestVx = SonecMechanicalList.Chest[ChestIndex].ObjectData.MoveSpeed.x
		endif
	else
		ChestIndex = -1
	endif

	PlateX = 0
	PlateVx = 0
	PlateIndex = Game.Sonec.LinkedPlateIndex
	if PlateIndex >= 0 and PlateIndex <= Game.PlateList.Plate.Length
		if Game.PlateList.Plate[PlateIndex].Enabled = TRUE
			PlateX = Game.PlateList.Plate[PlateIndex].ObjectData.Position.x
			PlateVx = Game.PlateList.Plate[PlateIndex].ObjectData.MoveSpeed.x
		endif
	endif

	CsvRow = Str(Now)+","+Str(EventCode)+","+Str(Game.Sonec.ObjectData.Position.x)+","+Str(Game.Sonec.ObjectData.Position.y)+","+Str(Game.Sonec.ObjectData.MoveSpeed.x)+","+Str(Game.Sonec.ObjectData.MoveSpeed.y)+","+Str(Game.Sonec.ObjectData.AutoSpeed.x)
	CsvRow = CsvRow+","+Str(Game.Sonec.BalanceActive)+","+Str(Game.Sonec.BalanceTargetX)+","+Str(Game.Sonec.DebugEdgeAfterBalanceX-Game.Sonec.DebugEdgeBeforeBalanceX)+","+Str(Game.Sonec.DebugEdgeCollisionStartX)+","+Str(Game.Sonec.DebugEdgeCollisionEndX)
	CsvRow = CsvRow+","+Str(ChestIndex)+","+Str(ChestX)+","+Str(ChestVx)+","+Str(Game.Sonec.State.Stand)+","+Str(Game.Sonec.State.Fall)+","+Str(Game.Sonec.State.Fly)+","+Str(Game.Sonec.State.Move)+","+Str(Game.Sonec.GroundContactActive)+","+Str(Game.Sonec.LinkedPlateIndex)
	CsvRow = CsvRow+","+Str(Game.Sonec.CollisionData.ListType)+","+Str(Game.Sonec.CollisionData.Index)
	if EventCode = 3 or EventCode = 4
		CsvRow = CsvRow+","+Str(-SONEC_MINI_HOP_IMPULSE_Y)
	else
		CsvRow = CsvRow+",0"
	endif

	CsvRow = CsvRow+","+Str(Game.Sonec.DebugCsvMoveStartX)+","+Str(Game.Sonec.DebugCsvMoveStartY)+","+Str(Game.Sonec.DebugCsvPreCollisionVX)+","+Str(Game.Sonec.DebugCsvPreCollisionVY)+","+Str(Game.Sonec.DebugCsvPostCollisionVX)+","+Str(Game.Sonec.DebugCsvPostCollisionVY)
	CsvRow = CsvRow+","+Str(Game.Sonec.DebugCsvHopPreVX)+","+Str(Game.Sonec.DebugCsvHopPreVY)+","+Str(Game.Sonec.DebugCsvHopPostVX)+","+Str(Game.Sonec.DebugCsvHopPostVY)+","+Str(Game.Sonec.DebugCsvHopChestIndex)+","+Str(Game.Sonec.DebugCsvHopChestLeft)+","+Str(Game.Sonec.DebugCsvHopChestRight)
	CsvRow = CsvRow+","+Str(Game.Sonec.State.Alignment)+","+Str(Game.World.Position.x)+","+Str(Game.Sonec.SpriteData.Position.x)+","+Str(PlateX)+","+Str(PlateVx)
	CsvRow = CsvRow+","+Str(Game.Sonec.DebugCsvMoveStartVX)+","+Str(Game.Sonec.DebugCsvMoveAfterHorizontalVX)+","+Str(Game.Sonec.NormalJumpActive)+","+Str(Game.Sonec.AirThrustDirection)+","+Game.Sonec.DebugTopTrace

	FileID = OpenToWrite("sonec_edge_diagnostics.csv",1)
	if FileID = 0
		SonecEdgeCsvEnabled = FALSE
		exitfunction
	endif
	WriteLine(FileID,CsvRow)
	CloseFile(FileID)
endfunction

function GameDo(Game ref as TGame,Now as integer)

	local FlarakChance as integer
	local WalkerChance as integer
    local TowerActive as integer
    local PlateActive as integer
	local Index as integer
	local i as integer
    Game.TouchdownNowMs = Now
    // Display the countdown in the existing warning panel, replacing the same notice.
    if Now < Game.TouchdownUntilMs
        // Keep the sky positioned during countdown while gameplay stays frozen.
        BackgroundDo(Game.Background,Game.World,Now)
        Game.Warning.Now = Now
        Game.Warning.Count = 1
        Game.Warning.Notice[0].Kind = 0
        Game.Warning.Notice[0].MessageString = "Touchdown in "+Str((Game.TouchdownUntilMs-Now+999)/1000)+" Sekunden."
        Game.Warning.Notice[0].UntilMs = Game.TouchdownUntilMs
        Game.Warning.Notice[0].PreviewUntilMs = Game.TouchdownUntilMs
        exitfunction
    endif
    if FramePerfActive = TRUE then SimPerfBegin()
    GameTouchdownStart(Game,Now)
    ExplosionUpdateSerial = ExplosionUpdateSerial+1
    if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 then ExplosionDebugInput(Game,Now)
    CollisionPerfFrameBegin()
    ExplosionCapturePoses(Game)
    if FramePerfActive = TRUE then SimPerfMark(0)
	
	BackgroundDo(Game.Background,Game.World,Now)
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and CloudCountAll(Game.CloudList) < CLOUD_PRODUCTION_LIMIT
		if random(0,10000) < 50
			CloudCreate(Game.CloudList,Game.ProtoCloud,Game.World,Now)
		endif
	endif
	CloudMoveAll(Game.CloudList,Game.World,Now)
    if DiagnosticBaseLevel = 2 then DiagnosticBaseRecycleClouds(Game,Now)
    if FramePerfActive = TRUE then SimPerfMark(1)
	SonecDamageBegin(Now)
    CollisionPerfStart(0)
    CollisionCaptureBoxes(Game,Now)
    CollisionPerfEnd(0)
	SonecMove(Game.Sonec,Game.ChestList,Game.World,Game.Screen,Now)
    if FramePerfActive = TRUE then SimPerfMark(2)
	
	
	if FramePerfActive = TRUE then DetailPerfStart(0)
	TowerActive = TowerCountAll(Game.TowerList)
    if FramePerfActive = TRUE then DetailPerfTowerActive = TowerActive
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and TowerActive < 15
		if random(0,10000) < 75
			if FramePerfActive = TRUE then DetailPerfStart(13)
			TowerAdd(Game.TowerList,Game.ProtoTower,Game.World,Now)
			if FramePerfActive = TRUE then DetailPerfEnd(13)
		endif
	endif
	
	if FramePerfActive = TRUE then DetailPerfStart(14)
	TowerMoveAll(Game.TowerList,Game.World,Now)
	TowerCheckAll(Game.TowerList,Game.ProtoTower)
	if FramePerfActive = TRUE then DetailPerfEnd(14)
		
	PlateActive = PlateCountAll(Game.PlateList)
    if FramePerfActive = TRUE then DetailPerfPlateActive = PlateActive
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and PlateActive < 10
		if random(0,10000) < 35
			if FramePerfActive = TRUE then DetailPerfStart(15)
			Index = PlateAdd(Game.PlateList,Game.ProtoPlate,Game.World,Now)
			if FramePerfActive = TRUE then DetailPerfEnd(15)
			if Index >= 0
				if FramePerfActive = TRUE then DetailPerfStart(16)
				ChestAdd(Game.ChestList,Game.ProtoChest,Game.World,Game.PlateList.Plate[Index],Index,Now)
				if FramePerfActive = TRUE then DetailPerfEnd(16)
                // Smaller platforms favor Flak/Flarak; larger ones favor walkers.
                // Chance: 70% at 100px, 35% at 200px, 17.5% at 400px.
                FlarakChance = 700000 / (Game.PlateList.Plate[Index].ObjectData.Size.Width * 0.25)
                if FlarakChance > 7000 then FlarakChance = 7000
                if random(0,10000) < FlarakChance
                    if FramePerfActive = TRUE then DetailPerfStart(17)
                    FlarakSpawn(Game.PlateList,Game.ChestList,Index,Now)
                    if FramePerfActive = TRUE then DetailPerfEnd(17)
                endif
                if FramePerfActive = TRUE then DetailPerfStart(18)
                JumppodSpawnOnPlate(Game,Index,Now)
                if FramePerfActive = TRUE then DetailPerfEnd(18)
				if WalkerCountAll(Game.WalkerList) < 5
					// Longer platforms provide more room for walkers (35% at 200 px).
					WalkerChance = 3500 * Game.PlateList.Plate[Index].ObjectData.Size.Width / 200
					if WalkerChance > 8500 then WalkerChance = 8500
					if random(0,10000) < WalkerChance
						if FramePerfActive = TRUE then DetailPerfStart(19)
						WalkerAdd(Game.WalkerList,Game.ProtoWalker,Game.ChestList,Game.World,Game.PlateList.Plate[Index],Index,Now)
						if FramePerfActive = TRUE then DetailPerfEnd(19)
					endif
				endif
			endif
		endif
	endif
	
	if FramePerfActive = TRUE
        DetailPerfEnd(0)
        DetailPerfStart(1)
    endif
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and EnergieCountAll(Game.EnergieList) < 15
		if random(0,10000) < 15
			EnergieCreate(Game.EnergieList,Game.ProtoEnergie,Game.World,Now)
		endif
	endif
	
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and OrbCountAll(Game.OrbList) < 5
		if random(0,10000) < 15
			OrbAdd(Game.OrbList,Game.ProtoOrb,Game.World,Now)
		endif
	endif
	
    if FramePerfActive = TRUE
        DetailPerfEnd(1)
        DetailPerfStart(2)
    endif
	// S3 simple formations run on the pause-aware virtual game clock.
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 then SimpleMineSpawnDo(Game,Now)
	// D4b temporary scheduler; remove this call when Chat B owns spawning.
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 then DroneAutoSpawnDo(Game.Drone,Game.Screen,Game.World,Game.Sonec,Now)
	DroneMove(Game.Drone,Game.Screen,Game.Sonec,Game.Shield,Game.Inenergie,Now)
	DroneJetfireDo(Game.Drone,Game.JetfireList,Game.ProtoJetfire,Game.World,Now)
	WarningUpdate(Game.Warning,Now)
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 then BomberDo(Game.Bomber,Game.ProtoBomber,Game.Warning,Game.JetfireList,Game.ProtoJetfire,Game.World,Game.Screen,Now)
    if DiagnosticStressLevel > 0 then DiagnosticStressRelease(Game,Now)
    BomberBombDo(Game.Bomber,Game.ProtoBomber,Game.World,Game.Screen,Now)
	
    if FramePerfActive = TRUE
        DetailPerfEnd(2)
        DetailPerfStart(3)
    endif
	if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0 and MineCountAll(Game.MineList) < 15
		if random(0,10000) < 5
			for i = 0 to random(0,15)
				MineAdd(Game.MineList,Game.ProtoMine,Game.World,Now)
			next i
		endif
	endif
	

	OrbMoveAll(Game.OrbList,Game.World,Now)
	OrbHealthRegenerate(Game.OrbList,Game,Now)
	
	MineMoveAll(Game.MineList,Game.Sonec,Game.Inenergie,Game.World,Now)
	MineHealthRegenerate(Game.MineList,Game,Now)
	MineCollideSonec(Game.MineList,Game.Sonec,Game,Now,DAMAGE_OBJECT_SMART_MINE)
	SimpleMineMoveAll(Game.SimpleMineList,Game.World,Now)
	SimpleMineHealthRegenerate(Game.SimpleMineList,Game,Now)
	MineCollideSonec(Game.SimpleMineList,Game.Sonec,Game,Now,DAMAGE_OBJECT_SIMPLE_MINE)
	
	
    if FramePerfActive = TRUE
        DetailPerfEnd(3)
        DetailPerfStart(4)
    endif
	// Flaraks follow platforms after PlateMoveAll below.
    if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfStart(44)
	if DiagnosticBaseLevel = 3 then DiagnosticBaseEmit(Game,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfEnd(44)
    if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfStart(43)
	JetfireLifeCycle(Game.JetfireList,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfEnd(43)
	EnergieMoveAll(Game.EnergieList,Game.World,Now)
	EnergieLifeCycle(Game.EnergieList,Now)
	EnergieCollect(Game.EnergieList,Game.Sonec,Game.Warning,Now)
	
	
	SonecEnergyRegenerate(Game.Sonec,Now)
	SonecHealthRegenerate(Game.Sonec,Now)
    if FramePerfActive = TRUE
        DetailPerfEnd(4)
        SimPerfMark(3)
    endif
		
	if FramePerfActive = TRUE then DetailPerfStart(20)
	PlateMoveAll(Game.PlateList,Game.World,Now)
	if FramePerfActive = TRUE then DetailPerfEnd(20)
    if FramePerfActive = TRUE then DetailPerfStart(21)
    FlarakDoAll(Game,Game.JetfireList,Game.ProtoJetfire,Game.World,Game.PlateList,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(21)
	if FramePerfActive = TRUE then DetailPerfStart(22)
	WalkerMoveAll(Game.WalkerList,Game.ProtoWalker,Game.PlateList,Game.ChestList,Game.Sonec,Game.World,Now)
	WalkerHealthRegenerate(Game.WalkerList,Game,Now)
	// Select the turret side after walking/turning, before rebuilding its pose.
	WalkerTurretFaceTargetAll(Game.WalkerList,Game.Sonec,Game.Screen.Width,Now)
	WalkerAnimateAll(Game.WalkerList,Game.ProtoWalker,Game.World,Now)
	// Turret world positions are current; enemy bullets join the normal Bullet pipeline.
	WalkerFireAll(Game.WalkerList,Game.ProtoWalker,Game.BulletList,Game.ProtoBullet,Game.FlashList,Game.ProtoFlash,Game.World,Game.Sonec,Game.Screen.Width,Now,Game.PlateList,Game.ChestList)
	// Keep live Walker flashes on their barrels while platforms move vertically.
	WalkerFlashFollowAll(Game.WalkerList,Game.FlashList,Game.World)
	if FramePerfActive = TRUE then DetailPerfEnd(22)
	if FramePerfActive = TRUE then DetailPerfStart(23)
	ChestMoveAll(Game.ChestList,Game.PlateList,Game.World)
	ChestCheckAll(Game.ChestList,Game.ProtoChest)
	PlateCheckAll(Game.PlateList,Game.ProtoPlate)
	ChestHealthRegenerate(Game.ChestList,Game,Now)
	if FramePerfActive = TRUE then DetailPerfEnd(23)
	if FramePerfActive = TRUE then DetailPerfStart(24)
	JumppodMoveAll(Game.PlateList,Now)
	JumppodBuildMechanicalList(Game.ChestList,Game.PlateList)
	if FramePerfActive = TRUE then DetailPerfEnd(24)
    if FramePerfActive = TRUE then SimPerfMark(4)
	SonecCollidePlate(Game.Sonec,Game.PlateList,SonecMechanicalList,Game.World,Game.Screen)
    DroneLaserResolve(Game.Sonec,Game.Shield,Game.Screen,Now)
    JumppodResolveContactTriggers(Game,Now)
    if SonecEdgeCsvEnabled = TRUE then SonecEdgeCsvWrite(Game,Now)
    FlashLifeCycle(Game.FlashList,Now)
    if FramePerfActive = TRUE then SimPerfMark(5)

    // All moving projectile paths must be ready before event collection.
    if DiagnosticBaseLevel >= 4
        if FramePerfActive = TRUE then DetailPerfStart(45)
        DiagnosticFlameEmit(Game,Now)
        if FramePerfActive = TRUE
            DetailPerfEnd(45)
            DetailPerfStart(46)
        endif
    endif
    FlameLifeCycle(Game.FlameList,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        DetailPerfEnd(46)
        DetailPerfStart(47)
    endif
    FlameMoveall(Game.FlameList,Game.World,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4 then DetailPerfEnd(47)
    if FramePerfActive = TRUE then DetailPerfStart(30)
    BulletMoveall(Game.BulletList,Game.World,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(30)
    FlarakDebugAfterBulletMove(Game.BulletList,Now)
    if FramePerfActive = TRUE then DetailPerfStart(5)
    GrenadeMoveall(Game.GrenadeList,Game.World,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(5)
    PlasmaBlitzLifeCycle(Game.PlasmaBlitzList,Now)
    SonecRefreshPlasmaDepth(Game)
    if FramePerfActive = TRUE then SimPerfMark(6)
    CollisionPerfStart(1)
    CollisionResolveProjectileEvents(Game,Now)
    CollisionPerfEnd(1)
    // Fuse explosions cannot consume a projectile already used by an impact.
    if FramePerfActive = TRUE then DetailPerfStart(35)
    BulletExplosiveFuses(Game.BulletList,Game,Now)
    if FramePerfActive = TRUE then DetailPerfEnd(35)
    FlarakRocketResolveAll(Game,Now)
    GrenadeCullAll(Game.GrenadeList,Game.World)

    CollisionPerfStart(2)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        DiagnosticFlameCounting = TRUE
        DetailPerfStart(48)
    endif
    FlameCollideOrbs(Game.FlameList,Game.OrbList,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        DetailPerfEnd(48)
        DetailPerfStart(49)
    endif
    FlameCollideMine(Game.FlameList,Game.MineList,Now,DAMAGE_OBJECT_SMART_MINE)
    FlameCollideMine(Game.FlameList,Game.SimpleMineList,Now,DAMAGE_OBJECT_SIMPLE_MINE)
    JumppodCollideFlames(Game,Now)
    FlameCollideChest(Game.FlameList,Game.ChestList,Now,Game.PlateList)
    FlameCollideWalkers(Game.FlameList,Game.WalkerList,Now,Game.PlateList)
    FlameCollideDrone(Game.FlameList,Game.Drone,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        DetailPerfEnd(49)
        DetailPerfStart(50)
    endif
    CollisionPerfEnd(2)
    CollisionPerfStart(3)
    FlameCollideFlaraks(Game.FlameList,Game,Now)
    CollisionPerfEnd(3)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4 then DetailPerfEnd(50)
    CollisionPerfFrameEnd()
    // B4: all four weapon pools have moved/updated before this check.
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4 then DetailPerfStart(51)
    BomberCollideWeapons(Game.Bomber,Game,Now)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        DetailPerfEnd(51)
        DiagnosticFlameCounting = FALSE
        DetailPerfStart(52)
    endif
    FlameCullAll(Game.FlameList,Game.World)
    if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4
        DetailPerfEnd(52)
        DiagnosticFlameSample(Game)
    endif
    BulletCullAll(Game.BulletList)
    FlarakRocketCullAll()
    BomberBombCullAll(Game.Bomber,Game.World)
	PlasmaBlitzCollideOrbs(Game.PlasmaBlitzList,Game.OrbList,Now)
	PlasmaBlitzCollideMine(Game.PlasmaBlitzList,Game.MineList,Now,DAMAGE_OBJECT_SMART_MINE)
	PlasmaBlitzCollideMine(Game.PlasmaBlitzList,Game.SimpleMineList,Now,DAMAGE_OBJECT_SIMPLE_MINE)
	PlasmaBlitzCollideChest(Game.PlasmaBlitzList,Game.ChestList,Now,Game.PlateList)
	PlasmaBlitzCollideWalkers(Game.PlasmaBlitzList,Game.WalkerList,Now,Game.PlateList)
	PlasmaBlitzCollideDrone(Game.PlasmaBlitzList,Game.Drone,Now)
    PlasmaBlitzCollideFlaraks(Game.PlasmaBlitzList,Game,Now)
	JumppodCollidePlasma(Game,Now)
	PlasmaBlitzCollisionTimerReset(Game.PlasmaBlitzList,Now)
    if FramePerfActive = TRUE then SimPerfMark(7)
	ExplosionProcessAll(Game,Now)
    if FramePerfActive = TRUE then SimPerfMark(8)
	// Visual effects after all destruction paths and platform removal.
    if FramePerfActive = TRUE and (DiagnosticBaseLevel > 0 or DiagnosticGameplaySmokeMode > 0) then DetailPerfStart(42)
	SmokeDoAll(Now)
    if FramePerfActive = TRUE and (DiagnosticBaseLevel > 0 or DiagnosticGameplaySmokeMode > 0) then DetailPerfEnd(42)
	JumppodSmokeDoAll(Game.PlateList,Now)
	FlarakSmokeDoAll(Game.PlateList,Now)
	// D5c: consume one destruction event after all weapon collisions.
	if DroneDeathEffectPending = TRUE
        DamageRecordDestruction(DroneDeathDamageOrigin,DAMAGE_OBJECT_DRONE,DroneDeathTargetId,Now)
		ExplosionAddProfile(Game,0,DroneDeathPosition,Now,DroneDeathDamageOrigin,ExplosionConfig.Destruction)
		RewardDrop(Game,REWARD_OBJECT_DRONE,DroneDeathPosition,Now)
		DroneDeathEffectPending = FALSE
	endif
	
	// Attack hit flashes are triggered by bullet/explosion damage, not energy overload.
	SonecVisualUpdate(Game.Sonec,Now)

	SonecRefreshAnimations(Game.Sonec,Game.PlasmaBlitzList,Game.FlashList,Game.World)
	Game.IsLost = Game.Sonec.IsLost
    if FramePerfActive = TRUE then SimPerfFinish()
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function GameAnimate(Game ref as TGame,Now as integer)
	
	InenergieAnimate(Game.Inenergie,Now)
	SonecAnimate(Game.Sonec,Game.ProtoSonec,Now)
	ShieldAnimate(Game.Shield,Game.Sonec,Now)
	
endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

// K1d: lightweight manual outlines, not AGK sprite shape collision.
// Use the same world-space parameters as the diagnostic sweep, converting Y for drawing.
global SonecCollisionDebugLineSprite as integer

function SonecCollisionDebugCircle(CenterX as float,CenterY as float,Radius as float)
    local i as integer
    local x1 as float
    local y1 as float
    local x2 as float
    local y2 as float
    local Angle1 as float
    local Angle2 as float
    local Dx as float
    local Dy as float
    local Length as float
    for i = 0 to 23
        Angle1 = i*15.0
        Angle2 = (i+1)*15.0
        x1 = CenterX+Cos(Angle1)*Radius
        y1 = CenterY+Sin(Angle1)*Radius
        x2 = CenterX+Cos(Angle2)*Radius
        y2 = CenterY+Sin(Angle2)*Radius
        Dx = x2-x1
        Dy = y2-y1
        Length = Sqrt(Dx*Dx+Dy*Dy)
        SetSpriteSize(SonecCollisionDebugLineSprite,Length,2)
        SetSpriteOffset(SonecCollisionDebugLineSprite,0,1)
        SetSpriteAngle(SonecCollisionDebugLineSprite,ATan2(Dy,Dx))
        SetSpritePositionByOffset(SonecCollisionDebugLineSprite,x1,y1)
        DrawSprite(SonecCollisionDebugLineSprite)
    next i
endfunction

function SonecCollisionDebugDraw(Sonec ref as TSonec,World ref as TWorld)
    local Radius as float
    if SONEC_TWO_CIRCLE_TEST = 1 and SonecCollisionDebugVisible = 1
        if SonecCollisionDebugLineSprite = 0
            SonecCollisionDebugLineSprite = CreateSprite(0)
        endif
        // Each circle independently shows whether its own sweep registered a hit.
        Radius = SonecHitCircleRadius(Sonec)
        if GetMilliseconds() < SonecCollisionDebugHitUntil0
            SetSpriteColor(SonecCollisionDebugLineSprite,255,0,0,255)
        else
            SetSpriteColor(SonecCollisionDebugLineSprite,0,255,255,255)
        endif
        SonecCollisionDebugCircle(Sonec.ObjectData.Position.x,SonecHitCircleY(Sonec,0)-World.Position.y,Radius)
        if GetMilliseconds() < SonecCollisionDebugHitUntil1
            SetSpriteColor(SonecCollisionDebugLineSprite,255,0,0,255)
        else
            SetSpriteColor(SonecCollisionDebugLineSprite,0,255,255,255)
        endif
        SonecCollisionDebugCircle(Sonec.ObjectData.Position.x,SonecHitCircleY(Sonec,1)-World.Position.y,Radius)
    endif
endfunction

function GameDraw(Game ref as TGame)
    RenderViewWidth = GetVirtualWidth()
    RenderViewHeight = GetVirtualHeight()
    if FramePerfEnabled = TRUE
        RenderCloudDrawn = 0
        RenderCloudSkipped = 0
        RenderCloudActive = CloudCountAll(Game.CloudList)
    endif
    if RenderSkyHidden = FALSE then BackgroundDraw(Game.Background,Game.ProtoBackground)
    if RenderCloudHidden = FALSE
        if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfStart(39)
        CloudDrawAll(Game.CloudList,Game.ProtoCloud,0.25,1)
        if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfEnd(39)
    endif
	TowerDrawAll(Game.TowerList,Game.ProtoTower)
	
	
	
	//PlateDrawAll(Game.PlateList,Game.ProtoPlate)
	//ChestDrawAll(Game.ChestList,Game.ProtoChest)
	if FramePerfActive = TRUE then DetailPerfStart(25)
	PlateAndChestDrawAll(Game.PlateList,Game.ProtoPlate,Game.ChestList,Game.ProtoChest,Game.World,Game.Sonec.ObjectData.Position)
	if FramePerfActive = TRUE then DetailPerfEnd(25)
	
	EnergieDrawAll(Game.EnergieList,Game.ProtoEnergie)
	
	OrbDrawAll(Game.OrbList,Game.ProtoOrb)
	MineDrawAll(Game.MineList,Game.ProtoMine)
	MineDrawAll(Game.SimpleMineList,Game.ProtoSimpleMine)
	FlarakFreeRocketDrawAll(Game.PlateList,Game.World)
	DroneDraw(Game.Drone,Game.ProtoDrone,Game.World)
    BomberBombDraw(Game.Bomber,Game.ProtoBomber,Game.World)
	BomberDraw(Game.Bomber,Game.ProtoBomber,Game.World)
	WalkerDrawAll(Game.WalkerList,Game.ProtoWalker,Game.World)
    if RenderParticlesHidden = FALSE
        if FramePerfActive = TRUE and (DiagnosticBaseLevel > 0 or DiagnosticGameplaySmokeMode > 0) then DetailPerfStart(40)
        SmokeDrawAll(Game.World)
        if FramePerfActive = TRUE and (DiagnosticBaseLevel > 0 or DiagnosticGameplaySmokeMode > 0) then DetailPerfEnd(40)
    endif
	
	InenergieDraw(Game.Inenergie,Game.ProtoInenergie)
    if RenderParticlesHidden = FALSE
        if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfStart(41)
        JetfireDrawAll(Game.JetfireList,Game.ProtoJetfire,Game.World)
        if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfEnd(41)
    endif
	if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4 then DetailPerfStart(53)
	FlameDrawAll(Game.FlameList,Game.ProtoFlame)
	if FramePerfActive = TRUE and DiagnosticBaseLevel >= 4 then DetailPerfEnd(53)
	BulletDrawAll(Game.BulletList,Game.ProtoBullet)
    if FramePerfActive = TRUE then DetailPerfStart(12)
	GrenadeDrawAll(Game.GrenadeList,Game.ProtoGrenade)
    if FramePerfActive = TRUE then DetailPerfEnd(12)
	PlasmaBlitzDrawAll(Game.PlasmaBlitzList,Game.ProtoPlasmaBlitz)
	// Muzzle flashes are foreground effects: rendered after Walker and bullet sprites.
	FlashDrawAll(Game.FlashList,Game.ProtoFlash)
	// Debug muzzle markers remain visible above bullets and flashes.
	WalkerMuzzleDebugDrawAll(Game.WalkerList,Game.ProtoWalker,Game.World)
	if Game.TouchdownNowMs >= Game.TouchdownUntilMs
        SonecDraw(Game.Sonec,Game.ProtoSonec)
        SonecCollisionDebugDraw(Game.Sonec,Game.World)
        ShieldDraw(Game.Shield,Game.ProtoShield)
    endif


    if FramePerfActive = TRUE then DetailPerfStart(11)
	ExplosionDrawAll(Game.ExplosionList,Game.ProtoExplosion)
    if FramePerfActive = TRUE then DetailPerfEnd(11)
    ExplosionDebugDraw(Game)

    if RenderCloudHidden = FALSE
        if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfStart(39)
        CloudDrawAll(Game.CloudList,Game.ProtoCloud,1,1.75)
        if FramePerfActive = TRUE and DiagnosticBaseLevel > 0 then DetailPerfEnd(39)
    endif
	// Local feedback for successful upgrades, independent of the FIFO notice queue.
	WarningPickupStarDraw(Game.Warning,Game.Sonec)

	GuiEnergyDraw(Game.Gui,Game.Sonec,Game.Screen,GetMilliseconds())
	// S4: top warning overlay draws above gameplay and before main.agc Swap().
	WarningDraw(Game.Warning)
	// F2 compares one platform and one visible skyscraper without affecting movement.
	PlateDebugDrawAll(Game.PlateList,Game.TowerList)
	// Keep the existing shield debug in slot 0; K1d uses slot 1.
	if SHIELD_SHAPE_TEST = 1 and Device$ = "windows" and SonecCollisionDebugVisible = 1
		DrawText(Game.DebugText[0])
	endif
	if SONEC_TWO_CIRCLE_TEST = 1 and SonecCollisionDebugVisible = 1
		SetTextString(Game.DebugText[1],"K1d checks "+Str(SonecTwoCircleChecks)+" both "+Str(SonecTwoCircleBoth)+" old-only "+Str(SonecTwoCircleOldOnly)+" new-only "+Str(SonecTwoCircleNewOnly))
		DrawText(Game.DebugText[1])
	endif
	// Temporary developer HUD for Flak firing from either side.
    FlarakDebugDrawAll(Game.World)
    FlarakCollisionDebugDrawAll(Game.World)

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------



