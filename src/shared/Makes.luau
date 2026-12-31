-- Whether this game may make its models by itself.
--
-- Studio always may. A published server may once the owner has switched on "Enable Mesh /
-- Image APIs" for the game, and there is no way to read that switch: one tries. The server
-- tries with one small triangle, up to three times, and tells everybody in an attribute.
-- Whoever gets no keeps the plain parts, and every part of the game works with those.
local run=game:GetService("RunService")
local Makes={}
Makes.Key,Makes.Published="Makes","AsPublished"
-- On the shared folder when the models have been saved with the place, out of uploaded pieces.
-- Then they are there and nobody has to try whether one could be made.
Makes.Library="Library"
-- What this server may store for a game is used up, and nothing more will go in.
Makes.full=false
local answer

-- AsPublished on the shared folder makes Studio behave like a published game with the switch
-- on. It is for trying this out and is not in any saved game.
function Makes.studio(shared)
	return run:IsStudio() and not (shared and shared:GetAttribute(Makes.Published)==true)
end

-- The copy of a mesh that everybody can see. On a live server it is stored somewhere, and that
-- can fail once and mean nothing, so it is asked again, a second later and then two. A store that
-- is full stays full, and a no is a no. Returns nothing and the reason if there is none.
function Makes.still(assets,edit,tries)
	local why
	tries=tries or 3
	for turn=1,tries do
		local fine,status,content=pcall(function() return assets:CreateDataModelContentAsync(Content.fromObject(edit)) end)
		if fine and status==Enum.CreateContentResult.Success then return content end
		why=tostring(status)
		if string.find(why,"StorageLimitExceeded",1,true) then
			Makes.full=true
			break
		end
		if turn==tries or string.find(why,"PermissionDenied",1,true) then break end
		task.wait(turn)
	end
	return nil,why
end

function Makes.saved(shared)
	return shared~=nil and shared:GetAttribute(Makes.Library)~=nil
end

local function try()
	local assets=game:GetService("AssetService")
	local edit
	local fine,made=pcall(function()
		edit=assert(assets:CreateEditableMesh(),"No room for a mesh")
		local a,b,c=edit:AddVertex(Vector3.zero),edit:AddVertex(Vector3.xAxis),edit:AddVertex(Vector3.yAxis)
		edit:AddTriangle(a,b,c)
		-- The whole look of the night hangs on this one.
		local content=assert(Makes.still(assets,edit,5))
		assets:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box}):Destroy()
		return true
	end)
	if edit then pcall(edit.Destroy,edit) end
	return fine and made==true,made
end

-- A hiccup while the server starts must not cost a crew the look of their whole night. If one
-- try has taken long already it was not a hiccup, and everybody is waiting for the answer.
local TRIES,ENOUGH=3,10
local function tries()
	local began=os.clock()
	for turn=1,TRIES do
		local fine,why=try()
		if fine then return true end
		if turn==TRIES or os.clock()-began>=ENOUGH then
			warn("[BLACKOUT] Models stay plain here / "..tostring(why))
			return false
		end
		task.wait(turn)
	end
end

-- For the server. The first to ask waits for the trial, and so does whoever asks meanwhile.
-- Nobody hears of a try that failed as long as there is another one to come.
function Makes.server(shared)
	if answer=="busy" then
		while answer=="busy" do task.wait() end
	elseif answer==nil then
		if Makes.saved(shared) or Makes.studio(shared) then
			answer=true
		else
			answer="busy"
			answer=tries()
		end
		shared:SetAttribute(Makes.Key,answer)
	end
	return answer
end

-- For a client: what the server found, or no if it has not said so in time.
function Makes.client(shared,patience)
	if Makes.saved(shared) or Makes.studio(shared) then return true end
	local over=os.clock()+(patience or 0)
	while shared:GetAttribute(Makes.Key)==nil and os.clock()<over do task.wait(.1) end
	return shared:GetAttribute(Makes.Key)==true
end

return Makes
