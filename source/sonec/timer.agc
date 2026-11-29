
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
