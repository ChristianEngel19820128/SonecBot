
// Project: sonec 
// Created: 25-10-25

// TEMPORARY renderer A/B test (Windows): this directive takes effect at app startup.
// Basic = OpenGL; Advanced = Vulkan; Prefer Best = automatic (previous behavior).
// Change ONLY this line, then recompile/restart; restore Prefer Best after diagnosis.
// IMPORTANT: do not ship the temporary Basic setting without a release decision.
#renderer "Basic"

// show all errors

SetErrorMode(2)

// set window properties
SetWindowTitle("SonecBot")

local dx as integer
local dy as integer
global wx as integer
global wy as integer
global vx as integer
global vy as integer
Global cx as float
Global cy as float

wx = 1350
wy = 675

vx = 900//1280
vy = 450//720

cx = vx/2
cy = vy/2

SetOrientationAllowed(0,0,1,0)
SetWindowSize(wx,wy,0)
SetWindowAllowResize(1)
SetVirtualResolution(vx,vy)

// Windows VSync A/B test: 1 = request monitor VSync, 0 = previous 60 FPS limiter.
// This labels the API call made by the game, not the driver's actual presentation.
#constant WINDOWS_VSYNC_TEST 1
#constant FALLBACK_SYNC_RATE_FPS 75
global MotionDebugSyncRequest as string
// F2 clock diagnostics: never used by gameplay calculations.
global MotionDebugClockRealDeltaMs as integer
global MotionDebugClockVirtualDeltaMs as integer
global MotionDebugClockReadGapMs as integer
global MotionDebugClockGapTotalMs as integer
global MotionDebugClockGapFrames as integer
global MotionDebugClockActiveFrames as integer

if GetDeviceBaseName() = "html5"
	SetVSync(1)
	MotionDebugSyncRequest = "SetVSync(1) requested"
else
	if GetDeviceBaseName() = "windows" and WINDOWS_VSYNC_TEST = 1
		SetVSync(1)
		MotionDebugSyncRequest = "SetVSync(1) requested"
	else
		SetSyncRate(FALLBACK_SYNC_RATE_FPS,1)
		MotionDebugSyncRequest = "SetSyncRate("+Str(FALLBACK_SYNC_RATE_FPS)+",1) requested"
	endif
endif

SetScissor(0,0,0,0)
UseNewDefaultFonts(1)

#constant Device$ GetDeviceBaseName()

#option_explicit

// Master switch for in-game debug controls and diagnostic overlays.
// 0 = disabled for normal play; 1 = enable debug keys 1-9 and diagnostics.
#constant GAME_DEBUG_ENABLED 1
// Diagnostic CSV is native Windows-only, explicitly opt-in.
global SonecEdgeCsvStarted as integer
global SonecEdgeCsvEnabled as integer
global ExplosionMeasureEnabled as integer
global ExplosionMeasureSession as integer
global DiagnosticCsvAllowed as integer

#constant FALSE 0
#constant TRUE 1

DiagnosticCsvAllowed = FALSE
if GAME_DEBUG_ENABLED = 1 and Device$ = "windows" then DiagnosticCsvAllowed = TRUE

#include "def_joypad.agc"
#include "def_keys.agc"
#include "def_input.agc"
#include "def_game.agc"
#include "controls.agc"
#include "input.agc"
#include "math.agc"
#include "collision.agc"
#include "physics.agc"
#include "weaponcollision.agc"
#include "color.agc"
#include "file.agc"
#include "timer.agc"
#include "image.agc"
#include "sprite.agc"
#include "jetfire.agc"
#include "smoke.agc"
#include "shield.agc"
#include "damage.agc"
#include "inenergie.agc"
#include "energie.agc"
#include "reward.agc"
#include "flame.agc"
#include "bullet.agc"
#include "grenade.agc"
#include "plasmablitz.agc"
#include "flash.agc"
#include "sonec.agc"
#include "walker.agc"
#include "background.agc"
#include "cloud.agc"
#include "tower.agc"
#include "plate.agc"
#include "chest.agc"
#include "jumppod.agc"
#include "orb.agc"
#include "mine.agc"
#include "simplemine.agc"
#include "warning.agc"
#include "drone.agc"
#include "bomber.agc"
#include "flarak.agc"
#include "explosion.agc"
#include "debug.agc"
#include "jetfire_debug.agc"
#include "debug_menu.agc"
#include "world.agc"
#include "gui.agc"
#include "sound.agc"
#include "game.agc"
#include "intro_paintball.agc"
#include "intro.agc"

local FPS as integer
FPS = CreateText("")
SetTextPosition(FPS,10,vy-25)
SetTextSize(FPS,20)

local Pause as integer
Pause = CreateText("PAUSE")
SetTextAlignment(Pause,1)
SetTextBold(Pause,1)
SetTextColor(Pause,0,255,255,222)
SetTextPosition(Pause,vx/2,vy/2)
SetTextSize(Pause,30)

local PauseHintResume as integer
PauseHintResume = CreateText("ENTER / START - RESUME")
SetTextAlignment(PauseHintResume,1)
SetTextColor(PauseHintResume,0,255,255,222)
SetTextPosition(PauseHintResume,vx/2,vy/2+40)
SetTextSize(PauseHintResume,16)

local PauseHintBack as integer
PauseHintBack = CreateText("BACKSPACE / SELECT - MAIN MENU")
SetTextAlignment(PauseHintBack,1)
SetTextColor(PauseHintBack,0,255,255,222)
SetTextPosition(PauseHintBack,vx/2,vy/2+62)
SetTextSize(PauseHintBack,16)

// Prepared binding data now used by the six combat/energy and six movement actions.
// Start/Pause and paused-only Back use actions; Hover remains unchanged.
local Keys as TKeys
InputSetDefaultBindings(Keys)
KeyBindingsLoad(Keys)

// Grouped gameplay preferences (separate from key bindings for step 7e).
local Options as TGameOptions
InputSetDefaultGameOptions(Options)
GameOptionsLoad(Options)

local Intro as TIntro
local Game as TGame

local Now as integer
Now = GetMilliseconds()

local CurrentNow as integer
CurrentNow = GetMilliseconds()

// Keep both existing clock reads untouched in order and purpose.
local ClockFirstReadMs as integer
local ClockPreviousNowMs as integer
local ClockPreviousVirtualMs as integer

IntroCreate(Intro,Now)
GameCreate(Game,vx,vy)

// Normal background motion: move tower parts on each GameDo with a positive dt.
// F5 retains the original 10-ms gate only as an F2 diagnostic comparison.
TowerMotionEveryFrameEnabled = 1

global pointerX as float
global pointerNX as float
global pointerY as float
global pointerNY as float

global pointerOX as float
global pointerOY as float
global pointerSX as float
global pointerSY as float

global pointerT as integer
global pointerF as integer
global pointerC as integer
global pointerH as integer
global pointerM as integer
global pointerR as integer

pointerM = 100

repeat
	
	if pointerT < getmilliseconds() and Game.IsLost = TRUE
		
		inc pointerC

		if pointerOX > 1 and pointerX > 0 and pointerX < vx and pointerNX > 0 and pointerNX < vx then pointerSX = pointerNX - pointerX
		if pointerOY > 1 and pointerY > 0 and pointerY < vy and pointerNY > 0 and pointerNY < vy then pointerSY = pointerNY - pointerY

		pointerX = pointerNX
		pointerY = pointerNY

		pointerNX = GetPointerX()
		pointerNY = GetPointerY()

		pointerOX = abs(pointerNX - pointerX)
		pointerOY = abs(pointerNY - pointerY)

		if pointerT + (1000 / FALLBACK_SYNC_RATE_FPS) < getmilliseconds() or pointerC > pointerM or pointerC > 8000
			inc pointerR
			pointerF = getmilliseconds() - pointerT
			pointerT = getmilliseconds()
			if pointerR > 1000
				pointerR = 0
				pointerH = 0
			endif
			if pointerC > pointerH then pointerH = pointerC
			if pointerC > pointerM then pointerM = pointerC
			SetTextString(FPS,Str(Trunc(ScreenFPS())) + "/"  + str(pointerF) + "/" + str(pointerH) + "/" + str(pointerM) + "/" + str(pointerSX) + "/" + str(pointerSY))
			pointerC = 0
		endif		

	else

	//SetTextString(FPS,Str(Trunc(ScreenFPS())) + "/"  + str(Trunc(pointerF)) + "/" + str(pointerC))
	
	// Capture the existing two time samples without changing their call order.
	ClockPreviousNowMs = Now
	ClockPreviousVirtualMs = CurrentNow
	if Game.IsPause = FALSE
		ClockFirstReadMs = GetMilliseconds()
		CurrentNow = CurrentNow + ClockFirstReadMs - Now
	endif

	Now = GetMilliseconds()
	MotionDebugClockRealDeltaMs = Now - ClockPreviousNowMs
	MotionDebugClockVirtualDeltaMs = CurrentNow - ClockPreviousVirtualMs
	if Game.IsPause = FALSE
		MotionDebugClockReadGapMs = Now - ClockFirstReadMs
		MotionDebugClockGapTotalMs = MotionDebugClockGapTotalMs + MotionDebugClockReadGapMs
		MotionDebugClockActiveFrames = MotionDebugClockActiveFrames + 1
		if MotionDebugClockReadGapMs > 0 then MotionDebugClockGapFrames = MotionDebugClockGapFrames + 1
	else
		// There is only one sample while paused; -1 means no paired read.
		MotionDebugClockReadGapMs = -1
	endif
	DiagnosticStressSwitched = FALSE
    DebugMenuInput(Game,CurrentNow)
    if GAME_DEBUG_ENABLED = 1 and Game.IsLost = FALSE and DebugMenuConsumed = FALSE and DebugMenuResultActive() = TRUE
        if GetKeyPressed(KEY_BACK) = 1 or InputActionPressed(Keys,Game.JoystickIndex,ACTION_BACK) = 1 then DebugMenuResultBack(Game)
    endif
	// Debug keys 1-8 work in Windows and HTML5 (click the browser canvas first).
	// 1 Walker, 2 platforms, 3 K1d outlines, 4 pixel snap,
	// 5 tower A/B, 6 platform A/B, 7 drone A/B, 8 Flak bullet HUD.
	// 9 toggles Flarak/Flak collision proposals; 0 toggles B01 damage CSV.
	if Game.IsLost = FALSE and GAME_DEBUG_ENABLED = 1 and DebugMenuConsumed = FALSE
        if JetBenchState > 0
            if GetKeyPressed(KEY_R) = 1 then JetBenchToggle(Game)
        elseif FlameGateVisible = TRUE
            if GetKeyPressed(KEY_L) = 1 then DiagnosticFlameGateToggle(Game)
        else
        if Device$ = "windows" and TimerSeriesState = 0 and FlameSeriesState = 0
            if GetRawKeyPressed(120) = 1
                if GetKeyState(KEY_SHIFT) = 1
                    DiagnosticLegacyCsvToggle()
                else
                    ExplosionDebugStartSelfTests()
                endif
            endif
            if GetRawKeyPressed(121) = 1
                if GetKeyState(KEY_SHIFT) = 1
                    DiagnosticExplosionCsvToggle()
                else
                    ExplosionDebugVisible = 1-ExplosionDebugVisible
                endif
            endif
        endif
        // Plain P is an immediate profiler shortcut. M selects the
        // alternate number bank without relying on modifier keycodes.
        if GetKeyPressed(KEY_P) = 1 and DiagnosticBaseLevel = 0 and TimerSeriesState = 0 then FramePerfToggle()
        if GetKeyPressed(KEY_M) = 1 and TimerSeriesState = 0 and DiagnosticBaseLevel < 4 then DiagnosticNumberBank = 1-DiagnosticNumberBank
        if DiagnosticNumberBank = TRUE
            if FlameSeriesState > 0
                if GetKeyPressed(KEY_F) = 1 or GetKeyPressed(KEY_G) = 1 then DiagnosticFlameSeriesToggle(Game,CurrentNow,FlameSeriesMulti)
            else
            if TimerSeriesState > 0
                if GetKeyPressed(KEY_T) = 1 then DiagnosticTimerSeriesToggle(Game,CurrentNow)
            else
            if GetKeyPressed(KEY_L) = 1 and DiagnosticBaseLevel = 0 and DiagnosticStressLevel = 0 and DiagnosticGameplaySmokeMode = 0 then DiagnosticFlameGateToggle(Game)
            if FlameGateVisible = FALSE
            if GetKeyPressed(KEY_R) = 1 and DiagnosticBaseLevel = 0 and DiagnosticStressLevel = 0 and DiagnosticGameplaySmokeMode = 0 then JetBenchToggle(Game)
            if JetBenchState = 0
            if GetKeyPressed(KEY_F) = 1 then DiagnosticFlameSeriesToggle(Game,CurrentNow,FALSE)
            if GetKeyPressed(KEY_G) = 1 and FlameSeriesState = 0 then DiagnosticFlameSeriesToggle(Game,CurrentNow,TRUE)
            if GetKeyPressed(KEY_B) = 1 and FlameSeriesState = 0
                if DiagnosticBaseLevel > 0 then DiagnosticBaseLeave()
                DiagnosticStressCycle(Game,CurrentNow)
            endif
            if GetKeyPressed(KEY_V) = 1 and FlameSeriesState = 0 then DiagnosticBaseCycle(Game,CurrentNow)
            if GetKeyPressed(KEY_H) = 1 then DiagnosticBaseCloudChurnToggle(Game,CurrentNow)
            if GetKeyPressed(KEY_K) = 1
                if DiagnosticBaseLevel = 3
                    DiagnosticBaseSmokeCycle(Game,CurrentNow)
                else
                    if DiagnosticBaseLevel = 2
                        DiagnosticBaseCloudBoundsCycle(Game,CurrentNow)
                    else
                        if DiagnosticBaseLevel = 0 and DiagnosticStressLevel = 0 then DiagnosticGameplaySmokeCycle(Game,CurrentNow)
                    endif
                endif
            endif
            if GetKeyPressed(KEY_1) = 1 and DiagnosticBaseLevel = 0 then FramePerfToggle()
            if GetKeyPressed(KEY_2) = 1 then ExplosionDebugVisible = 1-ExplosionDebugVisible
            if GetKeyPressed(KEY_3) = 1 and FlameSeriesState = 0 then ExplosionDebugStartSelfTests()
            if GetKeyPressed(KEY_7) = 1 and FlameSeriesState = 0 then DiagnosticLegacyCsvToggle()
            if GetKeyPressed(KEY_8) = 1 and FlameSeriesState = 0 then DiagnosticExplosionCsvToggle()
            if GetKeyPressed(KEY_9) = 1 then DiagnosticBaseRenderToggle(Game,CurrentNow,0)
            if GetKeyPressed(KEY_0) = 1 then DiagnosticBaseRenderToggle(Game,CurrentNow,1)
            if GetKeyPressed(KEY_N) = 1 then DiagnosticBaseRenderToggle(Game,CurrentNow,2)
            if GetKeyPressed(KEY_C) = 1 then DiagnosticBaseRenderToggle(Game,CurrentNow,3)
            if GetKeyPressed(KEY_T) = 1 and FlameSeriesState = 0 then DiagnosticTimerSeriesToggle(Game,CurrentNow)
            endif
            endif
            endif
            endif
        else
		if GetKeyPressed(KEY_0) = 1 then DamageTraceToggle()
		if GetKeyPressed(KEY_9) = 1
			if FlarakCollisionDebugVisible = 0
				FlarakCollisionDebugVisible = 1
			else
				FlarakCollisionDebugVisible = 0
			endif
		endif
		if GetKeyPressed(KEY_8) = 1
			if FlarakDebugVisible = 0
				FlarakDebugVisible = 1
			else
				FlarakDebugVisible = 0
			endif
		endif
		if GetKeyPressed(KEY_7) = 1
			if DroneMotionUseGate = 0
				DroneMotionUseGate = 1
			else
				DroneMotionUseGate = 0
			endif
		endif
		if GetKeyPressed(KEY_1) = 1
			WalkerDebugToggle()
			PlateDebugEnabled = 0
			MotionRenderSnapEnabled = 0
			TowerMotionEveryFrameEnabled = 1
			PlateMotionEveryFrameEnabled = 0
		endif
		if GetKeyPressed(KEY_3) = 1
			if SonecCollisionDebugVisible = 0
				SonecCollisionDebugVisible = 1
			else
				SonecCollisionDebugVisible = 0
			endif
		endif
		if GetKeyPressed(KEY_2) = 1
			PlateDebugToggle()
			WalkerDebugEnabled = 0
			if PlateDebugEnabled = 0
				MotionRenderSnapEnabled = 0
				TowerMotionEveryFrameEnabled = 1
				PlateMotionEveryFrameEnabled = 0
			endif
		endif
		if GetKeyPressed(KEY_4) = 1 and PlateDebugEnabled = 1
			if MotionRenderSnapEnabled = 0
				MotionRenderSnapEnabled = 1
			else
				MotionRenderSnapEnabled = 0
			endif
		endif
		if GetKeyPressed(KEY_5) = 1 and PlateDebugEnabled = 1
			if TowerMotionEveryFrameEnabled = 0
				TowerMotionEveryFrameEnabled = 1
			else
				TowerMotionEveryFrameEnabled = 0
			endif
		endif
		if GetKeyPressed(KEY_6) = 1 and PlateDebugEnabled = 1
			if PlateMotionEveryFrameEnabled = 0
				PlateMotionEveryFrameEnabled = 1
			else
				PlateMotionEveryFrameEnabled = 0
			endif
		endif
        endif
	endif
    endif

    if DebugMenuConsumed = FALSE
    if DiagnosticStressLevel > 0 and Game.IsLost = FALSE and Game.IsPause = FALSE and CurrentNow >= Game.TouchdownUntilMs
        if DiagnosticStressReady = FALSE and DiagnosticStressFailed = FALSE then DiagnosticStressPrepare(Game,CurrentNow)
        if DiagnosticStressFailed = TRUE then Game.IsPause = TRUE
        if DiagnosticStressReady = TRUE and DiagnosticStressDone = FALSE and CurrentNow-DiagnosticStressStartMs >= 5000
            DiagnosticStressDone = TRUE
            Game.IsPause = TRUE
        endif
    endif
    if DiagnosticBaseLevel > 0 and Game.IsLost = FALSE and Game.IsPause = FALSE and CurrentNow >= Game.TouchdownUntilMs
        DiagnosticBaseUpdate(Game,CurrentNow)
    endif
    if TimerSeriesState = 1 then DiagnosticTimerSeriesUpdate(Game,CurrentNow)
    if FlameSeriesState = 1 then DiagnosticFlameSeriesUpdate(Game,CurrentNow)
    endif
    if DebugMenuConsumed = TRUE
        FramePerfBegin(Game.IsLost,TRUE,CurrentNow,Game.TouchdownUntilMs)
    else
        FramePerfBegin(Game.IsLost,Game.IsPause,CurrentNow,Game.TouchdownUntilMs)
    endif
	if Game.IsLost = TRUE
        // Browsers require a user gesture before audio can begin.
        if Device$ <> "html5" or GetPointerPressed() = 1 or GetRawLastKey() > 0
            IntroMusicStart(Intro)
        endif
		if IntroDo(Intro,Game.Sound,Keys,Options,Game.JoystickIndex,CurrentNow) = TRUE
			IntroMusicStop(Intro)
			SetRawMouseVisible(0)
			if GetVirtualWidth() = wx and GetVirtualHeight() = wy
				SetVirtualResolution(vx,vy)
				cx = vx/2
				cy = vy/2
			endif
			if DiagnosticStressLevel > 0 then DiagnosticStressLeave()
			if DiagnosticBaseLevel > 0 then DiagnosticBaseLeave()
			GameInit(Game,CurrentNow)
		endif
		IntroDraw(Intro)
	else
        if DebugMenuVisible = TRUE
            DebugMenuDraw()
        elseif DebugMenuConsumed = FALSE
		// Back works only while paused; Back takes priority over Start.
		if Game.IsPause = TRUE and InputActionPressed(Keys,Game.JoystickIndex,ACTION_BACK) = 1
			Game.IsLost = TRUE
			Game.IsPause = FALSE
		else
            if JetBenchState > 0
                JetBenchDraw(Game)
            else
            if FlameGateVisible = TRUE
                DiagnosticFlameGateDraw()
            else
            if TimerSeriesState >= 2
                DiagnosticTimerSeriesDraw()
            else
            if DiagnosticFlameResultVisible() = TRUE
                DiagnosticFlameResultDraw()
            else
			if DiagnosticStressSwitched = FALSE and DiagnosticBaseDone = FALSE and DiagnosticBaseFailed = FALSE and TimerSeriesState = 0 and DiagnosticBaseLevel < 4 and InputActionPressed(Keys,Game.JoystickIndex,ACTION_START) = 1
				if Game.IsPause = FALSE
					Game.IsPause = TRUE
				else
					Game.IsPause = FALSE
				endif
			endif
			if Game.IsPause = FALSE
				if DiagnosticStressLevel = 0 and DiagnosticBaseLevel = 0
					GameInput(Game,Keys,Options,CurrentNow)
					GameActionInput(Game,Keys,CurrentNow)
				endif
                if FramePerfActive = TRUE then FramePerfMark(0)
				GameDo(Game,CurrentNow)
                if DiagnosticBaseLevel >= 4 and Game.IsLost = TRUE
                    DiagnosticFlameError = "Round lost"
                    DiagnosticBaseFailed = TRUE
                    Game.IsLost = FALSE
                    Game.IsPause = TRUE
                endif
                if FramePerfActive = TRUE then FramePerfMark(1)
				GameAnimate(Game,CurrentNow)
                if FramePerfActive = TRUE then FramePerfMark(2)
			endif		
			GameDraw(Game)
            if FramePerfActive = TRUE then FramePerfMark(3)
			if GAME_DEBUG_ENABLED = 1 then DamageTraceDraw()
            if GAME_DEBUG_ENABLED = 1
                ExplosionDebugDrawResults()
                CollisionPerfDraw(Now)
                DiagnosticCsvDraw()
                FramePerfDraw(Now)
                SimPerfDraw(Now)
                DetailPerfDraw(Now)
                DiagnosticNumberBankDraw()
            endif
			if Game.IsPause = TRUE
				Drawtext(Pause)
				Drawtext(PauseHintResume)
				if DebugMenuResultActive() = TRUE
					SetTextString(PauseHintBack,"BACKSPACE / SELECT - DEBUG MENU")
				else
					SetTextString(PauseHintBack,"BACKSPACE / SELECT - MAIN MENU")
				endif
				Drawtext(PauseHintBack)
			endif
            endif
            endif
            endif
            endif
		endif
        endif
	endif	

	SetTextPosition(FPS,10,GetVirtualHeight()-GetTextTotalHeight(FPS)-10)
	if DebugMenuConsumed = FALSE and JetBenchState = 0 and FlameGateVisible = FALSE and TimerSeriesState < 2 and DiagnosticFlameResultVisible() = FALSE then Drawtext(FPS)

    if GAME_DEBUG_ENABLED = 1 and Game.IsLost = FALSE and DebugMenuConsumed = FALSE
        // Show only on paused/result screens, not inside timed benchmark frames.
        if Game.IsPause = TRUE and JetBenchState <> 1 and TimerSeriesState <> 1 and FlameSeriesState <> 1
            if DebugMenuResultActive() = TRUE
                // Result tables occupy the middle of the screen; keep their hint separate.
                DiagnosticTimerSeriesCell(125,"INSERT / BACK: Debug menu",vx/2,vy-18,12,1,1)
            else
                DiagnosticTimerSeriesCell(125,"INSERT: Debug menu",vx/2,vy/2+92,12,1,1)
            endif
        endif
    endif
	if Game.IsLost = TRUE
        DebugMenuVisible = FALSE
        FlameGateVisible = FALSE
        if JetBenchState > 0 then JetBenchLeave()
        if TimerSeriesState > 0 then DiagnosticTimerSeriesLeave()
        if FlameSeriesState > 0 then DiagnosticFlameSeriesLeave()
        if FlameStageSprites.Length >= 0 then FlameStageSpriteClear()
        // Release owned cloud sprites on entry to the menu, not on the next start.
        if CloudIndividualIDs.Length >= 0 then CloudIndividualClear()
		if GetVirtualWidth() = vx and GetVirtualHeight() = vy
			SetVirtualResolution(wx,wy)
			cx = wx/2
			cy = wy/2
		endif
		IntroCrossDraw(Intro)
	endif

    if FramePerfActive = TRUE then FramePerfMark(4)
	Swap()
    if FramePerfActive = TRUE then FramePerfFinish(Game.IsLost,Game.IsPause)
	
	endif

until GetESCPressed() = 1 or (Device$ <> "html5" and Intro.IsQuit = TRUE)

SetRawMouseVisible(1)
IntroMusicStop(Intro)
if Intro.MusicSoundID > 0 then DeleteSound(Intro.MusicSoundID)


