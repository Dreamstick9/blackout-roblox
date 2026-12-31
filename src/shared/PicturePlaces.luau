-- Front face centres, in world studs. The last two dimensions are source
-- pixels, including the transparent border. On the car floor toes point west.
local V,RGB=Vector3.new,Color3.fromRGB
local east,up,south=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local paper=RGB(222,218,209)
local wet=RGB(202,211,208)
local chalk=RGB(231,228,214)
local function printAt(name,at,face,height,w,h,tint,transparency,when)
	return {id="blackout_"..name,at=at,face=face,top=if face==up then -east else up,
		width=height*w/h,height=height,tint=tint,transparency=transparency,when=when}
end

-- These papers follow the sill. Room_L09 mounts both the image and its
-- hand-drawn fallback on the same card. Offsets are in the gate wall frame.
return {
	L09={
		printAt("paper_note_lift",V(-99.324,17.8,-6.53),-east,1.4,1024,319,paper,.02),
		-- Over the way in, on the front of the roller, and on the near post under L 09. That
		-- there is a tenth floor has been read here before the lift ever stops at it.
		printAt("paper_plate",V(-97.72,25.4,2),east,3*683/1024,1024,683,paper,0),
		printAt("paper_quarantine",V(-98.32,17.1,-6.62),east,1.38,1024,683,paper,.03),
		{id="blackout_paper_rota",gate=CFrame.new(-.98,0,0),width=1.44,height=2.16},
		{id="blackout_paper_crew",gate=CFrame.new(.87,.19,0)*CFrame.Angles(0,0,-.04),width=1.98,height=1.32},
	},
	L09_L01={
		printAt("mark_palm_a",V(-71.032,21.36,-25.9),-east,1.53,663,1024,wet,.21),
	},
	L08={
		printAt("mark_rust_run",V(-57.75,10.98,111.968),-south,2.14,534,1024,wet,.12),
		printAt("mark_up",V(-92.84,2.18,108.7),east,2.55,1001,1024,chalk,.12),
	},
	L02={
	},
	L05={
		printAt("mark_tally",V(-19.52,2.21,-25.92),south,2.74,1024,977,RGB(255,248,224),.02),
	},
	L05_L06={
		printAt("mark_drag",V(54.1,9.14,-8.468),south,2.05,186,1024,wet,.21),
	},
	L04={
		printAt("mark_drips",V(-4.3,5.26,76.956),-south,1.59,716,1024,wet,.32),
	},
	L06={
		printAt("paper_drawing",V(101.956,5.96,-14.58),-east,1.77,1024,683,paper,.06),
	},
	L07={
		printAt("mark_water",V(86.956,17.86,74.25),-east,2.64,673,1024,RGB(153,160,155),.11),
		-- On the side of the cabinet, where everybody comes up to it with the code.
		printAt("paper_note_count",V(78.69,16.85,90.79),-east,2.3,681,1024,paper,.04),
	},
}
