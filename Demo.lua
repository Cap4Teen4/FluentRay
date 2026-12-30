-- Change YOUR_USERNAME to the owner of the public FluentRay repository.
local owner = "YOUR_USERNAME"
local ref = "main" -- Or use a reviewed commit SHA to pin the version.
local url = "https://raw.githubusercontent.com/" .. owner .. "/FluentRay/" .. ref .. "/main.lua"
assert(owner ~= "YOUR_USERNAME", "FluentRay: set your GitHub username first")
assert(type(loadstring) == "function", "FluentRay: loadstring unavailable. Use require in Studio.")
local ok, source = pcall(function() return game:HttpGet(url) end)
assert(ok and type(source) == "string" and source:match("%S"), "FluentRay: download failed at " .. url)
local chunk, err = loadstring(source, "FluentRay")
assert(chunk, "FluentRay: compilation failed. Check the raw URL. " .. tostring(err))
local FluentRay = chunk()
assert(type(FluentRay) == "table" and type(FluentRay.CreateWindow) == "function",
    "FluentRay: expected the library from main.lua")
-- EDIT YOUR HUB BELOW
local player=game:GetService("Players").LocalPlayer
local camera=workspace.CurrentCamera
local originalFov=camera and camera.FieldOfView or 70
local originalZoom=player.CameraMaxZoomDistance
local window=FluentRay:CreateWindow({Title="FluentRay",SubTitle="SCRIPT HUB   /   V1.0"})
local home=window:AddTab({Title="Home",Icon="⌂"})
local view=window:AddTab({Title="Camera",Icon="◎"})
local style=window:AddTab({Title="Interface",Icon="◈"})
local profiles=window:AddTab({Title="Profiles",Icon="≡"})
local options=FluentRay.Options
local colors={Lagoon=Color3.fromRGB(40,242,202),Iris=Color3.fromRGB(181,153,255),
    Arctic=Color3.fromRGB(101,197,255),Sunset=Color3.fromRGB(255,157,107)}
local hud=Instance.new("ScreenGui")
hud.Name="FluentRayStats"
hud.ResetOnSpawn=false
hud.Parent=player:WaitForChild("PlayerGui")
local stats=Instance.new("TextLabel")
stats.Size=UDim2.fromOffset(276,32)
stats.Position=UDim2.new(1,-288,0,10)
stats.BackgroundColor3=Color3.fromRGB(12,17,23)
stats.BackgroundTransparency=.15
stats.TextColor3=colors.Lagoon
stats.Font=Enum.Font.Code
stats.TextSize=14
stats.Text=""
stats.Visible=false
stats.Parent=hud
Instance.new("UICorner",stats)
home:AddParagraph({Title="Welcome, "..player.DisplayName,Content="Drag the header to move FluentRay. Search across every tab or press RightShift to hide the hub."})
home:AddSection("Live display")
home:AddToggle("FPS",{Title="Frame rate",Description="Show frames per second in the HUD."})
home:AddToggle("Coords",{Title="Coordinates",Description="Show your X, Y and Z position."})
local function ping()
    window:Notify({Title="FluentRay",Content="Hub active  /  "..player.DisplayName,Duration=3})
end
home:AddButton({Title="Test notification",Description="Preview a toast in your accent color.",Action="Preview",Callback=ping})
view:AddSection("Local camera")
local function fov(v)
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView=v end
end
view:AddSlider("FOV",{Title="Field of view",Description="Adjust the camera angle.",Min=1,Max=120,
    Default=math.floor(originalFov+.5),Suffix="°",Callback=fov})
view:AddSlider("Zoom",{Title="Maximum zoom",Description="Change your zoom limit up to 100 studs.",
    Min=1,Max=100,Default=math.clamp(math.floor(originalZoom+.5),1,100),Suffix=" studs",
    Callback=function(v) player.CameraMaxZoomDistance=v end})
view:AddButton({Title="Restore camera",Description="Return to the original game settings.",Action="Restore",Callback=function()
    options.FOV:SetValue(options.FOV.Default)
    options.Zoom:SetValue(options.Zoom.Default)
    fov(originalFov)
    player.CameraMaxZoomDistance=originalZoom
end})
style:AddSection("Appearance")
style:AddDropdown("Accent",{Title="Accent color",Description="Updates the hub and live display.",
    Values={"Lagoon","Iris","Arctic","Sunset"},Default="Lagoon",Callback=function(v)
        window:SetAccent(colors[v])
        stats.TextColor3=colors[v]
    end})
style:AddSlider("Glass",{Title="HUD transparency",Description="Adjust the live display background.",
    Min=0,Max=90,Default=15,Suffix="%",Callback=function(v) stats.BackgroundTransparency=v/100 end})
style:AddKeybind("Ping",{Title="Notification shortcut",Description="Click to rebind. RightShift is reserved.",
    Default="F6",Callback=ping})
style:AddButton({Title="Minimize hub",Description="Click FR to reopen.",Action="Hide",Callback=function() window:Toggle() end})
profiles:AddParagraph({Title="Take your settings with you",Content="Export, then select the code with Ctrl+A and copy with Ctrl+C. Save it somewhere before leaving. Paste a code here to import."})
local code=profiles:AddInput("Code",{Title="Profile code",Description="JSON text only",Placeholder="Paste settings",MaxLength=32768,Save=false})
profiles:AddButton({Title="Export settings",Action="Export",Callback=function()
    code:SetValue(window:Export())
    code.TextBox:CaptureFocus()
    code.TextBox.CursorPosition=#code.Value+1
    code.TextBox.SelectionStart=1
end})
profiles:AddButton({Title="Apply profile",Action="Import",Callback=function()
    local ok=window:Import(code.TextBox.Text)
    window:Notify({Title="Profiles",Content=ok and "Settings applied." or "Invalid code. Check the profile."})
end})
profiles:AddButton({Title="Reset settings",Action="Reset",Callback=function()
    window:Dialog({Title="Reset all settings?",Content="Your profile code will stay in the box.",
        Buttons={{Title="Reset",Callback=function() window:Reset() end},{Title="Cancel"}}})
end})
local elapsed,frames=0,0
local connection=game:GetService("RunService").RenderStepped:Connect(function(dt)
    elapsed,frames=elapsed+dt,frames+1
    if elapsed<.4 then return end
    local pieces={}
    if options.FPS.Value then table.insert(pieces,("%d FPS"):format(math.floor(frames/elapsed+.5))) end
    if options.Coords.Value and player.Character then
        local p=player.Character:GetPivot().Position
        table.insert(pieces,("%.0f  %.0f  %.0f"):format(p.X,p.Y,p.Z))
    end
    stats.Text=table.concat(pieces,"   /   ")
    stats.Visible=#pieces>0
    elapsed,frames=0,0
end)
window:OnUnload(function()
    connection:Disconnect()
    hud:Destroy()
    fov(originalFov)
    player.CameraMaxZoomDistance=originalZoom
end)
