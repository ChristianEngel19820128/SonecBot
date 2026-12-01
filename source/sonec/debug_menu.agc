// DBG1: modal diagnostics front end. Existing fixtures remain authoritative.
// INSERT is outside the gameplay binding whitelist; central diagnostics entry.
global DebugMenuVisible as integer
global DebugMenuConsumed as integer
global DebugMenuPreviousPause as integer
global DebugMenuPage as integer
global DebugMenuRow as integer

function DebugMenuFlag(Value as integer)
    local Result as string
    Result = " [OFF]"
    if Value = TRUE then Result = " [ON]"
endfunction Result

function DebugMenuExclusive()
    local Result as integer
    Result = FALSE
    if JetBenchState > 0 or FlameGateVisible = TRUE or TimerSeriesState > 0 or FlameSeriesState > 0 then Result = TRUE
endfunction Result

function DebugMenuFixtureActive()
    local Result as integer
    Result = DebugMenuExclusive()
    if DiagnosticBaseLevel > 0 or DiagnosticStressLevel > 0 or DiagnosticGameplaySmokeMode > 0 then Result = TRUE
endfunction Result

function DebugMenuCount()
    local Result as integer
    Result = 1
    if DebugMenuPage = 0 then Result = 7
    if DebugMenuPage = 1 then Result = 5
    if DebugMenuPage = 2 then Result = 10
    if DebugMenuPage = 3 then Result = 3
    if DebugMenuPage = 4 then Result = 10
    if DebugMenuPage = 5 then Result = 3
    if DebugMenuPage = 6 then Result = 2
    if DebugMenuPage = 7 then Result = 3
endfunction Result

function DebugMenuId()
    local Result as integer
    Result = 99
    if DebugMenuPage = 0
        if DebugMenuRow = 0 then Result = 1
        if DebugMenuRow = 1 then Result = 2
        if DebugMenuRow = 2 then Result = 3
        if DebugMenuRow = 3 then Result = 4
        if DebugMenuRow = 4 then Result = 5
        if DebugMenuRow = 5 then Result = 7
        if DebugMenuRow = 6 then Result = 99
    endif
    if DebugMenuPage = 1
        if DebugMenuRow = 0 then Result = 10
        if DebugMenuRow = 1 then Result = 11
        if DebugMenuRow = 2 then Result = 12
        if DebugMenuRow = 3 then Result = 13
        if DebugMenuRow = 4 then Result = 14
    endif
    if DebugMenuPage = 2
        if DebugMenuRow = 0 then Result = 20
        if DebugMenuRow = 1 then Result = 21
        if DebugMenuRow = 2 then Result = 22
        if DebugMenuRow = 3 then Result = 23
        if DebugMenuRow = 4 then Result = 24
        if DebugMenuRow = 5 then Result = 25
        if DebugMenuRow = 6 then Result = 26
        if DebugMenuRow = 7 then Result = 27
        if DebugMenuRow = 8 then Result = 28
        if DebugMenuRow = 9 then Result = 61
    endif
    if DebugMenuPage = 3
        if DebugMenuRow = 0 then Result = 30
        if DebugMenuRow = 1 then Result = 31
        if DebugMenuRow = 2 then Result = 32
    endif
    if DebugMenuPage = 4
        if DebugMenuRow = 0 then Result = 40
        if DebugMenuRow = 1 then Result = 41
        if DebugMenuRow = 2 then Result = 42
        if DebugMenuRow = 3 then Result = 43
        if DebugMenuRow = 4 then Result = 44
        if DebugMenuRow = 5 then Result = 45
        if DebugMenuRow = 6 then Result = 46
        if DebugMenuRow = 7 then Result = 47
        if DebugMenuRow = 8 then Result = 48
        if DebugMenuRow = 9 then Result = 49
    endif
    if DebugMenuPage = 5
        if DebugMenuRow = 0 then Result = 50
        if DebugMenuRow = 1 then Result = 51
        if DebugMenuRow = 2 then Result = 52
    endif
    if DebugMenuPage = 6
        if DebugMenuRow = 0 then Result = 99
        if DebugMenuRow = 1 then Result = 61
    endif
    if DebugMenuPage = 7
        if DebugMenuRow = 0 then Result = 53
        if DebugMenuRow = 1 then Result = 54
        if DebugMenuRow = 2 then Result = 55
    endif
endfunction Result

function DebugMenuLabel(Id as integer)
    local Result as string
    Result = ""
    if Id = 1 then Result = "Performance / rendering"
    if Id = 2 then Result = "Benchmarks"
    if Id = 3 then Result = "Self tests"
    if Id = 4 then Result = "Gameplay diagnostics"
    if Id = 5 then Result = "Data / logging"
    if Id = 7 then Result = "Explosion tests"
    if Id = 99 then Result = "Return to test / results"
    if Id = 10 then Result = "Frame / simulation / detail profiler" + DebugMenuFlag(FramePerfEnabled)
    if Id = 11 then Result = "Hide clouds" + DebugMenuFlag(RenderCloudHidden)
    if Id = 12 then Result = "Hide sky" + DebugMenuFlag(RenderSkyHidden)
    if Id = 13 then Result = "Hide particles" + DebugMenuFlag(RenderParticlesHidden)
    if Id = 14 then Result = "Disable cloud culling" + DebugMenuFlag(RenderCloudCullDisabled)
    if Id = 20 then Result = "Flame production (V4/V5)"
    if Id = 21 then Result = "Flame multi-emitter (V6/V7/V8)"
    if Id = 22 then Result = "Jetfire J2b timing series"
    if Id = 23 then Result = "Timer A/B series"
    if Id = 24 then Result = "Base fixture: next / start"
    if Id = 25 then Result = "Stress fixture: next / start"
    if Id = 26 then Result = "Smoke / cloud variant: next"
    if Id = 27 then Result = "Cloud churn" + DebugMenuFlag(DiagnosticBaseCloudChurn)
    if Id = 28 then Result = "Gameplay smoke A/B: next"
    if Id = 61 then Result = "Stop test / return to debug benchmarks"
    if Id = 30 then Result = "B03 / B03e self tests"
    if Id = 31 then Result = "Flame deterministic damage gate"
    if Id = 32 then Result = "Jetfire lifetime / emission / fuel checks"
    if Id = 40 then Result = "Explosion geometry" + DebugMenuFlag(ExplosionDebugVisible)
    if Id = 41 then Result = "Sonec collision geometry" + DebugMenuFlag(SonecCollisionDebugVisible)
    if Id = 42 then Result = "Walker diagnostics" + DebugMenuFlag(WalkerDebugEnabled)
    if Id = 43 then Result = "Platform diagnostics" + DebugMenuFlag(PlateDebugEnabled)
    if Id = 44 then Result = "Flarak HUD" + DebugMenuFlag(FlarakDebugVisible)
    if Id = 45 then Result = "Flarak collision geometry" + DebugMenuFlag(FlarakCollisionDebugVisible)
    if Id = 46 then Result = "Drone motion gate" + DebugMenuFlag(DroneMotionUseGate)
    if Id = 47 then Result = "Platform pixel snap" + DebugMenuFlag(MotionRenderSnapEnabled)
    if Id = 48 then Result = "Tower every frame" + DebugMenuFlag(TowerMotionEveryFrameEnabled)
    if Id = 49 then Result = "Platform every frame" + DebugMenuFlag(PlateMotionEveryFrameEnabled)
    if Id = 50 then Result = "Damage CSV" + DebugMenuFlag(DamageTraceEnabled)
    if Id = 51 then Result = "Legacy edge / explosion CSV" + DebugMenuFlag(DebugMenuSwitchValue(Id))
    if Id = 52 then Result = "Explosion hit CSV" + DebugMenuFlag(ExplosionDebugTraceEnabled)
    if Id = 53 then Result = "Area explosion: pick position"
    if Id = 54 then Result = "Wave explosion: pick position"
    if Id = 55 then Result = "Platform bomb: pick position"
    if DebugMenuPage = 6 and Id = 99 then Result = "Return to test / results"
    if DebugMenuPage = 0 and Id = 99 then Result = "Back to game"
endfunction Result

function DebugMenuAllowed(Id as integer)
    local Active as integer
    local Result as integer
    Active = DebugMenuFixtureActive()
    Result = TRUE
    if Id >= 20 and Id <= 23 and Active = TRUE then Result = FALSE
    if Id >= 30 and Id <= 32 and Active = TRUE then Result = FALSE
    if Id >= 40 and Id <= 55 and Active = TRUE then Result = FALSE
    if Id = 10 and Active = TRUE then Result = FALSE
    if Id >= 11 and Id <= 14 and (DiagnosticStressLevel > 0 or DiagnosticBaseLevel >= 4 or DiagnosticGameplaySmokeMode > 0) then Result = FALSE
    if Id = 24 and (DiagnosticStressLevel > 0 or DiagnosticGameplaySmokeMode > 0) then Result = FALSE
    if Id = 25 and (DiagnosticBaseLevel > 0 or DiagnosticGameplaySmokeMode > 0) then Result = FALSE
    if Id = 26 and DiagnosticBaseLevel <> 2 and DiagnosticBaseLevel <> 3 then Result = FALSE
    if Id = 27 and (DiagnosticBaseLevel <> 2 or CloudIndividualExperiment = FALSE) then Result = FALSE
    if Id = 28 and (DiagnosticBaseLevel > 0 or DiagnosticStressLevel > 0) then Result = FALSE
    if Id >= 47 and Id <= 49 and PlateDebugEnabled = FALSE then Result = FALSE
    if Id >= 50 and Id <= 52 and DiagnosticCsvAllowed = FALSE then Result = FALSE
    if Id = 61 and Active = FALSE then Result = FALSE
endfunction Result

// Only immediate switches stay in the menu. A/B render changes during a
// base fixture and cloud churn restart the fixture, so they require Enter.
function DebugMenuInlineSwitch(Id as integer)
    local Result as integer
    Result = FALSE
    if Id >= 10 and Id <= 14 and DiagnosticBaseLevel = 0 then Result = TRUE
    if Id >= 40 and Id <= 52 then Result = TRUE
endfunction Result

function DebugMenuSwitchValue(Id as integer)
    local Result as integer
    Result = FALSE
    if Id = 10 then Result = FramePerfEnabled
    if Id = 11 then Result = RenderCloudHidden
    if Id = 12 then Result = RenderSkyHidden
    if Id = 13 then Result = RenderParticlesHidden
    if Id = 14 then Result = RenderCloudCullDisabled
    if Id = 40 then Result = ExplosionDebugVisible
    if Id = 41 then Result = SonecCollisionDebugVisible
    if Id = 42 then Result = WalkerDebugEnabled
    if Id = 43 then Result = PlateDebugEnabled
    if Id = 44 then Result = FlarakDebugVisible
    if Id = 45 then Result = FlarakCollisionDebugVisible
    if Id = 46 then Result = DroneMotionUseGate
    if Id = 47 then Result = MotionRenderSnapEnabled
    if Id = 48 then Result = TowerMotionEveryFrameEnabled
    if Id = 49 then Result = PlateMotionEveryFrameEnabled
    if Id = 50 then Result = DamageTraceEnabled
    if Id = 51 and (SonecEdgeCsvEnabled = TRUE or ExplosionMeasureEnabled = TRUE) then Result = TRUE
    if Id = 52 then Result = ExplosionDebugTraceEnabled
endfunction Result

function DebugMenuResultActive()
    local Result as integer
    Result = FALSE
    if JetBenchState >= 2 or FlameGateVisible = TRUE or TimerSeriesState >= 2 or FlameSeriesState >= 2 then Result = TRUE
    if DiagnosticBaseLevel > 0 and (DiagnosticBaseDone = TRUE or DiagnosticBaseFailed = TRUE) then Result = TRUE
    if DiagnosticStressLevel > 0 and (DiagnosticStressDone = TRUE or DiagnosticStressFailed = TRUE) then Result = TRUE
endfunction Result

function DebugMenuOpen(Game ref as TGame,Page as integer)
    DebugMenuPreviousPause = Game.IsPause
    Game.IsPause = TRUE
    DebugMenuVisible = TRUE
    DebugMenuPage = Page
    DebugMenuRow = 0
    FramePerfPreviousValid = FALSE
endfunction

// Back on a finished result opens the restricted return/stop menu rather
// than quitting the round. The result remains available until explicit stop.
function DebugMenuResultBack(Game ref as TGame)
    DebugMenuConsumed = TRUE
    if DebugMenuExclusive() = TRUE
        DebugMenuOpen(Game,6)
    else
        DebugMenuOpen(Game,2)
    endif
endfunction

function DebugMenuClose(Game ref as TGame)
    DebugMenuVisible = FALSE
    Game.IsPause = DebugMenuPreviousPause
    FramePerfPreviousValid = FALSE
    if JetBenchState > 0 then JetBenchLastReal = GetMilliseconds()
endfunction

function DebugMenuStop(Game ref as TGame,Now as integer)
    if JetBenchState > 0
        JetBenchToggle(Game)
        exitfunction
    endif
    if FlameGateVisible = TRUE
        DiagnosticFlameGateToggle(Game)
        exitfunction
    endif
    if TimerSeriesState > 0
        DiagnosticTimerSeriesToggle(Game,Now)
        exitfunction
    endif
    if FlameSeriesState > 0
        DiagnosticFlameSeriesToggle(Game,Now,FlameSeriesMulti)
        exitfunction
    endif
    if DiagnosticBaseLevel > 0 then DiagnosticBaseLeave()
    if DiagnosticStressLevel > 0 then DiagnosticStressLeave()
    if DiagnosticGameplaySmokeMode > 0 then DiagnosticGameplaySmokeLeave()
    GameInit(Game,Now)
    DiagnosticStressSwitched = TRUE
endfunction

function DebugMenuExecute(Game ref as TGame,Now as integer,Id as integer)
    if DebugMenuAllowed(Id) = FALSE then exitfunction
    if (Id >= 1 and Id <= 5) or Id = 7
        DebugMenuPage = Id
        DebugMenuRow = 0
        exitfunction
    endif
    if DebugMenuInlineSwitch(Id) = FALSE then DebugMenuClose(Game)
    if Id = 99 then exitfunction
    select Id
        case 10
            FramePerfToggle()
        endcase
        case 11
            DiagnosticBaseRenderToggle(Game,Now,0)
        endcase
        case 12
            DiagnosticBaseRenderToggle(Game,Now,1)
        endcase
        case 13
            DiagnosticBaseRenderToggle(Game,Now,2)
        endcase
        case 14
            DiagnosticBaseRenderToggle(Game,Now,3)
        endcase
        case 20
            DiagnosticFlameSeriesToggle(Game,Now,FALSE)
        endcase
        case 21
            DiagnosticFlameSeriesToggle(Game,Now,TRUE)
        endcase
        case 22
            JetBenchToggle(Game)
        endcase
        case 23
            DiagnosticTimerSeriesToggle(Game,Now)
        endcase
        case 24
            DiagnosticBaseCycle(Game,Now)
        endcase
        case 25
            DiagnosticStressCycle(Game,Now)
        endcase
        case 26
            if DiagnosticBaseLevel = 2 then DiagnosticBaseCloudBoundsCycle(Game,Now)
            if DiagnosticBaseLevel = 3 then DiagnosticBaseSmokeCycle(Game,Now)
        endcase
        case 27
            DiagnosticBaseCloudChurnToggle(Game,Now)
        endcase
        case 28
            DiagnosticGameplaySmokeCycle(Game,Now)
        endcase
        case 30
            ExplosionDebugStartSelfTests()
        endcase
        case 31
            DiagnosticFlameGateToggle(Game)
        endcase
        case 32
            JetBenchToggle(Game)
            if JetBenchState = 1 then JetBenchState = 3
        endcase
        case 40
            ExplosionDebugVisible = 1-ExplosionDebugVisible
        endcase
        case 41
            SonecCollisionDebugVisible = 1-SonecCollisionDebugVisible
        endcase
        case 42
            WalkerDebugToggle()
            PlateDebugEnabled = 0
            MotionRenderSnapEnabled = 0
            TowerMotionEveryFrameEnabled = 1
            PlateMotionEveryFrameEnabled = 0
        endcase
        case 43
            PlateDebugToggle()
            WalkerDebugEnabled = 0
            if PlateDebugEnabled = 0
                MotionRenderSnapEnabled = 0
                TowerMotionEveryFrameEnabled = 1
                PlateMotionEveryFrameEnabled = 0
            endif
        endcase
        case 44
            FlarakDebugVisible = 1-FlarakDebugVisible
        endcase
        case 45
            FlarakCollisionDebugVisible = 1-FlarakCollisionDebugVisible
        endcase
        case 46
            DroneMotionUseGate = 1-DroneMotionUseGate
        endcase
        case 47
            MotionRenderSnapEnabled = 1-MotionRenderSnapEnabled
        endcase
        case 48
            TowerMotionEveryFrameEnabled = 1-TowerMotionEveryFrameEnabled
        endcase
        case 49
            PlateMotionEveryFrameEnabled = 1-PlateMotionEveryFrameEnabled
        endcase
        case 50
            DamageTraceToggle()
        endcase
        case 51
            DiagnosticLegacyCsvToggle()
        endcase
        case 52
            DiagnosticExplosionCsvToggle()
        endcase
        case 53
            DebugExplosionPending = 1
            ExplosionDebugVisible = TRUE
        endcase
        case 54
            DebugExplosionPending = 2
            ExplosionDebugVisible = TRUE
        endcase
        case 55
            DebugExplosionPending = 3
            ExplosionDebugVisible = TRUE
        endcase
        case 61
            DebugMenuStop(Game,Now)
            DebugMenuOpen(Game,2)
        endcase
    endselect
endfunction

function DebugMenuInput(Game ref as TGame,Now as integer)
    local Count as integer
    local Id as integer
    DebugMenuConsumed = FALSE
    if GAME_DEBUG_ENABLED = 0 or Game.IsLost = TRUE
        DebugExplosionPending = 0
        DebugMenuVisible = FALSE
        exitfunction
    endif
    if GetKeyPressed(KEY_INSERT) = 1
        DebugMenuConsumed = TRUE
        if DebugMenuVisible = TRUE
            DebugMenuClose(Game)
        else
            DebugExplosionPending = 0
            DebugMenuOpen(Game,0)
            if DebugMenuResultActive() = TRUE then DebugMenuPage = 2
            if DebugMenuExclusive() = TRUE then DebugMenuPage = 6
        endif
        exitfunction
    endif
    if DebugMenuVisible = FALSE then exitfunction
    DebugMenuConsumed = TRUE
    if GetKeyPressed(KEY_BACK) = 1
        if DebugMenuPage = 0 or DebugMenuPage = 6
            DebugMenuClose(Game)
        else
            DebugMenuRow = DebugMenuPage-1
            if DebugMenuPage = 7 then DebugMenuRow = 5
            DebugMenuPage = 0
        endif
        exitfunction
    endif
    Count = DebugMenuCount()
    if GetKeyPressed(KEY_UP) = 1 then DebugMenuRow = Mod(DebugMenuRow+Count-1,Count)
    if GetKeyPressed(KEY_DOWN) = 1 then DebugMenuRow = Mod(DebugMenuRow+1,Count)
    Id = DebugMenuId()
    if DebugMenuInlineSwitch(Id) = TRUE
        // Left explicitly sets OFF, right explicitly sets ON. Enter toggles.
        if GetKeyPressed(KEY_LEFT) = 1
            if DebugMenuSwitchValue(Id) = TRUE then DebugMenuExecute(Game,Now,Id)
        elseif GetKeyPressed(KEY_RIGHT) = 1
            if DebugMenuSwitchValue(Id) = FALSE then DebugMenuExecute(Game,Now,Id)
        elseif GetKeyPressed(KEY_ENTER) = 1
            DebugMenuExecute(Game,Now,Id)
        endif
    else
        if GetKeyPressed(KEY_ENTER) = 1 then DebugMenuExecute(Game,Now,Id)
    endif
endfunction

function DebugMenuDraw()
    local i as integer
    local Count as integer
    local SavedRow as integer
    local Id as integer
    local Kind as integer
    local S as string
    DiagnosticTimerSeriesCell(120,"SONECBOT | DEBUG MENU",16,12,22,1,0)
    S = "Paused | profiler"+DebugMenuFlag(FramePerfEnabled)+" | base "+Str(DiagnosticBaseLevel)+" | stress "+Str(DiagnosticStressLevel)+" | smoke "+Str(DiagnosticGameplaySmokeMode)
    DiagnosticTimerSeriesCell(121,S,16,43,13,0,0)
    S = "Select category"
    if DebugMenuPage = 1 then S = "Performance / rendering"
    if DebugMenuPage = 2 then S = "Benchmarks | fixture tests may start a new round"
    if DebugMenuPage = 3 then S = "Self tests"
    if DebugMenuPage = 4 then S = "Gameplay diagnostics"
    if DebugMenuPage = 5 then S = "Data / logging | Windows only"
    if DebugMenuPage = 7 then S = "One-shot explosion tests | click in running game; INSERT cancels"
    if DebugMenuPage = 6
        S = "Test results / controls"
        if DiagnosticBaseLevel > 0 then S = "Base fixture | stop starts a new round"
        if DiagnosticStressLevel > 0 then S = "Stress fixture | stop starts a new round"
        if JetBenchState > 0 then S = "Jetfire J2b timing series"
        if JetBenchState = 3 then S = "Jetfire self-test results"
        if FlameGateVisible = TRUE then S = "Flame deterministic damage gate"
        if TimerSeriesState > 0 then S = "Timer A/B series | stop starts a new round"
        if FlameSeriesState > 0 then S = "Flame series | stop starts a new round"
    endif
    DiagnosticTimerSeriesCell(122,S,16,69,15,1,0)
    SavedRow = DebugMenuRow
    Count = DebugMenuCount()
    for i = 0 to Count-1
        DebugMenuRow = i
        Id = DebugMenuId()
        S = DebugMenuLabel(Id)
        if DebugMenuInlineSwitch(Id) = TRUE then S = S+"  < / >"
        Kind = 0
        if DebugMenuAllowed(Id) = FALSE
            S = S+" [unavailable]"
            Kind = 2
        endif
        if i = SavedRow
            S = "> "+S
            if Kind = 0 then Kind = 1
        else
            S = "   "+S
        endif
        DiagnosticTimerSeriesCell(10+i,S,24,100+i*26,16,Kind,0)
    next i
    DebugMenuRow = SavedRow
    DiagnosticTimerSeriesCell(123,"UP / DOWN  Navigate    LEFT OFF / RIGHT ON    ENTER  Select    BACKSPACE  Back    INSERT  Close",16,400,13,1,0)
    DiagnosticTimerSeriesCell(124,"Switches stay here. Fixture changes may restart a round.",16,424,12,0,0)
endfunction

function DebugMenuExplosionHint(Game ref as TGame)
    local S as string
    local X as float
    local Y as float
    S = "Area explosion"
    if DebugExplosionPending = 2 then S = "Wave explosion"
    if DebugExplosionPending = 3 then S = "Platform bomb"
    if Game.IsPause = TRUE
        S = S+" | resume, then click | INSERT cancels"
    else
        S = S+" | click target | INSERT cancels"
    endif
    // The game hides the system cursor; draw a target only while armed.
    if Game.IsPause = FALSE
        X = GetPointerX()
        Y = GetPointerY()
        ExplosionDebugLine(X-8,Y,X+8,Y,255,220,100)
        ExplosionDebugLine(X,Y-8,X,Y+8,255,220,100)
    endif
    DiagnosticTimerSeriesCell(126,S,vx/2,vy-36,12,1,1)
endfunction
