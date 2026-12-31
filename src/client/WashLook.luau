--!nonstrict
--!native
--!optimize 2
-- How the wash room looks: its lamp, its glass and the three paintings on the glass. Numbers and
-- paint only. MirrorView and SteelShade read it. Nothing in here makes an instance or keeps state.
-- x runs from the left edge of a pane to the right as one stands before it, y from its top down,
-- both in studs. A painting covers the whole pane.
local V,RGB=Vector3.new,Color3.fromRGB
local abs,floor,exp,sin,cos,sqrt,max,min=math.abs,math.floor,math.exp,math.sin,math.cos,math.sqrt,math.max,math.min
local WIDE,HIGH=2.85,4

local function step(a,b,x)
	local t=(x-a)/(b-a)
	if t<=0 then return 0 elseif t>=1 then return 1 end
	return t*t*(3-2*t)
end
-- Soft lumps, 0 to 1, one lump a unit. They repeat after 128, which is wider than any painting.
local dice=buffer.create(128*128*4)
do
	local n=7177
	for k=0,128*128-1 do
		n=n*16807%2147483647
		buffer.writef32(dice,k*4,n/2147483647)
	end
end
local band,read=bit32.band,buffer.readf32
local function lump(x,y,seed)
	local i,j=floor(x),floor(y)
	local u,v=x-i,y-j
	u,v=u*u*(3-2*u),v*v*(3-2*v)
	i+=seed*29
	j+=seed*53
	local i0,i1,j0,j1=band(i,127),band(i+1,127),band(j,127)*128,band(j+1,127)*128
	local a,b,c,d=read(dice,(j0+i0)*4),read(dice,(j0+i1)*4),read(dice,(j1+i0)*4),read(dice,(j1+i1)*4)
	return a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v
end
local function put(b,k,r,g,bl,a)
	buffer.writeu8(b,k,min(255,max(0,r*255))//1)
	buffer.writeu8(b,k+1,min(255,max(0,g*255))//1)
	buffer.writeu8(b,k+2,min(255,max(0,bl*255))//1)
	buffer.writeu8(b,k+3,min(255,max(0,a*255))//1)
end
-- Runs of an earlier evening: where, from, how far, how wide.
local RUNS={{.22,.35,2.9,.026},{.51,1.9,1.6,.019},{.83,.10,2.2,.030},{1.18,2.5,1.3,.020},{1.44,.6,1.7,.017},
	{1.71,1.2,2.7,.028},{2.06,.25,1.5,.021},{2.31,2.0,1.9,.026},{2.58,.8,2.4,.019},{2.72,2.7,1.1,.024}}

-- The mist as nobody has touched it. Returns its tint and how thick it is.
local function mist(x,y)
	local broad,mid=lump(x*1.1+3,y*.8,1),lump(x*3.4,y*2.6,2)
	local fine,bead=lump(x*17,y*17,3),lump(x*41,y*41,4)
	local tone=.70+.20*broad+.12*mid+.07*fine
	local thick=.90+.07*broad+.05*fine
	-- Beads: each one takes its light from below and has a dark crown.
	local wet=step(.62,.86,bead)*step(.35,.7,fine+.25*mid)
	tone+=.16*wet
	thick-=.05*wet
	-- It is heavier toward the shelf, and has begun to slide there.
	local low=step(2.9,4,y+.35*mid)
	tone-=.20*low*(.4+.6*lump(x*9,y*1.3,5))
	for _,run in RUNS do
		local d=y-run[2]
		if d<0 or d>run[3] then continue end
		local u=x-run[1]
		if u<-.3 or u>.3 then continue end
		-- It hesitates, goes round something nobody can see, and goes on.
		local w=run[4]*(.45+.8*lump(y*3.1,run[1]*9,6))
		local off=abs(u-.05*sin(y*1.7+run[1]*8)-.13*(lump(y*2.6,run[1]*7,7)-.5))/w
		if off<2.6 then
			local core=1-step(.35,1.35,off)
			local rim=exp(-((off-1.65)/.45)^2)
			local fade=step(0,.5,d)*(.35+.65*lump(y*5,run[1]*5,16))
			thick-=.42*core*fade
			tone+=(.10*rim-.26*core)*fade
			if run[3]-d<.07 then thick+=.45*core tone+=.45*core end
		end
	end
	return tone,min(1,thick)
end

-- Where the silver behind the glass has gone: freckles, and at the frame whole islands of them.
-- No rag takes that away. How much of it, and how brown.
local function rot(x,y)
	local edge=min(x,WIDE-x,y,HIGH-y)
	if edge>.36 then return 0,0 end
	local n=.42*lump(x*3.1+9,y*3.1,8)+.34*lump(x*15,y*15,9)+.24*lump(x*41,y*41,17)
	local near=step(.36,0,edge)
	return .96*step(.62,.76,n+.20*near*near)*step(.36,.18,edge),lump(x*9,y*9,18)*.6+.4*lump(x*29,y*29,19)
end

-- What the rag has taken, 0 to 1, and the ridge of water it has left round that.
local function rag(x,y)
	local u,h=x-WIDE/2,HIGH-y+3.7
	local n=sin(u*4.1+h*2.3)*.03+sin(h*31+u*9)*.008+.05*(lump(x*6,y*6,10)-.5)
	local a=(1.20+n-abs(u))*9
	local b=(1.36+n*1.5-abs(h-5.66-.08*u))*7
	local clean=min(1,max(0,a))*min(1,max(0,b))
	local edge=min(a,b)
	local ridge=exp(-((edge+.35)/.55)^2)*step(-2.5,0,min(a,b)+1.5)
	-- What it has pushed together runs out of the lower edge.
	if h<4.55 then
		for i,k in {-.93,-.52,-.18,.27,.66,1.04} do
			local long=1.15+sin(k*23)*.55
			local d=4.42+.08*k-h
			if d<0 or d>long then continue end
			local w=(.024+.010*sin(k*40))*(.6+.6*lump(h*5,k*3,20))
			local off=abs(u-k-.028*sin(h*5+k*7)-.05*(lump(h*4,k*5,25)-.5))/w
			if off<2.4 then
				local core=1-step(.6,1.2,off)
				clean=max(clean,.80*core)
				ridge=max(ridge,.8*exp(-((off-1.6)/.4)^2),if long-d<.06 then core else 0)
			end
		end
	end
	return clean,min(1,ridge)
end

local function paint(w,h,pause,draw)
	local b=buffer.create(w*h*4)
	for j=0,h-1 do
		if pause and j%8==0 then pause() end
		local y=(j+.5)/h*HIGH
		for i=0,w-1 do
			put(b,(j*w+i)*4,draw((i+.5)/w*WIDE,y))
		end
	end
	return b
end

local function full(w,h,pause)
	return paint(w,h,pause,function(x,y)
		local tone,thick=mist(x,y)
		local gone,brown=rot(x,y)
		return tone*(1-gone)+(.10+.22*brown)*gone,tone*.995*(1-gone)+(.08+.12*brown)*gone,tone*.93*(1-gone)+(.06+.05*brown)*gone,max(thick,gone)
	end)
end

local function streak(w,h,pause)
	return paint(w,h,pause,function(x,y)
		local tone,thick=mist(x,y)
		local gone,brown=rot(x,y)
		local clean,ridge=rag(x,y)
		-- One broad arm, left to right: long flat lines, and a bow where it turned at the end.
		local arc=y+.10*sin(x*1.4)+.05*(x-1.4)^2
		local line=step(.55,.95,lump(arc*21,x*.8,12))*.6+step(.62,.95,lump(arc*47,x*1.7,13))*.4
		local film=.025+.075*line*step(.15,.6,lump(x*1.3,y*1.6,14))
		local a=thick*(1-clean)+film*clean
		local t=tone*(1-clean)+.95*clean
		a=max(a,ridge*(.62+.3*lump(x*14,y*14,15))*step(0,.4,ridge))
		t+=.22*ridge
		return t*(1-gone)+(.10+.22*brown)*gone,t*.995*(1-gone)+(.08+.12*brown)*gone,t*.93*(1-gone)+(.06+.05*brown)*gone,max(a,gone)
	end)
end

-- His right hand, laid on from behind. Everything from the wrist up is a third too long.
-- Bone after bone: from, to, half its width.
local HX,HY=1.62,2.02
local HAND={}
for _,row in {{-.225,-.30,-.30,.155,{.40,.29,.25}},{-.085,-.36,-.10,.160,{.47,.34,.27}},
	{.070,-.35,.09,.158,{.44,.32,.26}},{.215,-.27,.29,.140,{.34,.25,.22}}} do
	local x,y,turn=row[1],row[2],row[3]
	for i,long in row[5] do
		local u,v=x+sin(turn)*long,y-cos(turn)*long
		local r=row[4]*(if i==1 then .40 elseif i==2 then .39 else .42)
		-- Between two pads the finger does not touch.
		local gap=if i==1 then .16 else .12
		table.insert(HAND,{x+(u-x)*gap,y+(v-y)*gap,x+(u-x)*(1-gap*.6),y+(v-y)*(1-gap*.6),r,if i==3 then 1 else .8})
		x,y,turn=u,v,turn+(if i==1 then .03 else .05)
	end
end
for _,row in {{-.26,.10,-.50,-.12,.075,.85},{-.53,-.16,-.70,-.40,.066,1},{-.20,.22,-.26,.02,.12,.8},
	{.02,-.20,.03,-.08,.21,.75},{.12,.10,.10,.24,.15,.9},{-.10,.24,-.02,.28,.13,.7}} do
	table.insert(HAND,row)
end
local DRIPS={{-.72,-.42,1.55,.021},{-.24,.34,1.30,.026},{.06,.42,1.62,.030},{.19,.34,.74,.019},{-.42,-1.12,.52,.015},{.13,-1.28,.60,.016}}
local function palm(w,h,pause)
	return paint(w,h,pause,function(x,y)
		local u,v=x-HX,y-HY
		local press=0
		if abs(u)<1.1 and v>-1.7 and v<.7 then
			for _,s in HAND do
				local dx,dy=s[3]-s[1],s[4]-s[2]
				local t=min(1,max(0,((u-s[1])*dx+(v-s[2])*dy)/(dx*dx+dy*dy)))
				local d=sqrt((u-s[1]-dx*t)^2+(v-s[2]-dy*t)^2)/s[5]+.22*(lump(x*13,y*13,21)-.5)
				if d<1.15 then
					-- Fullest just inside the edge, where the skin has squeezed the wet out.
					local body=1-step(.62,1.12,d)
					press=press+(1-press)*body*s[6]*(.72+.16*exp(-((d-.72)/.22)^2))
				end
			end
		end
		local skin=step(.20,.85,lump(x*34,y*13,22)*.55+lump(x*9,y*9,23)*.45)
		local a=press*(.58+.32*skin)
		local tone=.62+.22*press*skin
		for _,s in DRIPS do
			local d=v-s[2]
			if d<0 or d>s[3] then continue end
			local off=abs(u-s[1]-.022*sin(v*6+s[1]*11))/(s[4]*(1-.35*d/s[3]))
			if off>2 then continue end
			local core=1-step(.6,1.25,off)
			local drop=if s[3]-d<.07 then .45 else 0
			a=max(a,core*(.42+drop+.18*lump(y*7,s[1]*5,24)))
			tone=max(tone,.72+.3*drop)
		end
		return tone,tone*.95,tone*.80,a*.86
	end)
end

return {
	-- .4 under the ceiling and 1.35 from the wall with the door, so that it stands behind him.
	lamp={at=V(44.62,23.02,-30.8),target=V(47.2,12.5,-30.8),color=RGB(224,186,122),range=26,angle=118,power=1.6,priority=60},
	-- The glass of the lamp lights the ceiling round it. No shadow. Without it he has no head.
	round={at=V(44.62,22.95,-30.8),range=11,power=1.7},
	-- How much of both there is behind the glass.
	behind=1,
	pane={color=RGB(10,14,13),clear=.72},
	-- If the room is too light, take this down and not the lamp.
	steam={color=RGB(70,71,66),level=.96},
	-- Soap, dried. It has to be read against the dark behind a wiped pane.
	ink={color=RGB(171,163,136),influence=.5},
	-- The shapes in the splash plate of the wheel. soft is how much of a shape is edge.
	steel={dark=RGB(10,9,8),soft=.45},
	-- The left tap of the second basin, and where the water under it stands.
	tap={at=V(53.57,15.62,-32.92),water=15.455,rate=4},
	-- RGBA from the top left, the whole pane. pause is asked now and then if there is one.
	images={wide=192,high=256,full=full,streak=streak,palm=palm},
	-- Skins that are the same on both sides of their own X. The copy behind the glass may turn them.
	turned={
		WashDoorway=true,WashMirror=true,WashBasin=true,WashBasinB=true,WashLocker=true,WashLockerBent=true,WashLamp=true,
		WashPipes=true,WashTowels=true,WashFloor=true,WashKey=true,WashRag=true,
		WashWallNorth=true,WashWallSouth=true,WashWallDoor=true,WashWallGlass=true,WashCeil=true,
	},
}
