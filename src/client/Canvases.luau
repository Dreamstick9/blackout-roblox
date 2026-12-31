-- The room for the pictures that a client paints for itself.
--
-- Studio has no end of it. A client of a published game has a strict budget for everything
-- that can be written to, nobody is told how large it is, and who comes too late gets nothing.
-- So before the first decoration gets a picture, those for what matters are all taken, still
-- blank: the mirror, the sleeve, his skin, a few small ones and then the finishes in the
-- order in which they are met. A decoration has what is left, and never goes past Most.
-- BLACKOUT-Development/Online.md has the sums, and tests/Canvases.luau does them again.
--
--   take(name,maps)   one of the sets that come first, all of it or nil. maps is what is
--                     wanted, {ColorMap={512,512}}. If there is no room it may be half as fine
--   give(name,images) that set back again. Once the room is taken it stays taken
--   fill(image,rgba,wide,high,pause)   the paint, as fine or as coarse as the picture is
--   paint(rgba,wide,high,share,pause)  a picture for a decoration, or nil. share 2 is half as
--                     fine. One flat value all over needs no more than a few pixels
--   drop(image)       that one thrown away
--   able()            whether this game may have any at all. It is tried with one tiny one. Nobody
--                     who would only decorate need paint for minutes what cannot be shown
--   arrived()         waits until all of the place is here. Over a line a script can be there
--                     long before what it is about, and what was missing then stayed plain
--   kept(name,now)    the finish by that name that was saved with the place, or nil. It waits
--                     for one that is still on its way, unless it is asked for now
--   covered(id)       whether a sculpted place lies over the plain one, so that nobody would
--                     ever see what is painted there. Without an id, whether all of them do
local package=script.Parent
local Canvases={}
Canvases.Most=60e6
local floor=math.floor
local readu8,readu32,writeu32=buffer.readu8,buffer.readu32,buffer.writeu32
local FLAT=4

local sizes={}
local held,opened=0,false
-- Counted once from the first script on, and not again by everybody who asks for something.
local LATEST=os.clock()+150
local function here()
	local fine,yes=pcall(function() return game:IsLoaded() end)
	return not fine or yes~=false
end
function Canvases.arrived()
	while not here() and os.clock()<LATEST do task.wait(.1) end
end
function Canvases.kept(name,now)
	while true do
		-- Asked in this order, one that comes at the last moment is not missed.
		local last=now or here() or os.clock()>=LATEST
		local fine,found=pcall(function() return game:GetService("ReplicatedStorage").Blackout.Finishes:FindFirstChild(name) end)
		if fine and found then return found end
		if last then return nil end
		-- Where none were saved there is nothing to wait for.
		local folder=game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
		if folder and folder:GetAttribute("Library")==nil then return nil end
		task.wait(.1)
	end
end
function Canvases.held() return held end

local function present(name)
	return if typeof(package)=="Instance" then package:FindFirstChild(name) else package[name]
end
-- The engine says nil when it is full, and it throws where a game may not have any at all.
local allowed,told
local function blank(wide,high)
	return pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(wide,high)})
	end)
end
-- A yes is for good. A no is asked again the next time, for it may have been a hiccup, and no
-- night should stay plain for one of those.
function Canvases.able()
	if allowed then return true end
	local fine,image=blank(FLAT,FLAT)
	-- No room at this moment is not a no.
	allowed=fine
	if fine and image then image:Destroy() end
	if not fine and not told then
		told=true
		warn("[BLACKOUT] No pictures can be made in this game / "..tostring(image))
	end
	return allowed
end
local function create(wide,high)
	local bytes=wide*high*4
	if held+bytes>Canvases.Most then return nil end
	local fine,image=blank(wide,high)
	if not fine or not image then return nil end
	sizes[image]=bytes
	held+=bytes
	return image
end
function Canvases.drop(image)
	local bytes=sizes[image]
	if not bytes then return end
	sizes[image]=nil
	held-=bytes
	image:Destroy()
end

-- What comes first --------------------------------------------------------------------------
-- By name. out is while somebody has it.
local sets={}
local function whole(maps,share)
	local images={}
	for key,size in maps do
		local image=create(math.max(1,size[1]//share),math.max(1,size[2]//share))
		if not image then
			for _,other in images do Canvases.drop(other) end
			return nil
		end
		images[key]=image
	end
	return images
end
function Canvases.take(name,maps)
	local set=sets[name]
	if set and not set.out then
		-- It was asked for before, and there was no room for it.
		if not set.images then return nil end
		set.out=true
		return set.images
	end
	local images=whole(maps,1) or whole(maps,2)
	if images and not set then sets[name]={images=images,out=true} end
	return images
end
function Canvases.give(name,images)
	local set=sets[name]
	if set and set.images==images then
		set.out=false
		if opened then return end
		sets[name]=nil
	end
	for _,image in images do Canvases.drop(image) end
end

-- Whether that finish was saved with the place. Then nobody is going to ask for room for it.
local function saved(name)
	return Canvases.kept(if name=="Sleeve" then "Drill" else (string.gsub(name,"^Surface_","Climb_")),true)~=nil
end
-- Everything that comes first, in its order. The large ones say themselves what they need.
function Canvases.plan(touch)
	local list={}
	local function add(from,name,maps)
		if present(from) then table.insert(list,{name=name,maps=maps}) end
	end
	local function ask(from)
		local module=present(from)
		for _,row in if module then require(module).pictures(touch) else {} do if not saved(row.name) then table.insert(list,row) end end
	end
	-- What nothing plain can stand in for, or what is in front of the eyes all night.
	add("MirrorView","Mirror",{full={192,256},streak={192,256},palm={192,256}})
	ask("GripCloth")
	ask("HuskHide")
	-- What he leaves behind, and the grain of the eye and of the camera wall. A third of a megabyte.
	add("NightView","Blood",{Hand={96,128},Foot={96,128}})
	add("Traces","Pool",{Pool={96,96}})
	add("Traces","Drag",{Drag={64,128}})
	add("Traces","Print",{Print={48,64}})
	add("Eye","Eye",{Grain={128,128}})
	add("CameraPicture","Tube",{Grain={128,128}})
	ask("ClimbSurface")
	return list
end
local function open()
	if opened then return end
	-- Before that nobody knows what was saved, and room would be kept for all of it.
	Canvases.arrived()
	if opened then return end
	opened=true
	local touch=game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Touch
	for _,row in Canvases.plan(touch) do
		if not sets[row.name] then sets[row.name]={images=whole(row.maps,1) or whole(row.maps,2),out=false} end
	end
end

-- The paint ---------------------------------------------------------------------------------
local function flat(rgba)
	local first=readu32(rgba,0)
	for at=4,buffer.len(rgba)-4,4 do
		if readu32(rgba,at)~=first then return false end
	end
	return true
end
-- Each of its pixels is the mean of what it covers.
function Canvases.shrink(rgba,wide,high,w,h,pause)
	local out=buffer.create(w*h*4)
	local across,down=wide//w,high//h
	local n=across*down
	for y=0,h-1 do
		for x=0,w-1 do
			local r,g,b,a=0,0,0,0
			for j=y*down,y*down+down-1 do
				for i=x*across,x*across+across-1 do
					local at=(j*wide+i)*4
					r+=readu8(rgba,at)
					g+=readu8(rgba,at+1)
					b+=readu8(rgba,at+2)
					a+=readu8(rgba,at+3)
				end
			end
			writeu32(out,(y*w+x)*4,floor(r/n+.5)+floor(g/n+.5)*256+floor(b/n+.5)*65536+floor(a/n+.5)*16777216)
		end
		if pause and y%8==7 then pause() end
	end
	return out
end
function Canvases.fill(image,rgba,wide,high,pause)
	local size=image.Size
	local w,h=size.X,size.Y
	if w<wide or h<high then rgba=Canvases.shrink(rgba,wide,high,w,h,pause) end
	image:WritePixelsBuffer(Vector2.zero,size,rgba)
end
function Canvases.paint(rgba,wide,high,share,pause)
	open()
	local w,h=wide//(share or 1),high//(share or 1)
	if wide>FLAT and high>FLAT and flat(rgba) then w,h=FLAT,FLAT end
	local image=create(w,h)
	if not image then return nil end
	local fine,why=pcall(function()
		if w<wide or h<high then
			-- A few of a flat one are as good as all of them.
			if w==FLAT and h==FLAT then
				local few=buffer.create(w*h*4)
				buffer.copy(few,0,rgba,0,w*h*4)
				rgba=few
			else rgba=Canvases.shrink(rgba,wide,high,w,h,pause) end
		end
		image:WritePixelsBuffer(Vector2.zero,Vector2.new(w,h),rgba)
	end)
	if not fine then
		Canvases.drop(image)
		error(why,0)
	end
	return image
end

-- What is under the sculptures --------------------------------------------------------------
function Canvases.covered(id)
	local shared=game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
	local module=shared and shared:FindFirstChild("ModelPlaces")
	if not module then return false end
	local Places=require(module)
	local function over(place)
		return present(Places.lists[place].prefix.."Sites")~=nil and Places.enabled(shared,place)
	end
	if id then return over(id) end
	for _,place in Places.order do
		local kind=Places.lists[place].kind
		if (kind=="Room" or kind=="Walk") and not over(place) then return false end
	end
	return true
end

return Canvases
