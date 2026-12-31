-- One measurement for the living body. Navigation's existing box is its
-- minimum crawl, so a tight passage changes the pose instead of closing a route.
local Rules=require(script.Parent.HunterRules)
local Stature={}
local V,C,up=Vector3.new,CFrame.new,Vector3.yAxis
local scale=1.22
local height=8.6*scale
local crawl=V(2*Rules.Radius,3.65,2*Rules.Radius)
local body=crawl*scale
local shoulders=V(body.X+.46,height-.78,body.Z+.46)
local raised=up*(height*.5+.39-Rules.Height)
local centre=up*(1+(body.Y-crawl.Y)*.5)
Stature.scale,Stature.height=scale,height

-- Also look one stride ahead. A wall beside the shoulder or a beam over
-- the crown both call for the low gait before the root crosses the sill.
function Stature.fit(physics,at,forward)
	local floor=at-up*Rules.Height
	local roof=workspace:Raycast(at,up*(height-Rules.Height+1),physics.rays)
	local space=if roof then math.max(0,roof.Position.Y-floor.Y) else height+1
	local tight=#workspace:GetPartBoundsInBox(C(at+centre),body,physics.overlap)>0
	local fold=tight or space<height+.18
		or #workspace:GetPartBoundsInBox(C(at+raised),shoulders,physics.overlap)>0
		or workspace:Blockcast(C(at+raised),shoulders,forward*3.2,physics.rays)~=nil
	return fold,tight,space,roof~=nil
end

-- The extra breadth is touch, subject to the same ward and solid checks
-- as a brush. Only combat can start a grip.
function Stature.touch(h,p,tight)
	if tight or not p.root or not p.root.Parent or not h.senses:eligible(p) then return end
	if p.crouch and not h.senses:moving(p) then return end
	local here,at=h.position,p.root.Position
	local gap=at-here
	local d=Rules.flat(gap).Magnitude
	if d<=Rules.Bump or d>Rules.Bump*scale or math.abs(gap.Y-1.4)>2.5 then return end
	if not h.physics:allowed(here,at,nil,.25) or not h.physics:solidClear(here,at) then return end
	h.senses:feel(p,d)
end

function Stature.step(ctx)
	local h=ctx.hunter
	local root=h.root
	if not root or not h.position then return end
	if root~=ctx.frameRoot or ctx.now>=ctx.fitAt then
		ctx.frameRoot,ctx.fitAt=root,ctx.now+.1
		local fold,tight,space,ceiling=Stature.fit(h.physics,h.position,h.facing)
		ctx.tight=tight
		if h.mode=="Caged" or ctx.finaleDark then fold=true end
		-- Put there on his feet. The basins in front of him do not send him back down.
		if h.held and h.held.spec and h.held.spec.upright then fold=false end
		local hull=if tight and not h.physics:fitted(h.position) then h.physics.squeeze elseif tight then crawl else body
		if root.Size~=hull then root.Size=hull end
		root:SetAttribute("Stature",scale)
		root:SetAttribute("Folded",fold)
		root:SetAttribute("Tight",tight)
		root:SetAttribute("Ceiling",ceiling)
		root:SetAttribute("Headroom",math.floor(space*10)/10)
	end
	if h.held or h:busy() or h.mode=="Recess" or h.mode=="Retreat" or h.mode=="Down" then return end
	for _,p in ctx.crew do Stature.touch(h,p,ctx.tight) end
end
return Stature
