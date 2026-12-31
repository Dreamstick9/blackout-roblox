-- A swap can never leave a required action without its physical control.
-- Navigation keeps its stock keys, including the way back to this page.
local function controls(book,page,row)
	local keys=book.ctx.keys
	local family=book.ctx.modal
	local pad=family=="Gamepad"
	page.title=if pad then "Controller" else "Keyboard"
	page.copy=if pad then "Pick two actions to swap their buttons. Menus stay as they are."
		else "Pick two actions to swap their keys. Menus stay as they are."
	local first=book.pick
	local version=keys:revision(family)
	local function current()
		return book.ctx.modal==family and keys:revision(family)==version and book.pick==first
	end
	for _,entry in keys:list(family) do
		local id=entry.id
		local cap=keys:label(family,id)
		local chosen=first==id
		if chosen then page.foot=entry.name.." is on "..cap..". Pick another." end
		row(entry.name,if chosen then "swap "..cap else cap,function()
			if not current() then return end
			if not first then book.pick=id
			else
				if first~=id then keys:swap(family,first,id) end
				book.pick=nil
			end
		end)
		page.rows[#page.rows].revision=family.."/"..version.."/"..(first or "")
	end
	row("Put them all back","",function()
		if not current() then return end
		keys:reset(family)
		book.pick=nil
	end)
	page.rows[#page.rows].revision=version
end
return controls
