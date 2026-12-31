-- Measure the actual fonts, including names rendered with fallback glyphs.
-- Wrap the amount onto a second line when a long caption needs the full row.
local U=require(script.Parent.Stock)
local Text=game:GetService("TextService")
local Fit={}
local xy=UDim2.fromOffset

local function width(str,size,font)
	if str=="" then return 0 end
	return math.ceil(Text:GetTextSize(str,size,font,Vector2.new(10000,1024)).X)+4
end

function Fit.height(str,size,font,w)
	if not str or str=="" then return 0 end
	return math.ceil(Text:GetTextSize(str,size,font,Vector2.new(math.max(1,w-3),2048)).Y)+4
end

function Fit.singleLine(str,size,font,w)
	local measured=width(str,size,font)
	if measured<=w then return size end
	local fitted=math.max(1,math.floor(size*w/measured))
	while fitted>1 and width(str,fitted,font)>w do fitted-=1 end
	return fitted
end

local function label(t,str,size,x,y,w,h)
	t.Text=str
	t.TextSize=size
	t.TextWrapped=true
	t.TextTruncate=Enum.TextTruncate.None
	t.Position=xy(x,y)
	t.Size=xy(w,h)
end

function Fit.row(r,row,y,w,bodySize,valueSize,detailSize,touch)
	local name,value,detail=row.name,tostring(row.value),row.line or ""
	local inset,right=15,12
	local inner=w-inset-right
	local desired=width(value,valueSize,U.mono)
	local tagged=desired>0
	local available=inner-(if tagged then desired+10 else 0)
	local fold=tagged and width(name,bodySize,U.body)>available
	local labelWidth=if fold then inner else available
	local nameH=Fit.height(name,bodySize,U.body,labelWidth)
	local priceH=Fit.height(value,valueSize,U.mono,inner)
	local rowH=if fold then nameH+priceH+1 else math.max(nameH,priceH)
	local lineH=Fit.height(detail,detailSize,U.body,inner)
	local content=rowH+lineH
	local height=math.max(if touch then 48 else 42,content+14)
	local first=math.floor((height-content)/2)
	local mainH=if fold then nameH else rowH
	local priceY=if fold then first+nameH+1 else first
	local amtWidth=if fold then inner else desired
	r.tab.Visible=true
	r.tab.Position=xy(0,y)
	r.tab.Size=xy(w,height)
	label(r.label,name,bodySize,inset,first,labelWidth,mainH)
	label(r.value,value,valueSize,if fold then inset else w-right-amtWidth,priceY,amtWidth,if fold then priceH else rowH)
	r.value.TextXAlignment=if fold then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	r.value.Visible=tagged
	label(r.line,detail,detailSize,inset,first+rowH,inner,lineH)
	r.line.Visible=lineH>0
	r.indicator.Position=xy(0,math.floor(height/2)-9)
	r.rule.Size=xy(w,1)
	return height
end
return Fit
