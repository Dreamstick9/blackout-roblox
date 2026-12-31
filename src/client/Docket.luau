-- The slip out of the lift's own scale, or the carbon copy of what a short shift
-- paid. Only the lines that were earned are
-- typed. All totals and stamps come from the settled server receipt.
local U=require(script.Parent.Stock)
local Fit=require(script.Parent.TypeFit)
local Docket={}
Docket.__index=Docket
local xy=UDim2.fromOffset
local RGB=Color3.fromRGB
local PAD=16
-- Flimsy second sheet. The type came through it in violet.
local flimsy,violet,faded=RGB(172,168,171),RGB(26,18,46),RGB(38,30,58)
local red=RGB(104,22,15)

-- The Studio drivers find a line by the number it has on the full form.
local LINES={{1,"Three machines"},{4,"The case"},{5,"Everyone came up"},{6,"Total"},{7,"Yours, a quarter"}}

function Docket.new(sheet)
	local root=U.box(sheet,"Wages",flimsy,0,0,0,0)
	root.Visible=false
	local self=setmetatable({root=root,items={},marks={}},Docket)
	local worn=Instance.new("UIGradient")
	worn.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,RGB(255,252,246)),
		ColorSequenceKeypoint.new(.62,RGB(238,234,231)),ColorSequenceKeypoint.new(1,RGB(220,215,213))})
	worn.Rotation=74
	worn.Parent=root
	for i,entry in LINES do
		local number,title=entry[1],entry[2]
		local label=U.type(root,"Line"..number,U.typed,16,if i==#LINES then violet else faded,0,0,0,0)
		local amount=U.type(root,"Credit"..number,U.typed,15,violet,0,0,0,0)
		label.Text=title
		amount.TextXAlignment=Enum.TextXAlignment.Right
		self.items[i]={label=label,amount=amount}
	end
	self.awards={}
	for i=1,3 do
		self.awards[i]=U.type(root,"Citation"..i,U.typed,16,violet,0,0,0,0)
	end
	self.rule=U.box(root,"Rule",faded,0,0,0,1)
	self.seal=U.type(root,"Impression",U.typed,16,red,0,0,0,0)
	for i=1,4 do
		local t=U.type(root,"Hook"..i,U.body,14,red,0,0,0,0,true)
		local edge=Instance.new("UIStroke")
		edge.Color=red
		edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
		edge.Parent=t
		self.marks[i]=t
	end
	return self
end

-- Typed lines run wide. A long one is set tighter rather than cut.
local function place(label,x,y,w,h,size)
	label.Position=xy(x,y)
	label.Size=xy(w,h)
	label.TextSize=Fit.singleLine(label.Text,size,U.typed,w)
end

local function citation(rules,event)
	local who=rules.Marks[event.slot].."  "
	local target=rules.Marks[event.target]
	if event.kind=="Grip" then return who.."pulled  "..target.."  free" end
	if event.kind=="Revive" then return who.."got  "..target.."  back up" end
	if event.kind=="Catch" then return who..("caught %s, %.1f s"):format(U.named(event.item),event.elapsed) end
	return who..(if event.source=="Decoy" then "led it off, decoy" else "led it off, throw")
end

-- Nobody is paid for the night. The lift weighs what it carries, and it is not
-- wrong.
local function weigh(self,r,y,w,size)
	local pad=if w<300 then 4 else PAD
	local line,inner=size+7,w-2*pad
	local num=math.ceil(size*2.8)
	local cursor=pad
	for _,t in self.marks do t.Visible=false end
	for _,t in self.awards do t.Visible=false end
	self.seal.Visible=false
	local rows={{"Signed down",r.count},{"In the lift",r.aboard},{"By weight",r.aboard+1}}
	for i,pair in self.items do
		local row=rows[i]
		pair.label.Visible,pair.amount.Visible=row~=nil,row~=nil
		if not row then continue end
		if i==3 then
			self.rule.Position,self.rule.Size=xy(pad,cursor+6),xy(inner,1)
			cursor+=13
		end
		pair.label.Text,pair.amount.Text=row[1],tostring(row[2])
		-- The one figure on it that nobody signed for.
		pair.amount.TextColor3=if i==3 then red else violet
		place(pair.label,pad,cursor,inner-num-3,line,size)
		place(pair.amount,pad+inner-num,cursor,num,line,size-2)
		cursor+=line
	end
	cursor+=pad
	self.root.Position,self.root.Size=xy(0,y),xy(w,cursor)
	return y+cursor+15
end

function Docket:layout(ctx,r,y,w,size)
	self.root.Visible=r~=nil
	if not r then return y end
	if r.night then return weigh(self,r,y,w,size) end
	for i,entry in LINES do
		self.items[i].label.Text=entry[2]
		self.items[i].amount.TextColor3=violet
	end
	local rates=ctx.rules.Wages
	local sums={if r.won then rates.Generator+rates.Chemicals+rates.Ventilation else 0,
		if r.case then rates.Case else 0,if r.crew then rates.Crew else 0,r.gross,r.share}
	-- One line needs no adding up.
	local added=sums[2]+sums[3]>0
	-- A narrow slip gives its margins back to the longest line.
	local pad=if w<300 then 4 else PAD
	local cursor=pad
	local line=size+7
	local inner=w-2*pad
	-- The amount needs four figures. Keep the rest for the item name.
	local num=math.ceil(size*2.8)
	local seal=r.lightStamp
	self.seal.Visible=seal~=nil
	for _,t in self.marks do t.Visible=false end
	for i,pair in self.items do
		local shown=i==5 or sums[i]>0 and (i~=4 or added)
		pair.label.Visible,pair.amount.Visible=shown,shown
		if i==4 then
			self.rule.Position=xy(pad,cursor+6)
			self.rule.Size=xy(inner,1)
			cursor+=13
		end
		if shown then
			pair.amount.Text=tostring(sums[i])
			place(pair.label,pad,cursor,inner-num-3,line,size)
			place(pair.amount,pad+inner-num,cursor,num,line,size-2)
			cursor+=line
		end
		if i~=1 or not seal then continue end
		local h=size+1
		local reserve=#seal.marks*(h+6)
		local fold=inner-reserve<13*size
		local sealY=cursor
		self.seal.Text=("Three in the light, %.1f s"):format(math.floor(10*seal.elapsed)/10)
		place(self.seal,pad,cursor,if fold then inner else inner-reserve,line,size-2)
		if fold then sealY+=line end
		for k,slot in seal.marks do
			local mark=self.marks[k]
			mark.Visible=true
			mark.Text=ctx.rules.Marks[slot]
			mark.BackgroundColor3=red
			mark.BackgroundTransparency=if slot==ctx.me.slot then 0 else 1
			mark.TextColor3=if slot==ctx.me.slot then flimsy else red
			place(mark,pad+inner-reserve+3+(k-1)*(h+6),sealY+3,h,h,size-4)
			mark.TextSize=size-4
		end
		cursor=sealY+line+6
	end
	if r.awards then cursor+=9 end
	for i,label in self.awards do
		local award=r.awards and r.awards[i]
		label.Visible=award~=nil
		if award then
			label.Text=citation(ctx.rules,award)
			place(label,pad,cursor,inner,line,size-1)
			cursor+=line
		end
	end
	cursor+=pad
	self.root.Position=xy(0,y)
	self.root.Size=xy(w,cursor)
	return y+cursor+15
end
return Docket
