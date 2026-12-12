local addon = CreateFrame("Frame", "WoWChatCopyLinksEventFrame")
local DB, history = nil, {}
local MAX_HISTORY = 500
local nextID, byID = 0, {}
local channels = {
 CHAT_MSG_SYSTEM=true, CHAT_MSG_YELL=true, CHAT_MSG_SAY=true, CHAT_MSG_RAID=true, CHAT_MSG_RAID_LEADER=true,
 CHAT_MSG_BATTLEGROUND=true, CHAT_MSG_BATTLEGROUND_LEADER=true,
 CHAT_MSG_CHANNEL=true,
 CHAT_MSG_GUILD=true,
 CHAT_MSG_PARTY=true, CHAT_MSG_PARTY_LEADER=true,
 CHAT_MSG_WHISPER=true, CHAT_MSG_WHISPER_INFORM=true,
}
local function Clean(s)
 s = tostring(s or "")
 s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
 s = s:gsub("|H.-|h(.-)|h", "%1")
 return s
end
local function ExtractLinks(s)
 local result, seen = {}, {}
 local function add(v)
  v = v:gsub("[%.,;!%?%)%]%}]+$", "")
  if v ~= "" and not seen[v] then seen[v]=true; result[#result+1]=v end
 end
 for v in s:gmatch("https?://[^%s<>\"']+") do add(v) end
 for v in s:gmatch("www%.[%w%-%.]+[^%s<>\"']*") do add(v) end
 for v in s:gmatch("[%w%-_]+%.[%a][%a][%a]?[%a]?[^%s<>\"']*") do
  if v:match("^[%w%-_]+%.[%a]+") then add(v) end
 end
 return result
end
local ui = CreateFrame("Frame", "WoWChatCopyLinksWindow", UIParent)
ui:SetWidth(900); ui:SetHeight(650); ui:SetPoint("CENTER"); ui:SetFrameStrata("DIALOG")
ui:SetMovable(true); ui:SetResizable(true); ui:SetMinResize(720,500); ui:SetMaxResize(UIParent:GetWidth(),UIParent:GetHeight()); ui:SetClampedToScreen(true)
ui:EnableMouse(true); ui:RegisterForDrag("LeftButton")
local function SaveGeometry()
 if DB then local x,y=ui:GetCenter(); DB.x=x; DB.y=y; DB.width=ui:GetWidth(); DB.height=ui:GetHeight() end
end
ui:SetScript("OnDragStart", function(self) self:StartMoving() end)
ui:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SaveGeometry() end)
ui:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=32,insets={left=11,right=12,top=12,bottom=11}})
local solid=ui:CreateTexture(nil,"BACKGROUND"); solid:SetPoint("TOPLEFT",10,-10); solid:SetPoint("BOTTOMRIGHT",-10,10); solid:SetTexture(0,0,0,1)
ui:Hide()
local function Label(text,x,y)
 local f=ui:CreateFontString(nil,"OVERLAY","GameFontNormal"); f:SetPoint("TOPLEFT",x,y); f:SetText(text); return f
end
local function Button(text,w,parent)
 local b=CreateFrame("Button",nil,parent or ui,"UIPanelButtonTemplate"); b:SetWidth(w); b:SetHeight(24); b:SetText(text); return b
end
local title=Label("WoW Chat Copy & Links",25,-18)
local close=CreateFrame("Button",nil,ui,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",-5,-5)
local function ResetGeometry()
 ui:StopMovingOrSizing(); ui:ClearAllPoints(); ui:SetPoint("CENTER")
 ui:SetWidth(math.min(900,UIParent:GetWidth())); ui:SetHeight(math.min(650,UIParent:GetHeight())); SaveGeometry()
end
local reset=Button("Reset Window Size",145); reset:SetPoint("TOPRIGHT",-40,-12); reset:SetScript("OnClick",ResetGeometry)
local grip=CreateFrame("Button",nil,ui); grip:SetWidth(20); grip:SetHeight(20); grip:SetPoint("BOTTOMRIGHT",-7,7)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
grip:EnableMouse(true)
local function StopResize() if grip.sizing then grip.sizing=nil; ui:StopMovingOrSizing(); SaveGeometry() end end
grip:SetScript("OnMouseDown",function(self,button) if button=="LeftButton" then self.sizing=true; ui:StartSizing("BOTTOMRIGHT") end end)
grip:SetScript("OnMouseUp",StopResize)
grip:SetScript("OnUpdate",function() if grip.sizing and not IsMouseButtonDown("LeftButton") then StopResize() end end)
ui:SetScript("OnHide",StopResize)
local opacity=CreateFrame("Slider","WoWCCLOpacity",ui,"OptionsSliderTemplate")
opacity:SetWidth(145); opacity:SetHeight(16); opacity:SetPoint("TOPRIGHT",-45,-151); opacity:SetMinMaxValues(0.15,1); opacity:SetValueStep(0.05)
WoWCCLOpacityLow:SetText("15%"); WoWCCLOpacityHigh:SetText("100%")
local function ApplyOpacity(value)
 solid:SetTexture(0,0,0,value); WoWCCLOpacityText:SetText("Background Opacity: "..math.floor(value*100+0.5).."%")
end
opacity:SetScript("OnValueChanged",function(self,value) if DB then DB.opacity=value end; ApplyOpacity(value) end)
local search=CreateFrame("EditBox",nil,ui,"InputBoxTemplate"); search:SetAutoFocus(false); search:SetHeight(24); search:SetPoint("TOPLEFT",30,-194); search:SetPoint("TOPRIGHT",-185,-194)
local clear=Button("Clear",65); clear:SetPoint("LEFT",search,"RIGHT",8,0); clear:SetScript("OnClick",function() search:SetText(""); search:ClearFocus() end)
local count=Label("",0,0); count:ClearAllPoints(); count:SetPoint("LEFT",clear,"RIGHT",8,0)
Label("Recent messages / Search",25,-175)
local scroll=CreateFrame("ScrollFrame","WoWChatCopyLinksScroll",ui,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",25,-225); scroll:SetPoint("BOTTOMRIGHT",-45,160)
local content=CreateFrame("Frame",nil,scroll); content:SetWidth(800); content:SetHeight(1); scroll:SetScrollChild(content)
local footer=CreateFrame("Frame",nil,ui); footer:SetPoint("BOTTOMLEFT",20,18); footer:SetPoint("BOTTOMRIGHT",-20,18); footer:SetHeight(140); footer:SetFrameLevel(ui:GetFrameLevel()+5)
local function CopyField(label,y)
 local caption=footer:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); caption:SetPoint("TOPLEFT",5,y); caption:SetText(label)
 local e=CreateFrame("EditBox",nil,footer); e:SetAutoFocus(false); e:SetHeight(26); e:SetPoint("TOPLEFT",5,y-15); e:SetPoint("TOPRIGHT",-5,y-15); e:SetFontObject(GameFontHighlight); e:SetTextInsets(7,7,2,2)
 e:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); e:SetBackdropColor(0.07,0.07,0.07,1); e:SetBackdropBorderColor(0.55,0.55,0.55,1); return e
end
local edit=CopyField("Message Text",-43); ui.edit=edit
local links=CopyField("Web Links",-90); ui.links=links
for _,e in ipairs({edit,links,search}) do e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end) end
local function ShowCopy(text) ui:Show(); edit:SetText(Clean(text)); edit:SetFocus(); edit:HighlightText() end
local selected=Label("Selected player: none",25,0); selected:ClearAllPoints(); selected:SetPoint("TOPLEFT",footer,"TOPLEFT",5,-10)
local player, exactPlayer
local rows={}
local fonts={ ["Friz Quadrata"]=STANDARD_TEXT_FONT, ["Arial Narrow"]="Fonts\\ARIALN.TTF", ["Morpheus"]="Fonts\\MORPHEUS.TTF", ["Skurri"]="Fonts\\SKURRI.TTF" }
local function ApplyFont(f)
 if not f then return end
 local name=DB and DB.messageFont or "Default Chat Font"
 local path=fonts[name] or (ChatFrame1 and ChatFrame1:GetFont()) or STANDARD_TEXT_FONT
 local size=DB and DB.fontSize or 14
 if not f:SetFont(path,size) then f:SetFont(STANDARD_TEXT_FONT,size) end
end
local ColorHex
local function TextAction(text,parent)
 local b=CreateFrame("Button",nil,parent); b:SetWidth(30); b:SetHeight(24); b:SetNormalFontObject(GameFontHighlight); local fs=b:CreateFontString(nil,"OVERLAY","GameFontHighlight"); fs:SetPoint("CENTER"); b:SetFontString(fs); b:SetText(text); return b
end
local function Lower(t)
 t=string.lower(t); t=t:gsub("\208[\144-\159]",function(c) return string.char(208,c:byte(2)+32) end):gsub("\208[\160-\175]",function(c) return string.char(209,c:byte(2)-32) end):gsub("\208\129","\209\145"); return t
end
local function Whisper() if player then ChatFrame_OpenChat("/w "..player.." ") end end
local function UpdateRows() end
local function FindPlayer() if player then search:SetText(player); exactPlayer=player; UpdateRows() end end
local function Select(entry) player=entry.sender; ui.selected=entry; selected:SetText("Selected player: "..player); UpdateRows() end
local menu=CreateFrame("Frame","WoWCCLPlayerMenu",ui,"UIDropDownMenuTemplate")
local function PlayerMenu()
 EasyMenu({{text="Whisper",notCheckable=true,func=Whisper},{text="Copy Name",notCheckable=true,func=function() ShowCopy(player) end},{text="Find Messages",notCheckable=true,func=FindPlayer}},menu,"cursor",0,0,"MENU")
end
for i,v in ipairs({{"Whisper",Whisper},{"Copy Name",function() if player then ShowCopy(player) end end},{"Find Messages",FindPlayer}}) do local b=Button(v[1],100,footer); b:SetPoint("TOPRIGHT",-5-(3-i)*105,-3); b:SetScript("OnClick",v[2]) end
UpdateRows=function()
 local q=Lower(search:GetText() or ""); local n,y=0,0; local width=math.max(300,scroll:GetWidth()); content:SetWidth(width)
 for _,entry in ipairs(history) do
  if (exactPlayer and entry.sender==exactPlayer) or (not exactPlayer and Lower((entry.label or entry.channel).." "..entry.sender.." "..entry.message):find(q,1,true)) then
   n=n+1; local r=rows[n]
   if not r then
    r=CreateFrame("Frame",nil,content)
    r.bg=r:CreateTexture(nil,"BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetTexture(0.35,0.28,0.12,0.5)
    r.name=CreateFrame("Button",nil,r); r.name:SetWidth(190); r.name:SetHeight(24); r.name:SetNormalFontObject(GameFontHighlight); r.name:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD"); local nameText=r.name:CreateFontString(nil,"OVERLAY","GameFontHighlight"); nameText:SetPoint("LEFT",r.name,"LEFT",0,0); nameText:SetJustifyH("LEFT"); r.name:SetFontString(nameText); r.name:SetPoint("TOPLEFT",0,0); r.name:RegisterForClicks("LeftButtonUp","RightButtonUp"); r.name:SetScript("OnClick",function(self,button) Select(r.entry); if button=="RightButton" then PlayerMenu() end end); r.name:SetScript("OnDoubleClick",function() Select(r.entry); Whisper() end)
    r.text=r:CreateFontString(nil,"OVERLAY","GameFontHighlight"); r.text:SetPoint("TOPLEFT",195,-4); r.text:SetJustifyH("LEFT"); r.text:SetJustifyV("TOP")
    r.c=TextAction("[C]",r); r.c:SetPoint("TOPRIGHT",-38,0); r.c:SetScript("OnClick",function() Select(r.entry); ShowCopy(r.entry.message); links:SetText(table.concat(ExtractLinks(r.entry.message),"  ")) end)
    r.l=TextAction("[L]",r); r.l:SetPoint("TOPRIGHT",0,0); r.l:SetScript("OnClick",function() Select(r.entry); local urls=table.concat(ExtractLinks(r.entry.message),"  "); links:SetText(urls); ShowCopy(urls) end)
    rows[n]=r
   end
   r.entry=entry; r:ClearAllPoints(); r:SetPoint("TOPLEFT",0,-y); r:SetWidth(width); r.name:SetText("["..(entry.label or entry.channel).."] "..entry.sender); ApplyFont(r.name:GetFontString()); ApplyFont(r.text); r.name:SetHeight((DB and DB.fontSize or 14)+8); local nw=math.min(width*0.48,math.max(190,r.name:GetFontString():GetStringWidth()+8)); r.name:SetWidth(nw); r.name:GetFontString():SetWidth(nw); r.text:ClearAllPoints(); r.text:SetPoint("TOPLEFT",nw+5,-4)
   local c=ChatTypeInfo[entry.channel] or ChatTypeInfo.SAY; r.name:GetFontString():SetTextColor(c.r,c.g,c.b); r.text:SetTextColor(c.r,c.g,c.b); r.text:SetWidth(math.max(50,width-nw-80)); r.text:SetText(entry.message)
   local h=math.max((DB and DB.fontSize or 14)+12,r.text:GetStringHeight()+10); r:SetHeight(h); y=y+h; if player==entry.sender then r.bg:Show() else r.bg:Hide() end
   r.c:SetText("|cff"..ColorHex("copyColor","808080").."[C]|r"); r.l:SetText("|cff"..ColorHex("linkColor","505050").."[L]|r")
   if not DB or DB.showCopy~=false then r.c:Show() else r.c:Hide() end
   if #ExtractLinks(entry.message)>0 and (not DB or DB.showLinks~=false) then r.l:Show() else r.l:Hide() end; r:Show()
  end
 end
 for i=n+1,#rows do rows[i]:Hide() end
 content:SetHeight(math.max(1,y)); count:SetText(n.." / "..#history)
end
search:SetScript("OnTextChanged",function() exactPlayer=nil; scroll:SetVerticalScroll(0); UpdateRows() end)
ui:SetScript("OnSizeChanged",function() if ui:IsShown() then UpdateRows() end end)
ui:SetScript("OnShow",UpdateRows)
local function Trim() while #history>MAX_HISTORY do local old=table.remove(history); byID[old.id]=nil end end
local limit=CreateFrame("Frame","WoWCCLHistoryLimit",ui,"UIDropDownMenuTemplate"); limit:SetPoint("TOPLEFT",105,-75); UIDropDownMenu_SetWidth(limit,100)
UIDropDownMenu_Initialize(limit,function(self,level) for _,v in ipairs({100,250,500,1000,2000}) do local value=v; local info=UIDropDownMenu_CreateInfo(); info.text=tostring(value); info.checked=MAX_HISTORY==value; info.func=function() MAX_HISTORY=value; DB.historyLimit=value; UIDropDownMenu_SetText(limit,tostring(value)); Trim(); UpdateRows() end; UIDropDownMenu_AddButton(info,level) end end)
Label("History Limit",25,-86)
-- Per-character-visible chat controls; settings persist in SavedVariables.
local settingsTitle=ui:CreateFontString(nil,"OVERLAY","GameFontNormal")
settingsTitle:SetPoint("TOPLEFT",25,-43)
settingsTitle:SetText("Chat buttons:")
local function MakeToggle(label,x,key)
 local cb=CreateFrame("CheckButton",nil,ui,"UICheckButtonTemplate")
 cb:SetWidth(22); cb:SetHeight(22); cb:SetPoint("TOPLEFT",x,-35)
 local txt=ui:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 txt:SetPoint("LEFT",cb,"RIGHT",1,0); txt:SetText(label)
 cb:SetScript("OnClick",function(self)
  if DB then DB[key]=not not self:GetChecked(); UpdateRows() end
 end)
 cb:SetScript("OnShow",function(self)
  self:SetChecked(not DB or DB[key]~=false)
 end)
 return cb
end
local copyToggle=MakeToggle("[C] Copy",130,"showCopy")
local linkToggle=MakeToggle("[L] Links",225,"showLinks")
-- Twenty independently selectable colors, stored as palette keys in SavedVariables.
local palette = {
 {"White", "FFFFFF"}, {"Light Gray", "C0C0C0"}, {"Gray", "808080"},
 {"Dark Gray", "505050"}, {"Charcoal", "303030"}, {"Black", "000000"},
 {"Yellow", "FFD100"}, {"Gold", "C49A35"}, {"Orange", "FF8C00"},
 {"Brown", "80502A"}, {"Red", "FF4040"}, {"Dark Red", "8B2020"},
 {"Green", "1EFF00"}, {"Dark Green", "176B32"}, {"Blue", "3498FF"},
 {"Dark Blue", "204A8B"}, {"Purple", "A050E0"},
 {"Dark Purple", "54277A"}, {"Pink", "FF70CB"}, {"Teal", "247F83"},
}
local paletteMap = {}
for _, color in ipairs(palette) do paletteMap[color[1]] = color[2] end
ColorHex=function(key, fallback)
 return paletteMap[DB and DB[key] or ""] or fallback
end
local colorTitle=ui:CreateFontString(nil,"OVERLAY","GameFontNormal")
colorTitle:SetPoint("TOPLEFT",25,-65)
colorTitle:SetText("")
local function CreateColorDropdown(key, title, x, default)
 local label=ui:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 label:SetPoint("TOPLEFT",x,-62); label:SetText(title)
 local drop=CreateFrame("Frame","WoWCCLColorDrop"..key,ui,"UIDropDownMenuTemplate")
 drop:SetPoint("TOPLEFT",x-17,-76)
 UIDropDownMenu_SetWidth(drop,125)
 local function Refresh()
  local selected=(DB and DB[key]) or default
  UIDropDownMenu_SetText(drop, "|cff"..ColorHex(key,paletteMap[default])..selected.."|r")
 end
 UIDropDownMenu_Initialize(drop,function(self,level)
  for _,color in ipairs(palette) do
   local name,hex=color[1],color[2]
   local info=UIDropDownMenu_CreateInfo()
   info.text="|cff"..hex..name.."|r"
   info.checked=(DB and DB[key]==name) or (not DB and name==default)
   info.func=function()
    if DB then DB[key]=name end
    Refresh(); UpdateRows()
   end
   UIDropDownMenu_AddButton(info,level)
  end
 end)
 drop:SetScript("OnShow",Refresh)
 Refresh()
 return drop
end
CreateColorDropdown("copyColor","[C] Copy",250,"Gray")
CreateColorDropdown("linkColor","[L] Links",405,"Dark Gray")
local fontDrop=CreateFrame("Frame","WoWCCLFontDrop",ui,"UIDropDownMenuTemplate"); fontDrop:SetPoint("TOPLEFT",105,-121); UIDropDownMenu_SetWidth(fontDrop,155)
Label("Message Font",25,-132)
UIDropDownMenu_Initialize(fontDrop,function(self,level)
 for _,v in ipairs({"Default Chat Font","Friz Quadrata","Arial Narrow","Morpheus","Skurri"}) do
  local name=v; local info=UIDropDownMenu_CreateInfo(); info.text=name; info.checked=DB and DB.messageFont==name; info.func=function() DB.messageFont=name; UIDropDownMenu_SetText(fontDrop,name); UpdateRows() end; UIDropDownMenu_AddButton(info,level)
 end
end)
local fontSize=CreateFrame("Slider","WoWCCLFontSize",ui,"OptionsSliderTemplate"); fontSize:SetWidth(125); fontSize:SetHeight(16); fontSize:SetPoint("TOPLEFT",320,-145); fontSize:SetMinMaxValues(10,24); fontSize:SetValueStep(1)
WoWCCLFontSizeLow:SetText("10"); WoWCCLFontSizeHigh:SetText("24")
fontSize:SetScript("OnValueChanged",function(self,value) value=math.floor(value+0.5); if DB then DB.fontSize=value end; WoWCCLFontSizeText:SetText("Font Size: "..value); if ui:IsShown() then UpdateRows() end end)

-- Filter rules are shared by the history listener and the chat display filter.
local filterKeys={"System","Guild","World","Say","Yell"}
local filterWindow, filterButton
local function FilterSettings()
 if not DB then return end
 if type(DB.filters)~="table" then DB.filters={} end
 local d=DB.filters
 if d.enabled==nil then d.enabled=false end
 if d.keep==nil then d.keep=true end
 if d.show==nil then d.show=true end
 d.alpha=math.max(.15,math.min(1,tonumber(d.alpha) or .4))
 d.opacity=math.max(.15,math.min(1,tonumber(d.opacity) or 1))
 for _,k in ipairs(filterKeys) do
  if type(d[k])~="table" then d[k]={enabled=false,all=false,begin=true,contains=true,case=false,starts="",words=""} end
 end
 return d
end
local filterCounts, lastBlocked={},{}
local function FilterKey(event,...)
 if event=="CHAT_MSG_SYSTEM" then return "System" end
 if event=="CHAT_MSG_GUILD" then return "Guild" end
 if event=="CHAT_MSG_SAY" then return "Say" end
 if event=="CHAT_MSG_YELL" then return "Yell" end
 if event=="CHAT_MSG_CHANNEL" then
  local name=Lower(tostring((select(7,...)) or ""))
  local full=Lower(tostring((select(2,...)) or "")):gsub("^%d+%.%s*","")
  if name=="world" or full=="world" then return "World" end
 end
end
local function Blocked(event,msg,...)
 local d=FilterSettings(); if not d or not d.enabled then return false end
 local k=FilterKey(event,...); local r=k and d[k]
 if not r or not r.enabled then return false end
 local value=Clean(msg); if not r.case then value=Lower(value) end
 local function matches(list,prefix)
  for line in tostring(list or ""):gmatch("[^\r\n]+") do
   line=line:match("^%s*(.-)%s*$")
   if not r.case then line=Lower(line) end
   if line~="" and (prefix and value:sub(1,#line)==line or not prefix and value:find(line,1,true)) then return true end
  end
  return false
 end
 return r.all or (r.begin and matches(r.starts,true)) or (r.contains and matches(r.words,false)),k
end
local function CountBlocked(k,event,msg,sender,...)
 local id=(select(9,...)); local signature=event.."\001"..tostring(sender).."\001"..tostring(msg).."\001"..tostring(id)
 local now=GetTime(); if lastBlocked[signature] and now-lastBlocked[signature]<.2 then return end
 for key,t in pairs(lastBlocked) do if now-t>1 then lastBlocked[key]=nil end end
 lastBlocked[signature]=now; filterCounts[k]=(filterCounts[k] or 0)+1
end
local function BuildFilters()
 local d=FilterSettings(); if not d then return end
 local w=CreateFrame("Frame","WoWCCLFilters",UIParent); filterWindow=w
 w:SetWidth(620); w:SetHeight(540); w:SetPoint("CENTER"); w:SetFrameStrata("DIALOG"); w:SetClampedToScreen(true); w:EnableMouse(true); w:SetMovable(true); w:RegisterForDrag("LeftButton")
 w:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=24,insets={left=8,right=8,top=8,bottom=8}}); w:SetBackdropColor(0,0,0,d.opacity)
 w:SetScript("OnDragStart",function(self) self:StartMoving() end); w:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); d.x,d.y=self:GetCenter() end)
 if d.x and d.y then w:ClearAllPoints(); w:SetPoint("CENTER",UIParent,"BOTTOMLEFT",d.x,d.y) end
 local function label(text,x,y) local t=w:CreateFontString(nil,"OVERLAY","GameFontNormal"); t:SetPoint("TOPLEFT",x,y); t:SetText(text); return t end
 label("Chat Filters",20,-16); local close=CreateFrame("Button",nil,w,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",-4,-4)
 local current="System"; local checks={}; local tabs={}; local fields={}; local loading=false
 local function check(key,text,x,y,global)
  local b=CreateFrame("CheckButton",nil,w,"UICheckButtonTemplate"); b:SetWidth(24); b:SetHeight(24); b:SetPoint("TOPLEFT",x,y); label(text,x+27,y-5)
  b:SetScript("OnClick",function(self) local target=global and d or d[current]; target[key]=not not self:GetChecked(); if filterButton then if d.show then filterButton:Show() else filterButton:Hide() end end end)
  checks[#checks+1]={b,key,global}; return b
 end
 check("enabled","Enable All Filters",20,-42,true); check("keep","Keep Filtered Messages in History",245,-42,true)
 check("show","Show Filter Button",20,-68,true)
 check("enabled","Enable Filter",20,-132); check("all","Hide All Messages",210,-132); check("case","Case Sensitive",410,-132)
 check("begin","Filter by Beginning",20,-161); check("contains","Filter by Content",20,-297)
 local function field(key,title,y)
  label(title,24,y); local sf=CreateFrame("ScrollFrame","WoWCCLFilterScroll"..key,w,"UIPanelScrollFrameTemplate"); sf:SetPoint("TOPLEFT",24,y-19); sf:SetWidth(550); sf:SetHeight(88)
  sf:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); sf:SetBackdropColor(.09,.09,.09,1); sf:SetBackdropBorderColor(.5,.5,.5,1)
  local e=CreateFrame("EditBox",nil,sf); e:SetMultiLine(true); e:SetAutoFocus(false); e:SetFontObject(GameFontHighlight); e:SetWidth(540); e:SetHeight(88); e:SetTextInsets(5,5,4,4); sf:SetScrollChild(e)
  e:SetScript("OnTextChanged",function(self) if not loading then d[current][key]=self:GetText() end; self:SetHeight(math.max(88,(select(2,self:GetText():gsub("\n","\n"))+1)*16+12)) end)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); sf:EnableMouse(true); sf:SetScript("OnMouseDown",function() e:SetFocus() end); fields[key]=e
 end
 field("starts","Starts With (one rule per line)",-187); field("words","Contains (one rule per line)",-323)
 local counter=label("",24,-445)
 local function refresh()
  loading=true
  for _,v in ipairs(checks) do v[1]:SetChecked((v[3] and d or d[current])[v[2]]) end
  for key,e in pairs(fields) do e:ClearFocus(); e:SetText(d[current][key] or "") end
  for key,b in pairs(tabs) do if key==current then b:LockHighlight() else b:UnlockHighlight() end end
  loading=false
 end
 for i,key in ipairs(filterKeys) do local k=key; local b=Button(k,110,w); b:SetPoint("TOPLEFT",20+(i-1)*116,-100); tabs[k]=b; b:SetScript("OnClick",function() current=k; refresh() end) end
 local function action(text,x,fn) local b=Button(text,110,w); b:SetPoint("BOTTOMLEFT",x,16); b:SetScript("OnClick",fn) end
 action("Clear Rules",20,function() d[current].starts=""; d[current].words=""; refresh() end)
 action("Reset Counters",140,function() filterCounts={}; lastBlocked={} end)
 action("Apply",370,function() for _,e in pairs(fields) do e:ClearFocus() end end); action("Close",490,function() w:Hide() end)
 local function slider(key,title,x,y)
  local name="WoWCCLFilterSlider"..key; local a=CreateFrame("Slider",name,w,"OptionsSliderTemplate"); a:SetWidth(145); a:SetHeight(16); a:SetPoint("TOPLEFT",x,y); a:SetMinMaxValues(.15,1); a:SetValueStep(.05); _G[name.."Low"]:SetText("15%"); _G[name.."High"]:SetText("100%")
  a:SetScript("OnValueChanged",function(self,v) d[key]=v; _G[name.."Text"]:SetText(title..": "..math.floor(v*100+.5).."%"); w:SetBackdropColor(0,0,0,d.opacity); if filterButton then filterButton:SetAlpha(d.alpha) end end); a:SetValue(d[key])
 end
 slider("alpha","Button Opacity",260,-468); slider("opacity","Background Opacity",445,-468)
 w:SetScript("OnUpdate",function() counter:SetText("Blocked Messages: "..(filterCounts[current] or 0)) end)
 w:SetScript("OnShow",refresh); w:Hide(); refresh()
 filterButton=CreateFrame("Button","WoWCCLChatFilterButton",ChatFrame1); filterButton:SetWidth(18); filterButton:SetHeight(18); filterButton:SetPoint("TOPRIGHT",ChatFrame1,"TOPRIGHT",-3,-3); filterButton:SetFrameLevel(ChatFrame1:GetFrameLevel()+8); filterButton:SetNormalFontObject(GameFontNormalSmall); filterButton:SetText("F"); filterButton:SetAlpha(d.alpha)
 filterButton:SetScript("OnEnter",function(self) self:SetAlpha(1); GameTooltip:SetOwner(self,"ANCHOR_TOP"); GameTooltip:AddLine("Chat Filters"); GameTooltip:Show() end); filterButton:SetScript("OnLeave",function(self) self:SetAlpha(d.alpha); GameTooltip:Hide() end)
 filterButton:SetScript("OnClick",function() if w:IsShown() then w:Hide() else w:Show() end end); if not d.show then filterButton:Hide() end
end
local function ToggleFilters() if not filterWindow then BuildFilters() end; if filterWindow then if filterWindow:IsShown() then filterWindow:Hide() else filterWindow:Show() end end end
local filterOpen=Button("Chat Filters",100); filterOpen:SetPoint("TOPRIGHT",-40,-40); filterOpen:SetScript("OnClick",ToggleFilters)
SLASH_WOWCCLFILTER1="/cclfilter"; SlashCmdList.WOWCCLFILTER=ToggleFilters
local function Push(event,msg,sender,...)
 local blocked=Blocked(event,msg,...); if blocked and not FilterSettings().keep then return end
 if event=="CHAT_MSG_CHANNEL" then
  local channelName=select(2,...)
  local channelNumber=tonumber((select(6,...))) or tonumber(tostring(channelName or ""):match("^(%d+)"))
  if not channelNumber or channelNumber<1 or channelNumber>7 then return end
 end
 local channel=event:gsub("CHAT_MSG_", "")
 if event=="CHAT_MSG_CHANNEL" then channel="CHANNEL"..tostring(tonumber((select(6,...))) or tonumber(tostring(select(2,...)):match("^(%d+)")) or 1) end
 local name=Clean(sender or "Unknown")
 local latest=history[1]
 if latest and latest.message==Clean(msg) and latest.sender==name and latest.channel==channel and (GetTime()-(latest.stamp or 0))<0.2 then return end
 nextID=nextID+1
 local labels={SAY="Say",PARTY="Party",PARTY_LEADER="Party Leader",RAID="Raid",RAID_LEADER="Raid Leader",GUILD="Guild",WHISPER="Whisper",WHISPER_INFORM="To",BATTLEGROUND="Battleground",BATTLEGROUND_LEADER="Battleground Leader"}
 local label=labels[channel] or channel
 if event=="CHAT_MSG_CHANNEL" then label=tostring((select(2,...)) or channel) end
 local entry={id=nextID,channel=channel,label=label,sender=name,message=Clean(msg),stamp=GetTime()}
 table.insert(history,1,entry)
 byID[nextID]=entry
 if #history>MAX_HISTORY then local old=table.remove(history); byID[old.id]=nil end
 if ui:IsShown() then UpdateRows() end
end
addon:SetScript("OnEvent",function(self,event,...)
 if event=="ADDON_LOADED" then
  local name=...
  if name~="WoWChatCopyLinks" then return end
  WoWChatCopyLinksDB=WoWChatCopyLinksDB or {}
  DB=WoWChatCopyLinksDB
  DB.messageFont=DB.messageFont or "Default Chat Font"; DB.fontSize=math.max(10,math.min(24,tonumber(DB.fontSize) or 14)); UIDropDownMenu_SetText(fontDrop,DB.messageFont); fontSize:SetValue(DB.fontSize); WoWCCLFontSizeText:SetText("Font Size: "..DB.fontSize)
  MAX_HISTORY=tonumber(DB.historyLimit) or 500; UIDropDownMenu_SetText(limit,tostring(MAX_HISTORY))
  ui:SetWidth(math.min(UIParent:GetWidth(),math.max(720,tonumber(DB.width) or 900))); ui:SetHeight(math.min(UIParent:GetHeight(),math.max(500,tonumber(DB.height) or 650)))
  DB.opacity=math.max(0.15,math.min(1,tonumber(DB.opacity) or 0.95)); opacity:SetValue(DB.opacity); ApplyOpacity(DB.opacity)
  if DB.x and DB.y then ui:ClearAllPoints(); ui:SetPoint("CENTER",UIParent,"BOTTOMLEFT",DB.x,DB.y) end
  if DB.angle==nil then DB.angle=220 end
  if DB.radius==nil then DB.radius=80 end
  if DB.showCopy==nil then DB.showCopy=true end
  if DB.showLinks==nil then DB.showLinks=true end
  if not paletteMap[DB.copyColor] then DB.copyColor="Gray" end
  if not paletteMap[DB.linkColor] then DB.linkColor="Dark Gray" end
  self:UnregisterEvent("ADDON_LOADED")
  self:RegisterEvent("PLAYER_LOGIN")
 elseif event=="PLAYER_LOGIN" then
  BuildFilters()
  local button=CreateFrame("Button","WoWChatCopyLinksMinimapButton",Minimap)
  button:SetWidth(32); button:SetHeight(32); button:SetFrameStrata("MEDIUM")
  -- Round minimap button: icon cropped inside the circular minimap tracking border.
  local icon=button:CreateTexture(nil,"ARTWORK")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
  icon:SetWidth(20); icon:SetHeight(20); icon:SetPoint("CENTER",0,0)
  icon:SetTexCoord(.12,.88,.12,.88)
  local border=button:CreateTexture(nil,"OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetWidth(54); border:SetHeight(54); border:SetPoint("TOPLEFT",0,0)
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  button:SetMovable(true); button:RegisterForDrag("LeftButton")
  local function Position()
   local a=math.rad(DB.angle or 220)
   button:ClearAllPoints(); button:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*(DB.radius or 80),math.sin(a)*(DB.radius or 80))
  end
  button:SetScript("OnDragStart",function(self) self.dragging=true end)
  button:SetScript("OnDragStop",function(self) self.dragging=false end)
  button:SetScript("OnUpdate",function(self)
   if not self.dragging then return end
   local x,y=GetCursorPosition(); local scale=Minimap:GetEffectiveScale(); x=x/scale; y=y/scale
   local cx,cy=Minimap:GetCenter(); DB.angle=math.deg(math.atan2(y-cy,x-cx)); Position()
  end)
  button:SetScript("OnClick",function() if ui:IsShown() then ui:Hide() else ui:Show(); UpdateRows() end end)
  button:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_LEFT"); GameTooltip:AddLine("WoW Chat Copy & Links"); GameTooltip:AddLine("Click: open history | Drag: move icon",1,1,1); GameTooltip:AddLine("[C] Copy message  |  [L] Copy link",1,1,1); GameTooltip:AddLine("Select text and press Ctrl+C",1,1,1); GameTooltip:Show()
  end)
  button:SetScript("OnLeave",function() GameTooltip:Hide() end)
  Position()
 else
  if channels[event] then Push(event,...) end
 end
end)
addon:RegisterEvent("ADDON_LOADED")
for event in pairs(channels) do addon:RegisterEvent(event) end
SLASH_WOWCHATCOPYLINKS1="/chatcopy"
SLASH_WOWCHATCOPYLINKS2="/ccl"
SlashCmdList.WOWCHATCOPYLINKS=function()
 if ui:IsShown() then ui:Hide() else ui:Show(); UpdateRows() end
end

-- Chat-line action links. ChatFrame_AddMessageEventFilter is available in the 3.3.5 client.
-- The link targets our own recent-history entries and never executes external URLs.
local function ChatCopyFilter(self,event,msg,sender,...)
 if type(msg)~="string" then return false end
 local blocked,k=Blocked(event,msg,...); if blocked then CountBlocked(k,event,msg,sender,...); return true end
 if not channels[event] then return false end
 if event=="CHAT_MSG_CHANNEL" then
  local channelName=select(2,...)
  local channelNumber=tonumber((select(6,...))) or tonumber(tostring(channelName or ""):match("^(%d+)"))
  if not channelNumber or channelNumber<1 or channelNumber>7 then return false end
 end
 local id=nextID
 local entry=byID[id]
 -- Event filters are invoked after our event handler in the usual client dispatch,
 -- but do not assume order: capture a matching message if necessary.
 if not entry or entry.message~=Clean(msg) or entry.sender~=Clean(sender or "Unknown") or (event~="CHAT_MSG_CHANNEL" and entry.channel~=event:gsub("CHAT_MSG_", "")) then
  Push(event,msg,sender,...)
  id=nextID
  entry=byID[id]
 end
 if not entry then return false end
 local suffix=""
 if not DB or DB.showCopy~=false then
  suffix=" |cff"..ColorHex("copyColor","808080").."|Hcclcopy:"..id.."|h[C]|h|r"
 end
 local links=ExtractLinks(Clean(msg))
 if #links>0 and (not DB or DB.showLinks~=false) then suffix=suffix.." |cff"..ColorHex("linkColor","505050").."|Hccllink:"..id.."|h[L]|h|r" end
 return false,msg..suffix,sender,...
end
if ChatFrame_AddMessageEventFilter then
 for event in pairs(channels) do ChatFrame_AddMessageEventFilter(event,ChatCopyFilter) end
 ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM",ChatCopyFilter)
 ChatFrame_AddMessageEventFilter("CHAT_MSG_YELL",ChatCopyFilter)
end
local oldSetItemRef=SetItemRef
SetItemRef=function(link,text,button,...)
 local action,id=tostring(link or ""):match("^(ccl%a+):(%d+)$")
 if action and id then
  local entry=byID[tonumber(id)]
  if entry then
   if action=="cclcopy" then
    ShowCopy(entry.message)
    ui.selected=entry
    ui.links:SetText(table.concat(ExtractLinks(entry.message),"  "))
   elseif action=="ccllink" then
    local links=ExtractLinks(entry.message)
    ShowCopy(links[1] or "")
    ui.selected=entry
    ui.links:SetText(table.concat(links,"  "))
   end
  end
  return
 end
 return oldSetItemRef(link,text,button,...)
end
