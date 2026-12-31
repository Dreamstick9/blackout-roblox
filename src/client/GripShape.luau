--!strict
-- Original waxed hide pattern. The wrist points along local +Z. The
-- handle is the local X axis. Each cross section is a closed ellipse.
local Shape={}
local V,RGB=Vector3.new,Color3.fromRGB
local leather=RGB(154,105,64)
local hide=RGB(125,82,51)
local seam=RGB(74,52,39)
local suede=RGB(178,130,81)
local palm=RGB(70,58,48)
local web=RGB(47,62,63)
local cuff=RGB(36,44,44)
-- The crew's own suit, a night into it: cotton drill as heavy as sailcloth, that was some
-- colour once. Wet through it is next to black.
local canvas=RGB(38,35,32)
Shape.Canvas=canvas
local soot,worn,frayed=RGB(15,13,12),RGB(70,62,52),RGB(86,76,62)
local lining,webbing,yarn=RGB(12,11,10),RGB(30,29,27),RGB(78,65,46)
-- One shoulder of it is still orange. Nobody sees their own.
local shoulder=RGB(104,45,19)
local nickel=RGB(92,87,77)
local thread=RGB(209,172,114)
local tau=math.pi*2
type Section={number}
type Painter=(Vector3,{Section},Color3,number,number?) -> ()

type Weaver=({number},number,(number)->(number,number),(number,number)->number,(number,number,number)->Color3) -> ()
-- Rings of the same number of places each, in order, closed at both ends.
type Sheeter=({{Vector3}},Color3|((number,number)->Color3),boolean?) -> ()

-- One arm, in studs, elbow to wrist and shoulder to elbow. It is this long whatever
-- it is doing. What cannot be reached with it is for the eye to lean into.
local FORE,UPPER=1.15,1.3
local SPAN=(FORE+UPPER)*.992
local FOLD=.66
-- The furthest a wrist goes from where the shoulder hangs. The last of it is the
-- shoulder going too: nobody reaches with an arm alone, or with it dead straight.
local MOST,LEAD=2.66,.42
Shape.Fore,Shape.Upper,Shape.Most=FORE,UPPER,MOST
-- How far along an arm one tile of the cloth goes, which is half way round it, and the one
-- place on it that has no weave. GripCloth paints it to these.
Shape.Tile,Shape.Bare=.48,{.61,.43}

function Shape.wrist(side:number):Vector3
	return V(.024*side,.055,.349)
end

-- The joint your arm hangs from, as your own eye has it: out to the side, a neck
-- below and a little behind. It goes about half as far as the head does when you
-- look at the floor, and less when you look up.
function Shape.shoulder(side:number,rise:number):Vector3
	local pitch=math.asin(math.clamp(rise,-1,1))
	local lag=-pitch*(if pitch<0 then .55 else .25)
	local y,z=-.72,.22
	local c,s=math.cos(lag),math.sin(lag)
	return V(.58*side,y*c-z*s,y*s+z*c)
end

-- How much of the way out along its own line of sight a hand can go. at is the
-- palm and off the way from there to the wrist, both as the eye has them.
function Shape.within(at:Vector3,off:Vector3,shoulder:Vector3):number
	local q=off-shoulder
	local far=MOST
	if (at+q).Magnitude<=far then return 1 end
	local a,b,c=at:Dot(at),2*at:Dot(q),q:Dot(q)-far*far
	local d=b*b-4*a*c
	if a<1e-6 or d<0 then return 1 end
	return math.clamp((math.sqrt(d)-b)/(2*a),.2,1)
end

-- Two bones that do not stretch. Returns the shoulder, which may have had to come
-- along, the elbow, and which way it points: down and out, or straight out to the
-- side when raise is 1.
function Shape.bend(shoulder:Vector3,wrist:Vector3,side:number,raise:number?):(Vector3,Vector3,Vector3)
	local to=wrist-shoulder
	local far=to.Magnitude
	local way=if far>1e-4 then to/far else V(0,0,-1)
	local lead=math.clamp((far-1.6)/(MOST-1.6),0,1)
	local reach=math.clamp(far-LEAD*lead*lead*(3-2*lead),FOLD,SPAN)
	shoulder=wrist-way*reach
	local up=raise or 0
	local out=V(side*(.50+.62*up),-.86+.74*up,.10)
	out-=way*way:Dot(out)
	out=if out.Magnitude>1e-3 then out.Unit else V(side,0,0)
	local along=(UPPER*UPPER-FORE*FORE+reach*reach)/(2*reach)
	local wide=math.sqrt(math.max(0,UPPER*UPPER-along*along))
	return shoulder,shoulder+way*along+out*wide,out
end

-- Where the cloth has gone over itself. Along the arm, round it, how far round it
-- goes, how much it slants, how wide and how high. The crook is a quarter of the
-- way round.
local gathers={
	{.222,1.0,1.5,.012,.0100,.0105},{.246,3.9,1.4,-.016,.0095,.0090},{.262,1.7,1.1,.020,.0105,.0115},{.290,5.2,1.2,.014,.0110,.0095},
	{.300,.4,1.0,-.022,.0110,.0110},{.334,2.4,1.3,-.018,.0120,.0120},{.352,4.6,1.0,.026,.0125,.0085},{.386,1.2,1.0,.030,.0135,.0105},
	{.424,3.2,.9,-.034,.0140,.0075},{.468,.7,.8,.044,.0150,.0070},
	-- And in the crook, one over the other.
	{.800,2.1,.8,.060,.0170,.0080},{.862,1.1,.9,-.056,.0170,.0120},{.918,1.9,1.0,.044,.0165,.0170},{.968,1.25,1.1,-.034,.0155,.0205},
	{1.014,1.75,1.2,.026,.0150,.0225},{1.058,1.35,1.1,-.022,.0145,.0190},
}
-- The long ones, drawn tight from the point of the elbow round to the wrist. Where round
-- the arm each is halfway, how it winds, how wide it is round, how high, and from and to.
local drawn={
	{.35,-1.9,.17,.0095,.34,1.02},{1.55,-1.5,.15,.0080,.40,.86},{2.75,1.7,.18,.0100,.30,1.00},{3.75,1.1,.20,.0075,.42,1.04},{5.55,-1.3,.17,.0085,.36,.98},
}
local above={
	{.075,1.35,1.3,.020,.0150,.0170},{.118,1.85,1.3,-.034,.0165,.0215},{.168,1.15,1.2,.048,.0190,.0190},{.232,2.0,1.1,-.070,.0220,.0160},
	{.310,.9,1.0,.110,.0260,.0125},{.420,2.5,.9,-.130,.0300,.0100},{.560,.7,.8,.170,.0340,.0090},{.860,4.0,1.0,.130,.0400,.0080},
}
local pulled={{.9,1.3,.20,.0120,.10,.86},{2.2,-1.0,.20,.0110,.16,1.05},{4.3,.8,.24,.0080,.12,.96}}
local function drape(folds:{{number}},long:{{number}},a:number,z:number):number
	local h=0
	for _,f in folds do
		local round=(a-f[2]+math.pi)%tau-math.pi
		local off=(z-f[1]-f[4]*math.sin(round))/f[5]
		if math.abs(off)>2.8 then continue end
		local far=round/f[3]
		-- It leans over to one side, and on that side it goes under itself.
		local crest=if off>0 then math.exp(-off*off*2.6) else math.exp(-off*off*.8)
		h+=f[6]*math.exp(-far*far)*(crest-.62*math.exp(-(off-1.15)*(off-1.15)*3.4))
	end
	for _,f in long do
		local at=(z-f[5])/(f[6]-f[5])
		if at<=0 or at>=1 then continue end
		local round=(a-f[1]-f[2]*(z-(f[5]+f[6])*.5)+math.pi)%tau-math.pi
		local off=round/f[3]
		if math.abs(off)>3 then continue end
		local crest=if off>0 then math.exp(-off*off*2.2) else math.exp(-off*off*.7)
		h+=f[4]*math.sin(math.pi*at)*(crest-.5*math.exp(-(off-1.2)*(off-1.2)*3))
	end
	return h
end
-- What has happened to a place on it. lift is out of the cloth's own surface, and dirt
-- is where nothing has rubbed it off.
local function soiled(a:number,z:number,lift:number,dirt:number):Color3
	local grime=.5+.24*math.sin(2*a+z*7.1+1.3*math.sin(z*5.3))+.18*math.sin(5*a-z*11.7+.8)+.13*math.sin(9*a+z*23.1)
	local deep=math.clamp(-lift/.0085,0,1)
	local rubbed=math.clamp((lift-.0075)/.012,0,1)*math.clamp(1.25-grime,0,1)
	local dye=canvas:Lerp(soot,math.clamp(.30*grime+dirt+.78*deep,0,.92))
	return dye:Lerp(worn,.46*rubbed)
end
local function rows(...:{number}):{number}
	local out={}
	for _,run in {...} do
		for i=0,run[3]-1 do table.insert(out,run[1]+(run[2]-run[1])*i/run[3]) end
	end
	return out
end
-- A line of thread: over and under, every stitch a little ridge of its own.
local function stitched(sheet:Sheeter,n:number,at:(number)->(Vector3,Vector3,Vector3),long:number)
	for i=0,n-1 do
		local p,along,out=at(i)
		local side=along:Cross(out)*.0021
		sheet({{p-along*long*.5-out*.001},{p-along*long*.30+side-out*.001,p-along*long*.30+out*.0032,p-along*long*.30-side-out*.001},
			{p+along*long*.30+side-out*.001,p+along*long*.30+out*.0032,p+along*long*.30-side-out*.001},{p+along*long*.5-out*.001}},yarn)
	end
end

-- Along Z from the wrist. A glove goes in at the cuff, and the cuff is turned over
-- twice, stitched down, and done up with a strap.
local HEM,OVER=.200,.006
local function girth(z:number):(number,number)
	local t=math.clamp((z-.2)/.95,0,1)
	local r=.1345+.0215*t+.0065*math.sin(math.pi*t)
	return r*1.03,r*.97
end
local function sleeve(tube:Painter,weave:Weaver,sheet:Sheeter)
	tube(Vector3.xAxis,{
		{0,0,-.084,.099,.082},{0,0,-.06,.124,.102},{0,0,.018,.124,.109},
		{0,0,.055,.120,.107},{0,0,.10,.114,.103},{0,0,.17,.110,.100},
	},cuff,24,1)
	tube(Vector3.xAxis,{
		{0,0,.025,.128,.113},{0,0,.034,.1315,.1165},{0,0,.088,.1305,.1155},{0,0,.098,.124,.111},
	},web,24,1)
	tube(Vector3.yAxis,{{-.052,.1085,.060,.013,.008},{-.041,.119,.060,.014,.009},
		{.04,.119,.060,.014,.009},{.05,.1085,.060,.013,.008}},nickel,8)
	-- The mouth of it, black inside, then over the lip and back along the outside.
	local lip={{.158,.1165,.107},{.130,.1235,.114},{.1205,.1285,.119},{.1165,.1345,.1255},{.1180,.1400,.1310},{.1245,.1435,.1345},{.142,.1452,.1362},{.186,.1452,.1360},{.1965,.1438,.1346},{.2035,.1395,.1300},{.212,.1300,.1200}}
	local ring={}
	for i,row in lip do
		ring[i]={}
		for j=1,40 do
			local a=tau*(j-1)/40
			-- Nothing that has been soaked and dried and soaked keeps a straight edge.
			local wave=.0022*math.sin(3*a+.6)+.0014*math.sin(7*a+2.1)
			local puff=1+(if i>3 then .010*math.sin(11*a+i*.4)+.006*math.sin(17*a) else 0)
			ring[i][j]=V(row[2]*puff*math.cos(a),row[3]*puff*math.sin(a),row[1]+wave*(if i<8 then 1 else .3))
		end
	end
	sheet(ring,function(i,j)
		if i<=2 then return lining end
		local a=tau*(j-1)/40
		local rub=.5+.5*math.sin(5*a+1.1)*math.sin(2*a-.4)
		if i<=4 then return canvas:Lerp(frayed,.30+.55*rub) end
		if i>=9 then return soot end
		return canvas:Lerp(soot,.42-.16*rub):Lerp(worn,if i==5 then .34*rub else 0)
	end)
	for _,z in {.1290,.1890} do
		stitched(sheet,62,function(i)
			local a=tau*(i+.5)/62
			local n=V(math.cos(a),math.sin(a),0)
			return V(.1457*math.cos(a),.1366*math.sin(a),z+.0010*math.sin(a*9)),V(-math.sin(a),math.cos(a),0),n
		end,.0098)
	end
	-- The strap: from under a loop, round the back of the wrist, through a buckle, and the
	-- end of it sticking up.
	local band={}
	for i=0,30 do
		local a=-1.25+3.55*i/30
		local loose=if i>24 then (i-24)/6 else 0
		local out=.0022+.0055*math.sin(i*1.7)*.12+.013*loose*loose
		local narrow=.0165*(if i==30 then .72 else 1)
		local z=.1585+.0045*math.sin(a*1.3)+.006*loose
		local function on(up,side) return V((.1455+up)*math.cos(a),(.1364+up)*math.sin(a),z+side) end
		band[i+1]={on(out-.0045,-narrow),on(out+.0030,-narrow),on(out+.0044,-narrow*.55),on(out+.0044,narrow*.55),on(out+.0030,narrow),on(out-.0045,narrow)}
	end
	sheet(band,function(i,j)
		if j==2 or j==5 then return webbing:Lerp(frayed,.30+.25*math.sin(i*2.3)) end
		return webbing:Lerp(soot,.35+.3*math.sin(i*.9+j))
	end)
	-- A bar at a time, bent and gone dull.
	local at=.92
	local c,q=math.cos(at),math.sin(at)
	local mid,out,round=V(.1455*c,.1364*q,.1590),V(c,q,0),V(-q,c,0)
	local across=Vector3.zAxis
	for _,bar in {{-.021,0,.0245,true},{.021,0,.0245,true},{.001,0,.0245,true},{0,-.0225,.0225,false},{0,.0225,.0225,false}} do
		local along=if bar[4] then across else round
		local flat=if bar[4] then round else across
		local p=mid+out*(if bar[1]==.001 then .0125 else .0085)+round*bar[1]+across*bar[2]
		local list={}
		for k,e in {{-1,.6},{-.9,1},{.9,1},{1,.6}} do
			list[k]={}
			for j=0,5 do
				local w=tau*j/6
				list[k][j+1]=p+along*bar[3]*e[1]+flat*math.cos(w)*.0040*e[2]+out*math.sin(w)*.0030*e[2]
			end
		end
		sheet(list,nickel,true)
	end
	weave(rows({HEM,.440,36},{.440,.800,24},{.800,FORE-.09,30},{FORE-.09,FORE+.155,17}),40,function(z)
		local wide,tall=girth(z)
		-- It closes over the elbow in a ball, and the other bone does the same.
		local over=math.max(0,z-FORE+.02)/.175
		local shut=math.sqrt(math.max(.004,1-over*over))
		return wide*shut,tall*shut
	end,function(a,z)
		-- Flat where it goes in under the hem.
		local lift=(drape(gathers,drawn,a,z)+.0028*math.sin(3*a+z*6.4+.8*math.sin(z*5)))*math.clamp((z-HEM)/.022,0,1)
		-- A second layer on the point of the elbow.
		if z>.80 and math.sin(a)<-.42 then lift+=OVER end
		return lift
	end,function(a,z,lift)
		local dirt=.20*math.clamp((.40-z)/.2,0,1)
		if z<HEM+.012 then dirt+=.5 end
		if z>.80 and math.sin(a)<-.42 then
			lift-=OVER
			dirt+=.10
			if z<.815 then return canvas:Lerp(worn,.55) end
		end
		return soiled(a,z,lift,dirt)
	end)
	-- The seam it was all sewn up by runs down the outside, folded over and sewn twice.
	for _,off in {-.055,.055} do
		stitched(sheet,40,function(i)
			local z=.232+.0140*i
			local a=2.62+.10*math.sin(z*4)+off
			local wide,tall=girth(z)
			local lift=drape(gathers,drawn,a,z)+.0028*math.sin(3*a+z*6.4+.8*math.sin(z*5))
			return V((wide+lift)*math.cos(a),(tall+lift)*math.sin(a),z),Vector3.zAxis,V(math.cos(a),math.sin(a),0)
		end,.0100)
	end
end
-- Shoulder end at +Z. Mostly for the times you look down at yourself.
local function upper(weave:Weaver)
	weave(rows({-.155,.02,14},{.02,.36,30},{.36,UPPER+.05,24}),36,function(z)
		-- Slimmer than the other half where they meet, so that it goes in under it.
		local t,near=math.clamp(z/UPPER,0,1),math.clamp((z-.02)/.24,0,1)
		local r=.146+.016*near*near*(3-2*near)+.024*t
		local over=math.max(0,.02-z)/.175
		r*=math.sqrt(math.max(.004,1-over*over))
		return r,r*1.03
	end,function(a,z)
		return (drape(above,pulled,a,z)+.003*math.sin(2*a+z*5.1+.9*math.sin(z*4)))*math.clamp((z+.02)/.10,0,1)
	end,function(a,z,lift)
		local dye=soiled(a,z+.7,lift,.22)
		return dye:Lerp(shoulder,math.clamp((z-1.02)/.03,0,1)*(.72+.2*math.sin(3*a+z*9)))
	end)
end

local function fingers(tube:Painter,side:number,spread:boolean)
	local xAxis=Vector3.xAxis
	for j=1,4 do
		local little=j==4
		local knuckle=if little then .132 elseif j==3 then .142 else .15
		local x=side*(j-2.5)*.089
		local w=if little then .041 elseif j==2 then .048 else .046
		local f=if little then .78 elseif j==1 then .91 else 1
		local dx=x*(if spread then .39 else -.07)
		local points={
			{x,.126,.115,w*.84,w},
			{x,knuckle,.081,w*1.06,w*1.08},
			{x,knuckle+.005,.046,w*1.1,w*1.18},
			{x,knuckle,.018,w*1.05,w*1.08},
		}
		if spread then
			table.move({
				{x+dx*.23,.136,-.067*f,w,w*.98},
				{x+dx*.49,.131,-.116*f,w*1.03,w},
				{x+dx*.56,.128,-.132*f,w*.90,w*.87},
				{x+dx*.77,.115,-.213*f,w*.89,w*.86},
				{x+dx,.093,-.265*f,w*.83,w*.79},
				{x+dx,.088,-.279*f,w*.67,w*.68},
				{x+dx,.081,-.29*f,w*.36,w*.41},
			},1,7,5,points)
		else
			table.move({
				{x,.137,-.056,w,w*.94},
				{x,.102,-.112,w*1.04,w},
				{x,.061,-.135,w*.97,w*.94},
				{x,.038,-.139,w*.92,w*.89},
				{x+dx,.003,-.144,w*.99,w*.95},
				{x+dx,-.047,-.135,w*.94,w*.95},
				{x+dx,-.079,-.115,w*.83,w*.84},
				{x+dx,-.107,-.084,w*.86,w*.88},
				{x+dx,-.127,-.027-(1-f)*.186,w*.83,w*.84},
				{x+dx,-.129,.014-(1-f)*.206,w*.33,w*.39},
			},1,10,5,points)
		end
		tube(xAxis,points,if j==4 then hide else leather,12,1)
		tube(Vector3.zAxis,{{x-w*.91,knuckle+.017,.051,.009,.007},
			{x,knuckle+w*1.27,.051,.011,.006},{x+w*.91,knuckle+.017,.051,.009,.007}},suede,7)
	end
	if spread then
		tube(Vector3.yAxis,{
			{-.045*side,.07,.249,.061,.063},{-.114*side,.065,.194,.069,.068},
			{-.173*side,.04,.149,.071,.065},{-.221*side,.01,.087,.061,.056},
			{-.258*side,-.016,.054,.053,.052},{-.289*side,-.048,.014,.049,.05},
			{-.302*side,-.061,-.012,.019,.024},
		},hide,14,1)
	else
		tube(Vector3.yAxis,{
			{-.041*side,.062,.241,.051,.069},{-.113*side,.063,.204,.069,.066},
			{-.156*side,.036,.167,.068,.068},{-.187*side,-.005,.152,.06,.057},
			{-.199*side,-.054,.127,.056,.058},{-.192*side,-.089,.102,.057,.057},
			{-.167*side,-.115,.068,.051,.053},{-.15*side,-.124,.043,.049,.045},
			{-.135*side,-.131,.022,.029,.023},
		},suede,14,1)
	end
end

-- A finger from its knuckle: how far each joint has bent by, in degrees off straight.
local bones={.145,.095,.08}
local function digit(tube:Painter,x:number,knuckle:number,w:number,f:number,bend:{number},splay:number,color:Color3)
	local points={{x,.126,.115,w*.84,w},{x,knuckle,.081,w*1.06,w*1.08},{x,knuckle+.005,.046,w*1.1,w*1.18},{x,knuckle,.018,w*1.05,w*1.08}}
	local px,py,pz=x,knuckle,.018
	local thick={{1.0,1.04},{.92,.95},{.87,.80}}
	for i=1,3 do
		local a=math.rad(bend[i])
		local long=bones[i]*f
		local dx,dy,dz=splay*long,-math.sin(a)*long,-math.cos(a)*long
		local function at(t:number,k:number)
			table.insert(points,{px+dx*t,py+dy*t,pz+dz*t,w*k,w*k*.96})
		end
		at(.55,thick[i][1])
		if i<3 then at(1,thick[i][2]) else at(.88,.62) at(1,.36) end
		px,py,pz=px+dx,py+dy,pz+dz
	end
	tube(Vector3.xAxis,points,color,12,1)
	tube(Vector3.zAxis,{{x-w*.91,knuckle+.017,.051,.009,.007},
		{x,knuckle+w*1.27,.051,.011,.006},{x+w*.91,knuckle+.017,.051,.009,.007}},suede,7)
end
-- Finger ends round a knob, thumb under it. And one finger, for a small wheel.
local poses={
	Pinch={{16,46,66},{22,54,76},{40,92,126},{48,104,140}},
	Point={{8,22,36},{66,150,196},{70,156,204},{72,160,208}},
}
local function posed(tube:Painter,side:number,kind:string)
	for j,bend in poses[kind] do
		local x=side*(j-2.5)*.089
		local w=if j==4 then .041 elseif j==2 then .048 else .046
		digit(tube,x,if j==4 then .132 elseif j==3 then .142 else .15,w,if j==4 then .80 elseif j==1 then .94 else 1,bend,
			if kind=="Pinch" then side*(if j==1 then .06 elseif j==2 then -.10 else -.14) else 0,if j==4 then hide else leather)
	end
	if kind=="Pinch" then
		tube(Vector3.yAxis,{
			{-.041*side,.062,.241,.051,.069},{-.113*side,.058,.200,.069,.066},
			{-.158*side,.018,.156,.068,.067},{-.178*side,-.038,.116,.060,.058},
			{-.176*side,-.098,.082,.056,.057},{-.164*side,-.142,.052,.055,.056},
			{-.146*side,-.190,.014,.050,.052},{-.136*side,-.214,-.008,.044,.043},
			{-.128*side,-.230,-.024,.024,.022},
		},suede,14,1)
	else
		tube(Vector3.yAxis,{
			{-.041*side,.062,.241,.051,.069},{-.113*side,.063,.204,.069,.066},
			{-.150*side,.034,.158,.066,.066},{-.160*side,-.010,.108,.058,.056},
			{-.146*side,-.044,.050,.055,.056},{-.118*side,-.066,.000,.054,.055},
			{-.082*side,-.080,-.040,.048,.050},{-.056*side,-.086,-.062,.024,.026},
		},suede,14,1)
	end
end
-- What those two are holding, as the hand has it: the middle of the knob or the
-- place under the finger, -Z into it, and the wrist hanging down the -Y side.
local function hold(side:number,p:Vector3,down:number):CFrame
	local into=V(0,-math.sin(down),-math.cos(down))
	return CFrame.fromMatrix(V(p.X*side,p.Y,p.Z),Vector3.xAxis,V(0,math.cos(down),-math.sin(down)),-into)
end
function Shape.hold(side:number,kind:string):CFrame
	return if kind=="Pinch" then hold(side,V(-.112,-.135,-.118),math.rad(42)) else hold(side,V(-.133,.020,-.292),math.rad(34))
end

local function hand(tube:Painter,side:number,kind:string)
	local axis=Vector3.xAxis
	tube(axis,{
		{0,.144,.008,.138,.039},{0,.145,.048,.165,.054},{0,.131,.095,.178,.068},
		{0,.119,.141,.176,.074},{0,.103,.19,.165,.087},
		{.005*side,.084,.236,.148,.092},{.016*side,.067,.292,.132,.09},
		{.023*side,.057,.338,.118,.086},{.025*side,.053,.387,.103,.076},
	},leather,24,1)
	-- Heel pad, reinforced back and stitched welts over the flexing knuckles.
	tube(axis,{{0,.044,.119,.105,.028},{0,.03,.19,.139,.053},{.017*side,.023,.26,.12,.046},
		{.022*side,.026,.32,.1,.035}},palm,16)
	tube(axis,{{0,.17,.047,.111,.022},{0,.16,.078,.143,.05},{0,.157,.138,.138,.053},
		{0,.154,.193,.128,.043},{.006*side,.142,.232,.111,.039},
		{.014*side,.132,.256,.074,.025}},hide,22,1)
	for _,s in {-1,1} do
		tube(axis,{{.109*s,.186,.065,.007,.007},{.123*s,.183,.105,.008,.008},
			{.117*s,.175,.152,.007,.007},{.099*s,.175,.198,.007,.007},
			{.076*s,.162,.231,.007,.007}},suede,7)
		for i=1,3 do
			local z=.096+i*.03
			local x=(.126-i*.012)*s
			tube(axis,{{x,.184-i*.002,z,.0035,.0035},{x-s*.005,.183-i*.002,z+.014,.0035,.0035}},thread,6)
		end
	end
	tube(axis,{{0,.149,.1,.057,.02},{0,.167,.107,.094,.049},
		{0,.154,.129,.092,.063},{0,.157,.14,.062,.025}},seam,16)
	if poses[kind] then posed(tube,side,kind) else fingers(tube,side,kind=="Reach") end
end

local function at(p:Section):Vector3 return V(p[1],p[2],p[3]) end

-- Sweep each piece with a transported frame. Keeping the last tangent's
-- normal avoids a sudden half turn as the fingertip curls under the grip.
function Shape.loft(edit:EditableMesh,side:number,kind:string,pause:(()->())?):Vector3
	local colors:{[number]:number}={}
	local faces=0
	-- Two of the same colour are not the same key.
	local clothed=kind=="Sleeve" or kind=="Upper"
	-- Where steel is, on the one place of the weave that has none. A corner here and a corner
	-- there of it: a face with no size on the map has no grain, and is black under a lamp.
	local spots:{[number]:number}={}
	local function dyed(p:Vector3,color:Color3):{any}
		local key=math.round(color.R*255)*65536+math.round(color.G*255)*256+math.round(color.B*255)
		local id=colors[key]
		if not id then id=edit:AddColor(color,1) colors[key]=id end
		local v=edit:AddVertex(p)
		if clothed then spots[v]=edit:AddUV(Vector2.new(Shape.Bare[1]+(p.X+.37*p.Y)*.05,Shape.Bare[2]+(p.Z-.14+.53*p.Y)*.05)) end
		return {v,id}
	end
	local function vertex(p:Vector3,color:Color3,grade:number):{any}
		local shade=math.clamp(math.round(grade*20)/20,.5,1.15)
		return dyed(p,Color3.new(color.R*shade,color.G*shade,color.B*shade))
	end
	-- Where on the weave. The tile goes twice round a forearm and three times round what is
	-- above it, which is wider and nearer to the eye, and each time along it starts
	-- somewhere else, so that nothing in it comes round again in front of anybody. v[4]
	-- and v[5] are that. The last place in a ring is the first of it, gone round once.
	local times=if kind=="Upper" then 3 else 2
	local tile=Shape.Tile*2/times
	local function woven(v:{any},turns:number,z:number):{any}
		v[4]=turns*times+.37*z/tile
		v[5]=z/tile
		return v
	end
	local function again(v:{any}):{any}
		return if v[4] then {v[1],v[2],v[3],v[4]+times,v[5]} else v
	end
	local function face(a:{any},b:{any},c:{any},plain:boolean?)
		local f=edit:AddTriangle(a[1],b[1],c[1])
		edit:SetFaceColors(f,{a[2],b[2],c[2]})
		if a[3] then edit:SetFaceNormals(f,{a[3],b[3],c[3]}) end
		if clothed then
			if plain or not a[4] then
				edit:SetFaceUVs(f,{spots[a[1]],spots[b[1]],spots[c[1]]})
			else
				local uv={}
				for i,v in {a,b,c} do
					v[6]=v[6] or edit:AddUV(Vector2.new(v[4],v[5]))
					uv[i]=v[6]
				end
				edit:SetFaceUVs(f,uv)
			end
		end
		faces+=1
		if pause and faces%512==0 then pause() end
	end
	local function tube(guide:Vector3,points:{Section},tint:Color3,n:number,fold:number?)
		local across=guide
		local last
		-- Only what goes round the arm is made of anything.
		local wound=clothed and tint~=nickel
		for i,p in points do
			local center=at(p)
			local dir=(at(points[math.min(#points,i+1)])-at(points[math.max(1,i-1)])).Unit
			across-=dir*dir:Dot(across)
			if across.Magnitude<.001 then
				across=dir:Cross(if math.abs(dir.Y)>.96 then Vector3.xAxis else Vector3.yAxis)
			end
			across=across.Unit
			local normal=dir:Cross(across)
			local row={}
			for j=1,n do
				local a=tau*(j-1)/n
				local grain=math.sin(a*5+i*.67)*.6+math.sin(a*7-i*.45)*.4
				local foldScale=if fold==2 then .061 elseif fold==1 then .021 else 0
				local f=1+foldScale*grain
				local position=center+across*(p[4]*math.cos(a)*f)+normal*(p[5]*math.sin(a)*f)
				row[j]=vertex(position,tint,.94+grain*.09+math.sin(i*1.17)*.036)
				if wound then woven(row[j],(j-1)/n,p[3]) end
			end
			if wound then row[n+1]=again(row[1]) end
			if last then
				for j=1,n do
					local k=if wound then j+1 else j%n+1
					face(last[j],last[k],row[j])
					face(row[j],last[k],row[k])
				end
			end
			if i==1 or i==#points then
				local cap=vertex(center,tint,.8)
				if wound then woven(cap,.5,p[3]) end
				for j=1,n do
					local k=j%n+1
					if i==1 then face(cap,row[k],row[j]) else face(cap,row[j],row[k]) end
				end
			end
			last=row
		end
	end
	-- A strap, a stitch, a bar: rings of places in order, and whichever way round they were
	-- given, the outside is out.
	local function sheet(rings:{{Vector3}},tint:Color3|((number,number)->Color3),plain:boolean?)
		local volume=0
		local function each(emit:(number,number,number,number,number,number)->())
			for i=2,#rings do
				local a,b=#rings[i-1],#rings[i]
				for j=1,math.max(a,b) do
					if a==1 then emit(i-1,1,i,j%b+1,i,j)
					elseif b==1 then emit(i-1,j,i-1,j%a+1,i,1)
					else
						emit(i-1,j,i-1,j%a+1,i,j)
						emit(i,j,i-1,j%a+1,i,j%b+1)
					end
				end
			end
			for _,i in {1,#rings} do
				for j=2,#rings[i]-1 do
					if i==1 then emit(1,1,1,j+1,1,j) else emit(i,1,i,j,i,j+1) end
				end
			end
		end
		local origin=rings[1][1]
		each(function(a,b,c,d,e,f) volume+=(rings[a][b]-origin):Dot((rings[c][d]-origin):Cross(rings[e][f]-origin)) end)
		local made={}
		for i,ring in rings do
			made[i]={}
			for j,p in ring do
				local v=dyed(p,if type(tint)=="function" then tint(i,j) else tint)
				if clothed and not plain then
					local turns=math.atan2(p.Y,p.X)/tau
					woven(v,turns,p.Z)
				end
				made[i][j]=v
			end
		end
		-- One whose corners are on either side of where the count begins again.
		local function near(v,w)
			return if v[4] and w[4] and w[4]-v[4]>times*.5 then again(v) else v
		end
		each(function(a,b,c,d,e,f)
			local x,y,z=made[a][b],made[c][d],made[e][f]
			x,y,z=near(near(x,y),z),near(near(y,x),z),near(near(z,x),y)
			if volume>0 then face(x,y,z,plain) else face(x,z,y,plain) end
		end)
	end
	-- Along Z from one end to the other, with a surface that is not a tube.
	local function weave(steps:{number},n:number,size:(number)->(number,number),relief:(number,number)->number,dye:(number,number,number)->Color3)
		-- Both closed ends turn around the same elbow. Shade their overlap
		-- from that pivot, fading back to the folds down each arm.
		local elbow=if kind=="Sleeve" then FORE else 0
		local function clothVertex(p:Vector3,color:Color3):{any}
			local offset=p-V(0,0,elbow)
			local fade=math.clamp((math.abs(offset.Z)-.09)/.14,0,1)
			-- Sixty shades of it are as good as five thousand.
			local c=canvas:Lerp(color,fade)
			if fade>0 then c=RGB(math.round(c.R*85)*3,math.round(c.G*85)*3,math.round(c.B*85)*3) end
			local v=dyed(p,c)
			if fade<1 then
				local radial=V(offset.X,offset.Y,0)
				v[3]=edit:AddNormal(offset:Lerp(radial,fade).Unit)
			else
				v[3]=edit:AddNormal()
			end
			return v
		end
		local last
		for i,z in steps do
			local wide,tall=size(z)
			local row={}
			for j=1,n do
				local a=tau*(j-1)/n
				-- Nothing sticks out of a closed end.
				local lift=relief(a,z)*math.clamp(wide/.12-.4,0,1)
				row[j]=woven(clothVertex(V((wide+lift)*math.cos(a),(tall+lift)*math.sin(a),z),dye(a,z,lift)),(j-1)/n,z)
			end
			row[n+1]=again(row[1])
			if last then
				for j=1,n do
					face(last[j],last[j+1],row[j])
					face(row[j],last[j+1],row[j+1])
				end
			end
			if i==1 or i==#steps then
				local cap=woven(clothVertex(V(0,0,z),soot),.5,z)
				for j=1,n do
					if i==1 then face(cap,row[j+1],row[j]) else face(cap,row[j],row[j+1]) end
				end
			end
			last=row
		end
	end
	if kind=="Sleeve" then sleeve(tube,weave,sheet) elseif kind=="Upper" then upper(weave) else hand(tube,side,kind) end
	edit:RemoveUnused()
	local origin=edit:GetCenter()
	for i,id in edit:GetVertices() do
		edit:SetPosition(id,edit:GetPosition(id)-origin)
		if pause and i%512==0 then pause() end
	end
	return origin
end
return Shape
