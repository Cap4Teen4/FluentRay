-- FluentRay 1.1 | client UI library
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local tween = game:GetService("TweenService")
local json = game:GetService("HttpService")
local rgb, pos, dim = Color3.fromRGB, UDim2.fromOffset, UDim2.new
local ink, panel, card = rgb(12,17,23), rgb(18,25,32), rgb(32,41,51)
local white, gray, rail = rgb(241,248,252), rgb(165,183,194), rgb(66,81,95)
local FR = {Version="1.1", Options={}, Unloaded=true}
local function make(kind,parent,props,radius)
    local obj = Instance.new(kind)
    for k,v in pairs(props) do obj[k]=v end
    if radius then make("UICorner",obj,{CornerRadius=UDim.new(0,radius)}) end
    obj.Parent=parent
    return obj
end
local function box(parent,x,y,w,h,color,r,kind)
    return make(kind or "Frame",parent,{Position=pos(x,y),Size=pos(w,h),
        BackgroundColor3=color or ink,BackgroundTransparency=color and 0 or 1,BorderSizePixel=0},r)
end
local function label(parent,title,x,y,w,h,size,color,bold)
    return make("TextLabel",parent,{Text=title,Position=pos(x,y),Size=pos(w,h),
        Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,TextSize=size,
        TextColor3=color or white,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd})
end
local function button(parent,title,x,y,w,h,color)
    return make("TextButton",parent,{Text=title,Position=pos(x,y),Size=pos(w,h),
        Font=Enum.Font.GothamMedium,TextSize=14,TextColor3=white,BackgroundColor3=color or ink,
        BackgroundTransparency=color and 0 or 1,BorderSizePixel=0},8)
end
local function field(parent,hint,x,y,w)
    local f=make("TextBox",parent,{Text="",PlaceholderText=hint,PlaceholderColor3=gray,
        Position=pos(x,y),Size=pos(w,34),BackgroundColor3=ink,TextColor3=white,
        ClearTextOnFocus=false,Font=Enum.Font.Gotham,TextSize=13,ClipsDescendants=true},8)
    make("UIPadding",f,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
    return f
end
local function scroll(parent,x,y,w,h)
    local s=box(parent,x,y,w,h,nil,nil,"ScrollingFrame")
    s.CanvasSize=pos(0,0)
    s.ScrollBarThickness=3
    s.ScrollBarImageColor3=rail
    s.ScrollingDirection=Enum.ScrollingDirection.Y
    return s
end
local function animate(obj,props)
    tween:Create(obj,TweenInfo.new(.16,Enum.EasingStyle.Quad),props):Play()
end
local function call(fn,...)
    if fn then
        local ok,err=pcall(fn,...)
        if not ok then warn("FluentRay callback",err) end
    end
end

function FR:CreateWindow(config)
    config=config or {}
    if not self.Unloaded then self:Destroy() end
    local host=player:WaitForChild("PlayerGui")
    local old=host:FindFirstChild("FluentRayUI")
    if old then old:Destroy() end
    local gui=make("ScreenGui",host,{Name="FluentRayUI",ResetOnSpawn=false,DisplayOrder=45,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    local W={Tabs={},Options={},Key=config.MinimizeKey or Enum.KeyCode.RightShift}
    self.Options,self.Unloaded,self.Window=W.Options,false,W
    local connections,paint,rows,keys={},{},{},{}
    local drag,capture,selected
    local accent=config.Accent or rgb(40,242,202)
    local function listen(signal,fn)
        table.insert(connections,signal:Connect(fn))
    end
    local function tint(fn)
        table.insert(paint,fn)
        fn()
    end
    function W:SetAccent(c)
        accent=c
        for _,fn in ipairs(paint) do fn() end
    end
    function W:OnUnload(fn) self.cleanup=fn end
    local closed=false
    local function cleanup()
        if closed then return end
        closed=true
        for _,c in ipairs(connections) do c:Disconnect() end
        if FR.Window==W then FR.Unloaded=true end
        call(W.cleanup)
    end
    gui.Destroying:Connect(cleanup)
    function W:Destroy() cleanup() gui:Destroy() end
    local root=box(gui,0,0,734,482,ink,16)
    root.AnchorPoint=Vector2.new(.5,.5)
    root.Position=dim(.5,0,.5,0)
    root.BackgroundTransparency=.07
    root.Active=true
    local scale=make("UIScale",root,{Scale=1})
    local minW,minH,maxW,maxH=660,410,1920,1400
    local function integer(n,lo,hi)
        return math.clamp(math.floor(n+.5),lo,hi)
    end
    local defaultW=integer(config.Width or 804,minW,maxW)
    local defaultH=integer(config.Height or 552,minH,maxH)
    local defaultScale=integer(config.ScalePercent or 100,75,150)
    local width,height,percent=defaultW,defaultH,defaultScale
    local left,top,actualW,actualH
    local function place(x,y)
        local v=gui.AbsoluteSize
        left=math.clamp(x,0,math.max(0,v.X-actualW))
        top=math.clamp(y,0,math.max(0,v.Y-actualH))
        root.Position=pos(left+actualW/2,top+actualH/2)
    end
    local function fit(center)
        local v=gui.AbsoluteSize
        local roomX,roomY=math.max(1,v.X-16),math.max(1,v.Y-16)
        local z=math.min(percent/100,roomX/minW,roomY/minH)
        local w=math.min(width,math.max(minW,math.floor(roomX/z)))
        local h=math.min(height,math.max(minH,math.floor(roomY/z)))
        scale.Scale=z
        root.Size=pos(w,h)
        actualW,actualH=w*z,h*z
        if center or not left then
            place((v.X-actualW)/2,(v.Y-actualH)/2)
        else
            place(left,top)
        end
    end
    listen(gui:GetPropertyChangedSignal("AbsoluteSize"),function()
        drag=nil
        fit(true)
    end)
    fit(true)
    function W:GetSize() return width,height,percent end
    local sizeControls
    local syncing=false
    function W:SetSize(w,h,p)
        width=integer(w or width,minW,maxW)
        height=integer(h or height,minH,maxH)
        percent=integer(p or percent,75,150)
        fit(false)
        if sizeControls then
            syncing=true
            for i,n in ipairs({width,height,percent}) do
                if sizeControls[i].Value~=n then sizeControls[i]:SetValue(n) end
            end
            syncing=false
        end
    end
    function W:ResetSize()
        self:SetSize(defaultW,defaultH,defaultScale)
        fit(true)
    end
    function W:AddResizeControls(tab)
        if sizeControls then return end
        tab:AddSection("Window size")
        local function slider(id,title,desc,lo,hi,value,suffix,apply)
            return tab:AddSlider(id,{Title=title,Description=desc,Min=lo,Max=hi,
                Default=value,Suffix=suffix,Callback=function(n)
                    if not syncing then apply(n) end
                end})
        end
        sizeControls={
            slider("FRWidth","Width","Drag the lower-right corner to resize.",minW,maxW,defaultW,"",function(n) W:SetSize(n) end),
            slider("FRHeight","Height","Show more rows without scrolling.",minH,maxH,defaultH,"",function(n) W:SetSize(nil,n) end),
            slider("FRScale","UI scale","Adjust text and controls to fit your screen.",75,150,defaultScale,"%",function(n) W:SetSize(nil,nil,n) end)
        }
        self:SetSize(width,height,percent)
        tab:AddButton({Title="Reset window",Description="Restore the default size and center the hub.",
            Action="Reset",Callback=function() W:ResetSize() end})
    end
    local border=make("UIStroke",root,{Thickness=1.4,Transparency=.55})
    local logo=box(root,16,16,36,36,accent,10)
    local mark=label(logo,"FR",0,0,36,36,16,ink,true)
    mark.TextXAlignment=Enum.TextXAlignment.Center
    label(root,config.Title or "FluentRay",62,14,255,23,18,white,true)
    label(root,config.SubTitle or "SCRIPT HUB   /   1.0",62,36,255,17,11,gray)
    local handle=box(root,0,0,328,66)
    local search=field(root,"Search all controls",340,17,232)
    search.BackgroundColor3=card
    local clear=button(root,"×",575,17,30,34)
    local mini=button(root,"−",630,17,36,34,card)
    local close=button(root,"×",677,17,36,34,card)
    local reopen=button(gui,"FR",12,80,48,44,accent)
    reopen.Visible=false
    reopen.TextColor3=ink
    local side=scroll(root,14,82,166,342)
    local footer=label(root,"",20,435,160,30,12,gray)
    local area=box(root,188,68,534,402,panel,12)
    local heading=label(area,"",16,6,500,44,20,white,true)
    local list=scroll(area,12,52,512,340)
    local empty=label(list,"No matching controls",8,0,484,42,14,gray)
    empty.Visible=false
    search.Size=dim(1,-502,0,34)
    clear.Position=dim(1,-159,0,17)
    mini.Position=dim(1,-104,0,17)
    close.Position=dim(1,-57,0,17)
    side.Size=dim(0,166,1,-140)
    footer.Position=dim(0,20,1,-47)
    area.Size=dim(1,-200,1,-98)
    heading.Size=dim(1,-34,0,44)
    list.Size=dim(1,-22,1,-62)
    empty.Size=dim(1,-28,0,42)
    local grip=button(root,"",0,0,40,30)
    grip.Name="ResizeGrip"
    grip.Position=dim(1,-40,1,-30)
    grip.AutoButtonColor=false
    grip.Active=true
    grip.ZIndex=4
    for i=0,2 do
        local stroke=box(grip,10+5*i,11+4*i,22-5*i,2,accent,1)
        stroke.Rotation=-45
        tint(function() stroke.BackgroundColor3=accent end)
    end
    tint(function()
        border.Color=accent
        logo.BackgroundColor3=accent
        reopen.BackgroundColor3=accent
    end)
    function W:SetKey(k)
        self.Key=k
        footer.Text=k.Name.."   /   Toggle hub"
    end
    W:SetKey(W.Key)
    function W:Toggle()
        root.Visible=not root.Visible
        reopen.Visible=not root.Visible
        drag=nil
        if capture then capture.draw() capture=nil end
    end
    mini.Activated:Connect(function() W:Toggle() end)
    reopen.Activated:Connect(function() W:Toggle() end)
    clear.Activated:Connect(function() search.Text="" end)
    local function draggable(obj,begin)
        obj.InputBegan:Connect(function(i)
            local kind=i.UserInputType
            if kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.Touch then
                drag={source=i,move=begin(i.Position)}
                drag.move(i.Position)
            end
        end)
    end
    draggable(handle,function(start)
        local x,y=left,top
        return function(p) place(x+p.X-start.X,y+p.Y-start.Y) end
    end)
    draggable(grip,function(start)
        local z=scale.Scale
        local w,h=actualW/z,actualH/z
        local started=false
        local v=gui.AbsoluteSize
        local limitX=math.max(minW,math.floor((v.X-math.max(16,left))/z))
        local limitY=math.max(minH,math.floor((v.Y-math.max(16,top))/z))
        return function(p)
            if not started and p.X==start.X and p.Y==start.Y then return end
            started=true
            W:SetSize(math.min(limitX,w+(p.X-start.X)/z),math.min(limitY,h+(p.Y-start.Y)/z))
        end
    end)
    listen(input.WindowFocusReleased,function() drag=nil end)
    listen(input.InputChanged,function(i)
        if drag and (drag.source==i or (drag.source.UserInputType==Enum.UserInputType.MouseButton1
            and i.UserInputType==Enum.UserInputType.MouseMovement)) then drag.move(i.Position) end
    end)
    listen(input.InputEnded,function(i)
        if drag and (i==drag.source or (i.UserInputType==Enum.UserInputType.MouseButton1 and drag.source.UserInputType==i.UserInputType)) then drag=nil end
    end)
    local modal
    function W:Dialog(d)
        if modal then modal:Destroy() end
        modal=box(root,0,0,734,482,ink,16,"TextButton")
        modal.Size=dim(1,0,1,0)
        modal.Text=""
        modal.AutoButtonColor=false
        modal.BackgroundTransparency=.23
        modal.ZIndex=10
        local dialog=box(modal,167,147,400,188,card,12)
        dialog.Position=dim(.5,-200,.5,-94)
        label(dialog,d.Title,20,12,360,36,18,white,true)
        local body=label(dialog,d.Content or "",20,48,360,70,14,gray)
        body.TextWrapped=true
        local actions=d.Buttons or {{Title="OK"}}
        local width=368/#actions
        for i,a in ipairs(actions) do
            local b=button(dialog,a.Title,20+(i-1)*width,131,width-8,38,i==1 and accent or ink)
            if i==1 then b.TextColor3=ink end
            b.Activated:Connect(function() modal:Destroy() modal=nil call(a.Callback) end)
        end
    end
    close.Activated:Connect(function()
        W:Dialog({Title="Unload FluentRay?",Content="This stops the hub until you run it again.",
            Buttons={{Title="Unload",Callback=function() W:Destroy() end},{Title="Cancel"}}})
    end)
    listen(input.InputBegan,function(i,processed)
        if processed or input:GetFocusedTextBox() or modal or i.KeyCode==Enum.KeyCode.Unknown then return end
        if capture then
            local target=capture
            capture=nil
            if i.KeyCode~=Enum.KeyCode.Escape then target:SetValue(i.KeyCode.Name) end
            target.draw()
        elseif i.KeyCode==W.Key then W:Toggle()
        else
            for _,opt in ipairs(keys) do
                if opt.Value==i.KeyCode.Name then call(opt.action) end
            end
        end
    end)
    local notices={}
    function W:Notify(d)
        if closed then return end
        local n=box(gui,0,0,292,82,panel,12)
        n.ZIndex=20
        box(n,9,13,3,56,accent,2)
        label(n,d.Title or "FluentRay",22,7,255,24,14,accent,true)
        label(n,d.Content or "",22,30,255,44,13,white).TextWrapped=true
        n.Position=dim(1,4,1,-96)
        table.insert(notices,1,n)
        if #notices>3 then table.remove(notices):Destroy() end
        local function arrange()
            for i,item in ipairs(notices) do animate(item,{Position=dim(1,-306,1,-90*i-6)}) end
        end
        arrange()
        task.delay(d.Duration or 3,function()
            if closed then return end
            local i=table.find(notices,n)
            if i then table.remove(notices,i) n:Destroy() arrange() end
        end)
    end
    local function layout()
        local q=string.lower(search.Text)
        heading.Text=q~="" and "Search results" or (selected and selected.Title or "")
        local y=0
        for _,row in ipairs(rows) do
            local show=row.tab==selected
            if q~="" then
                show=not row.section and string.find(string.lower(row.name.." "..row.desc.Text.." "..row.tab.Title),q,1,true)~=nil
            end
            row.frame.Visible=show
            if show then
                row.frame.Position=pos(0,y)
                y=y+row.frame.Size.Y.Offset+8
            end
        end
        empty.Visible=y==0
        list.CanvasSize=pos(0,y)
        for _,tab in ipairs(W.Tabs) do tab.paint() end
    end
    search:GetPropertyChangedSignal("Text"):Connect(function()
        list.CanvasPosition=Vector2.new(0,0)
        layout()
    end)
    function W:SelectTab(index)
        selected=assert(self.Tabs[index],"Unknown tab")
        search.Text=""
        list.CanvasPosition=Vector2.new(0,0)
        layout()
    end
    local function rowFor(tab,d,h,section)
        local f=box(list,0,0,502,h,card,9)
        f.BackgroundTransparency=section and 1 or .15
        local width=d.Full and 474 or 265
        local title=label(f,d.Title,14,section and 0 or 7,width,23,section and 12 or 14,white,true)
        local desc=label(f,d.Description or d.Content or "",14,30,width,h-34,12,gray)
        f.Size=dim(1,-10,0,h)
        title.Size=dim(1,width-502,0,23)
        desc.Size=dim(1,width-502,0,h-34)
        desc.TextWrapped=true
        desc.TextYAlignment=Enum.TextYAlignment.Top
        if section then tint(function() title.TextColor3=accent end) end
        local row={frame=f,name=d.Title,desc=desc,tab=tab,section=section}
        function row:SetDesc(s) desc.Text=s layout() end
        function row:SetTitle(s) title.Text=s row.name=s layout() end
        table.insert(rows,row)
        layout()
        return row
    end
    local function option(tab,id,d,initial,normalize,render)
        assert(type(id)=="string" and not W.Options[id],"Expected unique option ID")
        local o=rowFor(tab,d,66)
        W.Options[id]=o
        local listeners={}
        function o:OnChanged(fn)
            table.insert(listeners,fn)
            return self
        end
        o.normalize=normalize
        function o.draw() render(o.frame,o.Value) end
        function o:SetValue(value)
            local v=normalize(value)
            if v==nil then return false end
            local changed=v~=self.Value
            self.Value=v
            self.draw()
            if changed then
                call(d.Callback,v)
                for _,fn in ipairs(listeners) do call(fn,v) end
            end
            return true
        end
        o.Set=o.SetValue
        o.Value=normalize(initial)
        assert(o.Value~=nil,"Invalid default for "..id)
        o.Default=o.Value
        o.Save=d.Save~=false
        return o
    end
    local Tab={}
    Tab.__index=Tab
    function W:AddTab(d)
        local index=#self.Tabs+1
        local tab=setmetatable({Title=d.Title},Tab)
        self.Tabs[index]=tab
        local b=button(side,"",0,(index-1)*48,160,42,card)
        local badge=label(b,d.Icon or string.format("%02d",index),10,0,31,42,13,gray,true)
        local title=label(b,d.Title,43,0,114,42,14,white,true)
        local line=box(b,0,10,3,22,accent,2)
        function tab.paint()
            local active=selected==tab and search.Text==""
            line.Visible=active
            line.BackgroundColor3=accent
            b.BackgroundColor3=accent
            b.BackgroundTransparency=active and .88 or 1
            title.TextColor3=active and white or gray
            badge.TextColor3=active and accent or gray
        end
        tint(tab.paint)
        side.CanvasSize=pos(0,index*48)
        b.Activated:Connect(function() W:SelectTab(index) end)
        if index==1 then W:SelectTab(1) end
        return tab
    end
    function Tab:AddSection(title)
        return rowFor(self,{Title=string.upper(title),Full=true},34,true)
    end
    function Tab:AddParagraph(d)
        return rowFor(self,{Title=d.Title,Content=d.Content,Full=true},d.Height or 78)
    end
    function Tab:AddButton(d)
        local o=rowFor(self,d,66)
        local b=button(o.frame,d.Action or "Run  →",360,15,126,36,ink)
        b.Position=dim(1,-142,0,15)
        tint(function() b.TextColor3=accent end)
        b.Activated:Connect(function() call(d.Callback) end)
        return o
    end
    function Tab:AddToggle(id,d)
        local track,dot
        local o=option(self,id,d,d.Default==true,function(v)
            if type(v)=="boolean" then return v end
        end,function(_,v)
            animate(track,{BackgroundColor3=v and accent or rail})
            animate(dot,{Position=pos(v and 25 or 3,3),BackgroundColor3=v and ink or white})
        end)
        track=box(o.frame,438,20,48,26,rail,14)
        track.Position=dim(1,-64,0,20)
        dot=box(track,3,3,20,20,white,10)
        local toggleHit=button(o.frame,"",0,0,502,66)
        toggleHit.Size=dim(1,0,1,0)
        toggleHit.Activated:Connect(function() o:SetValue(not o.Value) end)
        tint(o.draw)
        return o
    end
    function Tab:AddSlider(id,d)
        local lo,hi=d.Min,d.Max
        local step=d.Increment or 10^-(d.Rounding or 0)
        assert(hi>lo and step>0,"Invalid slider range")
        local fill,knob,value
        local o=option(self,id,d,d.Default or lo,function(v)
            if type(v)=="number" and v==v then
                return math.clamp(lo+math.floor((v-lo)/step+.5)*step,lo,hi)
            end
        end,function(_,v)
            local ratio=(v-lo)/(hi-lo)
            fill.Size=dim(ratio,0,1,0)
            fill.BackgroundColor3=accent
            knob.Position=dim(ratio,-6,0,-4)
            value.Text=string.format("%.6g",v)..(d.Suffix or "")
            value.TextColor3=accent
        end)
        value=label(o.frame,"",300,6,186,22,13,accent,true)
        value.TextXAlignment=Enum.TextXAlignment.Right
        local hit=button(o.frame,"",300,25,186,36)
        value.Position=dim(1,-202,0,6)
        hit.Position=dim(1,-202,0,25)
        local bar=box(hit,0,16,186,5,rail,3)
        fill=box(bar,0,0,0,5,accent,3)
        knob=box(bar,0,-4,13,13,white,7)
        draggable(hit,function()
            local x,len=bar.AbsolutePosition.X,math.max(1,bar.AbsoluteSize.X)
            return function(p)
                o:SetValue(lo+(hi-lo)*math.clamp((p.X-x)/len,0,1))
            end
        end)
        tint(o.draw)
        return o
    end
    function Tab:AddDropdown(id,d)
        local b
        local values=d.Values
        local o=option(self,id,d,d.Default or 1,function(v)
            if type(v)=="number" then v=values[v] end
            if type(v)=="string" and table.find(values,v) then return v end
        end,function(_,v) b.Text=v.."    ▼" end)
        b=button(o.frame,"",300,15,186,36,ink)
        b.Position=dim(1,-202,0,15)
        b.TextTruncate=Enum.TextTruncate.AtEnd
        local menu=scroll(o.frame,12,64,478,math.min(#values*36,144))
        menu.Size=dim(1,-24,0,math.min(#values*36,144))
        menu.Visible=false
        menu.CanvasSize=pos(0,#values*36)
        local function expand(open)
            menu.Visible=open
            o.frame.Size=dim(1,-10,0,open and 74+menu.Size.Y.Offset or 66)
            layout()
        end
        for i,v in ipairs(values) do
            local choice=button(menu,v,0,(i-1)*36,470,32,ink)
            choice.Size=dim(1,-8,0,32)
            choice.Activated:Connect(function() expand(false) o:SetValue(v) end)
        end
        b.Activated:Connect(function() expand(not menu.Visible) end)
        o.draw()
        return o
    end
    function Tab:AddInput(id,d)
        local f
        local o=option(self,id,d,d.Default or "",function(v)
            if type(v)=="string" and #v<=(d.MaxLength or 256) then return v end
        end,function(_,v) f.Text=v end)
        f=field(o.frame,d.Placeholder or "Enter text",300,16,186)
        f.Position=dim(1,-202,0,16)
        f.FocusLost:Connect(function() if not o:SetValue(f.Text) then o.draw() end end)
        o.TextBox=f
        o.draw()
        return o
    end
    function Tab:AddKeybind(id,d)
        local b
        local o=option(self,id,{Title=d.Title,Description=d.Description,Callback=d.ChangedCallback,Save=d.Save},
            d.Default or "F6",function(v)
                if type(v)=="string" and v~="Unknown" and v~=W.Key.Name and pcall(function() return Enum.KeyCode[v].Name end) then return v end
            end,function(_,v) b.Text=v end)
        o.action=d.Callback
        table.insert(keys,o)
        b=button(o.frame,"",300,15,186,36,ink)
        b.Position=dim(1,-202,0,15)
        b.Activated:Connect(function()
            if capture then capture.draw() end
            capture=o
            b.Text="Press a key…"
        end)
        o.draw()
        return o
    end
    function W:Export()
        local data={}
        for id,o in pairs(self.Options) do if o.Save then data[id]=o.Value end end
        return json:JSONEncode(data)
    end
    function W:Import(s)
        if type(s)~="string" or #s>32768 then return false end
        local ok,data=pcall(json.JSONDecode,json,s)
        if not ok or type(data)~="table" or not next(data) then return false end
        for id,v in pairs(data) do
            local o=self.Options[id]
            if not o or not o.Save or o.normalize(v)==nil then return false end
        end
        for id,v in pairs(data) do self.Options[id]:SetValue(v) end
        return true
    end
    function W:Reset()
        for _,o in pairs(self.Options) do if o.Save then o:SetValue(o.Default) end end
    end
    return W
end
function FR:Notify(d) self.Window:Notify(d) end
function FR:Destroy() if self.Window then self.Window:Destroy() end end
return FR
