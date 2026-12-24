-- "ARE YOU SURE?" pop-up over everything (ctx.confirm in init.client.lua).
local Confirm = {}

function Confirm.build(S, screen, templates, env)
	local overlay = S.box(S.frame(screen, "ConfirmDialog", { Visible = false, ZIndex = 150 }),
		{ 0, 0, 1920, 1080 }, { 844, 390 })
	S.frame(overlay, "ModalDim", {
		BackgroundTransparency = 0.35, BackgroundColor3 = S.C.Black, Active = true, ZIndex = 150,
	})
	local box = S.put(S.panel(overlay, "Box", { ZIndex = 151, Active = true }, { thickness = 4 }),
		{ 610, 350, 700, 380 }, { 202, 85, 440, 220 })
	S.put(S.text(box, "Title", "ARE YOU SURE?", { ZIndex = 152 }, "title", 46), { 640, 372, 640, 60 }, { 14, 10, 412, 34 })
	S.put(S.text(box, "Message", "", { TextWrapped = true, ZIndex = 152 }, "body", 28),
		{ 650, 444, 620, 150 }, { 16, 50, 408, 100 })
	S.put(S.button(box, "Cancel", "CANCEL", { ZIndex = 152 }, { fill = S.Seq.Dark, maxSize = 34 }),
		{ 640, 620, 310, 86 }, { 14, 160, 200, 48 })
	S.put(S.button(box, "Yes", "YES", { ZIndex = 152 }, { fill = S.Seq.Go, looks = { Danger = S.Seq.Stop }, maxSize = 34 }),
		{ 970, 620, 310, 86 }, { 226, 160, 200, 48 })
end

return Confirm
