--!strict
-- A handful of physical streaks falling entirely behind the existing glass.
-- Derive them from elapsed time so camera culling never accumulates a backlog.
local Flow={}
local C,A=CFrame.new,CFrame.Angles
local pitch=.106
local tilt=A(0,0,pitch)
local drift=math.tan(pitch)
type Drop={speed:number,phase:number,bias:number,depth:number,length:number,thickness:number}

function Flow.sequence(count:number):{Drop}
	local drops:{Drop}=table.create(count)
	for i=1,count do
		local speed=19+(i*.712679%1)*11
		drops[i]={
			speed=speed,
			phase=i*.382103%1,
			bias=i*.758897%1,
			depth=-.66-(i*.45165%1)*.37,
			length=speed*(.013+.006*(i*.21358%1)),
			thickness=.012+.009*(i*.6543%1),
		}
	end
	return drops
end

function Flow.exposed(glass:CFrame,view:CFrame):boolean
	local v=glass.Position-view.Position
	local d=v.Magnitude
	return d<62 and glass.ZVector:Dot(v)<-.2 and view.LookVector:Dot(v)>.47*d-12.8
end

function Flow.sampler(glass:CFrame,span:Vector3,drops:{Drop})
	local travel=span.Y-.94
	local half=travel*.5
	local w=span.X-1.42
	-- The window axes and wind direction never move. Factor them out of
	-- the inner loop. One transform per streak, no intermediate instances.
	local ox,oy,oz,ux,vx,nx,uy,vy,ny,uz,vz,nz=glass:GetComponents()
	local _,_,_,xx,xy,xz,yx,yy,yz,zx,zy,zz=(glass*tilt):GetComponents()
	return function(out:{CFrame},t:number)
		for i,drop in drops do
			local lane=t*drop.speed/travel+drop.phase
			local pass=math.floor(lane)
			local y=half-(lane-pass)*travel
			local x=((drop.bias+pass*.618034)%1-.5)*w-drift*y
			local z=drop.depth
			out[i]=C(ox+x*ux+y*vx+z*nx,oy+x*uy+y*vy+z*ny,oz+x*uz+y*vz+z*nz,
				xx,xy,xz,yx,yy,yz,zx,zy,zz)
		end
	end
end

return table.freeze(Flow)
