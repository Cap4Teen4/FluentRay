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

local Window = FluentRay:CreateWindow({
    Title = "FluentRay",
    SubTitle = "MY SCRIPT HUB",
    MinimizeKey = Enum.KeyCode.RightShift
})
local Tabs = {
    Main = Window:AddTab({Title = "Main", Icon = "+"})
}
Tabs.Main:AddSection("My scripts")
local status = Tabs.Main:AddParagraph({Title = "Status", Content = "Disabled"})
Tabs.Main:AddToggle("MyToggle", {
    Title = "Example toggle",
    Description = "Update the status above.",
    Default = false,
    Callback = function(enabled)
        status:SetDesc(enabled and "Enabled" or "Disabled")
    end
})
Tabs.Main:AddButton({
    Title = "Check status",
    Callback = function()
        FluentRay:Notify({
            Title = "FluentRay",
            Content = FluentRay.Options.MyToggle.Value and "Enabled" or "Disabled"
        })
    end
})
