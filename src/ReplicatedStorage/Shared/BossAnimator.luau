-- Walks a boss imported with Studio's 3D Importer: one MeshPart per bone, each held by a Motor6D "<bone>Motor6D".
-- It reads the angles of the generated <Name>Clips module. That module's own Play() drives Bone objects, which
-- this import does not have. Step it yourself, so a paused run can stop it.
local BossAnimator = {}
BossAnimator.__index = BossAnimator

-- clip is Clips.Walk; scale is the Model:ScaleTo factor, which does not reach Transform positions.
function BossAnimator.new(model: Model, clip, scale: number)
	local joints = {}
	for bone in clip.bones do
		joints[bone] = (model :: any)[bone][bone .. "Motor6D"]
	end
	return setmetatable({ clip = clip, joints = joints, scale = scale, frame = 0 }, BossAnimator)
end

function BossAnimator:Step(dt: number)
	local clip = self.clip
	self.frame = (self.frame + dt * clip.fps) % clip.frames
	local whole, part = math.floor(self.frame), self.frame % 1
	local i, j = whole + 1, (whole + 1) % clip.frames + 1
	for bone, joint in self.joints do
		local from, to = clip.bones[bone][i], clip.bones[bone][j]
		local x = math.rad(from[1] + (to[1] - from[1]) * part)
		local y = math.rad(from[2] + (to[2] - from[2]) * part)
		local z = math.rad(from[3] + (to[3] - from[3]) * part)
		-- The importer turns the Blender rig half around Y, so x and z change sign.
		local cf = CFrame.Angles(0, 0, -z) * CFrame.Angles(0, y, 0) * CFrame.Angles(-x, 0, 0)
		if bone == "hips" then
			local lift = clip.hipsY[i] + (clip.hipsY[j] - clip.hipsY[i]) * part
			cf = CFrame.new(0, lift * self.scale, 0) * cf
		end
		joint.Transform = cf
	end
end

return BossAnimator
