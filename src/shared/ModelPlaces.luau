-- Runtime and offline packing read this list. Limits count visible copies.
local Places = {order = {}, lists = {}}

local function add(id, kind, limit, reserve, models, shadows)
    table.insert(Places.order, id)
    Places.lists[id] = {
        id=id, kind=kind, enabled=true, limit=limit, reserve=reserve,
        models=table.clone(models), shadows=table.clone(shadows), casts={},
        folder=if id=="Lift" then "ClimbModels" else "Models_"..id,
        prefix=if id=="Lift" then "ClimbMesh" else "ModelMesh_"..id,
    }
end

-- Lift per-piece and Car/Halt/Shaft limits continue to come from ClimbSkins.
add("Lift", "Lift", nil, 0, {}, {})
add("Hand", "Hand", 29500, 0, {
    TorchBody=10000,TorchCrank=6000,TorchLens=2500,FuseA=3500,FuseB=3500,
    FuseTag=800,NotePaper=1200,Tin=2000,
}, {})

local kit = {
    WallPlainA=5000,WallPlainB=5000,WallPlainC=5000,WallHalf=5000,
    WallCornerIn=5000,WallCornerOut=5000,WallPipes=5000,WallSoaked=5000,
    WallBroken=5000,WallBand=1500,CeilBeam=600,CeilDuct=2200,CeilTray=2200,
    CeilBroken=2200,PipeStraight=900,PipeBend=900,PipeValve=900,PipeLagged=900,
    DuctStraight=900,DuctElbow=900,TrayStraight=900,Hanger=120,DoorJamb=1300,
    DoorHeader=1200,DoorSill=700,StripLamp=1000,
}
local rooms = table.clone(kit)
for _,suffix in {"A","B","C","Half","CornerIn","CornerOut","Soaked"} do
    rooms["WallTile"..suffix]=5000
end
for name, cost in {
    PowerBoard=9000,BoardCap=300,Cabinet=5000,CabinetTray=3000,
    LockerBody=4000,LockerDoorA=3000,LockerDoorB=3000,LockerDoorC=3000,
} do rooms[name]=cost end

-- Reserve the scout's existing sculpted work even if some will be retired.
local blockers = {
    {"Stores","Bin cabinet","Shelf"},
    {"Pillar","Plinth","Shell","Mullion","Transom","Louvre"},
    {"Concrete bed","Crankcase","Shell","Back pan"},
    {"Cold locker","Stack"},
    {"Platform","Stair run","Condensers"},
    {"Rack","Shroud","Duct"},
    {"Board","Mullion","Transom","Louvre"},
    {"Back","Lining"},
    {"Shaft wall","Curtain","Freight"},
}
for i, cost in {40194,158536,89846,96588,125044,88370,82100,46754,142920} do
    local large = i==2 or i==5 or i==9
    local id="L0"..i
    add(id, "Room", if large then 340000 else 260000, cost, rooms,
        {"Wall","Header","Corner","Slab","Plenum","Left pier","Right pier","Sill","Head"})
    for _,name in blockers[i] do table.insert(Places.lists[id].shadows,name) end
end
-- Two lists say what throws a shadow in a room. shadows names plain parts, also when a skin
-- covers them. casts names skins ("ToolCrib"), or one submesh of a skin ("Carboy/Liquid"). A skin
-- on it draws its own shadow and the plain parts under it stop throwing theirs. Its glass never
-- casts, unless the submesh itself is named. Rooms call these two in their own block.
local function change(id,key,names,out)
    local list=Places.lists[id][key]
    for _,name in out or {} do
        local at=table.find(list,name)
        if at then table.remove(list,at) end
    end
    for _,name in names do
        if not table.find(list,name) then table.insert(list,name) end
    end
end
local function shadows(id,names,out) change(id,"shadows",names,out) end
local function casts(id,names,out) change(id,"casts",names,out) end
casts("L04",{"ServingHatch"})
casts("L05",{"CageFrame","CageGate"})
casts("L06",{"FanBlades","FanHousing"})
for _,id in {"L03","L06"} do
    local row = Places.lists[id].models
    row.WheelRim,row.WheelDisc,row.WheelFlag,row.WheelStand = 6000,1500,1500,6000
end
-- Shared library has no geometry of its own in the world. The drawing
-- limits are charged to the rooms and walks that reference the templates.
local common=table.clone(rooms)
for _,name in {"WheelStand","WheelRim","WheelDisc","WheelFlag"} do
    common[name]=Places.lists.L03.models[name]
end
Places.lists.Kit={id="Kit",kind="Library",models=common,enabled=true,
    folder="Models_Kit",prefix="ModelMesh_Kit",reserve=0}
-- Hold these working allowances until the room-specific deliveries arrive.
for i,amount in {18000,42000,53594,42000,88000,40000,62500,40000,54000} do
    Places.lists["L0"..i].ownReserve=amount+9000
end

local generator = Places.lists.L03
-- The fitted pack replaces the scout reserve with measured hardware sites.
-- Keep spare ceiling webs plain for the second wall and floor pass.
generator.secondRoundCopies={CeilBeam=7}
generator.hardware={Bulkhead=646,Turbine=1598}
for name,cost in {
    FuseBoard=6000,FuseClip=1500,Engine=9000,EngineGuard=5000,Alternator=9000,
    Tanks=9000,Cooler=7000,RepairBench=6000,FloorGenerator=9000,
} do generator.models[name]=cost end

-- 60,000 per 60 horizontal studs, from the measured segment endpoints.
-- Keep the existing cold store in the L09_L01 total.
for _,walk in {
    {"L01_L02",21000},{"L02_L03",21000},{"L03_L06",64000},{"L04_L08",27493},
    {"L05_L02",35000},{"L05_L06",26000},{"L05_L09",35000},{"L06_L07",36000},
    {"L07_L04",35000},{"L08_L05",71001},{"L09_L01",60000,47348},
    {"AlphaA",77729},{"AlphaB",71028},{"BetaA",79712},{"BetaB",55151},
    {"GammaA",108105},{"GammaB",136930},{"DeltaA",96000},{"DeltaB",52000},
} do
    local id=walk[1]
    add(id, "Walk", walk[2], walk[3] or 0, kit, {"Spandrel","Roof","Way"})
    Places.lists[id].models.FloorRamp=6000
end

-- Each room's own pieces and what each may cost, in a block of its own. Only whoever has
-- the room writes in its block. A piece that two rooms share belongs to the one named first.
Places.lists.Kit.optional=table.clone(common)
-- The shared pieces of round two and what is borrowed from the lift. They are made once, for
-- the Kit, but no layout chooses among them: a place that mounts one gets it.
for name,limit in {
    WallPier=650,WallPost=700,ServiceRun=900,RunEndL=350,RunEndR=350,BandEndL=300,BandEndR=300,
    FloorDrain=500,BacklightHall=16,BacklightLab=16,BacklightMess=16,BacklightWard=16,
    HaltCeiling=1550,HaltCeilingDuct=2250,HaltCeilingBroken=1850,TarDrip=230,
    BulkheadLamp=2190,CableConduit=2230,NeedleGauge=1250,CoatHook=4300,
} do
    common[name]=limit
    for _,place in Places.lists do
        if place.kind=="Room" or place.kind=="Walk" then place.models[name]=limit end
    end
end
local function own(id,models)
    for name,limit in models do Places.lists[id].models[name]=limit end
end

-- Hand: begin
own("Hand",{
    Clock=3500,ClockKey=3500,Wristband=4500,Basin=2000,ChemicalGlass=5000,StopBlock=1050,
    DispatchCase=1900,SampleCan=2350,Detector=1800,Battery=1800,Decoy=1800,Wedge=1800,
    Adrenaline=1800,BrokenGlass=2000,Winder=1950,WinderArm=900,AidCase=1450,
})
-- GripView attaches one cargo, belt tool, dynamo or aid kit at a time.
-- The torch, page, tag and world shards count against every selection.
Places.lists.Hand.grips={
    Clock="Clock", ClockKey="Clock", Winder="Winder", WinderArm="Winder",
    FuseA="FuseA", FuseB="FuseB", Tin="Tin", Glass="Glass", ChemicalGlass="Glass",
    Wristband="Wristband", Basin="Basin", StopBlock="StopBlock", DispatchCase="DispatchCase",
    SampleCan="SampleCan", AidCase="AidCase", Detector="Detector", Battery="Battery",
    Decoy="Decoy", Wedge="Wedge", Adrenaline="Adrenaline",
}
Places.lists.Hand.tools={Detector=true,Battery=true,Decoy=true,Wedge=true,Adrenaline=true}
-- Hand: end



-- L01: begin
own("L01",{
    FloorStorage=9000,DrawerFuse=5800,DrawerFuseTray=4500,CardIndex=8600,
    WeighScale=6000,ScaleBed=2400,IssueBed=2400,FileCage=6000,
    HandTruck=6000,ShiftRail=4200,ShiftDee=3200,ShiftPike=3200,
    ShiftReyes=3200,ShiftHollis=3200,SackA=850,SackB=850,
    SackC=850,SackD=850,RackWest=5800,RackIsland=5800,
    RackSpares=5800,CrateA0=1450,
    CrateB1=1450,CrateC2=1450,CartonC=580,CartonD=580,
    CartonE=580,CartonA=580,CartonB=580,CartonB10=580,
    StoreDrumA=850,StoreDrumB=850,StoreDrumC=850,
    CrateD3=1450,CartonE13=580,StoreDrumD=850,
    StoreDrumE=850,CrateE4=1450,TiltBinA=1050,
    TiltBinB=1050,TiltBinC=1050,
    StoreSkidA=950,CrateA5=1450,StoreSkidB=950,CrateB6=1450,
    CrateC7=1450,StoreSkidC=950,
    StoreLamp=1200,StoreHeater=900,
    -- The stock that has had it.
    CartonA0=760,CartonB1=760,CartonA11=760,CartonD14=760,CartonA17=1000,CartonE19=760,CartonC18=760,
    CartonB20=760,CartonD21=760,
})
own("L08",{
    CartonA22=580,CartonE23=580,
})
own("L06",{
    ToolRack=950,ToolBin=650,
    StoreShelfA=650,StoreShelfB=650,MediaBinA=650,MediaBinB=650,
    MediaBinC=650,MediaBinD=650,
})
own("L07",{
    StoreShelfC=650,StoreShelfD=650,StoreShelfE=650,StoreShelfF=650,
    StoreShelfG=650,StoreShelfH=650,
})
own("L04",{
    StoreShelfI=650,
})
own("L09",{
    FreightCaseA=660,FreightCaseB=660,FreightCaseC=660,FreightCaseD=660,
})
own("L03",{
    LubeCaskA=660,LubeCaskB=660,
})
-- Racks and what is in them, the counter and the scale. The one lamp stands low between them.
shadows("L01",{"Standard","Cross stay","Brace","Deck","Beam","Shipping case","Kraft","Keg","Bench","Top","Housing"})
-- The cage throws the bars across the floor. A torch throws the four coveralls on their wall.
casts("L01",{"StoreLamp/StoreLampCage","ShiftDee","ShiftPike","ShiftReyes","ShiftHollis","ShiftRail","HandTruck"})
Places.lists.L01.ownReserve=0
-- L01: end



-- L03: begin
own("L03",{BedLamp=700})
-- The wheel throws its own shadow, with its pegs and its disc. The ring round it is in WheelShine.
casts("L03",{"WheelRim","WheelDisc"})
-- Drums and starting board stay off the shadow list. The wheel stands free on the wall that way.
-- L03: end



-- L02: begin
own("L02",{
    PumpStand=6000,PumpBar=6000,RackGauge=6000,ChamberFront=9000,CoilColumn=9000,
    FumeBench=9000,LabBench=6000,RackBench=4500,WindowSink=3500,FloorLaboratory=9000,
    RailFlask=1300,ReagentBottle=1300,ReagentJar=1300,TubeRack=4200,AssayCup1=1100,AssayCup2=1100,AssayCup3=1100,
    SampleRail=5400,RailJar=1300,RailControl=1300,WallLabWet=5000,WallLabDust=5000,WallLabRust=5000,
    WindowShelf=900,WindowSky=260,CarboyA=850,CarboyB=850,CarboyC=850,CoilLeads=800,GlassLight=400,
})
own("Hand",{Glass=6000})
own("L06",{SightTube=950})
own("L08",{WiredGlass=1200,CounterGlass=1200})
own("L09_L01",{ColdBottle=650})
own("L07",{
    TrayGlass=900,WardVial=1000,SterileJar=1100,InfusionGlass=1200,
})
-- The lamp stands out in the rain. Whatever the panes, the coil and the bottles leave of it lies on
-- the floor, so all that stands in its way has to throw, also what a skin covers.
shadows("L02",{"Flashing","Side","Hub","Shield","Ceramic","Foot","Cap","Terminal","Wind","Collector","Rail cover",
    "Vacuum tube","Track","Flask","Neck","Stopper","Case","Notice","Gear tray"})
casts("L02",{"CoilColumn","CoilLeads","WindowShelf","CarboyA","CarboyB","CarboyC","CarboyA/CarboyAGlass","CarboyB/CarboyBGlass","CarboyC/CarboyCGlass"})
Places.lists.L02.ownReserve=0
-- L02: end



-- L04: begin
own("L04",{
    VaneWheel=6000,VaneStand=6000,ServingCounter=6000,ServingHatch=6000,
    HotLine=6000,ColdLocker=6000,DripPan=6000,DrippingPipe=6000,
    DrawerCanteen=3300,CanteenTray=2700,CoffeeUrn=6000,ChinaBench=3500,
    MessTable=3000,MessChina=2500,FivePlaces=6000,MessUpright=2500,MessFallen=2500,
    FoodTin=1500,RadiatorSlim=4000,FloorCanteen=9000,
})
own("L05",{HallChair=2500,MessFallen=2500})
own("L07",{RadiatorSlim=4000})
own("L08",{MessFallen=2500})
-- The lamp under the hood shines through the hatch, the one on the table past the chairs. Plain boxes
-- do for the counter, the hood and the furniture. Vane and board stand outside the room's folder and
-- throw their own.
shadows("L04",{"Return","Counter","Canopy","Apron","Lip","Laminate","Pan","Back","Leg","Rail","Urn"})
casts("L04",{"FivePlaces"})
Places.lists.L04.ownReserve=0
-- L04: end



-- L05: begin
own("L05",{
    CageFrame=7000,CageLock=3600,CageGate=7000,CageGateBent=7000,CageGateTorn=7000,CagePin=7000,
    WinchFrame=6000,WinchDrum=6000,WinchCrank=6000,WinchPawl=1500,WinchChain=3500,
    ArchSegment=7000,ArchCoil=7000,ArchFoot=7000,HallStair=7000,HallRail=7000,
    HallClock=4800,ChairLine=2500,FloorHall=9000,HallGrate=900,CoilLoose=1500,
})
Places.lists.L05.ownReserve=0
-- One lamp in the cage. All three leaves of the gate throw the net, and the winch and the ring stand in it.
casts("L05",{"CageGateBent","CageGateTorn","CageLock","WinchFrame","ArchFoot","ArchSegment"})
shadows("L05",{"Vault","Coping","Switch rack"})
-- L05: end



-- L06: begin
own("L06",{
    FanHousing=8000,FanBlades=8000,FanDrum=8000,FanRim=4200,FanGear=4800,
    FanRecorder=3100,DuctMouth=4600,Packing=4000,OrangeStrip=800,PassCord=800,
    ChildDrawing=800,RopeEnd=800,FloorMaintenance=9000,ShopLathe=8000,
    FittingBench=8000,BenchVice=4900,ToolCrib=4300,ToolBoard=4100,HandTools=2900,
    AirReel=4900,PartsWash=5500,ShopRag=1100,OilCan=1700,SwarfScreen=3600,
    MediaStores=3900,ToolCase=3800,DrawerTools=3300,ToolChest=3900,ChestTray=2400,
    FanWell=2900,FanHook=1700,
})
-- The fire is behind the fan. The hook before it, the tools on the open crib and the canvas at the
-- door are what stands in its light. The closed plate of the crib is gone from the skin.
casts("L06",{"ToolCrib","FanHook"})
shadows("L06",{"Waxed canvas","Headstock","Tailstock","Cabinet","Desk","Gear tray","Web"},{"Rack"})
own("L08",{ToolChest=3900,ChestTray=2400})
own("L04",{TapRag=1200})
own("L05",{DoorChain=1800})
own("L09",{LooseChain=4300})
Places.lists.L06.ownReserve=0
-- L06: end



-- L07: begin
own("L07",{
    NestHollow=3800,NestShift=6200,HatDee=1500,HatHollis=1500,HatReyes=1500,HatPike=1500,
    ReagentBody=4500,ReagentDoorL=4500,ReagentDoorR=4500,CodeWheel=4500,ReagentLatch=4500,
    DrawerMedical=5000,MedicalTray=3000,WardScreen=7800,WreckedBed=9300,WardLamp=7100,
    WardFilm=3400,Steriliser=6100,WardBasin=7000,WardLinen=5800,FloorMedical=9000,FloorWard=3500,
    WardStretcher=6300,WardOxygen=4400,WardEyewash=3300,WardStrip=600,WardHeader=3000,
    LinenHopper=3500,WardFlex=600,WardGrease=300,WardBlind=1100,WardDrip=900,
})
-- The return shelf. It hangs in two rooms now, not in nine.
for _,id in {"L05","L06"} do
    own(id,{ShiftCoat=2000,ShiftBoots=950,ShiftHat=1500,ShiftBlanket=550,ShiftLinen=400})
end
-- The window throws the blind, and before it the arm of the lamp, the drip, the bed and the hats. The
-- lamp on the floor throws the bed on the ceiling. Washstand and counters stop the light on the tiles.
casts("L07",{"WardBlind","WardDrip","WardDrip/WardDrip Prism","WreckedBed","WardLamp","WardScreen","NestShift","HatDee","HatHollis","HatReyes","HatPike"})
shadows("L07",{"Mast","Hanger","Bottle","Carcass"})
Places.lists.L07.ownReserve=0
-- L07: end



-- L08: begin
own("AlphaA",{
    SignLip=64,
})
own("AlphaB",{
    SignLip=64,
})
own("BetaA",{
    SignLip=64,
})
own("BetaB",{
    SignLip=64,
})
own("DeltaA",{
    SignLip=64,
})
own("DeltaB",{
    SignLip=64,
})
own("GammaA",{
    SignLip=64,
})
own("GammaB",{
    SignLip=64,
})
own("L01",{
    DutyLedger=1400,SignLip=64,FileCard=140,
})
own("L01_L02",{
    SignLip=64,
})
own("L02",{
    SignLip=64,FormEdge=250,Pencil=160,NoticeEdge=390,
})
own("L02_L03",{
    SignLip=64,
})
own("L03",{
    SignLip=64,FormEdge=250,
})
own("L03_L06",{
    SignLip=64,
})
own("L04",{
    SignLip=64,Pencil=160,FileCard=140,
})
own("L04_L08",{
    SignLip=64,
})
own("L05",{
    SignLip=64,
})
own("L05_L02",{
    SignLip=64,
})
own("L05_L06",{
    SignLip=64,
})
own("L05_L09",{
    SignLip=64,
})
own("L06",{
    SignLip=64,
})
own("L06_L07",{
    SignLip=64,
})
own("L07",{
    SignLip=64,FileCard=140,NoticeEdge=390,
})
own("L07_L04",{
    SignLip=64,
})
own("L08",{
    RadioBody=4000,RadioTuner=4000,RadioVolume=4000,RadioNeedle=4000,DialGlass=1200,
    Monitors=6000,Phone=6000,Receiver=6000,SecurityDesk=6000,DeskLamp=3500,Terminal=12248,
    LogCounter=5200,DeskPhone=5500,SecurityClip=3000,LogRoll=2100,WireVault=6000,WiredPartition=5600,
    CounterReturn=2600,SecurityNotice=4400,SignalBench=5800,KeyBoard=5300,Regulator=4500,
    FileBank1=3300,FileBank2=3300,FileBank3=3300,FileBank4=3300,FloorSecurity=9000,
    DutyLedger=1400,SignLip=64,Pencil=160,FileCard=140,HallChair=2500,
})
own("L08_L05",{
    SignLip=64,
})
own("L09",{
    SignLip=64,FormEdge=250,
})
own("L09_L01",{
    SignLip=64,
})
Places.lists.L08.ownReserve=0
-- The lamp hangs over the four screens. What stands between it and the doors: the frame of the counter
-- with its dead lamp, the folded leaf of the grille, the three posts of the partition, the files.
shadows("L08",{"Jamb","Post","Cap","Apron","Clerestory","Transom","Lintel","Log counter","Support","Rail","Light","Stack"})
-- L08: end

-- The cameras: begin
own("L08",{
    CamTubeBig=3000,CamTube=1250,CamMarkS1=900,CamMarkS2=900,CamMarkW=900,
    CamDesk=3000,CamHeadset=850,CamLoom=1700,
})
for _,id in {"L04_L08","L04","L05","L06","L07","L02","L09"} do own(id,{CamEye=520,CamArm=160,CamDrop=160}) end
-- The cameras: end



-- L09: begin
own("L09",{
    BayCarDeck=4500,BayCarWallL=4500,BayCarWallR=4500,BayCarBack=4500,
    BayCarPillarL=4500,BayCarPillarR=4500,BayCarHeader=4500,BayCarSill=4500,
    BayBench=3600,BayRoof=4400,BayLeverBox=4600,BayPull=1400,
    BayKeeper=2200,BayChain=3800,BayShutter=6000,BayRoller=3100,BayRopes=4300,
    BayHoist=6000,BayGate=3000,BayGateHandle=1800,BayHatchChain=4500,BayTally=1600,
    BayDockCurtain=3700,BayLines=2000,BayDesk=3500,BayParcels=4100,FloorBay=9000,
    DockPallet1=1550,DockPallet2=1550,DockPallet3=1550,DockPallet4=1550,
    DockCase1=3100,DockCase2=3100,DockCase3=3100,DockCase4=3100,
    DockTarp2=2450,DockTarp4=2450,
})
-- Shared freight fittings, authored here so the other owners can merge their blocks.
own("L01",{StorePallet1=1550,StorePallet2=1550,StorePallet3=1550})
own("L03",{DrumChock=420})
own("L07",{WardBuffer=420})
-- The lamp hangs inside the car. Its steel stops it everywhere but at the door, and what stands
-- in the door stands black in it: the board, the crates, the desk, the hook.
shadows("L09",{"CarWall","Pillar","Roof","Back","Marker","Load","Desk","Guard","Housing","Post"})
casts("L09",{"BayHatchChain","HoistBlock"})
Places.lists.L09.ownReserve=0
-- L09: end



-- Walks: begin
-- These sites include the fitted hardware, counted directly with the other models.
own("AlphaA",{
    DripPail=2800,FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,
    ShutterBox=4500,ShutterGuide=4500,ShutterLeaf=4500,WalkLip=400,
    WalkMitreL=300,WalkMitreR=300,
})
own("AlphaB",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,ServiceHose=2800,
    ShutterBox=4500,ShutterGuide=4500,ShutterLeaf=4500,WalkMitreL=300,
})
own("BetaA",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,ShutterBox=4500,
    ShutterGuide=4500,ShutterLeaf=4500,WalkLip=400,WalkMitreL=300,
    WalkMitreR=300,WetSign=2800,
})
own("BetaB",{
    Barograph=3330,DropCable=2800,FloorWalkA=3000,FloorWalkB=3000,
    FloorWalkC=3000,ShutterBox=4500,ShutterGuide=4500,ShutterLeaf=4500,
    WalkMitreL=300,WalkMitreR=300,
})
own("DeltaA",{
    DripPail=2800,FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,
    HoseReel=4322,RainWindow=8000,ShutterBox=4500,ShutterGuide=4500,
    ShutterLeaf=4500,Substation=7462,
})
own("DeltaB",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,ServiceHose=2800,
    ShutterBox=4500,ShutterGuide=4500,ShutterLeaf=4500,WalkLip=400,
})
own("GammaA",{
    FallenCart=2800,FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,
    LinenRail=1600,ShutterBox=4500,ShutterGuide=4500,ShutterLeaf=4500,
    WalkLip=400,WalkMitreL=300,WalkMitreR=300,
})
own("GammaB",{
    Barograph=3330,DropCable=2800,FloorWalkA=3000,FloorWalkB=3000,
    FloorWalkC=3000,LinenRail=1600,ShutterBox=4500,ShutterGuide=4500,
    ShutterLeaf=4500,WalkMitreL=300,WalkMitreR=300,WetSign=2800,
})
own("L01",{
    Bulkhead=608,CabinetKit=2118,ServiceFascia=1136,
})
Places.lists.L01.reserve=0
own("L01_L02",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,WalkLip=400,
})
own("L02",{
    Bulkhead=608,CabinetKit=2118,CapstanBase=3670,Chamber=12032,
    CoilDrum=5968,FeedPost=3274,FieldMeter=1204,Handwheel=2916,
    Microscope=3872,Rotavap=8784,
})
Places.lists.L02.reserve=0
own("L02_L03",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,WalkLip=400,
})
own("L03_L06",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,HoseReel=4322,
})
own("L04",{
    Bulkhead=608,CabinetKit=2118,MessChair=1622,PreRinse=7048,
    Radiator=4758,Selector=2862,
})
Places.lists.L04.reserve=0
own("L04_L08",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,WalkMitreL=300,
    WalkMitreR=300,
})
own("L05",{
    BrassVent=2022,Bulkhead=608,FluxCoil=862,PurgeFrame=2944,
    YokeShoe=4564,
})
Places.lists.L05.reserve=0
own("L05_L02",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,HoseReel=4322,
    WalkLip=400,
})
own("L05_L06",{
    Barograph=3330,FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,
})
own("L05_L09",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,WalkLip=400,
})
own("L06",{
    BenchVise=2946,Bulkhead=608,CabinetKit=2118,Exhaust=10388,
    Selector=2862,
})
Places.lists.L06.reserve=0
own("L06_L07",{
    Barograph=3330,FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,
    WalkLip=400,
})
own("L07",{
    Bulkhead=608,CabinetKit=2118,Cot=4072,ExamLamp=6906,
    FilmReader=3180,Radiator=4758,
})
Places.lists.L07.reserve=0
own("L07_L04",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,WalkLip=400,
})
own("L08",{
    Bulkhead=608,ServiceFascia=1136,Terminal=5460,
})
Places.lists.L08.reserve=0
own("L08_L05",{
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,HoseReel=4322,
    WalkMitreL=300,WalkMitreR=300,
})
own("L09",{
    BandSeal=548,BrassVent=2022,Bulkhead=608,Dispatch=5364,
    HandChain=2552,HoistBlock=5912,PalletJack=6798,Sill=2296,
    Terminal=5460,
})
Places.lists.L09.reserve=0
own("L09_L01",{
    ColdRotor=1190,ColdWindow=8000,DewarCaddy=4256,EvaporatorRing=2080,
    FloorWalkA=3000,FloorWalkB=3000,FloorWalkC=3000,HoseReel=4322,
    WalkLip=400,
})
Places.lists.L09_L01.reserve=0
-- The wet band to Medical, and the one thing that hangs in front of each lamp.
for _,id in {"L09_L01","L01_L02","L05_L06","L03_L06","L06_L07","L07_L04","GammaA","GammaB"} do
    own(id,{FloorWalkD=1300,FloorWalkE=1300,FloorWalkF=1300,FloorWalkG=1300,BandMitreL=300,BandMitreR=300})
end
for name,where in {
    TornTray={"L09_L01","L03_L06","L04_L08","AlphaB","GammaB"},
    TornDuct={"L02_L03","L05_L06","BetaA"},
    DropCable={"L01_L02","L08_L05","AlphaA","BetaB","GammaA","DeltaA","DeltaB"},
} do
    for _,id in where do
        own(id,{[name]=900})
        casts(id,{name})
    end
end
-- Bed sheets on the laundry rail, black against the far lamp.
for _,id in {"GammaA","GammaB"} do
    own(id,{WalkLinenA=300,WalkLinenB=300})
    casts(id,{"WalkLinenA","WalkLinenB"})
end
-- The rain light comes in from outside. What stands round the window must stop it.
casts("DeltaA",{"RainWindow"})
shadows("DeltaA",{"Concrete return","Steel frame","Jamb","Mullion","Transom","Hood"})
-- The wash room opens on GammaB and is drawn with it. washpack.py puts it into the packs.
own("GammaB",{
	WashDoorway=1600,WashDoor=900,WashBasin=1500,WashBasinB=1500,WashMirror=1800,WashLocker=900,WashLockerBent=900,
	WashLamp=900,WashPipes=1400,WashTowels=1000,WashFloor=900,WashKey=350,WashRag=250,
	WashWallNorth=700,WashWallSouth=700,WashWallDoor=700,WashWallGlass=600,WashCeil=600,
})
own("L02",{PumpLock=900})
own("L03",{WheelPlate=900})
casts("GammaB",{"WashBasin","WashBasinB","WashLocker","WashLockerBent","WashDoorway","WashDoor","WashTowels"})
shadows("GammaB",{"Bowl","Body","Jamb","Head","Door"})
-- Walks: end



for _,place in Places.lists do
    for name,limit in place.hardware or {} do place.models[name]=limit end
end

-- Repeated commissioned pieces have one template too. Their actual
-- placements stay mandatory when allocating the optional room trim.
local firstUse={}
for _,id in Places.order do
    local place=Places.lists[id]
    if place.kind~="Walk" and place.kind~="Room" then continue end
    for name,cost in place.models do
        if name=="FloorRamp" then continue end
        if firstUse[name] then common[name]=math.max(cost,firstUse[name]) end
        firstUse[name]=cost
    end
end

-- Sheets are a separate visible-copy allowance. Optional architecture
-- and replacement hardware still have to fit the original list.
local Sheets = {
    WallSheetA=350,WallSheetB=350,WallSheetC=350,WallSheetD=350,
    WallTileSheetA=350,WallTileSheetB=350,WallTileSheetC=350,WallTileSheetD=350,
    WallSheetUpper=350,WallSheetUpperB=350,WallTileSheetUpper=350,WallTileSheetUpperB=350,
    WallSheetFoot=350,WallSheetFootB=350,WallSheetPatch=350,WallSheetPatchB=350,
    CeilSheet=200,CeilSheetB=200,CeilSheetLeft=200,CeilSheetRight=200,
    WallSheetLeft=350,WallSheetRight=350,
    FloorSheet=200,FloorSheetB=200,
    CeilSheetRing=200,CeilSheetLoss=200,CeilSheetSoot=200,
    -- Beside a door, under a window, and the walls a shadow falls on.
    WallSheetPost=350,WallTileSheetPost=350,
    WallSheetLow=350,WallSheetLowB=350,WallTileSheetLow=350,WallTileSheetLowB=350,
    WallSheetPale=350,WallTileSheetPale=350,WallSheetUpperPale=350,
}
for _,base in {"WallSheet","WallTileSheet","WallSheetUpper","WallTileSheetUpper"} do
    for _,variant in {"A","B","C","D"} do Sheets[base.."Loss"..variant]=350 end
end
Places.Sheets=Sheets
for name,limit in Sheets do common[name]=limit end
for _,place in Places.lists do
    if place.kind=="Room" or place.kind=="Walk" then
        place.sheetAllowance=25000
        for name,limit in Sheets do place.models[name]=limit end
    end
end

function Places.enabled(shared,id)
    return Places.lists[id].enabled and (type(shared.GetAttribute)~="function" or shared:GetAttribute("Plain_"..id)~=true)
end

-- A saved library already occupies the destination. Otherwise there is one
-- producer, a server that may build (Makes). Where it may not, all is plain.
function Places.source(shared,id,studio)
    local folder=shared:FindFirstChild(Places.lists[id].folder)
    if folder then return "Saved",folder end
    return if studio then "Build" else "Plain"
end

function Places.queue(first,only)
    local wanted={}
    if first then
        assert(Places.lists[first],"Unknown model place "..first)
        table.insert(wanted,first)
    end
    if only then
        assert(first,"OnlyPlace requires FirstPlace")
        return wanted
    end
    -- A server can run out of room for what it makes, and then all that is still to come stays
    -- plain. The lift of The Climb is more than a quarter of it and the end of the night, so it
    -- goes in as soon as the bay and the rooms of the first two acts are there. The walks have
    -- next to nothing of their own.
    for _,id in {"Hand","Kit","L09","L01","L03","L03_L06","Lift","L06","L08","L02","L07","L04","L05"} do
        if first~=id then table.insert(wanted,id) end
    end
    for _,id in Places.order do
        if Places.lists[id].kind=="Walk" and id~="L03_L06" and id~=first then table.insert(wanted,id) end
    end
    return wanted
end

return Places
