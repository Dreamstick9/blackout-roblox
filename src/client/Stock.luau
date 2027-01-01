-- One set of inks and faces for everything drawn over the scene. Bone on
-- black. The old metal names stay for the pages that ask for them, but no
-- gold or orange is mixed here any more.
local U={}
local RGB=Color3.fromRGB
U.black=RGB(9,11,11)
U.well=RGB(25,28,27)
U.paper=RGB(234,231,213)
U.ink=RGB(24,27,26)
U.ash=RGB(158,156,143)
U.bronze=RGB(196,190,170)
U.flame=RGB(226,214,196)
U.verde=RGB(178,190,176)
U.fog=RGB(84,88,83)
-- Quiet words over the live scene, handwriting on the work order, and the one
-- stain that means a life is at stake.
U.quiet=RGB(214,208,190)
U.wound=RGB(156,58,46)
U.typed=Enum.Font.SpecialElite
U.scrawl=Enum.Font.PermanentMarker
U.glyph=Enum.Font.RobotoMono
U.rest=.9
U.mono=Enum.Font.RobotoMono
U.body=Enum.Font.RobotoCondensed
U.head=Enum.Font.Oswald
-- What a load is called when it is lifted.
U.names=table.freeze({
	Triangle="triangle fuse",Square="square fuse",
	Stripes="striped can",Dots="dotted can",Bars="barred can",
	Case="the case",Bowl="steel basin",Clock="wind-up clock",Band="the foreman's wristband",
	Wedge="door wedge",Decoy="noise decoy",Battery="ward cell",Adrenaline="adrenaline",Detector="motion meter",
})
function U.named(id)
	return U.names[id] or if id:match("^Tin%d+$") then "empty tin" elseif id:match("^Glass%d*$") then "the chemical" elseif id:match("^Block%d+$") then "rubber stop" else id:lower()
end
-- Printed destination on a required load. Never draw a route through the walls.
U.delivery=table.freeze({Stripes="L02",Dots="L02",Bars="L02",Triangle="L03",Square="L03",Case="L09"})
local xy=UDim2.fromOffset
function U.box(p,name,color,x,y,w,h)
	local f=Instance.new("Frame")
	f.Name=name
	f.BorderSizePixel=0
	f.BackgroundTransparency=if color then 0 else 1
	f.BackgroundColor3=color or U.black
	f.Position=xy(x,y)
	f.Size=xy(w,h)
	f.Parent=p
	return f
end
function U.type(p,name,font,size,ink,x,y,w,h,center,button)
	local t=Instance.new(if button then "TextButton" else "TextLabel")
	t.Name=name
	t.BorderSizePixel=0
	t.BackgroundTransparency=1
	t.BackgroundColor3=U.black
	t.Position=xy(x,y)
	t.Size=xy(w,h)
	t.Font=font or U.body
	t.TextSize=size
	t.Text=""
	t.TextColor3=ink or U.paper
	t.TextXAlignment=if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	t.TextTruncate=Enum.TextTruncate.AtEnd
	if button then
		t.AutoButtonColor=false
		t.Selectable=false
	end
	t.Parent=p
	return t
end
-- Nobody is timed on the long night. Half a day is not a time, it is nothing.
function U.time(t)
	if t>=43200 then return "" end
	t=math.max(0,math.ceil(t))
	return ("%02d:%02d"):format(math.floor(t/60),t%60)
end
function U.room(id,ctx)
	return if ctx.rules.Rooms[id] then id.."   "..ctx.rules.Rooms[id] else "Passage"
end
-- Emergency passage names are last contact, never a live pursuit marker.
function U.location(room,call)
	if room and room~="" then return room end
	if call and call.emergency and call.room=="" and call.passage then return call.passage end
	return "Passage"
end
function U.key(ctx,keyboard,pad,touch)
	local mode=ctx.mode()
	return if mode=="Gamepad" then pad elseif mode=="Touch" then touch or "" else U.caps(ctx,keyboard)
end
-- As the letters are on the keyboard that is in front of them.
function U.caps(ctx,text)
	local keys=ctx.keys
	return if keys and keys.words then keys.words(text) else text
end
-- Selector navigation is fixed. Only in-world instructions use field keys.
function U.field(ctx,action,pattern,touch)
	local mode=ctx.mode()
	if mode=="Touch" then return touch or "" end
	return pattern:format(ctx.keys:label(mode,action))
end
-- As high as a line on glass may begin: y, or right under the bar that the platform has there.
function U.top(ctx,y)
	if not ctx.bar then return y end
	local _,_,bottom=ctx.bar()
	return math.max(y,bottom or 0)
end
-- Names are typed by strangers. Everything else in a line may carry marks.
function U.safe(text)
	return (text:gsub("[&<>]",{["&"]="&amp;",["<"]="&lt;",[">"]="&gt;"}))
end
function U.plain(text)
	return (text:gsub("<[^>]*>",""):gsub("&lt;","<"):gsub("&gt;",">"):gsub("&amp;","&"))
end
-- The key is the only monospaced mark on the scene. On glass it is the word
-- printed on the button instead.
function U.keyed(ctx,action,words,touch,hold)
	local mode=ctx.mode()
	local cap=if mode=="Touch" then touch elseif ctx.keys then ctx.keys:label(mode,action) else action
	if not cap or cap==words then return words end
	return (if hold then "hold " else "")..'<font face="RobotoMono">'..cap:upper().."</font>  "..words
end
-- Bare type: a word, an offset copy of it for a soft shadow, no plate. It
-- fades and never pops. The key names a message, so a counting second rewrites
-- in place while a different message waits for the last one to leave.
local Line={}
Line.__index=Line
function U.line(parent,name,size,ink)
	local self=setmetatable({size=size,alpha=0,peak=U.rest,width=0,x=0,y=0},Line)
	for _,part in {"shade","t"} do
		local t=U.type(parent,if part=="t" then name else name.."Shade",U.typed,size,
			if part=="t" then ink or U.quiet else Color3.new(),0,0,0,0,true)
		t.AnchorPoint=Vector2.new(.5,0)
		t.RichText=true
		t.TextWrapped=true
		t.TextTruncate=Enum.TextTruncate.None
		t.TextTransparency=1
		t.Visible=false
		self[part]=t
	end
	self.t.TextStrokeColor3=Color3.new()
	self.t.TextStrokeTransparency=1
	return self
end
function Line:say(words,key,peak)
	self.want=if words=="" then nil else words
	self.key=key or words
	self.peak=peak or U.rest
end
-- Try narrower lanes without advancing the fade or replacing the current words.
function Line:measure(pixels,width)
	local room=math.max(48,width)
	local extent=game:GetService("TextService"):GetTextSize(U.plain(self.text),pixels,U.typed,Vector2.new(room-6,512))
	-- The mono key is a little wider than the typed face it was measured in.
	return xy(math.min(room,math.ceil(extent.X)+14),math.max(pixels,math.ceil(extent.Y))+4)
end
function Line:resize(pixels,size)
	self.fitted=size~=self.natural or pixels~=self.pixels
	for _,t in {self.shade,self.t} do
		t.TextSize,t.Text,t.Size=pixels,self.text,size
	end
end
function Line:step(dt,settings)
	local ready=self.want~=nil and (self.key==self.shown or self.alpha<=0)
	if ready then
		local pixels=math.round(self.size*settings.scale)
		self.shown=self.key
		if self.text~=self.want or self.pixels~=pixels or self.space~=self.width then
			self.text,self.pixels,self.space=self.want,pixels,self.width
			self.natural=self:measure(pixels,self.width)
			self:resize(pixels,self.natural)
		end
	elseif self.alpha<=0 then self.shown=nil end
	local goal=if ready then self.peak else 0
	if self.alpha==goal and self.bold==settings.contrast then return end
	self.bold=settings.contrast
	self.alpha+=math.clamp(goal-self.alpha,-dt/.15,dt/.2)
	local a=math.round(50*(if self.bold then math.min(1,self.alpha/.4) else self.alpha))/50
	if a==self.drawn and self.edged==self.bold then return end
	self.drawn,self.edged=a,self.bold
	self.t.TextTransparency,self.shade.TextTransparency=1-a,1-a*.6
	-- Ivory on a lit steel wheel is nothing without an edge to it.
	self.t.TextStrokeTransparency=1-a*(if self.bold then 1 else .7)
	self.t.Visible,self.shade.Visible=a>0,a>0
end
-- The wanted spot, and the spot left over by thumbs and buttons.
function Line:at(x,y,width)
	self.x,self.y,self.width=x,y,width
end
function Line:put(x,y)
	if x==self.px and y==self.py then return end
	self.px,self.py=x,y
	self.t.Position,self.shade.Position=xy(x,y),xy(x+1,y+2)
end
function Line:clear()
	self.want,self.shown,self.alpha,self.drawn=nil,nil,0,0
	self.t.Visible,self.shade.Visible=false,false
end
function U.edge(button,onDown,onUp)
	local contacts={}
	local function valid(obj)
		local k=obj.UserInputType
		return k==Enum.UserInputType.Touch or k==Enum.UserInputType.MouseButton1
	end
	button.InputBegan:Connect(function(obj)
		-- A finger that only comes over the edge is on its way somewhere else.
		if not valid(obj) or next(contacts) or obj.UserInputState==Enum.UserInputState.Change then return end
		local signal
		local function finish(destroyed)
			if not contacts[obj] then return end
			contacts[obj]=nil
			signal:Disconnect()
			onUp(destroyed == true or obj.UserInputState == Enum.UserInputState.Cancel)
		end
		signal=obj:GetPropertyChangedSignal("UserInputState"):Connect(function()
			local state=obj.UserInputState
			if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then finish() end
		end)
		contacts[obj]=finish
		onDown(obj)
	end)
	button.InputEnded:Connect(function(obj)
		-- One that slides off is still down, and has let go of nothing.
		if contacts[obj] and obj.UserInputState~=Enum.UserInputState.Change then contacts[obj]() end
	end)
	button.Destroying:Connect(function()
		for _,finish in contacts do finish(true) end
	end)
end
return U
