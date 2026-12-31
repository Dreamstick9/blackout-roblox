-- Local response around the actual suspension points. Static blockers,
-- counter tops and contact markers never move. No loop when at rest.
local Rattle={}
local C,A=CFrame.new,CFrame.Angles
local life={Cups=.59,Washers=.41,Chain=2.32}

local function restore(hit)
	for _,item in hit.items do
		if item.model.Parent then item.model:PivotTo(item.home) end
	end
end

local function fit(hit,model,seat,i)
	local home=model:GetPivot()
	table.insert(hit.items,{model=model,home=home,seat=seat,offset=seat:ToObjectSpace(home),i=i})
end

function Rattle.start(active,ctx,kind,push)
	if not life[kind] or ctx.settings.reduced then return end
	local ref=ctx.world.Markers:FindFirstChild("Rattle_"..kind)
	local marker=ref and ref.Value
	if not marker or not marker.Parent then return end
	local last=active[kind]
	if last then restore(last) end
	local hit={age=0,epoch=ctx.state.epoch,axis=marker.CFrame.XVector*(push or 1),items={},pending={}}
	for _,piece in marker.Parent:GetChildren() do
		local index=piece:GetAttribute("LoosePiece")
		if not index then continue end
		local seat=piece:GetAttribute("Seat")
		local render=piece:FindFirstChild("Render")
		if render and render.Value then
			fit(hit,render.Value,seat,index)
		else
			fit(hit,piece,seat,index)
			if kind=="Chain" then hit.pending[piece]=index end
		end
	end
	active[kind]=hit
end

local function pose(kind,hit,item)
	local i,t=item.i,hit.age
	if kind=="Chain" then
		-- Rotate around a common horizontal axis, so the two falls cannot
		-- cross even with a delayed reaction on the second one.
		t=math.max(0,t-(i-1)*.039)
		local swing=(if i==1 then .113 else .086)*math.sin(t*5.78)*math.exp(-1.41*t)
		swing*=math.min(1,(life.Chain-hit.age)/.34)
		return C(item.seat.Position)*CFrame.fromAxisAngle(hit.axis,swing)*item.seat.Rotation
	end
	t=math.max(0,t-(i-1)*.019)
	local damp=math.min(1,(life[kind]-hit.age)/.1)
	if kind=="Cups" then
		local rock=-.087*math.sin(t*(36+i*2))*math.exp(-6*t)*damp
		-- Lift the base about its bearing edge; never sink through the mat.
		return item.seat*C(.105*rock,.165*math.abs(math.sin(rock)),0)*A(rock,0,0)
	end
	local slide=(if i%2==0 then 1 else -1)*math.sin(t*33)*math.exp(-8*t)*damp
	return item.seat*C(.065*slide,0,.028*slide)*A(0,.32*slide,0)
end

function Rattle.step(active,state,dt,reduced)
	for kind,hit in active do
		hit.age+=dt
		if reduced or not state or state.epoch~=hit.epoch or state.phase~="Active" or state.paused or hit.age>=life[kind] then
			restore(hit)
			active[kind]=nil
			continue
		end
		-- A real chain can finish loading during a swing.
		for part,index in hit.pending do
			local ref=part:FindFirstChild("Render")
			if ref and ref.Value then
				fit(hit,ref.Value,part:GetAttribute("Seat"),index)
				hit.pending[part]=nil
			end
		end
		for _,item in hit.items do
			if item.model.Parent then item.model:PivotTo(pose(kind,hit,item)*item.offset) end
		end
	end
end
return Rattle
