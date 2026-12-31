--!strict
-- Bind pose shared by the sculpt, the skin weights and the animation.
-- Studs, feet at Y=0, facing -Z, +X is its right. Every bind rotation is
-- identity, so a skin matrix is just world * (-position).
-- tools/husk reads this table too. Keep one joint per line in this form.
export type Joint = {name: string, parent: string?, at: Vector3}
local V = Vector3.new
local spine: {Joint} = {
	{name="Hips", at=V(0, 4.15, 0.10)},
	{name="Spine1", parent="Hips", at=V(0, 4.75, 0.14)},
	{name="Spine2", parent="Spine1", at=V(0, 5.45, 0.12)},
	{name="Chest", parent="Spine2", at=V(0, 6.15, 0.02)},
	{name="Neck1", parent="Chest", at=V(0, 6.98, -0.12)},
	{name="Neck2", parent="Neck1", at=V(0, 7.38, -0.30)},
	{name="Head", parent="Neck2", at=V(0, 7.74, -0.44)},
	{name="Jaw", parent="Head", at=V(0, 7.70, -0.58)},
}
-- Authored for the right side. The left mirrors X.
local limbs: {Joint} = {
	{name="Clavicle", parent="Chest", at=V(0.20, 6.78, -0.06)},
	{name="UpperArm", parent="Clavicle", at=V(0.92, 6.72, 0.02)},
	{name="ForeArm", parent="UpperArm", at=V(1.98, 5.02, 0.06)},
	{name="Hand", parent="ForeArm", at=V(3.24, 3.02, -0.06)},
	{name="Finger1A", parent="Hand", at=V(3.42, 2.72, -0.36)},
	{name="Finger1B", parent="Finger1A", at=V(3.56, 2.48, -0.62)},
	{name="Finger2A", parent="Hand", at=V(3.62, 2.44, -0.22)},
	{name="Finger2B", parent="Finger2A", at=V(3.92, 1.96, -0.27)},
	{name="Finger3A", parent="Hand", at=V(3.64, 2.40, -0.06)},
	{name="Finger3B", parent="Finger3A", at=V(3.96, 1.86, -0.06)},
	{name="Finger4A", parent="Hand", at=V(3.61, 2.42, 0.10)},
	{name="Finger4B", parent="Finger4A", at=V(3.90, 1.93, 0.14)},
	{name="Finger5A", parent="Hand", at=V(3.54, 2.50, 0.24)},
	{name="Finger5B", parent="Finger5A", at=V(3.78, 2.10, 0.32)},
	{name="Thigh", parent="Hips", at=V(0.42, 4.02, 0.10)},
	{name="Shin", parent="Thigh", at=V(0.56, 2.08, 0.00)},
	{name="Foot", parent="Shin", at=V(0.62, 0.36, 0.22)},
	{name="Toe", parent="Foot", at=V(0.64, 0.12, -0.36)},
}
local Skeleton = {}
Skeleton.joints = {} :: {Joint}
Skeleton.index = {} :: {[string]: Joint}
local function add(joint: Joint)
	table.insert(Skeleton.joints, joint)
	Skeleton.index[joint.name] = joint
end
for _, joint in spine do add(joint) end
for _, side in {"R", "L"} do
	for _, joint in limbs do
		local parent = joint.parent :: string
		local at = if side == "L" then V(-joint.at.X, joint.at.Y, joint.at.Z) else joint.at
		local shared = parent == "Chest" or parent == "Hips"
		add({name=joint.name..side, parent=if shared then parent else parent..side, at=at})
	end
end
-- Distance between a joint and its parent in the bind pose.
function Skeleton.length(name: string): number
	local joint = Skeleton.index[name]
	local parent = joint and joint.parent and Skeleton.index[joint.parent]
	return if parent then (joint.at-parent.at).Magnitude else 0
end
return table.freeze(Skeleton)
