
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

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function TimeSet(Object ref as TTime,Span as integer,Range as float)

	// last timestamp
	Object.Stamp = 0
	// time span to check for
	Object.Span = Span
	// multiply range per millisecs
	Object.Multiplier = 1000.0 / Span
	// calculated Time check value
	Object.Difference = 0
	Object.FullDifference = 0
	// target time per span
	Object.Range = Range
	// claculated range for time
	Object.CalcRange = 0

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function TimeGet(Object ref as TTime,Now as integer)

	if Now > Object.Stamp + Object.Span
		Object.FullDifference = Now - Object.Stamp
		Object.Difference = Now - (Object.Stamp + Object.Span)
		TimebasedCalc(Object)
	endif
	
endfunction Object.Difference

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function TimeReset(Object ref as TTime,Now as integer)

	Object.Stamp = Now
	Object.Difference = 0
	Object.FullDifference = 0

endfunction

//----------------------------------------------------------------------
// 
//----------------------------------------------------------------------

function TimebasedCalc(Object ref as TTime)
	
	// calculate the range for absolute time
	Object.CalcRange = Object.FullDifference*0.001*Object.Range*Object.Multiplier
	
endfunction Object.CalcRange

// Transitional A/B bank. Legacy is selected only before a fresh diagnostic
// round. Migrate consumers to the returned elapsed milliseconds first.
global TimerLegacyMode as integer

function TimeGetDelta(Object ref as TTime,Now as integer)
    local Delta as integer
    if TimerLegacyMode = TRUE
        if TimeGet(Object,Now) > 0 then exitfunction Object.FullDifference
        exitfunction 0
    endif
    Delta = Now-Object.Stamp
    if Delta <= Object.Span then Delta = 0
endfunction Delta
