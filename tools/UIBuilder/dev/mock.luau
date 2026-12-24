--!nocheck
-- Strict mock of the parts of the Roblox client API the UI uses.
-- Unknown classes / properties / enum items and wrongly typed property
-- assignments raise errors just like Roblox does.

local M = {}
M.errors = {}
M.warnings = {}
M.prints = {}
M.now = 0

local function report(kind, msg)
	table.insert(M.errors, kind .. ": " .. tostring(msg))
end

------------------------------------------------------------------
-- typeof
------------------------------------------------------------------
local function rtypeof(v)
	local t = type(v)
	if t == "table" then
		local mt = getmetatable(v)
		if mt and rawget(mt, "__rtype") then return rawget(mt, "__rtype") end
	end
	return t
end
M.typeof = rtypeof

local function newType(name)
	local mt = { __rtype = name }
	return mt
end

------------------------------------------------------------------
-- DATATYPES
------------------------------------------------------------------
local Color3MT = newType("Color3")
local Color3 = {}
local function mkColor(r, g, b)
	return setmetatable({ R = r, G = g, B = b }, Color3MT)
end
Color3MT.__index = function(self, k)
	if k == "Lerp" then
		return function(a, b, t)
			assert(rtypeof(b) == "Color3", "Color3:Lerp expects Color3")
			return mkColor(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
		end
	elseif k == "ToHSV" then
		return function(c)
			local r, g, b = c.R, c.G, c.B
			local mx, mn = math.max(r, g, b), math.min(r, g, b)
			local h, s, v = 0, 0, mx
			local d = mx - mn
			if mx > 0 then s = d / mx end
			if d > 0 then
				if mx == r then h = (g - b) / d % 6
				elseif mx == g then h = (b - r) / d + 2
				else h = (r - g) / d + 4 end
				h = h / 6
			end
			return h, s, v
		end
	elseif k == "ToHex" then
		return function(c) return string.format("%02x%02x%02x", c.R * 255, c.G * 255, c.B * 255) end
	end
	error(tostring(k) .. " is not a valid member of Color3", 2)
end
Color3MT.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
Color3MT.__tostring = function(c) return string.format("%g, %g, %g", c.R, c.G, c.B) end
Color3MT.__newindex = function() error("Color3 is read-only", 2) end
function Color3.new(r, g, b) return mkColor(r or 0, g or 0, b or 0) end
function Color3.fromRGB(r, g, b)
	return mkColor(math.clamp((r or 0) / 255, 0, 1), math.clamp((g or 0) / 255, 0, 1), math.clamp((b or 0) / 255, 0, 1))
end
function Color3.fromHSV(h, s, v)
	h = (h % 1) * 6
	local i = math.floor(h)
	local f = h - i
	local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
	local r, g, b
	if i == 0 then r, g, b = v, t, p
	elseif i == 1 then r, g, b = q, v, p
	elseif i == 2 then r, g, b = p, v, t
	elseif i == 3 then r, g, b = p, q, v
	elseif i == 4 then r, g, b = t, p, v
	else r, g, b = v, p, q end
	return mkColor(r, g, b)
end
function Color3.fromHex(hex)
	hex = hex:gsub("#", "")
	return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end
function Color3.toHSV(c) return c:ToHSV() end

-- UDim
local UDimMT = newType("UDim")
local UDim = {}
local function mkUDim(s, o) return setmetatable({ Scale = s or 0, Offset = o or 0 }, UDimMT) end
UDimMT.__index = function(_, k) error(tostring(k) .. " is not a valid member of UDim", 2) end
UDimMT.__add = function(a, b) return mkUDim(a.Scale + b.Scale, a.Offset + b.Offset) end
UDimMT.__sub = function(a, b) return mkUDim(a.Scale - b.Scale, a.Offset - b.Offset) end
UDimMT.__unm = function(a) return mkUDim(-a.Scale, -a.Offset) end
UDimMT.__eq = function(a, b) return a.Scale == b.Scale and a.Offset == b.Offset end
UDimMT.__tostring = function(u) return u.Scale .. ", " .. u.Offset end
function UDim.new(s, o)
	assert(s == nil or type(s) == "number", "UDim.new expects numbers")
	return mkUDim(s, o)
end

-- UDim2
local UDim2MT = newType("UDim2")
local UDim2 = {}
local function mkUDim2(x, y) return setmetatable({ X = x, Y = y }, UDim2MT) end
UDim2MT.__index = function(self, k)
	if k == "Width" then return rawget(self, "X") end
	if k == "Height" then return rawget(self, "Y") end
	if k == "Lerp" then
		return function(a, b, t)
			return UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t,
				a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t)
		end
	end
	error(tostring(k) .. " is not a valid member of UDim2", 2)
end
UDim2MT.__add = function(a, b)
	assert(rtypeof(b) == "UDim2" and rtypeof(a) == "UDim2", "UDim2 + needs UDim2")
	return mkUDim2(a.X + b.X, a.Y + b.Y)
end
UDim2MT.__sub = function(a, b)
	assert(rtypeof(b) == "UDim2" and rtypeof(a) == "UDim2", "UDim2 - needs UDim2")
	return mkUDim2(a.X - b.X, a.Y - b.Y)
end
UDim2MT.__unm = function(a) return mkUDim2(-a.X, -a.Y) end
UDim2MT.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
UDim2MT.__tostring = function(u) return "{" .. tostring(u.X) .. "}, {" .. tostring(u.Y) .. "}" end
function UDim2.new(a, b, c, d)
	if rtypeof(a) == "UDim" then
		assert(rtypeof(b) == "UDim", "UDim2.new(UDim, UDim)")
		return mkUDim2(a, b)
	end
	for _, v in ipairs({ a or 0, b or 0, c or 0, d or 0 }) do
		assert(type(v) == "number", "UDim2.new expects numbers, got " .. rtypeof(v))
	end
	return mkUDim2(mkUDim(a or 0, b or 0), mkUDim(c or 0, d or 0))
end
function UDim2.fromScale(x, y)
	assert(type(x or 0) == "number" and type(y or 0) == "number", "UDim2.fromScale expects numbers")
	return UDim2.new(x or 0, 0, y or 0, 0)
end
function UDim2.fromOffset(x, y)
	assert(type(x or 0) == "number" and type(y or 0) == "number", "UDim2.fromOffset expects numbers")
	return UDim2.new(0, x or 0, 0, y or 0)
end

-- Vector2
local Vector2MT = newType("Vector2")
local Vector2 = {}
local function mkV2(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, Vector2MT) end
Vector2MT.__index = function(self, k)
	if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2) end
	if k == "Unit" then local m = math.sqrt(self.X ^ 2 + self.Y ^ 2); return m > 0 and mkV2(self.X / m, self.Y / m) or mkV2() end
	if k == "Lerp" then return function(a, b, t) return mkV2(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end end
	if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y end end
	if k == "Min" then return function(a, b) return mkV2(math.min(a.X, b.X), math.min(a.Y, b.Y)) end end
	if k == "Max" then return function(a, b) return mkV2(math.max(a.X, b.X), math.max(a.Y, b.Y)) end end
	error(tostring(k) .. " is not a valid member of Vector2", 2)
end
local function v2op(f)
	return function(a, b)
		if type(a) == "number" then a = mkV2(a, a) end
		if type(b) == "number" then b = mkV2(b, b) end
		return mkV2(f(a.X, b.X), f(a.Y, b.Y))
	end
end
Vector2MT.__add = v2op(function(a, b) return a + b end)
Vector2MT.__sub = v2op(function(a, b) return a - b end)
Vector2MT.__mul = v2op(function(a, b) return a * b end)
Vector2MT.__div = v2op(function(a, b) return a / b end)
Vector2MT.__unm = function(a) return mkV2(-a.X, -a.Y) end
Vector2MT.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
Vector2MT.__tostring = function(v) return v.X .. ", " .. v.Y end
function Vector2.new(x, y) return mkV2(x, y) end
Vector2.zero = mkV2(0, 0)
Vector2.one = mkV2(1, 1)

-- Vector3
local Vector3MT = newType("Vector3")
local Vector3 = {}
local function mkV3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3MT) end
Vector3MT.__index = function(self, k)
	if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) end
	if k == "Unit" then
		local m = math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
		return m > 0 and mkV3(self.X / m, self.Y / m, self.Z / m) or mkV3()
	end
	if k == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
	if k == "Cross" then
		return function(a, b) return mkV3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
	end
	if k == "Abs" then return function(a) return mkV3(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end end
	if k == "Max" then return function(a, b) return mkV3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end end
	if k == "Min" then return function(a, b) return mkV3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end end
	error(tostring(k) .. " is not a valid member of Vector3", 2)
end
local function v3op(f)
	return function(a, b)
		if type(a) == "number" then a = mkV3(a, a, a) end
		if type(b) == "number" then b = mkV3(b, b, b) end
		return mkV3(f(a.X, b.X), f(a.Y, b.Y), f(a.Z, b.Z))
	end
end
Vector3MT.__add = v3op(function(a, b) return a + b end)
Vector3MT.__sub = v3op(function(a, b) return a - b end)
Vector3MT.__mul = v3op(function(a, b) return a * b end)
Vector3MT.__div = v3op(function(a, b) return a / b end)
Vector3MT.__unm = function(a) return mkV3(-a.X, -a.Y, -a.Z) end
Vector3MT.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
Vector3MT.__tostring = function(v) return v.X .. ", " .. v.Y .. ", " .. v.Z end
function Vector3.new(x, y, z) return mkV3(x, y, z) end
Vector3.zero = mkV3(0, 0, 0)
Vector3.one = mkV3(1, 1, 1)
Vector3.xAxis = mkV3(1, 0, 0)
Vector3.yAxis = mkV3(0, 1, 0)
Vector3.zAxis = mkV3(0, 0, 1)

-- CFrame (position + 3x3 rotation, row-major)
local CFrameMT = newType("CFrame")
local CFrame = {}
local function mkCF(p, r)
	return setmetatable({ _p = p, _r = r }, CFrameMT)
end
local IDENT = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function mulR(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 0, 2 do
			r[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return r
end
local function rotV(r, v)
	return mkV3(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z)
end
local function transR(r) return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] } end
CFrameMT.__index = function(self, k)
	local r, p = rawget(self, "_r"), rawget(self, "_p")
	if k == "Position" or k == "p" then return p end
	if k == "X" then return p.X end
	if k == "Y" then return p.Y end
	if k == "Z" then return p.Z end
	if k == "LookVector" then return mkV3(-r[3], -r[6], -r[9]) end
	if k == "RightVector" then return mkV3(r[1], r[4], r[7]) end
	if k == "UpVector" then return mkV3(r[2], r[5], r[8]) end
	if k == "Rotation" then return mkCF(mkV3(), r) end
	if k == "Inverse" then
		return function(c)
			local rt = transR(c._r)
			return mkCF(-rotV(rt, c._p), rt)
		end
	end
	if k == "PointToObjectSpace" then return function(c, v) return rotV(transR(c._r), v - c._p) end end
	if k == "PointToWorldSpace" then return function(c, v) return rotV(c._r, v) + c._p end end
	if k == "VectorToWorldSpace" then return function(c, v) return rotV(c._r, v) end end
	if k == "VectorToObjectSpace" then return function(c, v) return rotV(transR(c._r), v) end end
	if k == "ToWorldSpace" then return function(c, o) return c * o end end
	if k == "ToObjectSpace" then return function(c, o) return c:Inverse() * o end end
	if k == "Lerp" then return function(a, b, t) return mkCF(a._p + (b._p - a._p) * t, b._r) end end
	if k == "GetComponents" then
		return function(c) return p.X, p.Y, p.Z, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9] end
	end
	if k == "ToEulerAnglesXYZ" or k == "ToOrientation" then return function() return 0, 0, 0 end end
	error(tostring(k) .. " is not a valid member of CFrame", 2)
end
CFrameMT.__mul = function(a, b)
	if rtypeof(b) == "Vector3" then return rotV(a._r, b) + a._p end
	return mkCF(rotV(a._r, b._p) + a._p, mulR(a._r, b._r))
end
CFrameMT.__add = function(a, v) return mkCF(a._p + v, a._r) end
CFrameMT.__sub = function(a, v) return mkCF(a._p - v, a._r) end
CFrameMT.__tostring = function(c) return tostring(c._p) end
function CFrame.new(a, b, c, ...)
	if a == nil then return mkCF(mkV3(), IDENT) end
	if rtypeof(a) == "Vector3" and rtypeof(b) == "Vector3" then
		return CFrame.lookAt(a, b)
	end
	if rtypeof(a) == "Vector3" then return mkCF(a, IDENT) end
	local rest = { ... }
	if #rest == 9 then return mkCF(mkV3(a, b, c), rest) end
	return mkCF(mkV3(a, b, c), IDENT)
end
function CFrame.lookAt(pos, target, up)
	up = up or mkV3(0, 1, 0)
	local f = (target - pos).Unit
	if f.Magnitude == 0 then return mkCF(pos, IDENT) end
	local rgt = f:Cross(up).Unit
	if rgt.Magnitude == 0 then rgt = mkV3(1, 0, 0) end
	local u = rgt:Cross(f)
	return mkCF(pos, { rgt.X, u.X, -f.X, rgt.Y, u.Y, -f.Y, rgt.Z, u.Z, -f.Z })
end
function CFrame.Angles(rx, ry, rz)
	local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
	local X = { 1, 0, 0, 0, cx, -sx, 0, sx, cx }
	local Y = { cy, 0, sy, 0, 1, 0, -sy, 0, cy }
	local Z = { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }
	return mkCF(mkV3(), mulR(mulR(X, Y), Z))
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromOrientation(rx, ry, rz) return CFrame.Angles(rx, ry, rz) end
function CFrame.fromAxisAngle(_, a) return CFrame.Angles(0, a, 0) end
CFrame.identity = mkCF(mkV3(), IDENT)

-- Rect
local RectMT = newType("Rect")
local Rect = {}
RectMT.__index = function(self, k)
	if k == "Width" then return self.Max.X - self.Min.X end
	if k == "Height" then return self.Max.Y - self.Min.Y end
	error(tostring(k) .. " is not a valid member of Rect", 2)
end
function Rect.new(a, b, c, d)
	if rtypeof(a) == "Vector2" then return setmetatable({ Min = a, Max = b }, RectMT) end
	for _, v in ipairs({ a, b, c, d }) do assert(type(v) == "number", "Rect.new expects numbers") end
	return setmetatable({ Min = mkV2(a, b), Max = mkV2(c, d) }, RectMT)
end

-- Sequences
local NSKMT = newType("NumberSequenceKeypoint")
NSKMT.__index = function(_, k) error(tostring(k) .. " is not a valid member of NumberSequenceKeypoint", 2) end
local NumberSequenceKeypoint = {}
function NumberSequenceKeypoint.new(t, v, e)
	assert(type(t) == "number" and type(v) == "number", "NumberSequenceKeypoint.new(time, value)")
	return setmetatable({ Time = t, Value = v, Envelope = e or 0 }, NSKMT)
end
local CSKMT = newType("ColorSequenceKeypoint")
CSKMT.__index = function(_, k) error(tostring(k) .. " is not a valid member of ColorSequenceKeypoint", 2) end
local ColorSequenceKeypoint = {}
function ColorSequenceKeypoint.new(t, c)
	assert(type(t) == "number" and rtypeof(c) == "Color3", "ColorSequenceKeypoint.new(time, Color3)")
	return setmetatable({ Time = t, Value = c }, CSKMT)
end
local function checkKeys(kind, kps)
	assert(#kps >= 2, kind .. ": requires at least 2 keypoints")
	assert(#kps <= 20, kind .. ": too many keypoints (" .. #kps .. ", max 20)")
	assert(kps[1].Time == 0, kind .. ": first keypoint must be at time 0")
	assert(math.abs(kps[#kps].Time - 1) < 1e-9, kind .. ": last keypoint must be at time 1")
	for i = 2, #kps do
		assert(kps[i].Time >= kps[i - 1].Time, kind .. ": keypoints must be ordered by time")
	end
end
local NSMT = newType("NumberSequence")
local NumberSequence = {}
function NumberSequence.new(a, b)
	local kps
	if type(a) == "number" then
		kps = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b or a) }
	else
		assert(type(a) == "table", "NumberSequence.new expects keypoints")
		kps = a
		for _, k in ipairs(kps) do assert(rtypeof(k) == "NumberSequenceKeypoint", "NumberSequence.new: bad keypoint") end
	end
	checkKeys("NumberSequence", kps)
	return setmetatable({ Keypoints = kps }, NSMT)
end
local CSMT = newType("ColorSequence")
local ColorSequence = {}
function ColorSequence.new(a, b)
	local kps
	if rtypeof(a) == "Color3" then
		kps = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) }
	else
		assert(type(a) == "table", "ColorSequence.new expects keypoints")
		kps = a
		for _, k in ipairs(kps) do assert(rtypeof(k) == "ColorSequenceKeypoint", "ColorSequence.new: bad keypoint") end
	end
	checkKeys("ColorSequence", kps)
	return setmetatable({ Keypoints = kps }, CSMT)
end
local NRMT = newType("NumberRange")
local NumberRange = {}
function NumberRange.new(a, b) return setmetatable({ Min = a, Max = b or a }, NRMT) end

------------------------------------------------------------------
-- ENUMS
------------------------------------------------------------------
local EnumItemMT = newType("EnumItem")
EnumItemMT.__tostring = function(e) return "Enum." .. e.EnumType.Name .. "." .. e.Name end
EnumItemMT.__index = function(_, k) error(tostring(k) .. " is not a valid member of EnumItem", 2) end
local EnumTypeMT = newType("Enum")
local KNOWN = {
	Font = "Legacy Arial ArialBold SourceSans SourceSansBold SourceSansSemibold SourceSansLight SourceSansItalic Bodoni Garamond Cartoon Code Highway SciFi Arcade Fantasy Antique Gotham GothamMedium GothamBold GothamBlack GothamSemibold AmaticSC Bangers Creepster DenkOne Fondamento FredokaOne GrenzeGotisch IndieFlower JosefinSans Jura Kalam LuckiestGuy Merriweather Michroma Nunito Oswald PatrickHand PermanentMarker Roboto RobotoCondensed RobotoMono Sarpanch SpecialElite TitilliumWeb Ubuntu BuilderSans BuilderSansMedium BuilderSansBold BuilderSansExtraBold Arimo ArimoBold Unknown",
	FontWeight = "Thin ExtraLight Light Regular Medium SemiBold Bold ExtraBold Heavy",
	FontStyle = "Normal Italic",
	TextXAlignment = "Left Center Right",
	TextYAlignment = "Top Center Bottom",
	EasingDirection = "In Out InOut",
	EasingStyle = "Linear Sine Back Quad Quart Quint Bounce Elastic Exponential Circular Cubic",
	SortOrder = "Name Custom LayoutOrder",
	ApplyStrokeMode = "Contextual Border",
	LineJoinMode = "Round Bevel Miter",
	ScaleType = "Stretch Slice Tile Fit Crop",
	AutomaticSize = "None X Y XY",
	ScrollingDirection = "X Y XY",
	HorizontalAlignment = "Center Left Right",
	VerticalAlignment = "Center Top Bottom",
	FillDirection = "Horizontal Vertical",
	DominantAxis = "Width Height",
	AspectType = "FitWithinMaxSize ScaleWithParentSize",
	UserInputType = "MouseButton1 MouseButton2 MouseButton3 MouseWheel MouseMovement Touch Keyboard Focus Accelerometer Gyro Gamepad1 Gamepad2 TextInput InputMethod None",
	UserInputState = "Begin Change End Cancel None",
	TextTruncate = "None AtEnd SplitWord",
	ZIndexBehavior = "Global Sibling",
	ThumbnailType = "HeadShot AvatarBust AvatarThumbnail",
	ThumbnailSize = "Size48x48 Size60x60 Size100x100 Size150x150 Size180x180 Size352x352 Size420x420",
	SizeConstraint = "RelativeXY RelativeXX RelativeYY",
	BorderMode = "Outline Middle Inset",
	ElasticBehavior = "WhenScrollable Always Never",
	ScrollBarInset = "None ScrollBar Always",
	VerticalScrollBarPosition = "Right Left",
	StartCorner = "TopLeft TopRight BottomLeft BottomRight",
	ResamplerMode = "Default Pixelated",
	ButtonStyle = "Custom RobloxButtonDefault RobloxButton RobloxRoundButton RobloxRoundDefaultButton RobloxRoundDropdownButton",
	FrameStyle = "Custom ChatBlue RobloxSquare RobloxRound ChatGreen ChatRed DropShadow",
	TextDirection = "Auto LeftToRight RightToLeft",
	ScreenInsets = "None DeviceSafeInsets CoreUISafeInsets TopbarSafeInsets",
	SafeAreaCompatibility = "None FullscreenExtension",
	RollOffMode = "Inverse Linear InverseTapered LinearSquare",
	Material = "Plastic SmoothPlastic Neon Wood Metal Glass ForceField Concrete",
	PartType = "Ball Block Cylinder Wedge CornerWedge",
	HumanoidRigType = "R6 R15",
	CameraType = "Custom Scriptable Fixed Attach Follow Track Watch",
	KeyCode = "E F Q R Escape Tab Return Space LeftShift ButtonA ButtonB ButtonX ButtonY Unknown",
	AnimationPriority = "Core Idle Movement Action Action2 Action3 Action4",
	HighlightDepthMode = "AlwaysOnTop Occluded",
	ProximityPromptStyle = "Default Custom",
	ProximityPromptExclusivity = "OnePerButton OneGlobally AlwaysShow",
	ProximityPromptInputType = "Keyboard Gamepad Touch",
	TweenStatus = "Canceled Completed",
	PlaybackState = "Begin Delayed Playing Paused Completed Cancelled",
	MouseBehavior = "Default LockCenter LockCurrentPosition",
	TextInputType = "Default Number",
	AutoSkin = "Disabled AutoSkin AutoNonFilter",
	ModifierKey = "Shift Ctrl Alt Meta",
}
local Enum = {}
local enumTypes = {}
local function getEnumType(name)
	if enumTypes[name] then return enumTypes[name] end
	local et = setmetatable({ Name = name, _items = {}, _strict = KNOWN[name] ~= nil }, EnumTypeMT)
	if KNOWN[name] then
		local i = 0
		for item in string.gmatch(KNOWN[name], "%S+") do
			et._items[item] = setmetatable({ Name = item, Value = i, EnumType = et }, EnumItemMT)
			i += 1
		end
	end
	enumTypes[name] = et
	return et
end
EnumTypeMT.__index = function(et, k)
	if k == "GetEnumItems" then
		return function()
			local list = {}
			for _, v in pairs(rawget(et, "_items")) do table.insert(list, v) end
			table.sort(list, function(a, b) return a.Value < b.Value end)
			return list
		end
	end
	local items = rawget(et, "_items")
	if items[k] then return items[k] end
	if rawget(et, "_strict") then
		error(tostring(k) .. " is not a valid member of \"Enum." .. rawget(et, "Name") .. "\"", 2)
	end
	local n = 0
	for _ in pairs(items) do n += 1 end
	items[k] = setmetatable({ Name = k, Value = n, EnumType = et }, EnumItemMT)
	return items[k]
end
EnumTypeMT.__tostring = function(et) return rawget(et, "Name") end
setmetatable(Enum, { __index = function(_, k) return getEnumType(k) end })

------------------------------------------------------------------
-- MISC DATATYPES
------------------------------------------------------------------
local TweenInfoMT = newType("TweenInfo")
TweenInfoMT.__index = function(_, k) error(tostring(k) .. " is not a valid member of TweenInfo", 2) end
local TweenInfo = {}
function TweenInfo.new(t, style, dir, rep, rev, delay)
	if style ~= nil then assert(rtypeof(style) == "EnumItem" and style.EnumType.Name == "EasingStyle", "TweenInfo: bad EasingStyle") end
	if dir ~= nil then assert(rtypeof(dir) == "EnumItem" and dir.EnumType.Name == "EasingDirection", "TweenInfo: bad EasingDirection") end
	return setmetatable({
		Time = t or 1, EasingStyle = style or Enum.EasingStyle.Quad, EasingDirection = dir or Enum.EasingDirection.Out,
		RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0,
	}, TweenInfoMT)
end

local FontMT = newType("Font")
FontMT.__index = function(_, k) error(tostring(k) .. " is not a valid member of Font", 2) end
local Font = {}
local function mkFont(family, weight, style)
	assert(type(family) == "string", "Font.new: family must be a string")
	if weight ~= nil then assert(rtypeof(weight) == "EnumItem" and weight.EnumType.Name == "FontWeight", "Font.new: bad weight") end
	return setmetatable({ Family = family, Weight = weight or Enum.FontWeight.Regular, Style = style or Enum.FontStyle.Normal }, FontMT)
end
Font.new = mkFont
local ENUM_FAMILY = {
	GothamBlack = { "GothamSSm", "Heavy" }, GothamBold = { "GothamSSm", "Bold" }, Gotham = { "GothamSSm", "Regular" },
	GothamMedium = { "GothamSSm", "Medium" }, GothamSemibold = { "GothamSSm", "SemiBold" },
	SourceSans = { "SourceSansPro", "Regular" }, SourceSansBold = { "SourceSansPro", "Bold" },
	Legacy = { "LegacyArial", "Regular" }, Arial = { "Arial", "Regular" }, ArialBold = { "Arial", "Bold" },
}
function Font.fromEnum(e)
	assert(rtypeof(e) == "EnumItem" and e.EnumType.Name == "Font", "Font.fromEnum expects Enum.Font")
	local fam = ENUM_FAMILY[e.Name]
	if fam then return mkFont("rbxasset://fonts/families/" .. fam[1] .. ".json", Enum.FontWeight[fam[2]]) end
	return mkFont("rbxasset://fonts/families/" .. e.Name .. ".json", Enum.FontWeight.Regular)
end
function Font.fromName(name, w, s) return mkFont("rbxasset://fonts/families/" .. name .. ".json", w, s) end
local function enumFromFont(f)
	for name, fam in pairs(ENUM_FAMILY) do
		if f.Family:find(fam[1], 1, true) and f.Weight.Name == fam[2] then return Enum.Font[name] end
	end
	local base = f.Family:match("families/(.-)%.json")
	if base and f.Weight.Name == "Regular" then
		local ok, e = pcall(function() return Enum.Font[base] end)
		if ok then return e end
	end
	return Enum.Font.Unknown
end

local RandomMT = newType("Random")
local RandomLib = {}
function RandomLib.new(seed)
	local r = { _s = seed or 1 }
	return setmetatable(r, { __rtype = "Random", __index = {
		NextNumber = function(self, a, b) a = a or 0; b = b or 1; return a + (b - a) * math.random() end,
		NextInteger = function(self, a, b) return math.random(a, b) end,
	} })
end

M.types = {
	Color3 = Color3, UDim = UDim, UDim2 = UDim2, Vector2 = Vector2, Vector3 = Vector3, CFrame = CFrame,
	Rect = Rect, NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint,
	ColorSequence = ColorSequence, ColorSequenceKeypoint = ColorSequenceKeypoint, NumberRange = NumberRange,
	Enum = Enum, TweenInfo = TweenInfo, Font = Font, Random = RandomLib,
}

------------------------------------------------------------------
-- SCHEDULER (simulated time)
------------------------------------------------------------------
local deferQ = {}
local timers = {}
local cancelled = setmetatable({}, { __mode = "k" })

local function resume(co, ...)
	if cancelled[co] then return end
	if coroutine.status(co) == "dead" then return end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		report("error", debug.traceback(co, tostring(err)))
	end
end
M.resume = resume

local function toThread(f)
	if type(f) == "thread" then return f end
	assert(type(f) == "function", "task: expected function or thread, got " .. type(f))
	return coroutine.create(f)
end

local task = {}
function task.spawn(f, ...)
	local co = toThread(f)
	resume(co, ...)
	return co
end
function task.defer(f, ...)
	local co = toThread(f)
	table.insert(deferQ, { co = co, args = table.pack(...) })
	return co
end
function task.delay(t, f, ...)
	local co = toThread(f)
	table.insert(timers, { at = M.now + (t or 0), co = co, args = table.pack(...) })
	return co
end
function task.wait(t)
	local co = coroutine.running()
	local start = M.now
	table.insert(timers, { at = M.now + math.max(t or 0, 1 / 60), co = co, args = table.pack(), wait = true })
	coroutine.yield()
	return M.now - start
end
function task.cancel(co) cancelled[co] = true end
function task.synchronize() end
function task.desynchronize() end
M.task = task

function M.runDeferred()
	local guard = 0
	while #deferQ > 0 and guard < 100000 do
		local q = deferQ
		deferQ = {}
		for _, e in ipairs(q) do resume(e.co, table.unpack(e.args, 1, e.args.n)) end
		guard += 1
	end
end

function M.runTimers()
	local due = {}
	local rest = {}
	for _, tmr in ipairs(timers) do
		if tmr.at <= M.now + 1e-9 then table.insert(due, tmr) else table.insert(rest, tmr) end
	end
	timers = rest
	table.sort(due, function(a, b) return a.at < b.at end)
	for _, tmr in ipairs(due) do
		if tmr.wait then resume(tmr.co, M.now - tmr.at) else resume(tmr.co, table.unpack(tmr.args, 1, tmr.args.n)) end
	end
	M.runDeferred()
end

------------------------------------------------------------------
-- SIGNALS
------------------------------------------------------------------
local SignalMT = newType("RBXScriptSignal")
local ConnMT = newType("RBXScriptConnection")
ConnMT.__index = function(self, k)
	if k == "Disconnect" then return function(c) rawset(c, "Connected", false) end end
	error(tostring(k) .. " is not a valid member of RBXScriptConnection", 2)
end
local SignalMethods = {}
function SignalMethods.Connect(sig, fn)
	assert(type(fn) == "function", "Connect expects a function")
	local c = setmetatable({ Connected = true, _fn = fn }, ConnMT)
	table.insert(sig._conns, c)
	return c
end
function SignalMethods.Once(sig, fn)
	local c
	c = SignalMethods.Connect(sig, function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end
SignalMethods.connect = SignalMethods.Connect
function SignalMethods.Wait(sig)
	local co = coroutine.running()
	table.insert(sig._waiters, co)
	return coroutine.yield()
end
SignalMT.__index = function(_, k)
	if SignalMethods[k] then return SignalMethods[k] end
	error(tostring(k) .. " is not a valid member of RBXScriptSignal", 2)
end
local function newSignal(name)
	return setmetatable({ _conns = {}, _waiters = {}, _name = name }, SignalMT)
end
local function fire(sig, ...)
	if not sig then return end
	local conns = table.clone(sig._conns)
	for _, c in ipairs(conns) do
		if c.Connected then task.spawn(c._fn, ...) end
	end
	local w = sig._waiters
	sig._waiters = {}
	for _, co in ipairs(w) do resume(co, ...) end
end
M.newSignal = newSignal
M.fire = fire

------------------------------------------------------------------
-- CLASSES
------------------------------------------------------------------
local INSTREF = setmetatable({}, { __tostring = function() return "<InstanceRef>" end })
local ANY = setmetatable({}, { __tostring = function() return "<Any>" end })
local RO = {}   -- read-only marker table: RO[name] = true per class

local classes = {}
local function E(e, i) return Enum[e][i] end
local function C3(r, g, b) return Color3.new(r, g, b) end

local function defclass(name, super, props, events, methods, opts)
	local def = {
		name = name, super = super and classes[super] or nil,
		props = props or {}, events = events or {}, methods = methods or {},
		ro = (opts and opts.ro) or {}, creatable = not (opts and opts.service),
		abstract = opts and opts.abstract,
	}
	classes[name] = def
	return def
end

local function lookupProp(def, k)
	while def do
		local v = def.props[k]
		if v ~= nil then return v, def end
		def = def.super
	end
	return nil
end
local function lookupEvent(def, k)
	while def do
		if def.events[k] then return true end
		def = def.super
	end
	return false
end
local function lookupMethod(def, k)
	while def do
		if def.methods[k] then return def.methods[k] end
		def = def.super
	end
	return nil
end
local function isRO(def, k)
	while def do
		if def.ro[k] then return true end
		def = def.super
	end
	return false
end
local function isA(def, cls)
	while def do
		if def.name == cls then return true end
		def = def.super
	end
	return false
end

-- Instance
defclass("Instance", nil, { Name = "Instance", Archivable = true, ClassName = "" }, {
	Changed = true, ChildAdded = true, ChildRemoved = true, DescendantAdded = true, DescendantRemoving = true,
	AncestryChanged = true, Destroying = true, AttributeChanged = true,
}, {}, { ro = { ClassName = true }, abstract = true })

defclass("GuiBase2d", "Instance", {
	AbsoluteSize = Vector2.zero, AbsolutePosition = Vector2.zero, AbsoluteRotation = 0, AutoLocalize = true,
}, {}, {}, { ro = { AbsoluteSize = true, AbsolutePosition = true, AbsoluteRotation = true }, abstract = true })

local GUIOBJ = {
	Active = false, AnchorPoint = Vector2.zero, AutomaticSize = E("AutomaticSize", "None"),
	BackgroundColor3 = C3(1, 1, 1), BackgroundTransparency = 0, BorderColor3 = C3(0.1, 0.16, 0.2),
	BorderMode = E("BorderMode", "Outline"), BorderSizePixel = 1, ClipsDescendants = false, Interactable = true,
	LayoutOrder = 0, Position = UDim2.new(), Rotation = 0, Selectable = false, Size = UDim2.new(),
	SizeConstraint = E("SizeConstraint", "RelativeXY"), Visible = true, ZIndex = 1, Transparency = 0,
	SelectionOrder = 0, NextSelectionDown = INSTREF, NextSelectionUp = INSTREF,
	NextSelectionLeft = INSTREF, NextSelectionRight = INSTREF, SelectionImageObject = INSTREF,
}
defclass("GuiObject", "GuiBase2d", GUIOBJ, {
	MouseEnter = true, MouseLeave = true, MouseMoved = true, InputBegan = true, InputEnded = true,
	InputChanged = true, TouchTap = true, TouchLongPress = true, TouchPan = true, SelectionGained = true, SelectionLost = true,
}, {}, { abstract = true })
defclass("Frame", "GuiObject", { Style = E("FrameStyle", "Custom") })
defclass("CanvasGroup", "GuiObject", { GroupTransparency = 0, GroupColor3 = C3(1, 1, 1) })
defclass("ScrollingFrame", "GuiObject", {
	CanvasSize = UDim2.new(0, 0, 2, 0), CanvasPosition = Vector2.zero, AutomaticCanvasSize = E("AutomaticSize", "None"),
	ScrollBarThickness = 12, ScrollBarImageColor3 = C3(1, 1, 1), ScrollBarImageTransparency = 0,
	ScrollingDirection = E("ScrollingDirection", "XY"), ScrollingEnabled = true, ElasticBehavior = E("ElasticBehavior", "WhenScrollable"),
	VerticalScrollBarInset = E("ScrollBarInset", "None"), HorizontalScrollBarInset = E("ScrollBarInset", "None"),
	VerticalScrollBarPosition = E("VerticalScrollBarPosition", "Right"),
	TopImage = "", MidImage = "", BottomImage = "",
	AbsoluteWindowSize = Vector2.zero, AbsoluteCanvasSize = Vector2.zero,
}, {}, {}, { ro = { AbsoluteWindowSize = true, AbsoluteCanvasSize = true } })

local TEXT = {
	Text = "", TextColor3 = C3(0.1, 0.1, 0.1), TextTransparency = 0, TextSize = 14, TextScaled = false,
	TextWrapped = false, TextXAlignment = E("TextXAlignment", "Center"), TextYAlignment = E("TextYAlignment", "Center"),
	Font = E("Font", "Legacy"), FontFace = Font.new("rbxasset://fonts/families/LegacyArial.json"),
	TextStrokeColor3 = C3(0, 0, 0), TextStrokeTransparency = 1, TextTruncate = E("TextTruncate", "None"),
	RichText = false, LineHeight = 1, MaxVisibleGraphemes = -1, TextBounds = Vector2.zero, TextFits = true,
	ContentText = "", TextDirection = E("TextDirection", "Auto"), LocalizedText = "",
}
local TEXT_RO = { TextBounds = true, TextFits = true, ContentText = true, LocalizedText = true }
local function merge(a, b)
	local r = {}
	for k, v in pairs(a) do r[k] = v end
	for k, v in pairs(b or {}) do r[k] = v end
	return r
end
local IMAGE = {
	Image = "", ImageColor3 = C3(1, 1, 1), ImageTransparency = 0, ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.zero,
	ScaleType = E("ScaleType", "Stretch"), SliceCenter = Rect.new(0, 0, 0, 0), SliceScale = 1,
	TileSize = UDim2.fromScale(1, 1), ResampleMode = E("ResamplerMode", "Default"), IsLoaded = true,
}
defclass("TextLabel", "GuiObject", TEXT, {}, {}, { ro = TEXT_RO })
defclass("GuiButton", "GuiObject", { AutoButtonColor = true, Modal = false, Selected = false, Style = E("ButtonStyle", "Custom") }, {
	Activated = true, MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true,
	MouseButton2Click = true, MouseButton2Down = true, MouseButton2Up = true,
}, {}, { abstract = true })
defclass("TextButton", "GuiButton", TEXT, {}, {}, { ro = TEXT_RO })
defclass("TextBox", "GuiObject", merge(TEXT, {
	PlaceholderText = "", PlaceholderColor3 = C3(0.7, 0.7, 0.7), ClearTextOnFocus = true, MultiLine = false,
	TextEditable = true, CursorPosition = 1, SelectionStart = -1, ShowNativeInput = true, TextInputType = E("TextInputType", "Default"),
}), { FocusLost = true, Focused = true, ReturnPressedFromOnScreenKeyboard = true }, {
	CaptureFocus = function() end, ReleaseFocus = function() end, IsFocused = function() return false end,
}, { ro = TEXT_RO })
defclass("ImageLabel", "GuiObject", IMAGE, {}, {}, { ro = { IsLoaded = true } })
defclass("ImageButton", "GuiButton", merge(IMAGE, { HoverImage = "", PressedImage = "" }), {}, {}, { ro = { IsLoaded = true } })
defclass("ViewportFrame", "GuiObject", {
	CurrentCamera = INSTREF, ImageColor3 = C3(1, 1, 1), ImageTransparency = 0, Ambient = C3(0.78, 0.78, 0.78),
	LightColor = C3(0.55, 0.55, 0.55), LightDirection = Vector3.new(-1, -1, -1),
})
defclass("LayerCollector", "GuiBase2d", { Enabled = true, ResetOnSpawn = true, ZIndexBehavior = E("ZIndexBehavior", "Global") }, {}, {}, { abstract = true })
defclass("ScreenGui", "LayerCollector", {
	DisplayOrder = 0, IgnoreGuiInset = false, ScreenInsets = E("ScreenInsets", "CoreUISafeInsets"),
	SafeAreaCompatibility = E("SafeAreaCompatibility", "FullscreenExtension"), ClipToDeviceSafeArea = true,
})
defclass("BillboardGui", "LayerCollector", {
	Adornee = INSTREF, AlwaysOnTop = false, Size = UDim2.new(), StudsOffset = Vector3.zero, StudsOffsetWorldSpace = Vector3.zero,
	MaxDistance = math.huge, LightInfluence = 1, ExtentsOffset = Vector3.zero, SizeOffset = Vector2.zero, ClipsDescendants = false,
})
defclass("SurfaceGui", "LayerCollector", { Adornee = INSTREF, AlwaysOnTop = false, CanvasSize = Vector2.new(800, 600), LightInfluence = 1 })

defclass("UIComponent", "Instance", {}, {}, {}, { abstract = true })
defclass("UIBase", "UIComponent", {}, {}, {}, { abstract = true })
defclass("UICorner", "UIComponent", { CornerRadius = UDim.new(0, 8) })
defclass("UIStroke", "UIComponent", {
	ApplyStrokeMode = E("ApplyStrokeMode", "Contextual"), Color = C3(0, 0, 0), Enabled = true,
	LineJoinMode = E("LineJoinMode", "Round"), Thickness = 1, Transparency = 0,
})
defclass("UIGradient", "UIComponent", {
	Color = ColorSequence.new(C3(1, 1, 1)), Enabled = true, Offset = Vector2.zero, Rotation = 0,
	Transparency = NumberSequence.new(0),
})
defclass("UIScale", "UIComponent", { Scale = 1 })
defclass("UIPadding", "UIComponent", {
	PaddingTop = UDim.new(), PaddingBottom = UDim.new(), PaddingLeft = UDim.new(), PaddingRight = UDim.new(),
})
defclass("UIConstraint", "UIComponent", {}, {}, {}, { abstract = true })
defclass("UITextSizeConstraint", "UIConstraint", { MaxTextSize = 100, MinTextSize = 1 })
defclass("UIAspectRatioConstraint", "UIConstraint", {
	AspectRatio = 1, AspectType = E("AspectType", "FitWithinMaxSize"), DominantAxis = E("DominantAxis", "Width"),
})
defclass("UISizeConstraint", "UIConstraint", { MaxSize = Vector2.new(math.huge, math.huge), MinSize = Vector2.zero })
defclass("UILayout", "UIComponent", {}, {}, {}, { abstract = true })
defclass("UIGridStyleLayout", "UILayout", {
	FillDirection = E("FillDirection", "Horizontal"), HorizontalAlignment = E("HorizontalAlignment", "Left"),
	VerticalAlignment = E("VerticalAlignment", "Top"), SortOrder = E("SortOrder", "LayoutOrder"),
	AbsoluteContentSize = Vector2.zero,
}, {}, { ApplyLayout = function() end }, { ro = { AbsoluteContentSize = true }, abstract = true })
defclass("UIListLayout", "UIGridStyleLayout", {
	FillDirection = E("FillDirection", "Vertical"),
	Padding = UDim.new(), Wraps = false, HorizontalFlex = ANY, VerticalFlex = ANY, ItemLineAlignment = ANY,
})
defclass("UIGridLayout", "UIGridStyleLayout", {
	CellSize = UDim2.new(0, 100, 0, 100), CellPadding = UDim2.new(0, 5, 0, 5), FillDirectionMaxCells = 0,
	StartCorner = E("StartCorner", "TopLeft"), AbsoluteCellSize = Vector2.zero, AbsoluteCellCount = Vector2.zero,
}, {}, {}, { ro = { AbsoluteCellSize = true, AbsoluteCellCount = true } })
defclass("UIPageLayout", "UIGridStyleLayout", { Circular = false, Padding = UDim.new(), EasingStyle = E("EasingStyle", "Back") })
defclass("UIFlexItem", "UIComponent", { FlexMode = ANY, GrowRatio = 0, ShrinkRatio = 0 })

-- non-GUI
defclass("Folder", "Instance")
defclass("Configuration", "Instance")
defclass("LuaSourceContainer", "Instance", {}, {}, {}, { abstract = true })
defclass("ModuleScript", "LuaSourceContainer", { Source = "" })
defclass("LocalScript", "LuaSourceContainer", { Disabled = false, Enabled = true })
defclass("Script", "LuaSourceContainer", { Disabled = false, Enabled = true })
defclass("RemoteEvent", "Instance", {}, { OnClientEvent = true, OnServerEvent = true }, {
	FireServer = function(self, ...) table.insert(M.remoteLog, { self.Name, ... }) end,
	FireClient = function(self, player, ...) table.insert(M.clientLog, { self.Name, player, ... }) end, FireAllClients = function() end,
})
defclass("UnreliableRemoteEvent", "RemoteEvent")
defclass("RemoteFunction", "Instance", {}, {}, {
	InvokeServer = function(self, ...) table.insert(M.remoteLog, { self.Name, ... }); return nil end,
})
defclass("BindableEvent", "Instance", {}, { Event = true }, {
	Fire = function(self, ...) fire(self.Event, ...) end,
})
defclass("BindableFunction", "Instance", {}, {}, { Invoke = function() return nil end })
local VALUE = function(def) return { Value = def } end
defclass("ValueBase", "Instance", {}, {}, {}, { abstract = true })
defclass("IntValue", "ValueBase", VALUE(0))
defclass("NumberValue", "ValueBase", VALUE(0))
defclass("StringValue", "ValueBase", VALUE(""))
defclass("BoolValue", "ValueBase", VALUE(false))
defclass("ObjectValue", "ValueBase", { Value = INSTREF })
defclass("Color3Value", "ValueBase", VALUE(C3(0, 0, 0)))
defclass("Sound", "Instance", {
	SoundId = "", Volume = 0.5, PlaybackSpeed = 1, Looped = false, Playing = false, TimePosition = 0, TimeLength = 10,
	IsLoaded = true, IsPlaying = false, SoundGroup = INSTREF, RollOffMaxDistance = 10000, RollOffMinDistance = 10,
	RollOffMode = E("RollOffMode", "Inverse"), PlayOnRemove = false,
}, { Ended = true, Loaded = true, Played = true, Stopped = true, DidLoop = true }, {
	Play = function(self) rawget(self, "_props").Playing = true end,
	Stop = function(self) rawget(self, "_props").Playing = false end,
	Pause = function(self) rawget(self, "_props").Playing = false end,
	Resume = function(self) rawget(self, "_props").Playing = true end,
}, { ro = { TimeLength = true, IsLoaded = true, IsPlaying = true } })
defclass("SoundGroup", "Instance", { Volume = 0.5 })
defclass("PostEffect", "Instance", { Enabled = true }, {}, {}, { abstract = true })
defclass("BlurEffect", "PostEffect", { Size = 24 })
defclass("ColorCorrectionEffect", "PostEffect", { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = C3(1, 1, 1) })
defclass("Camera", "Instance", {
	CFrame = CFrame.new(), FieldOfView = 70, Focus = CFrame.new(), CameraType = E("CameraType", "Custom"),
	ViewportSize = Vector2.new(1920, 1080), CameraSubject = INSTREF,
}, {}, {}, { ro = { ViewportSize = true } })
defclass("WorldModel", "Instance")
defclass("PVInstance", "Instance", {}, {}, {
	GetPivot = function(self) return CFrame.new() end,
	PivotTo = function() end,
}, { abstract = true })
defclass("Model", "PVInstance", { PrimaryPart = INSTREF, WorldPivot = CFrame.new() }, {}, {
	GetBoundingBox = function() return CFrame.new(), Vector3.new(4, 5, 2) end,
	GetExtentsSize = function() return Vector3.new(4, 5, 2) end,
	SetPrimaryPartCFrame = function() end,
	ScaleTo = function() end, GetScale = function() return 1 end,
})
defclass("BasePart", "PVInstance", {
	Size = Vector3.new(4, 1, 2), CFrame = CFrame.new(), Position = Vector3.zero, Anchored = false, CanCollide = true,
	CanTouch = true, CanQuery = true, Transparency = 0, Color = C3(0.6, 0.6, 0.6), Material = E("Material", "Plastic"),
	Orientation = Vector3.zero, Massless = false, CastShadow = true, LocalTransparencyModifier = 0,
	AssemblyLinearVelocity = Vector3.zero,
}, { Touched = true, TouchEnded = true }, {}, { abstract = true })
defclass("Part", "BasePart", { Shape = E("PartType", "Block") })
defclass("MeshPart", "BasePart", { MeshId = "", TextureID = "" })
defclass("Humanoid", "Instance", { DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer,
	Health = 100, MaxHealth = 100, WalkSpeed = 16, RigType = E("HumanoidRigType", "R15"), DisplayName = "",
	HipHeight = 2,
}, { Died = true, Running = true, StateChanged = true }, {
	LoadAnimation = function() return M.newAnimTrack() end,
	GetPlayingAnimationTracks = function() return {} end,
	ApplyDescription = function() end,
})
defclass("Animator", "Instance", {}, {}, {
	LoadAnimation = function() return M.newAnimTrack() end,
	GetPlayingAnimationTracks = function() return {} end,
})
defclass("Animation", "Instance", { AnimationId = "" })
defclass("AnimationController", "Instance")
defclass("Attachment", "Instance", { CFrame = CFrame.new(), Position = Vector3.zero, WorldPosition = Vector3.zero })
defclass("Motor6D", "Instance", { C0 = CFrame.new(), C1 = CFrame.new(), Part0 = INSTREF, Part1 = INSTREF, Transform = CFrame.new() })
defclass("Highlight", "Instance", { FillColor = C3(1, 0, 0), OutlineColor = C3(1, 1, 1), FillTransparency = 0.5, OutlineTransparency = 0, Enabled = true, DepthMode = E("HighlightDepthMode", "AlwaysOnTop"), Adornee = INSTREF })
defclass("ParticleEmitter", "Instance", { Enabled = true, Rate = 5, Color = ColorSequence.new(C3(1, 1, 1)), Texture = "" }, {}, { Emit = function() end })
defclass("ProximityPrompt", "Instance", { ActionText = "", ObjectText = "", HoldDuration = 0, MaxActivationDistance = 10, Enabled = true, RequiresLineOfSight = true, KeyboardKeyCode = E("KeyCode", "E"), Style = E("ProximityPromptStyle", "Default") }, { Triggered = true, PromptShown = true, PromptHidden = true })
defclass("Player", "Instance", {
	UserId = 1, DisplayName = "fusionlegend342", Character = INSTREF, Team = INSTREF, AccountAge = 100,
}, { CharacterAdded = true, CharacterRemoving = true }, {
	GetMouse = function() return { X = 0, Y = 0, Hit = CFrame.new() } end,
	Kick = function() end,
	IsFriendsWith = function() return false end,
	GetFriendsOnline = function() return {} end,
})
defclass("PlayerGui", "Instance", {}, {}, {})
defclass("PlayerScripts", "Instance")
defclass("Backpack", "Instance")

-- services
local function service(name, props, events, methods)
	return defclass(name, "Instance", props, events, methods, { service = true })
end
service("DataModel", { PlaceId = 1, GameId = 1, JobId = "mock", PlaceVersion = 1 }, {}, {})
service("Workspace", { CurrentCamera = INSTREF, Gravity = 196.2, DistributedGameTime = 0 }, {}, {
	Raycast = function() return nil end, GetServerTimeNow = function() return os.time() end,
})
service("Players", { LocalPlayer = INSTREF, MaxPlayers = 12 }, { PlayerAdded = true, PlayerRemoving = true }, {
	-- MOCK.otherPlayers: who else is in the server
	GetPlayers = function(self) return { rawget(self, "_props").LocalPlayer, table.unpack(M.otherPlayers or {}) } end,
	GetPlayerByUserId = function(self, id) return nil end,
	GetUserThumbnailAsync = function() return "rbxthumb://type=AvatarHeadShot&id=1&w=100&h=100", true end,
	GetNameFromUserIdAsync = function() return "Player" end,
	GetPlayerFromCharacter = function() return nil end,
	CreateHumanoidModelFromUserId = function() return M.Instance.new("Model") end,
})
service("ReplicatedStorage")
service("ServerStorage")
service("ReplicatedFirst")
service("StarterGui", {}, {}, { SetCoreGuiEnabled = function() end, SetCore = function() end, GetCore = function() return nil end })
service("Lighting", { ClockTime = 14, Brightness = 2 })
service("SoundService", { AmbientReverb = ANY, RespectFilteringEnabled = true }, {}, {
	PlayLocalSound = function() end,
})
service("TweenService", {}, {}, {})
service("RunService", {}, { RenderStepped = true, Heartbeat = true, Stepped = true, PreRender = true, PostSimulation = true, PreSimulation = true }, {
	IsStudio = function() return true end, IsClient = function() return true end, IsServer = function() return false end,
	IsRunning = function() return true end,
	BindToRenderStep = function(self, name, prio, fn) table.insert(M.renderBinds, fn) end,
	UnbindFromRenderStep = function() end,
})
service("UserInputService", { TouchEnabled = false, MouseEnabled = true, KeyboardEnabled = true, GamepadEnabled = false, MouseBehavior = E("MouseBehavior", "Default"), MouseIconEnabled = true }, {
	InputBegan = true, InputEnded = true, InputChanged = true, TouchStarted = true, TouchEnded = true, LastInputTypeChanged = true,
}, {
	GetMouseLocation = function() return Vector2.new(960, 540) end,
	IsKeyDown = function() return false end,
	IsMouseButtonPressed = function() return false end,
	GetLastInputType = function() return Enum.UserInputType.MouseMovement end,
})
service("ContentProvider", {}, {}, { PreloadAsync = function() end })
service("CollectionService", {}, {}, {
	GetTagged = function() return {} end,
	GetInstanceAddedSignal = function() return newSignal("tagAdded") end,
	GetInstanceRemovedSignal = function() return newSignal("tagRemoved") end,
	HasTag = function() return false end, AddTag = function() end, RemoveTag = function() end,
})
service("Debris", {}, {}, { AddItem = function(self, inst, t) task.delay(t or 10, function() if inst.Parent then inst:Destroy() end end) end })
service("GuiService", { MenuIsOpen = false }, {}, { GetGuiInset = function() return Vector2.new(0, 58), Vector2.zero end })
service("HttpService", {}, {}, {
	GenerateGUID = function()
		M.guids = (M.guids or 0) + 1
		return string.format("00000000-0000-0000-0000-%012d", M.guids)
	end,
	JSONEncode = function() return "{}" end, JSONDecode = function() return {} end,
})
service("ChangeHistoryService", {}, {}, { TryBeginRecording = function() return nil end })
service("TextService", {}, {}, { GetTextSize = function(self, text, size) return Vector2.new(#text * size * 0.5, size) end })
service("MarketplaceService", {}, {}, {})
service("TeleportService", {}, {}, {})
service("StarterPlayer")
service("Teams")
service("Chat")
service("TextChatService")

M.classes = classes

------------------------------------------------------------------
-- INSTANCES
------------------------------------------------------------------
local Instance = {}
local InstMT = { __rtype = "Instance" }
M.Instance = Instance
M.remoteLog = {}
M.clientLog = {}
M.renderBinds = {}
local nextId = 0

local function propSignal(self, k)
	local sigs = rawget(self, "_psig")
	local s = sigs[k]
	if not s then
		s = newSignal(k)
		sigs[k] = s
	end
	return s
end

local function getSignal(self, k)
	local sigs = rawget(self, "_sig")
	local s = sigs[k]
	if not s then
		s = newSignal(k)
		sigs[k] = s
	end
	return s
end

local function fullName(self)
	local parts = {}
	local node = self
	while node and rawget(node, "_class").name ~= "DataModel" do
		table.insert(parts, 1, rawget(node, "_props").Name)
		node = rawget(node, "_parent")
	end
	return table.concat(parts, ".")
end
M.fullName = fullName

-- approximate layout for AbsoluteSize / AbsolutePosition / TextBounds
local SCREEN = Vector2.new(1920, 1080)
function M.setScreen(w, h)
	SCREEN = Vector2.new(w, h)
	rawget(M.getService("Workspace").CurrentCamera, "_props").ViewportSize = SCREEN
end
local function findChildOfClass(self, cls)
	for _, c in ipairs(rawget(self, "_children")) do
		if rawget(c, "_class").name == cls then return c end
	end
	return nil
end
local function absRect(self, depth)
	depth = depth or 0
	local def = rawget(self, "_class")
	if isA(def, "LayerCollector") then return 0, 0, SCREEN.X, SCREEN.Y end
	if not isA(def, "GuiObject") or depth > 60 then return 0, 0, 0, 0 end
	local parent = rawget(self, "_parent")
	if not parent then return 0, 0, 0, 0 end
	local px, py, pw, ph = absRect(parent, depth + 1)
	local pad = findChildOfClass(parent, "UIPadding")
	if pad then
		local pp = pad
		local l = pp.PaddingLeft.Scale * pw + pp.PaddingLeft.Offset
		local r = pp.PaddingRight.Scale * pw + pp.PaddingRight.Offset
		local t = pp.PaddingTop.Scale * ph + pp.PaddingTop.Offset
		local b = pp.PaddingBottom.Scale * ph + pp.PaddingBottom.Offset
		px, py, pw, ph = px + l, py + t, math.max(0, pw - l - r), math.max(0, ph - t - b)
	end
	local p = self
	local grid = findChildOfClass(parent, "UIGridLayout")
	local w, h
	if grid then
		local cs = grid.CellSize
		w, h = cs.X.Scale * pw + cs.X.Offset, cs.Y.Scale * ph + cs.Y.Offset
	else
		local bw, bh = pw, ph
		if p.SizeConstraint.Name == "RelativeXX" then bh = pw elseif p.SizeConstraint.Name == "RelativeYY" then bw = ph end
		w = p.Size.X.Scale * bw + p.Size.X.Offset
		h = p.Size.Y.Scale * bh + p.Size.Y.Offset
	end
	local ar = findChildOfClass(self, "UIAspectRatioConstraint")
	if ar then
		local ap = ar
		local ratio = ap.AspectRatio
		if ap.DominantAxis.Name == "Width" then
			if w / ratio > h and ap.AspectType.Name == "FitWithinMaxSize" then w = h * ratio else h = w / ratio end
		else
			if h * ratio > w and ap.AspectType.Name == "FitWithinMaxSize" then h = w / ratio else w = h * ratio end
		end
	end
	local sc = findChildOfClass(self, "UISizeConstraint")
	if sc then
		local sp = sc
		w = math.clamp(w, sp.MinSize.X, sp.MaxSize.X)
		h = math.clamp(h, sp.MinSize.Y, sp.MaxSize.Y)
	end
	local x = px + p.Position.X.Scale * pw + p.Position.X.Offset - p.AnchorPoint.X * w
	local y = py + p.Position.Y.Scale * ph + p.Position.Y.Offset - p.AnchorPoint.Y * h
	return x, y, math.max(0, w), math.max(0, h)
end
M.absRect = absRect

local function textBounds(self)
	local p = self
	local _, _, w, h = absRect(self)
	local text = p.Text or ""
	local n = utf8.len(text) or #text
	if n == 0 then return Vector2.zero end
	local size = p.TextSize
	if p.TextScaled then
		local lim = findChildOfClass(self, "UITextSizeConstraint")
		local maxT = lim and lim.MaxTextSize or 100
		size = math.min(maxT, h, w / math.max(1, n * 0.52))
		size = math.max(1, math.floor(size))
	end
	return Vector2.new(math.min(w, n * size * 0.52), size)
end

local COMPUTED = {
	AbsoluteSize = function(self) local _, _, w, h = absRect(self); return Vector2.new(w, h) end,
	AbsolutePosition = function(self) local x, y = absRect(self); return Vector2.new(x, y) end,
	AbsoluteWindowSize = function(self) local _, _, w, h = absRect(self); return Vector2.new(w, h) end,
	AbsoluteCanvasSize = function(self) local _, _, w, h = absRect(self); return Vector2.new(w, h) end,
	TextBounds = textBounds,
	ContentText = function(self) return rawget(self, "_props").Text end,
	AbsoluteContentSize = function(self) return Vector2.new(100, 100) end,
	AbsoluteCellSize = function(self) return Vector2.new(100, 100) end,
	AbsoluteCellCount = function(self) return Vector2.new(4, 4) end,
	ClassName = function(self) return rawget(self, "_class").name end,
}

local ATTR_TYPES = {
	string = true, boolean = true, number = true, UDim = true, UDim2 = true, Color3 = true, Vector2 = true,
	Vector3 = true, NumberSequence = true, ColorSequence = true, NumberRange = true, Rect = true, Font = true,
	CFrame = true, EnumItem = true, BrickColor = true,
}

local methods = {}
function methods.GetChildren(self) return table.clone(rawget(self, "_children")) end
function methods.GetDescendants(self)
	local out = {}
	local function walk(n)
		for _, c in ipairs(rawget(n, "_children")) do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function methods.FindFirstChild(self, name, recursive)
	assert(type(name) == "string", "FindFirstChild: name must be a string, got " .. rtypeof(name))
	for _, c in ipairs(rawget(self, "_children")) do
		if rawget(c, "_props").Name == name then return c end
	end
	if recursive then
		for _, c in ipairs(rawget(self, "_children")) do
			local f = methods.FindFirstChild(c, name, true)
			if f then return f end
		end
	end
	return nil
end
function methods.FindFirstChildOfClass(self, cls)
	assert(type(cls) == "string", "FindFirstChildOfClass expects a class name")
	return findChildOfClass(self, cls)
end
function methods.FindFirstChildWhichIsA(self, cls, recursive)
	assert(type(cls) == "string", "FindFirstChildWhichIsA expects a class name")
	if not classes[cls] then error("Unable to cast value to std::string / invalid class " .. cls) end
	for _, c in ipairs(rawget(self, "_children")) do
		if isA(rawget(c, "_class"), cls) then return c end
	end
	if recursive then
		for _, c in ipairs(rawget(self, "_children")) do
			local f = methods.FindFirstChildWhichIsA(c, cls, true)
			if f then return f end
		end
	end
	return nil
end
function methods.FindFirstAncestor(self, name)
	local n = rawget(self, "_parent")
	while n do
		if rawget(n, "_props").Name == name then return n end
		n = rawget(n, "_parent")
	end
	return nil
end
function methods.FindFirstAncestorOfClass(self, cls)
	local n = rawget(self, "_parent")
	while n do
		if rawget(n, "_class").name == cls then return n end
		n = rawget(n, "_parent")
	end
	return nil
end
function methods.FindFirstAncestorWhichIsA(self, cls)
	local n = rawget(self, "_parent")
	while n do
		if isA(rawget(n, "_class"), cls) then return n end
		n = rawget(n, "_parent")
	end
	return nil
end
function methods.IsA(self, cls)
	assert(type(cls) == "string", "IsA expects a class name")
	return isA(rawget(self, "_class"), cls)
end
function methods.IsDescendantOf(self, other)
	local n = rawget(self, "_parent")
	while n do
		if n == other then return true end
		n = rawget(n, "_parent")
	end
	return false
end
function methods.IsAncestorOf(self, other) return methods.IsDescendantOf(other, self) end
function methods.WaitForChild(self, name, timeout)
	local c = methods.FindFirstChild(self, name)
	if c then return c end
	if timeout then return nil end
	table.insert(M.warnings, "Infinite yield possible on '" .. fullName(self) .. ":WaitForChild(\"" .. name .. "\")'")
	return nil
end
function methods.GetAttribute(self, k) return rawget(self, "_attrs")[k] end
function methods.GetAttributes(self) return table.clone(rawget(self, "_attrs")) end
function methods.SetAttribute(self, k, v)
	assert(type(k) == "string", "SetAttribute: name must be a string")
	if v ~= nil and not ATTR_TYPES[rtypeof(v)] then
		error("SetAttribute: " .. rtypeof(v) .. " is not a supported attribute type (" .. k .. ")", 2)
	end
	local attrs = rawget(self, "_attrs")
	if attrs[k] == v then return end
	attrs[k] = v
	fire(rawget(self, "_asig")[k], v)
	fire(getSignal(self, "AttributeChanged"), k)
end
function methods.GetAttributeChangedSignal(self, k)
	local a = rawget(self, "_asig")
	a[k] = a[k] or newSignal("attr:" .. k)
	return a[k]
end
function methods.GetPropertyChangedSignal(self, k)
	local def = rawget(self, "_class")
	if lookupProp(def, k) == nil and k ~= "Parent" and k ~= "Name" then
		error(k .. " is not a valid property name.", 2)
	end
	return propSignal(self, k)
end
function methods.GetFullName(self) return fullName(self) end
function methods.ClearAllChildren(self)
	for _, c in ipairs(table.clone(rawget(self, "_children"))) do c:Destroy() end
end
function methods.Destroy(self)
	if rawget(self, "_destroyed") then return end
	fire(getSignal(self, "Destroying"))
	self.Parent = nil
	rawset(self, "_destroyed", true)
	for _, c in ipairs(table.clone(rawget(self, "_children"))) do methods.Destroy(c) end
	for _, s in pairs(rawget(self, "_sig")) do
		for _, c in ipairs(s._conns) do c.Connected = false end
	end
	for _, s in pairs(rawget(self, "_psig")) do
		for _, c in ipairs(s._conns) do c.Connected = false end
	end
end
function methods.Clone(self)
	local def = rawget(self, "_class")
	local copy = Instance.new(def.name)
	local cp = rawget(copy, "_props")
	for k, v in pairs(rawget(self, "_props")) do cp[k] = v end
	for k, v in pairs(rawget(self, "_attrs")) do rawget(copy, "_attrs")[k] = v end
	rawset(copy, "_src", rawget(self, "_src"))
	for _, c in ipairs(rawget(self, "_children")) do
		local cc = methods.Clone(c)
		cc.Parent = copy
	end
	return copy
end
function methods.GetService(self, name)
	return M.getService(name)
end
methods.FindService = methods.GetService
function methods.GetDebugId(self) return tostring(rawget(self, "_id")) end

local function checkAssign(self, def, k, v)
	local default, owner = lookupProp(def, k)
	if default == nil then
		error(k .. " is not a valid member of " .. def.name .. " \"" .. fullName(self) .. "\"", 3)
	end
	if isRO(def, k) then
		error("Unable to assign property " .. k .. ". Property is read only", 3)
	end
	if default == ANY then return v end
	if default == INSTREF then
		if v ~= nil and rtypeof(v) ~= "Instance" then
			error("Unable to assign property " .. k .. ". Instance expected, got " .. rtypeof(v), 3)
		end
		return v
	end
	local dt, vt = rtypeof(default), rtypeof(v)
	if dt == "string" and vt == "number" then return tostring(v) end
	if dt == "number" and vt == "string" and tonumber(v) then return tonumber(v) end
	if dt == "EnumItem" then
		if vt == "EnumItem" then
			if v.EnumType ~= default.EnumType then
				error("Unable to assign property " .. k .. ". Enum." .. default.EnumType.Name .. " expected, got " .. tostring(v), 3)
			end
			return v
		end
		if vt == "number" or vt == "string" then return v end
		error("Unable to assign property " .. k .. ". EnumItem expected, got " .. vt, 3)
	end
	if dt ~= vt then
		error("Unable to assign property " .. k .. ". " .. dt .. " expected, got " .. vt .. " (" .. def.name .. ")", 3)
	end
	if dt == "number" and v ~= v then
		error("Unable to assign property " .. k .. ": NaN", 3)
	end
	return v
end

local function setParent(self, parent)
	if rawget(self, "_destroyed") then
		error("The Parent property of " .. rawget(self, "_props").Name .. " is locked, current parent: NULL, new parent " .. (parent and rawget(parent, "_props").Name or "NULL"), 3)
	end
	if parent ~= nil and rtypeof(parent) ~= "Instance" then error("Parent must be an Instance", 3) end
	local old = rawget(self, "_parent")
	if old == parent then return end
	local n = parent
	while n do
		if n == self then error("Attempt to set parent of " .. rawget(self, "_props").Name .. " to itself or a descendant", 3) end
		n = rawget(n, "_parent")
	end
	if parent and rawget(parent, "_destroyed") then
		error("The Parent property of " .. rawget(self, "_props").Name .. " is locked (new parent was destroyed)", 3)
	end
	if old then
		local list = rawget(old, "_children")
		for i, c in ipairs(list) do
			if c == self then table.remove(list, i) break end
		end
		fire(rawget(old, "_sig").ChildRemoved, self)
	end
	rawset(self, "_parent", parent)
	if parent then
		table.insert(rawget(parent, "_children"), self)
		fire(rawget(parent, "_sig").ChildAdded, self)
		local a = parent
		while a do
			fire(rawget(a, "_sig").DescendantAdded, self)
			a = rawget(a, "_parent")
		end
	end
	fire(rawget(self, "_sig").AncestryChanged, self, parent)
	fire(rawget(self, "_psig").Parent)
end

InstMT.__index = function(self, k)
	local def = rawget(self, "_class")
	if k == "Parent" then return rawget(self, "_parent") end
	local m = methods[k] or lookupMethod(def, k)
	if m then return m end
	if COMPUTED[k] and lookupProp(def, k) ~= nil then return COMPUTED[k](self) end
	if k == "ClassName" then return def.name end
	local props = rawget(self, "_props")
	local v = props[k]
	if v ~= nil then return v end
	local default = lookupProp(def, k)
	if default ~= nil then
		if default == INSTREF or default == ANY then return nil end
		return default
	end
	if lookupEvent(def, k) then return getSignal(self, k) end
	for _, c in ipairs(rawget(self, "_children")) do
		if rawget(c, "_props").Name == k then return c end
	end
	error(tostring(k) .. " is not a valid member of " .. def.name .. " \"" .. fullName(self) .. "\"", 2)
end
InstMT.__newindex = function(self, k, v)
	local def = rawget(self, "_class")
	if k == "Parent" then return setParent(self, v) end
	if k == "Name" then
		assert(type(v) == "string" or type(v) == "number", "Name must be a string")
		rawget(self, "_props").Name = tostring(v)
		fire(rawget(self, "_psig").Name)
		return
	end
	v = checkAssign(self, def, k, v)
	local props = rawget(self, "_props")
	local old = props[k]
	if old == nil then
		old = lookupProp(def, k)
		if old == INSTREF or old == ANY then old = nil end
	end
	props[k] = v
	-- Font <-> FontFace are two views of one setting
	if k == "Font" and rtypeof(v) == "EnumItem" then
		props.FontFace = Font.fromEnum(v)
	elseif k == "FontFace" then
		props.Font = enumFromFont(v)
	end
	if old ~= v then
		fire(rawget(self, "_psig")[k])
		fire(rawget(self, "_sig").Changed, k)
		if k == "Text" or k == "Size" or k == "TextScaled" or k == "TextSize" then
			fire(rawget(self, "_psig").TextBounds)
		end
	end
end
InstMT.__tostring = function(self) return rawget(self, "_props").Name end
InstMT.__eq = function(a, b) return rawequal(a, b) end

local function rawNew(className, isService)
	local def = classes[className]
	if not def then error("Unable to create an Instance of type \"" .. tostring(className) .. "\"", 3) end
	if def.abstract then error("Unable to create an Instance of type \"" .. className .. "\" (abstract)", 3) end
	if not def.creatable and not isService then error("Unable to create an Instance of type \"" .. className .. "\" (service)", 3) end
	nextId += 1
	local self = setmetatable({
		_class = def, _props = { Name = className }, _children = {}, _parent = nil, _attrs = {},
		_sig = {}, _psig = {}, _asig = {}, _id = nextId,
	}, InstMT)
	-- pre-create common signals
	for _, s in ipairs({ "ChildAdded", "ChildRemoved", "DescendantAdded", "AncestryChanged", "Changed" }) do
		rawget(self, "_sig")[s] = newSignal(s)
	end
	return self
end
function Instance.new(className, parent)
	local inst = rawNew(className, false)
	if parent then inst.Parent = parent end
	return inst
end
M.rawNew = rawNew

------------------------------------------------------------------
-- TWEENS (apply instantly, complete after their time)
------------------------------------------------------------------
local TweenMT = { __rtype = "Instance" }
local tweenMethods = {}
TweenMT.__index = function(self, k)
	if tweenMethods[k] then return tweenMethods[k] end
	if k == "Completed" then return rawget(self, "_completed") end
	if k == "PlaybackState" then return rawget(self, "_state") end
	if k == "Instance" then return rawget(self, "_inst") end
	if k == "TweenInfo" then return rawget(self, "_info") end
	if k == "Name" then return "Tween" end
	if k == "ClassName" then return "Tween" end
	error(tostring(k) .. " is not a valid member of Tween", 2)
end
-- easing curves (t in 0..1)
local EASE = {}
EASE.Linear = function(t) return t end
EASE.Quad = function(t) return t * t end
EASE.Cubic = function(t) return t ^ 3 end
EASE.Quart = function(t) return t ^ 4 end
EASE.Quint = function(t) return t ^ 5 end
EASE.Sine = function(t) return 1 - math.cos(t * math.pi / 2) end
EASE.Exponential = function(t) return t == 0 and 0 or 2 ^ (10 * t - 10) end
EASE.Circular = function(t) return 1 - math.sqrt(1 - t * t) end
EASE.Back = function(t) local c1 = 1.70158; return (c1 + 1) * t ^ 3 - c1 * t * t end
EASE.Elastic = function(t)
	if t == 0 or t == 1 then return t end
	return -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * (2 * math.pi / 3))
end
EASE.Bounce = function(t)
	t = 1 - t
	local n1, d1 = 7.5625, 2.75
	local r
	if t < 1 / d1 then r = n1 * t * t
	elseif t < 2 / d1 then t -= 1.5 / d1; r = n1 * t * t + 0.75
	elseif t < 2.5 / d1 then t -= 2.25 / d1; r = n1 * t * t + 0.9375
	else t -= 2.625 / d1; r = n1 * t * t + 0.984375 end
	return 1 - r
end
local function ease(info, t)
	local f = EASE[info.EasingStyle.Name] or EASE.Quad
	local dir = info.EasingDirection.Name
	if dir == "In" then return f(t) end
	if dir == "Out" then return 1 - f(1 - t) end
	if t < 0.5 then return f(t * 2) / 2 end
	return 1 - f((1 - t) * 2) / 2
end
local function lerpValue(a, b, k)
	local ta = rtypeof(a)
	if ta ~= rtypeof(b) then return b end
	if ta == "number" then return a + (b - a) * k end
	if ta == "Color3" then return Color3.new(a.R + (b.R - a.R) * k, a.G + (b.G - a.G) * k, a.B + (b.B - a.B) * k) end
	if ta == "UDim" then return UDim.new(a.Scale + (b.Scale - a.Scale) * k, a.Offset + (b.Offset - a.Offset) * k) end
	if ta == "UDim2" then
		return UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * k, a.X.Offset + (b.X.Offset - a.X.Offset) * k,
			a.Y.Scale + (b.Y.Scale - a.Y.Scale) * k, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * k)
	end
	if ta == "Vector2" then return Vector2.new(a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k) end
	if ta == "Vector3" then return a + (b - a) * k end
	return k >= 1 and b or a
end

local activeTweens = {}
M.activeTweens = activeTweens
function M.stepTweens()
	for i = #activeTweens, 1, -1 do
		local tw = activeTweens[i]
		local inst, info = rawget(tw, "_inst"), rawget(tw, "_info")
		if rawget(tw, "_state") ~= Enum.PlaybackState.Playing or rawget(inst, "_destroyed") then
			table.remove(activeTweens, i)
		else
			local el = M.now - rawget(tw, "_t0") - info.DelayTime
			if el >= 0 then
				local cycle = math.max(info.Time, 1e-6)
				local reps = info.RepeatCount
				local per = info.Reverses and cycle * 2 or cycle
				local total = reps < 0 and math.huge or per * (reps + 1)
				local done = el >= total
				local local_ = done and (info.Reverses and 0 or cycle) or (el % per)
				if info.Reverses and not done and local_ > cycle then local_ = per - local_ end
				local k = ease(info, math.clamp(local_ / cycle, 0, 1))
				local from = rawget(tw, "_from")
				for prop, goal in pairs(rawget(tw, "_goals")) do
					inst[prop] = lerpValue(from[prop], goal, k)
				end
				if done then
					table.remove(activeTweens, i)
					rawset(tw, "_state", Enum.PlaybackState.Completed)
					fire(rawget(tw, "_completed"), Enum.PlaybackState.Completed)
				end
			end
		end
	end
end

function tweenMethods.Play(self)
	local inst = rawget(self, "_inst")
	if rawget(inst, "_destroyed") then return end
	-- a new tween on the same properties cancels the old one (Roblox does this)
	for i = #activeTweens, 1, -1 do
		local other = activeTweens[i]
		if other ~= self and rawget(other, "_inst") == inst then
			for prop in pairs(rawget(self, "_goals")) do
				if rawget(other, "_goals")[prop] ~= nil then
					rawset(other, "_state", Enum.PlaybackState.Cancelled)
					break
				end
			end
		end
	end
	local from = {}
	for prop in pairs(rawget(self, "_goals")) do from[prop] = inst[prop] end
	rawset(self, "_from", from)
	rawset(self, "_t0", M.now)
	rawset(self, "_state", Enum.PlaybackState.Playing)
	for _, t in ipairs(activeTweens) do if t == self then return end end
	table.insert(activeTweens, self)
end
function tweenMethods.Cancel(self)
	rawset(self, "_state", Enum.PlaybackState.Cancelled)
end
function tweenMethods.Pause(self) rawset(self, "_state", Enum.PlaybackState.Paused) end
function tweenMethods.Destroy(self) rawset(self, "_state", Enum.PlaybackState.Cancelled) end

local TWEENABLE = { number = true, Color3 = true, UDim2 = true, UDim = true, Vector2 = true, Vector3 = true, CFrame = true, Rect = true, boolean = true }
function M.createTween(inst, info, goals)
	assert(rtypeof(inst) == "Instance", "TweenService:Create: instance expected")
	assert(rtypeof(info) == "TweenInfo", "TweenService:Create: TweenInfo expected, got " .. rtypeof(info))
	assert(type(goals) == "table", "TweenService:Create: goals table expected")
	local def = rawget(inst, "_class")
	local start = {}
	for k, v in pairs(goals) do
		local default = lookupProp(def, k)
		if default == nil then error("TweenService:Create property named '" .. k .. "' cannot be tweened due to type mismatch (property is a 'null', but given type is '" .. rtypeof(v) .. "')", 2) end
		if not TWEENABLE[rtypeof(v)] then error("TweenService:Create: property '" .. k .. "' type " .. rtypeof(v) .. " can't be tweened", 2) end
		checkAssign(inst, def, k, v)
		start[k] = inst[k]
	end
	return setmetatable({ _inst = inst, _info = info, _goals = goals, _start = start, _completed = newSignal("Completed"), _state = Enum.PlaybackState.Begin }, TweenMT)
end
classes.TweenService.methods.Create = function(self, inst, info, goals) return M.createTween(inst, info, goals) end

------------------------------------------------------------------
-- WORLD
------------------------------------------------------------------
local services = {}
local game = rawNew("DataModel", true)
rawget(game, "_props").Name = "Game"
M.game = game
function M.getService(name)
	if services[name] then return services[name] end
	local def = classes[name]
	if not def or def.creatable then error("'" .. tostring(name) .. "' is not a valid Service name", 3) end
	local s = rawNew(name, true)
	rawget(s, "_props").Name = name
	s.Parent = game
	services[name] = s
	return s
end
function M.newAnimTrack()
	return setmetatable({}, { __rtype = "Instance", __index = function(_, k)
		if k == "Play" or k == "Stop" or k == "AdjustSpeed" or k == "Destroy" or k == "AdjustWeight" then return function() end end
		if k == "Stopped" or k == "Ended" or k == "DidLoop" then return newSignal(k) end
		if k == "Looped" or k == "IsPlaying" then return false end
		if k == "Length" then return 1 end
		if k == "Priority" then return Enum.AnimationPriority.Action end
		return nil
	end, __newindex = function() end })
end

return M
