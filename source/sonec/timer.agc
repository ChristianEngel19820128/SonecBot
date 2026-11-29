
//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

type TGlobalTime
	
	RealNow as integer
	VirtualNow as integer
	
endtype

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

type TTime

	Stamp as integer
	Span as integer
	Multiplier as float
	Difference as integer
	FullDifference as integer
	Range as float
	CalcRange as float
	
endtype

// Temporary legacy fields above exist exclusively for the same-build A/B.
// The integer bank uses only Stamp and Span. Switch before GameInit.
global TimerLegacyMode as integer

function TimeSet(Object ref as TTime,Span as integer,Range as float)
    Object.Stamp = 0
    Object.Span = Span
    if TimerLegacyMode = TRUE
        Object.Multiplier = 1000.0 / Span
        Object.Difference = 0
        Object.FullDifference = 0
        Object.Range = Range
        Object.CalcRange = 0
    endif
endfunction

// One shared elapsed-ms query for intervals and movement.
// Legacy branch keeps the original writes and nested arithmetic call, but
// adapts its positive overdue result to the common full-delta contract.
function TimeGetDelta(Object ref as TTime,Now as integer)
    local Delta as integer
    if TimerLegacyMode = TRUE
        if Now > Object.Stamp + Object.Span
            Object.FullDifference = Now - Object.Stamp
            Object.Difference = Now - (Object.Stamp + Object.Span)
            TimebasedCalc(Object)
        endif
        if Object.Difference > 0 then exitfunction Object.FullDifference
        exitfunction 0
    endif
    Delta = Now-Object.Stamp
    if Delta <= Object.Span then Delta = 0
endfunction Delta

function TimeReset(Object ref as TTime,Now as integer)
    Object.Stamp = Now
    if TimerLegacyMode = TRUE
        Object.Difference = 0
        Object.FullDifference = 0
    endif
endfunction

// Reference only; no production consumer needs this calculation.
function TimebasedCalc(Object ref as TTime)
    Object.CalcRange = Object.FullDifference*0.001*Object.Range*Object.Multiplier
endfunction Object.CalcRange

// Isolated boundary checks run once before the timed series.
global TimerSelfTestCases as integer
global TimerSelfTestFailures as integer
global TimerSelfTestMaxError as float

function TimerSelfCheck(Condition as integer)
    TimerSelfTestCases = TimerSelfTestCases+1
    if Condition = FALSE then TimerSelfTestFailures = TimerSelfTestFailures+1
endfunction

function TimerRunSelfTests()
    local TestTimer as TTime
    local SavedMode as integer
    local Span as integer
    local Delta as integer
    local Actual as integer
    local Expected as integer
    local CheckValue as integer
    local ErrorValue as float
    local CaseIndex as integer
    local SpanValues as integer[8]
    SavedMode = TimerLegacyMode
    TimerSelfTestCases = 0
    TimerSelfTestFailures = 0
    TimerSelfTestMaxError = 0
    SpanValues[0] = 1
    SpanValues[1] = 10
    SpanValues[2] = 15
    SpanValues[3] = 25
    SpanValues[4] = 50
    SpanValues[5] = 75
    SpanValues[6] = 100
    SpanValues[7] = 1000
    SpanValues[8] = 11000
    for CaseIndex = 0 to 8
        Span = SpanValues[CaseIndex]
        for Delta = -1 to Span+2
            Expected = 0
            if Delta > Span then Expected = Delta
            TimerLegacyMode = FALSE
            TimeSet(TestTimer,Span,1)
            TimeReset(TestTimer,20000)
            Actual = TimeGetDelta(TestTimer,20000+Delta)
            TimerSelfCheck(Actual = Expected)
            TimerSelfCheck(TestTimer.Stamp = 20000)
            CheckValue = TimeGetDelta(TestTimer,20000+Delta)
            TimerSelfCheck(CheckValue = Actual)
            TimerLegacyMode = TRUE
            TimeSet(TestTimer,Span,1)
            TimeReset(TestTimer,20000)
            Actual = TimeGetDelta(TestTimer,20000+Delta)
            TimerSelfCheck(Actual = Expected)
        next Delta
    next CaseIndex
    // Real movement timer: exact gate comparison and bounded Float32 drift.
    for Delta = 11 to 2048
        TimerLegacyMode = TRUE
        TimeSet(TestTimer,10,10)
        TimeReset(TestTimer,100)
        Actual = TimeGetDelta(TestTimer,100+Delta)
        TimerSelfCheck(Actual = Delta)
        ErrorValue = Abs(TestTimer.CalcRange-Delta)
        if ErrorValue > TimerSelfTestMaxError then TimerSelfTestMaxError = ErrorValue
        TimerSelfCheck(ErrorValue < 0.01)
    next Delta
    TimerLegacyMode = FALSE
    TimeSet(TestTimer,0,1)
    TimeReset(TestTimer,100)
    Actual = TimeGetDelta(TestTimer,100)
    TimerSelfCheck(Actual = 0)
    Actual = TimeGetDelta(TestTimer,101)
    TimerSelfCheck(Actual = 1)
    TimeReset(TestTimer,101)
    Actual = TimeGetDelta(TestTimer,101)
    TimerSelfCheck(Actual = 0)
    // Closed gate after a due read; query never consumes elapsed time.
    TimeSet(TestTimer,10,10)
    TimeReset(TestTimer,100)
    Actual = TimeGetDelta(TestTimer,111)
    TimerSelfCheck(Actual = 11)
    Actual = TimeGetDelta(TestTimer,109)
    TimerSelfCheck(Actual = 0)
    TimerSelfCheck(TestTimer.Stamp = 100)
    TimerLegacyMode = SavedMode
endfunction
