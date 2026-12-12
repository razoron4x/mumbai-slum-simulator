-- Fictional posters and billboards. No real brands, films or people.
local Ads = {}
local C = Color3.fromRGB

Ads.POSTERS = {
	{ "DIL DHADKE\nDABBAWALA", "A lunchbox. A love story.\nFriday", C(196, 52, 72) },
	{ "MUMBAI MASALA 2", "Bigger. Spicier.\nReleasing Diwali", C(214, 120, 30) },
	{ "RAJVEER KHANNA\nBAAP RE BAAP", "Coming soon to\nSapna Talkies", C(40, 90, 150) },
	{ "PYAAR KI\nPANI PURI", "The tangiest romance\nof the year", C(60, 150, 96) },
	{ "CHAI, CHAOS\nAUR CRICKET", "Now showing\nHouse full", C(150, 70, 140) },
	{ "ISHQ AUR\nENGINEERING", "Based on a\ntrue semester", C(30, 120, 140) },
	{ "MEERA KAPOORWALA\nGULLY QUEEN", "Releasing Friday\nFirst day, first show", C(190, 60, 110) },
	{ "TAXI NO. 420\nRETURNS", "The meter is\nstill running", C(200, 170, 40) },
}

Ads.BOARDS = {
	{ "ESCAPE THE SLUMS\nMove to the United States of Bloxburg", C(40, 110, 200) },
	{ "McDHABA\nMaharaja Paneer Burger\nNo beef. Now hiring.", C(220, 80, 40) },
	{ "GOLDEN CHAI\nNow with 30% more chai", C(200, 150, 40) },
	{ "JUGAAD BANK\nWe lend you hope.\n40% interest.", C(60, 130, 90) },
	{ "NOW HIRING\nCall Center Row\nNo experience. No salary.", C(120, 70, 170) },
	{ "SHARMA JI TUITION\nYour son WILL get 99%", C(190, 60, 80) },
	{ "RICKSHAW AIRLINES\nWindow seat guaranteed.\n(No windows.)", C(50, 150, 170) },
	{ "TIRED OF THIS RIVER?\nTry a different river", C(90, 120, 60) },
	{ "MONSOON UMBRELLAS\nFive leaks or fewer", C(70, 80, 160) },
	{ "BIRYANI KING\nEat before the thieves do", C(210, 120, 30) },
	{ "LOST YOUR HAT?\nCall 1-800-NOT-ME", C(160, 90, 130) },
	{ "BECOME A BILLIONAIRE\nStep 1: pick up trash\nStep 2: ...", C(220, 180, 50) },
	{ "SPEED BRAKE SCOOTERS\nBrakes sold separately", C(200, 60, 60) },
	{ "CLEAN RIVER INITIATIVE\nComing soon since 1987", C(50, 130, 120) },
	{ "SAPNA TALKIES\nTonight: MUMBAI MASALA 2", C(150, 40, 60) },
	{ "WANTED: ROOMMATE\n8 people already. Very quiet.", C(90, 100, 140) },
}

-- a SurfaceGui text panel on the front face of `part`
function Ads.text(part, text, face, bg, size)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face or Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = size or 40
	sg.Parent = part
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(0.94, 0.9)
	tl.Position = UDim2.fromScale(0.03, 0.05)
	tl.BackgroundTransparency = 1
	tl.Text = text
	tl.TextScaled = true
	tl.Font = Enum.Font.GothamBold
	tl.TextColor3 = Color3.fromRGB(255, 252, 240)
	tl.TextStrokeTransparency = 0.5
	tl.Parent = sg
	return sg
end

return Ads
