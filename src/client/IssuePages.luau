-- The counter is a view over the published trays. A reservation can expire
-- between a press and the next packet. Never debit or equip on this side.
local Issue={}
local limits={
	Wedge="Good for one door. The case alarm shakes it loose.",
	Decoy="Good for one throw. No use once it has hold of you.",
	Battery="Lights one room. It cannot run a machine or the lift.",
	Adrenaline="One dose. You still cannot climb with your hands full.",
	Detector="Eight seconds between readings. It misses anything standing still.",
}

local function stock(ctx,id)
	local data=ctx.state.counter
	return if data then data[id] else {left=ctx.rules.Stock[id].max,units={},queue={}}
end

function Issue.summary(ctx)
	local p=ctx.me
	local tray={reserved=0,count=0,slots={},names={}}
	for i=1,2 do
		local id=p.belt[i]
		if id and id~="" then
			tray.count+=1
			tray.slots[i]=if id=="Detector" then "Meter "..p.charges else id
		end
	end
	for _,id in ctx.rules.Order do
		local item=stock(ctx,id)
		for _,u in item.units do
			if u.slot~=p.slot or not u.ticket then continue end
			tray.reserved+=ctx.rules.Stock[id].cost
			tray.count+=1
			tray.slots[u.pocket]={id=id,ticket=u.ticket}
			table.insert(tray.names,id)
			if u.seconds and (not tray.left or u.seconds<tray.left) then
				tray.left=u.seconds
				tray.warning="Ready to keep "..id.."   "..u.seconds.."s"
			end
		end
		for _,q in item.queue do
			if q.slot==p.slot then tray.waiting=id tray.ticket=q.ticket end
		end
	end
	tray.available=p.credits-tray.reserved
	return tray
end

function Issue.page(book,page,row,back,tray)
	local ctx=book.ctx
	local p=ctx.me
	tray=tray or Issue.summary(ctx)
	page.time=tray.available.." cr"
	if ctx.modal=="Stores" then
		page.title="Kit"
		local held={}
		for i=1,2 do
			local pocket=tray.slots[i]
			if type(pocket)=="string" then table.insert(held,pocket) end
		end
		if p.ready then
			page.copy="Step out of the lift to change what you carry."
		elseif #held>0 then
			page.copy="You are carrying: "..table.concat(held,", ").."."
		elseif tray.reserved>0 then
			page.copy="Set aside for you. "..tray.reserved.." cr when the lift leaves."
		else
			page.copy="Two pockets. You pay when the lift leaves."
		end
		for i=1,2 do
			local u=tray.slots[i]
			if p.ready or type(u)~="table" then continue end
			row("Return "..u.id,ctx.rules.Stock[u.id].cost.." cr",function()
				ctx.send("ReturnKit",tostring(i),u.id,u.ticket)
			end)
			page.rows[#page.rows].revision=u.ticket
		end
		if tray.waiting then
			row("Give up your place",tray.waiting,function() ctx.send("QuitLine",tray.waiting,nil,tray.ticket) end)
			page.rows[#page.rows].revision=tray.ticket
		end
		for _,key in ctx.rules.Order do
			local item=ctx.rules.Stock[key]
			local available=stock(ctx,key)
			row(item.name,if available.left==0 then "None left" else item.cost.." cr",function()
				book.order=key
				book:open("Purchase")
			end,item.hint)
		end
		-- The fixed header and cancel key stay available while the list scrolls.
		return
	end
	local key=book.order
	local item,available=ctx.rules.Stock[key],stock(ctx,key)
	local occupied,hasTray,ours={},false,false
	for _,unit in available.units do
		hasTray=hasTray or unit.ticket~=nil
		ours=ours or unit.slot==p.slot
		local who=if unit.slot==p.slot then "you" else "crew "..unit.slot
		local suffix=if unit.seconds then "   "..unit.seconds.." s" elseif unit.charges then "   "..unit.charges.." scans" else ""
		table.insert(occupied,who..suffix)
	end
	local status=item.cost.." cr. "..available.left.." of "..item.max.." left."
	local waiting=available.left==0
	page.title=item.name
	page.copy=item.hint.."\n"..status
	if #occupied>0 then page.copy..="\nHeld by "..table.concat(occupied,", ").."." end
	local reason=if p.ready then "Step out of the lift first." elseif tray.count>=2 then "Both pockets are full."
		elseif tray.available<item.cost then "You are "..(item.cost-tray.available).." cr short."
		elseif waiting and (ours or not hasTray) then "The crew has all of them."
		elseif waiting and tray.waiting then "You are already waiting for "..tray.waiting.."." else nil
	if not reason then
		row(if waiting then "Wait for one" else "Take it",item.cost.." cr",function()
			ctx.send("Buy",key)
			book:open("Stores")
		end)
	end
	row("Back","",back)
	local rule=if waiting and not reason then "If someone puts one back it is yours." else limits[key]
	page.notes=if reason then reason.."\n"..rule else rule
end

return Issue
