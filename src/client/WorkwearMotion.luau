-- Local articulation only. Read each native pose after animation, retarget
-- it into the suit, and submit a single batch for the whole visible crew.
local Shape=require(script.Parent.GripShape)
local Pose=require(script.Parent.GripPose)
local Motion={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local flat=V(1,0,1)
local half=math.pi*.5
local reverse=A(0,math.pi,0)
local rest={
	[-1]=CFrame.fromMatrix(Vector3.zero,-Z,-X,Y),
	[1]=CFrame.fromMatrix(Vector3.zero,Z,X,Y),
}
local cans={Dots=true,Bars=true,Stripes=true}
-- How far a body is ever turned back from where its head looks, and turns a second.
local ROUND,TURN=math.rad(100),5

local function add(batch,g,frame)
	-- Everything but the head is worked out as the engine has the body, and then put
	-- where the hands need it.
	if batch.turn then frame=batch.turn*frame end
	-- Each bound group owns anchored parts and fixed local offsets. A
	-- rebind allocates new groups, so the first pose always gets submitted.
	if g.frame==frame then return end
	g.frame=frame
	local i=#batch.parts
	local suit=g.suit
	for j=g.from,g.to do
		i+=1
		batch.parts[i]=suit.parts[j]
		batch.frames[i]=frame*suit.offsets[j]
	end
end

-- Aim local -Y down each length with an independent hint for the roll.
local function bone(a,b,side)
	local delta=a-b
	local up=if delta.Magnitude>.0001 then delta.Unit else Y
	local back=side:Cross(up)
	if back.Magnitude<.001 then back=(if math.abs(up.X)<.85 then X else Z):Cross(up) end
	back=back.Unit
	return CFrame.fromMatrix(a,up:Cross(back),up,back)
end

local function joint(a,b,upper,lower,hint)
	local d=b-a
	if d.Magnitude<.001 then return a+hint.Unit*upper end
	local axis=d.Unit
	local gap=math.clamp(d.Magnitude,math.abs(upper-lower)+.001,upper+lower)
	local along=(gap*gap+upper*upper-lower*lower)/(2*gap)
	local lift=math.sqrt(math.max(0,upper*upper-along*along))
	local bend=hint-axis*hint:Dot(axis)
	if bend.Magnitude<.001 then bend=axis:Cross(if math.abs(axis.Y)<.85 then Y else Z) end
	return a+axis*(along+(d.Magnitude-gap)*.5)+bend.Unit*lift
end

-- If movement clips are still loading, keep the support foot planted for
-- part of the stride. Travel drives the cycle. Teleports never generate steps.
local function walk(r,root,sprint,dt)
	local delta=(root.Position-(r.last or root.Position))*flat
	r.last=root.Position
	local dist=delta.Magnitude
	local swing=root:VectorToObjectSpace(r[1].thigh.CFrame.UpVector-r[-1].thigh.CFrame.UpVector)
	if r.swing and (swing-r.swing).Magnitude>.024 then r.native=.22
	else r.native=math.max(0,r.native-dt) end
	r.swing=swing
	local moving=dist>.01 and dist<3.6*r.scale
	r.crawling=(r.crawling or 0)+math.clamp((if moving then 1 else 0)-(r.crawling or 0),-dt*7,dt*7)
	if moving then
		r.direction=delta.Unit
		r.phase=(r.phase+dist/(r.scale*(if sprint then 6.93 else 5.31)))%1
	end
	local goal=if moving and r.native==0 then 1 else 0
	r.gait+=math.clamp(goal-r.gait,-dt*11,dt*11)
end

local function stepOffset(r,s,sprint)
	if r.gait==0 then return Vector3.zero,0 end
	local phase=(r.phase+(if s==1 then 0 else .5))%1
	local contact=if sprint then .316 else .402
	local offset,lift
	if phase<contact then offset,lift=.5-phase/contact,0
	else
		local u=(phase-contact)/(1-contact)
		offset,lift=-.5*math.cos(u*math.pi),math.sin(u*math.pi)
	end
	local stride=r.direction*offset*(if sprint then 2.19 else 2.134)
	local amt=r.gait*(1-.7*r.down)
	return (stride+Y*(if sprint then .531 else .382)*lift)*amt*r.scale,-.128*lift*amt
end

-- Roll around the real toe of the boot. The sole stays on its support
-- plane as the knees take weight and through the return to crawl.
local function bootPose(capture,s,k)
	local fall=capture.down
	local flex=.91*fall
	local pivot=.401*math.cos(flex)+.61*math.sin(flex)
	local kneel=capture.kneel
	local shift=capture.stage:PointToObjectSpace(capture.hips.Position).X
	return capture.stage*C(-s*(.412+.023*kneel)*k+shift*kneel,pivot*k,
		(-.17*s*(1-fall)-.484*fall-.09*kneel)*k)*reverse*A(-flex,-s*.108,0)
end

-- Held off the ground there is no sole to plant. Let the boots hang and
-- kick until the floor comes back.
local function footing(capture,s,k)
	local boot=bootPose(capture,s,k)
	local lift=capture.lift or 0
	return if lift>0 then boot:Lerp(capture.boots[s],lift) else boot
end

-- Going home by one ankle, on their back. Everything else follows it: the
-- other leg wherever it falls, the arms up past the ears, the head last.
local function trailing(r,drag,now)
	local k=r.scale
	local away=drag.behind*flat
	away=if away.Magnitude>.01 then away.Unit else -r.root.CFrame.LookVector
	local out=Y:Cross(away)
	-- A seam in the deck, now and then, goes all the way along them.
	local bump=math.max(0,math.sin(now*5.3))^6*.07*(r.crawling or 0)
	local roll=.16*math.sin(now*1.9)*(r.crawling or 0)
	local floor=drag.floor
	local fall=drag.ankle.Y-(floor+.60*k)
	local reach=math.sqrt(math.max(.3,(1.86*k)^2-fall*fall))
	local seat=drag.ankle*flat+away*reach+Y*(floor+(.60+bump)*k)
	-- Feet to head is up the body, and the ceiling is in front of it.
	local lying=CFrame.fromMatrix(seat,out,away)*A(0,roll,0)
	local hips=lying*A(.10,0,0)
	local chest=C(seat)*lying.Rotation*A(-.05-bump,0,0)
	local head=C(chest*V(0,615/280*k,0))*chest.Rotation*A(-.16,.45*math.sin(now*1.1),.12)
	local trail={hips=hips,chest=chest,head=head,boots={}}
	local shin=(seat-drag.ankle).Unit
	local over=(Y-shin*Y:Dot(shin)).Unit
	-- Its left hand has their right ankle.
	trail.boots[1]=CFrame.fromMatrix(drag.ankle,over:Cross(shin),shin)
	trail.boots[-1]=C(seat-away*1.52*k-out*.86*k+Y*(-.34+.5*bump)*k)*lying.Rotation*A(.25,.95,.35)
	for s=-1,1,2 do
		local lag=.10*math.sin(now*2.3+s)*(r.crawling or 0)
		local hand=seat+away*(3.18+.12*s)*k+out*s*(.62+.14*s+lag)*k
		trail[s]=CFrame.fromMatrix(V(hand.X,floor+(.12+bump)*k,hand.Z),-out,-Y)*A(0,s*(.35+lag),0)
	end
	return trail
end

local function leg(r,batch,s,root,hips,sprint)
	local b,g,k=r[s],r.suit[s],r.scale
	local shoe=b.boot
	local shift,pitch=stepOffset(r,s,sprint)
	local ankle=shoe.CFrame*C(0,.4*k-shoe.Size.Y*.5,shoe.Size.Z*.104)
	local stance=root:VectorToWorldSpace(V(-.058*s,-.008,.045*s))*k
	ankle=(ankle+stance+shift)*A(pitch,-s*.092,0)
	if r.capture then
		ankle=footing(r.capture,s,k)
	elseif r.down>0 then
		local kick=r.crawling*math.sin(r.phase*math.pi*4)*s
		local tuck=root*C(V(.423*s,-2.342+.073*kick,.658-.275*kick)*k)*A(-.91-.238*kick,-.19*s,0)
		ankle=ankle:Lerp(tuck,r.down)
	end
	if r.release then ankle=footing(r.release,s,k):Lerp(ankle,r.releaseBlend) end
	local towed=r.towed or 0
	if towed>0 then ankle=ankle:Lerp(r.trail.boots[s],towed) end
	local hip=hips*V(s*100/280*k,0,0)
	local bias=(b.shin.CFrame.UpVector-b.thigh.CFrame.UpVector)*.56
	local pole=root.LookVector*(.63+r.low*.1)+root.RightVector*(.127*s+.25*s*r.down)+bias
	local act=r.capture or r.release
	if act then
		local brace=hips.LookVector*.81+hips.RightVector*(.153*s+.077*s*act.kneel)
		pole=if r.release then brace:Lerp(pole,r.releaseBlend) else brace
	end
	if towed>0 then pole=pole:Lerp(hips.LookVector*(if s==1 then .9 else .45)+hips.RightVector*(if s==1 then .1 else -1),towed) end
	local knee=joint(hip,ankle.Position,282/280*k,266/280*k,pole)
	add(batch,g.thigh,bone(hip,knee,if act or towed>0 then hips.RightVector else b.thigh.CFrame.RightVector))
	add(batch,g.shin,bone(knee,ankle.Position,if act or towed>0 then hips.RightVector else b.shin.CFrame.RightVector))
	add(batch,g.boot,ankle)
end

-- CargoModels is pivoted at the bottom, facing the operator. Follow only
-- the server's actual held model, never a dropped or previously owned copy.
local function cargo(ctx,p)
	if not p.hand or p.life~="Up" then return nil end
	local item=ctx.world.Items:FindFirstChild(p.hand)
	if not item or item:GetAttribute("State")~="Hand" or item:GetAttribute("Carrier")~=p.slot then return nil end
	return item.PrimaryPart and item.PrimaryPart.CFrame*reverse
end

local function contact(at,id,s)
	if cans[id] then return at*C(s*.48,2.025,0)*A(0,s*half,0),true end
	if id=="Case" then return at*C(s*.207,1.58,0)*A(0,s*.118,0),true end
	if id=="Triangle" or id=="Square" then
		return at*C(s*.43,.46,.15)*A(.05,.091*s,-s*half),false
	end
	local radius=if id=="Bowl" then .465 elseif id:sub(1,3)=="Tin" then .238 else .331
	return at*C(s*radius,.068,.03)*A(.074,s*.795,math.pi),false
end

local function bracePose(r,capture,s)
	local lift=if r.suit.shelf then 0 else .05*capture.down*r.scale
	return capture[s]+capture.stage.UpVector*lift
end

-- While their hands work they look where they like, and in the engine the whole body goes
-- round with the eye. Seen from outside it is the neck that turns. The rest of them stays
-- square to the thing, or the arm would have to go through the chest to get there.
-- Returns the thing, and how to put the body.
local function square(ctx,r,p,root,dt)
	local hold=p.hold
	local handles=hold and hold.haul and p.life=="Up" and ctx.world and ctx.world.Handles
	local part=handles and handles:FindFirstChild(hold.id)
	if r.capture or r.release or (r.towed or 0)>0 or p.life~="Up" then r.square,r.task=0,nil return nil,nil end
	if part then r.task=part.CFrame.Position end
	r.square=math.clamp((r.square or 0)+(if part then dt*TURN else -dt*TURN),0,1)
	if r.square==0 or not r.task then r.task=nil return part,nil end
	local to,look=(r.task-root.Position)*flat,root.LookVector
	if to.Magnitude<.4 then return part,nil end
	local angle=(math.atan2(-to.X,-to.Z)-math.atan2(-look.X,-look.Z)+math.pi)%(2*math.pi)-math.pi
	local k=r.square*r.square*(3-2*r.square)
	return part,C(root.Position)*A(0,math.clamp(angle,-ROUND,ROUND)*k,0)*C(-root.Position)
end

local function taskPose(ctx,r,p,s,head,chest,at,task,turn)
	if r.capture then return bracePose(r,r.capture,s),false end
	if task and s==1 then
		-- From a face that is turned to it, wherever theirs is.
		local from=if turn then (turn*head).Position else head.Position
		local to=task.CFrame.Position-from
		local eye=if to.Magnitude>.05 and math.abs(to.Unit.Y)<.99 then CFrame.lookAt(from,from+to) else head
		local grip,kind=Pose.operation(ctx,eye,p.hold.id,ctx.now(),p.hold,ctx.settings.reduced)
		return if turn then turn:Inverse()*grip else grip,kind=="Grip"
	end
	if at then return contact(at,p.hand,s) end
	if p.life=="Grabbed" then
		return chest*C(V(.417*s,1.623,-.68)*r.scale)*A(.56,.17*s,-s*.62),false
	end
	if p.life=="Down" then
		-- Transfer weight from one palm to the next while crawling. A
		-- stationary casualty intermittently lifts a hand to call for aid.
		local a=(2*r.phase+(if s==1 then 0 else .5))%1
		local reach=math.cos(a*math.pi*2)*r.crawling
		local lift=math.max(0,-math.sin(a*math.pi*2))*r.crawling
		local now=ctx.now()
		local wave=if s==-1 and not ctx.settings.reduced then
			math.max(0,math.sin(now*1.79))^5*(1-r.crawling) else 0
		local hand=r.root.CFrame*C(V(.829*s,-2.80+.238*lift+.962*wave,-1.57-.375*reach-.54*wave)*r.scale)
			*A(.115+.33*lift+.631*wave,s*.147,.113*s*wave)
		if r.release then hand=bracePose(r,r.release,s):Lerp(hand,r.releaseBlend) end
		hand=chest:Lerp(hand,r.down)
		if (r.towed or 0)>0 then hand=hand:Lerp(r.trail[s],r.towed) end
		return hand,false
	end
	if p.hold and p.hold.revive then
		local t=if ctx.settings.reduced then .5 else r.treat
		local f=math.sin(math.pi*t*(if p.hold.medkit then 2 else 4))^2
		local reach=if s<0 then 1.07 else 1.15+.13*f
		local hand=chest*C(V(.39*s,.53-.122*f,-reach)*r.scale)*A(.095,.23*s,.07*s)
		return hand,false
	end
	if s==1 and p.hold and p.hold.id and p.hold.start and p.hold.finish then
		local grip,kind=Pose.operation(ctx,head,p.hold.id,ctx.now(),p.hold,ctx.settings.reduced)
		return grip,kind=="Grip"
	end
	return nil,false
end

local function arm(ctx,r,batch,s,p,head,chest,at,task)
	local b,g,k=r[s],r.suit[s],r.scale
	local shoulder=chest*V(s*235/280*k,392/280*k,0)
	local wrist,elbow
	local grasp,close=taskPose(ctx,r,p,s,head,chest,at,task,batch.turn)
	local cuff=Shape.wrist(s)*k
	if grasp then
		wrist=grasp*cuff
		local delta=wrist-shoulder
		-- A delayed item packet cannot stretch an arm across the room.
		-- Reach with an open hand if the operator is outside its span.
		if delta.Magnitude>1.98*k then
			-- Drawn in a little the further off it is, and not all at once.
			local past=math.clamp((delta.Magnitude/k-1.98)/.6,0,1)
			wrist=shoulder+delta.Unit*(1.98-.21*past*past*(3-2*past))*k
			grasp=C(wrist)*grasp.Rotation*C(-cuff)
			close=false
		end
		local out=chest.RightVector*(s*.68)-Y*.861-chest.LookVector*.29
		elbow=joint(shoulder,wrist,235/280*k,259/280*k,out)
	else
		local swing=math.sin((r.phase+.08)*math.pi*2)*s*r.gait
		local top=b.upper.CFrame.Rotation*A(-.115-swing*.44,0,s*.141)
		local lower=b.fore.CFrame.Rotation*A(.162+r.low*.35-swing*.33,0,s*.038)
		elbow=shoulder-top.UpVector*(235/280*k)
		wrist=elbow-lower.UpVector*(259/280*k)
		grasp=C(wrist)*b.hand.CFrame.Rotation*A(.175+r.low*.329-swing*.33,0,0)*rest[s]*C(-cuff)
		if r.release then
			-- Dropped by a rescue: the arms are the last to understand.
			grasp=bracePose(r,r.release,s):Lerp(grasp,r.releaseBlend)
			wrist=grasp*cuff
			elbow=joint(shoulder,wrist,235/280*k,259/280*k,chest.RightVector*(s*.68)-Y*.861-chest.LookVector*.29)
		end
	end
	add(batch,g.upper,bone(shoulder,elbow,if r.capture or r.release then chest.RightVector else b.upper.CFrame.RightVector))
	add(batch,g.fore,bone(elbow,wrist,if r.capture or r.release then chest.RightVector else b.fore.CFrame.RightVector))
	if g.hand.Grip and close~=g.hand.closed then
		g.hand.closed=close
		g.hand.Reach.LocalTransparencyModifier=if close then 1 else 0
		g.hand.Grip.LocalTransparencyModifier=if close then 0 else 1
	end
	add(batch,g.hand,grasp)
end

function Motion.apply(ctx,r,p,batch,dt)
	local suit=r.suit
	local root=r.root.CFrame
	local k=r.scale
	local active=ctx.state.phase=="Active"
	local sprint=active and p.sprint
	walk(r,root,sprint,dt)
	local down=if p.life=="Down" then 1 else 0
	local aid=p.hold and p.hold.revive and p.life=="Up"
	r.treat=if aid then math.clamp((ctx.now()-p.hold.start)/math.max(.08,p.hold.finish-p.hold.start),0,1) else 0
	r.assisting=math.clamp((r.assisting or 0)+dt*(if aid then 5.9 else -5.1),0,1)
	local low=if down==1 or p.crouch or aid then 1 else 0
	r.low+=math.clamp(low-r.low,-dt*5.6,dt*5.6)
	r.down+=math.clamp(down-r.down,-dt*3.75,dt*3.75)
	local dip=.61*r.low+.909*r.down+.092*r.gait+.275*r.assisting
	local angle=-.31*r.low-.523*r.down-.343*r.assisting+(if p.life=="Grabbed" then .185 else 0)
	if down>0 then
		angle+=.071*math.sin(r.phase*math.pi*4)*r.crawling-.042*math.sin(ctx.now()*4.117)
	end
	local seat=r.lower.CFrame*C(0,.161*k,.04*k)
	local hips=seat+root:VectorToWorldSpace(V(0,-dip,.32*r.low-.17*r.down)*k)
	local chest=C(hips.Position)*r.upper.CFrame.Rotation*A(angle,0,0)
	local head=C(chest*V(0,615/280*k,0))*r.head.CFrame.Rotation*A(angle*.39,0,0)
	local act=ctx.bites and ctx.bites[p.slot]
	if not act and r.capture then
		r.release,r.releaseAge=r.capture,0
		r.releaseTime=if down>0 then .31 else .20
	end
	r.capture=act and act.victim
	if r.capture then r.release=nil end
	if r.release then
		r.releaseAge+=dt
		local u=math.clamp(r.releaseAge/r.releaseTime,0,1)
		u*=u*(3-2*u)
		r.releaseBlend=u
		hips=r.release.hips:Lerp(hips,u)
		chest=r.release.chest:Lerp(chest,u)
		head=r.release.head:Lerp(head,u)
		if u>=1 then r.release=nil end
	end
	if r.capture then
		hips,chest,head=r.capture.hips,r.capture.chest,r.capture.head
		-- The server may still release the operator on the very last tick.
		r.down,r.low=r.capture.down,r.capture.down
	end
	-- Only somebody who is down can be taken anywhere.
	local drag=not r.capture and down>0 and ctx.drags and ctx.drags[p.slot]
	r.towed=math.clamp((r.towed or 0)+(if drag then dt*3.4 else -dt*5),0,1)
	if drag then r.trail=trailing(r,drag,if ctx.settings.reduced then 0 else ctx.now()) end
	if r.towed>0 then
		local u=r.towed
		hips,chest,head=hips:Lerp(r.trail.hips,u),chest:Lerp(r.trail.chest,u),head:Lerp(r.trail.head,u)
	else r.trail=nil end
	local task,turn=square(ctx,r,p,root,dt)
	-- The head sits on the shoulders, and faces where it did.
	local face=if turn then C((turn*head).Position)*head.Rotation else head
	-- For whatever is about to put its own an inch away from it.
	if ctx.workFace then ctx.workFace[p.slot]=face end
	batch.turn=nil
	add(batch,suit.head,face)
	batch.turn=turn
	add(batch,suit.chest,chest)
	add(batch,suit.hips,hips)
	-- ControlsLamp remains the sole owner of the beam. A slot only points
	-- at this frame while this exact character wears the apparatus.
	-- It hangs on the chest and shines where they look.
	local lens=chest*suit.lamp
	ctx.workLamp[p.slot]=if turn then C((turn*lens).Position)*lens.Rotation else lens
	ctx.workLampHead[p.slot]=r.head
	local on=active and p.lamp==true
	if suit.on~=on then
		suit.on=on
		suit.lens.Color=if on then Color3.fromRGB(255,241,208) else Color3.fromRGB(102,120,121)
		suit.lens.Material=if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	-- What is being fitted is in the slot already, and drawn there.
	local at=if task then nil else cargo(ctx,p)
	for s=-1,1,2 do
		arm(ctx,r,batch,s,p,head,chest,at,task)
		leg(r,batch,s,root,hips,sprint)
	end
	batch.turn=nil
end

-- Aftermath lays the same suit on the floor with these.
Motion.bone,Motion.joint=bone,joint
return Motion
