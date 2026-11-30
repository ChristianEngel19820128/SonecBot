
//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function NormalizeAngle(Angle as float)
	
	local Value as float
	
	Value = Angle
	
	if Value <= -360 then Value = Value + floor(abs(Value) / 360) * 360
	if Value >= 360 then Value = Value - floor(Value / 360) * 360
	if Value < 0 then Value = Value + 360
	
endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function NormalizeRad(Angle as float)
	
	local Value as float
	
	Value = Angle
	
	if Value <= -360 then Value = Value + floor(abs(Value) / 360) * 360
	if Value >= 360 then Value = Value - floor(Value / 360) * 360
	if Value < 0 then Value = Value + 360
	if Value < -180 then Value = Value + 180
	if Value > 180 then Value = Value - 180
	
endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function CalcDeltaX(AbsolutePosition ref as TPosition,TargetPosition ref as TPosition)

	local Value as float
	
	Value = TargetPosition.X - AbsolutePosition.X
	
endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function CalcDeltaY(AbsolutePosition ref as TPosition,TargetPosition ref as TPosition)

	local Value as float
	
	Value = TargetPosition.Y - AbsolutePosition.Y
	
endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function CalcRadius(AbsolutePosition ref as TPosition,TargetPosition ref as TPosition)
	
	local Value as float
	local x as float
	local y as float
	
	x = TargetPosition.X - AbsolutePosition.X
	y = TargetPosition.Y - AbsolutePosition.Y
		
	Value = sqrt((x^2)+(y^2))
	
endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function CalcAngle(AbsolutePosition ref as TPosition,TargetPosition ref as TPosition)
	
	local Value as float
	local Radius as float
	local x as float
	local y as float
	
	Value = 0
	
	if AbsolutePosition.X <> TargetPosition.X or AbsolutePosition.Y <> TargetPosition.Y
		
		x = TargetPosition.X - AbsolutePosition.X
		y = TargetPosition.Y - AbsolutePosition.Y
		
		Radius = CalcRadius(AbsolutePosition,TargetPosition)
		
		if Radius > 0
			if x > 0 and y < 0 then Value = asin(y/Radius) + 90
			if x > 0 and y > 0 then Value = asin(y/Radius) + 90
			if x < 0 and y > 0 then Value = -asin(y/Radius) - 90
			if x < 0 and y < 0 then Value = -asin(y/Radius) - 90
			Value = NormalizeAngle(Value)
		endif
	endif
	
endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

// IK direction: 0 = up (12 o'clock), 90 = right, 180 = down.
// Unlike legacy CalcAngle, this also handles axis-aligned vectors.
function CalcAngleIK(dx as float,dy as float)
	local Result as float
	Result = 0
	if dx <> 0 or dy <> 0
		Result = NormalizeAngle(ATan2(dy,dx)+90)
	endif
endfunction Result

//--------------------------------------------------------------------

function CalcPosition(Position ref as TPosition,Angle as float,Radius as float)
	
	Position.X = CalcPositionX(Position.X,Angle,Radius)
	Position.Y = CalcPositionY(Position.Y,Angle,Radius)

endfunction

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function CalcPositionX(PositionX as float,Angle as float,Radius as float)
	
	local Value as float
	
	if Angle >= 0 and Angle <= 90 then Value = PositionX + cos(Angle-90) * Radius
	if Angle >= 90 and Angle <= 180 then Value = PositionX + cos(Angle-90) * Radius
	if Angle >= 180 and Angle <= 270 then Value = PositionX - cos(Angle+90) * Radius
	if Angle >= 270 and Angle <= 360 then Value = PositionX - cos(Angle+90) * Radius

endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

function CalcPositionY(PositionY as float,Angle as float,Radius as float)
	
	local Value as float
	
	if Angle >= 0 and Angle <= 90 then Value = PositionY + sin(Angle-90) * Radius
	if Angle >= 90 and Angle <= 180 then Value = PositionY + sin(Angle-90) * Radius
	if Angle >= 180 and Angle <= 270 then Value = PositionY - sin(Angle+90) * Radius
	if Angle >= 270 and Angle <= 360 then Value = PositionY - sin(Angle+90) * Radius

endfunction Value

//--------------------------------------------------------------------
//
//--------------------------------------------------------------------

// Shared target-relative 2px raster window. Keep integer indices so the
// original sample coordinates (Origin+Index*2) never change.
type TRasterAxisWindow2
    FirstIndex as integer
    LastIndex as integer
endtype

function RasterClipAxis2(Window ref as TRasterAxisWindow2,Origin as float,LowerBound as float,UpperBound as float)
    local Lo as integer
    local Hi as integer
    local MidIndex as integer
    local Point as float
    if Window.FirstIndex > Window.LastIndex then exitfunction
    // Invalid/uncertain inputs: leave the original raster intact.
    if LowerBound <= UpperBound
        Point = Origin+Window.FirstIndex*2
        if Point < LowerBound
            Lo = Window.FirstIndex
            Hi = Window.LastIndex+1
            while Lo < Hi
                MidIndex = Lo+Floor((Hi-Lo)/2.0)
                Point = Origin+MidIndex*2
                if Point < LowerBound
                    Lo = MidIndex+1
                else
                    Hi = MidIndex
                endif
            endwhile
            Window.FirstIndex = Lo
        endif
        if Window.FirstIndex > Window.LastIndex then exitfunction
        Point = Origin+Window.LastIndex*2
        if Point > UpperBound
            Lo = Window.FirstIndex
            Hi = Window.LastIndex+1
            while Lo < Hi
                MidIndex = Lo+Floor((Hi-Lo)/2.0)
                Point = Origin+MidIndex*2
                if Point <= UpperBound
                    Lo = MidIndex+1
                else
                    Hi = MidIndex
                endif
            endwhile
            Window.LastIndex = Lo-1
        endif
    endif
endfunction
