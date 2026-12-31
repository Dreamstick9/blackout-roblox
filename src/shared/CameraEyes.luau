--!strict
-- The cameras of the works and the four tubes in Security, for both ends. Numbers only.
-- BLACKOUT-Development/CameraRoom.md says why. The plates in the client's CameraPlates are drawn from the same
-- places, by tools/cams/bake.py out of tools/cams/cams.json, and tests/CameraPlates.luau compares the two.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local Eyes={}
export type Eye={at:Vector3,to:Vector3,fov:number,under:Vector3?,after:string?}

-- at is the lens, to a point it looks at, fov the upright angle of a picture four wide and three high.
-- under is the floor he stops on to lift his head to it, 1.6 up, as his own places are. after is the fact from
-- which on it may go dark: until then somebody still has work in that room.
Eyes.List={
	L08={at=V(-42,9.8,79),to=V(-81.13,-3.65,102.51),fov=40},
	L04={at=V(-32.8,10.4,62),to=V(-10,1,58),fov=58,under=V(-26.5,1.6,60.9),after="digits"},
	L05={at=V(-28.6,9.9,11.4),to=V(-14.5,1.6,-13),fov=50,under=V(-25.4,1.6,5.9),after="vane"},
	L06={at=V(71.7,10.4,-18.7),to=V(92,.6,-2),fov=58,under=V(76.6,1.6,-14.6),after="fan"},
	L07={at=V(64.2,22.4,57.35),to=V(77.5,12.6,79),fov=60,under=V(68.4,14.1,64.2),after="band"},
	L02={at=V(-21.8,22.6,-100.2),to=V(2,13.4,-93.5),fov=56,under=V(-14.1,14.1,-98),after="rack"},
	-- Never. Somebody has to be able to see the lift.
	L09={at=V(-87.8,22.6,22.75),to=V(-97,13,2),fov=58},
} :: {[string]:Eye}

-- The one that shows this room, and what the other three show in either position of the switch.
Eyes.Own="L08"
Eyes.Pages={Lower={S1="L04",S2="L05",W="L06"},Upper={S1="L07",S2="L02",W="L09"}}
Eyes.Other={Lower="Upper",Upper="Lower"}
Eyes.Labels={Lower="Upper floor",Upper="Lower floor"}

-- Middle of each glass. It looks along -Z, seven degrees down. Order is the order they wake in.
Eyes.Order={"S1","S2","W","C"}
local function glass(at:Vector3,way:Vector3) return CFrame.lookAt(at,at+way)*A(-math.rad(7),0,0) end
Eyes.Tubes={
	C={frame=glass(V(-90.31,7.1,109.31),V(1,0,-1)),wide=4.2,high=3.15},
	W={frame=glass(V(-91.3,7.35,104.95),V(1,0,.17)),wide=3.5,high=2.65},
	S1={frame=glass(V(-86.2,7.05,110.2),V(-.17,0,-1)),wide=3.5,high=2.65},
	S2={frame=glass(V(-81.95,7.05,109.5),V(-.5,0,-.87)),wide=3.5,high=2.65},
}
-- The case round a glass, from its middle: this much wider and higher, so deep, this far below the middle.
Eyes.Case={wide=.6,high=.75,deep=1.55,low=.12}
-- Foot of the desk in the corner, looking out into the room, and its size. The switch, and who stands at it.
Eyes.Desk=CFrame.lookAt(V(-90.45,0,109.45),V(-89.45,0,108.45))
Eyes.DeskSize=V(4.4,2.7,2.4)
Eyes.Switch=CFrame.lookAt(V(-89.32,3.45,109.6),V(-88.32,3.45,108.6))
Eyes.Stand=V(-87.3,3,106.3)

-- In the walk to the Cafeteria, under the camera and at the frame of the door. Then the end of the counter.
Eyes.Door=V(-50.7,1.6,86.3)
Eyes.Counter=V(-87.5,1.6,93)
return table.freeze(Eyes)
