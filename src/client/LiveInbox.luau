-- "Get Rich Quick" scam-email inbox on the phone (pick 84). Pure jokes: no rewards, no real brands.
local LiveUI = require(script.Parent.LiveUI)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)

local C = Color3.fromRGB
local LiveInbox = {}

local MAILS = {
	{ from = "Prince Bholu of Nowhere", subj = "URGENT: 4 crore rupees waiting for you", reply = "Send 500 rupees to unlock it. You did not. Smart." },
	{ from = "Aunty Lottery Dept.", subj = "You won a lottery you never entered!", reply = "Congrats! Prize: one (1) free sticker, imaginary." },
	{ from = "Free Vada Pav Club", subj = "Click here for lifetime vada pav", reply = "Link leads to a very confused cow. No vada pav." },
	{ from = "Dr. Jugaad Sharma", subj = "Double your money in 2 minutes (legal-ish)", reply = "Your money is now double the worry." },
	{ from = "Totally Real Bank", subj = "Verify your password immediately", reply = "Nice try. The password was 'chai123' anyway." },
	{ from = "Rich Uncle Pappu", subj = "Invest in my gold-plated rickshaw startup", reply = "Rickshaw is gold-colored. Gold is not included." },
	{ from = "Cousin Bunty", subj = "Bro I need 50 rupees, will return 5000", reply = "Bunty returned 5000 vibes. Not rupees." },
	{ from = "Mega Crorepati Club", subj = "Join our group and get rich quick (no work)", reply = "The group chat is 400 people asking how to get rich quick." },
}

local win, list, result

local function build()
	win, list = LiveUI.window({ size = Vector2.new(560, 480), title = "Inbox (Get Rich Quick)", color = "orange" })
	result = Kit.text(list, { Size = UDim2.new(1, -12, 0, 44), Position = UDim2.fromOffset(6, 0), Text = "Tap an email to reply. What could go wrong?", TextColor3 = C(255, 230, 150), TextWrapped = true })
	local sc = Kit.scroller(list, UDim2.new(1, -8, 1, -60), UDim2.fromOffset(4, 54), nil, 6)
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 6)
	lay.Parent = sc
	for _, m in MAILS do
		local b = Kit.button(sc, "", UDim2.new(1, -8, 0, 64), "blue", function()
			result.Text = m.reply
		end)
		Kit.fit(Kit.text(b, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 6), Text = m.from, TextColor3 = C(255, 230, 150), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }), 20, 12)
		Kit.fit(Kit.text(b, { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 30), Text = m.subj, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }), 22, 11)
	end
end

function LiveInbox.open()
	if not win then
		build()
	end
	win.Visible = true
end

LiveUI.addApp({ id = "inbox", name = "Inbox", color = "orange", open = LiveInbox.open })

-- an email pops up now and then
task.spawn(function()
	task.wait(240)
	while true do
		local m = MAILS[math.random(#MAILS)]
		UI.notify("New email: " .. m.subj, C(255, 170, 60))
		task.wait(math.random(420, 780))
	end
end)

LiveUI.on("demo", function(d)
	if d.what == "inbox" then
		LiveInbox.open()
	end
end)

return LiveInbox
