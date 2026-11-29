local cloneref = (cloneref or clonereference or function(instance: any)
	return instance
end)
local InputService: UserInputService = cloneref(game:GetService("UserInputService"))
local TextService: TextService = cloneref(game:GetService("TextService"))
local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local Teams: Teams = cloneref(game:GetService("Teams"))
local Players: Players = cloneref(game:GetService("Players"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local TweenService: TweenService = cloneref(game:GetService("TweenService"))

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Mouse = cloneref(LocalPlayer:GetMouse())

local DrawingLib = { drawing_replaced = true, new = function(...) error("Drawing is not supported.") end }
local IsBadDrawingLib = false

if typeof(getgenv) == "function" and typeof(getgenv().Drawing) == "table" then
    DrawingLib = getgenv().Drawing
end

local setclipboard = setclipboard or nil
local getgenv = getgenv or function()
	return shared
end
local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GetHUI = gethui or function()
	return CoreGui
end

local assert = function(condition, errorMessage)
	if not condition then
		error(if errorMessage then errorMessage else "assert failed", 3)
	end
end

local function SafeParentUI(Instance: Instance, Parent: Instance | () -> Instance)
	local success, _error = pcall(function()
		if not Parent then
			Parent = CoreGui
		end

		local DestinationParent
		if typeof(Parent) == "function" then
			DestinationParent = Parent()
		else
			DestinationParent = Parent
		end

		Instance.Parent = DestinationParent
	end)

	if not (success and Instance.Parent) then
		Instance.Parent = LocalPlayer:WaitForChild("PlayerGui", math.huge)
	end
end

local function ParentUI(UI: Instance, SkipHiddenUI: boolean?)
	if SkipHiddenUI then
		SafeParentUI(UI, CoreGui)
		return
	end

	pcall(ProtectGui, UI)
	SafeParentUI(UI, GetHUI)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.DisplayOrder = 999
ScreenGui.ResetOnSpawn = false
ParentUI(ScreenGui)

local ModalElement = Instance.new("TextButton")
ModalElement.BackgroundTransparency = 1
ModalElement.Modal = false
ModalElement.Size = UDim2.fromScale(0, 0)
ModalElement.AnchorPoint = Vector2.zero
ModalElement.Text = ""
ModalElement.ZIndex = -999
ModalElement.Parent = ScreenGui

local LibraryMainOuterFrame = nil

local Toggles = {}
local Options = {}
local Labels = {}
local Buttons = {}
local Tooltips = {}
local Dialogues = {}

-- https://github.com/deividcomsono/Obsidian/blob/main/Library.lua#L30
local BaseURL = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/refs/heads/main/"
local CustomImageManager = {}
local CustomImageManagerAssets = {
    Cursor = {
        RobloxId = 9619665977,
        Path = "LinoriaLib/assets/Cursor.png",
        URL = BaseURL .. "assets/Cursor.png",

        Id = nil,
    },

    DropdownArrow = {
        RobloxId = 6282522798,
        Path = "LinoriaLib/assets/DropdownArrow.png",
        URL = BaseURL .. "assets/DropdownArrow.png",

        Id = nil,
    },

    Checker = {
        RobloxId = 12977615774,
        Path = "LinoriaLib/assets/Checker.png",
        URL = BaseURL .. "assets/Checker.png",

        Id = nil,
    },

    CheckerLong = {
        RobloxId = 12978095818,
        Path = "LinoriaLib/assets/CheckerLong.png",
        URL = BaseURL .. "assets/CheckerLong.png",

        Id = nil,
    },

    SaturationMap = {
        RobloxId = 4155801252,
        Path = "LinoriaLib/assets/SaturationMap.png",
        URL = BaseURL .. "assets/SaturationMap.png",

        Id = nil,
    }
}
do
    local function RecursiveCreatePath(Path: string, IsFile: boolean?)
        if not isfolder or not makefolder then
            return
        end

        local Segments = Path:split("/")
        local TraversedPath = ""

        if IsFile then
            table.remove(Segments, #Segments)
        end

        for _, Segment in ipairs(Segments) do
            if not isfolder(TraversedPath .. Segment) then
                makefolder(TraversedPath .. Segment)
            end

            TraversedPath = TraversedPath .. Segment .. "/"
        end

        return TraversedPath
    end

    function CustomImageManager.AddAsset(AssetName: string, RobloxAssetId: number, URL: string, ForceRedownload: boolean?)
        if CustomImageManagerAssets[AssetName] ~= nil then
            error(string.format("Asset %q already exists", AssetName))
        end

        assert(typeof(RobloxAssetId) == "number", "RobloxAssetId must be a number")

        CustomImageManagerAssets[AssetName] = {
            RobloxId = RobloxAssetId,
            Path = string.format("Obsidian/custom_assets/%s", AssetName),
            URL = URL,

            Id = nil,
        }

        CustomImageManager.DownloadAsset(AssetName, ForceRedownload)
    end

    function CustomImageManager.GetAsset(AssetName: string)
        if not CustomImageManagerAssets[AssetName] then
            return nil
        end

        local AssetData = CustomImageManagerAssets[AssetName]
        if AssetData.Id then
            return AssetData.Id
        end

        local AssetID = string.format("rbxassetid://%s", AssetData.RobloxId)

        if getcustomasset then
            local Success, NewID = pcall(getcustomasset, AssetData.Path)

            if Success and NewID then
                AssetID = NewID
            end
        end

        AssetData.Id = AssetID
        return AssetID
    end

    function CustomImageManager.DownloadAsset(AssetName: string, ForceRedownload: boolean?)
        if not getcustomasset or not writefile or not isfile then
            return false, "missing functions"
        end

        local AssetData = CustomImageManagerAssets[AssetName]

        RecursiveCreatePath(AssetData.Path, true)

        if ForceRedownload ~= true and isfile(AssetData.Path) then
            return true, nil
        end

        local success, errorMessage = pcall(function()
            writefile(AssetData.Path, game:HttpGet(AssetData.URL))
        end)

        return success, errorMessage
    end

    for AssetName, _ in CustomImageManagerAssets do
        CustomImageManager.DownloadAsset(AssetName)
    end
end

local DPIScale = 1;
local Library = {
    --// Build marker - bump whenever Library.lua is updated.
    --// Scripts/users can check getgenv().LinoriaLib.Version (or the executor
    --// console) to verify they actually loaded this build, since some
    --// executors cache game:HttpGet results for a whole session. \\--
    Version = "omgayy-2026-11-29e";
    Registry = {};
    RegistryMap = {};
    HudRegistry = {};

    -- colors and font --
    FontColor = Color3.fromRGB(255, 255, 255);
    IconColor = Color3.fromRGB(255, 255, 255);
    MainColor = Color3.fromRGB(28, 28, 28);
    BackgroundColor = Color3.fromRGB(20, 20, 20);

    AccentColor = Color3.fromRGB(0, 85, 255);
    DisabledAccentColor = Color3.fromRGB(142, 142, 142);

    OutlineColor = Color3.fromRGB(50, 50, 50);
    DisabledOutlineColor = Color3.fromRGB(70, 70, 70);

    DisabledTextColor = Color3.fromRGB(142, 142, 142);

    RiskColor = Color3.fromRGB(255, 50, 50);

    Black = Color3.new(0, 0, 0);
    Font = Enum.Font.Code,

    -- frames --
    OpenedFrames = {};
    DependencyBoxes = {};
    DependencyGroupboxes = {};

    -- signals --
    UnloadSignals = {};
    Signals = {};

    -- gui --
    ActiveTab = nil;
    TotalTabs = 0;

    ScreenGui = ScreenGui;
    KeybindFrame = nil;
    KeybindContainer = nil;
    Window = { Holder = nil; Tabs = {}; };

    -- variables --
    VideoLink = "";
    BackgroundImage = "";
    BackgroundImageTransparency = 0.75;
    BackgroundColorTransparency = 0;
    WindowBackgroundTransparency = 0;
    MainColorTransparency = 0;
    AccentColorTransparency = 0;
    FontColorTransparency = 0;
    IconColorTransparency = 0;
    WatermarkTransparency = 0;
    
    Toggled = false;
    ToggleKeybind = nil;

    IsMobile = false;
    DevicePlatform = Enum.Platform.None;

    CanDrag = true;
    CantDragForced = false;

    Unloaded = false;

    -- notification --
    Notify = nil;
    NotifySide = "Left";
    ShowCustomCursor = true;
    ShowToggleFrameInKeybinds = true;
    KeybindFilters = {
        ShowBoundOnly = false;
        ShowEnabledOnly = false;
        ToolWindows = {};
    };
    NotifyOnError = false; -- true = Library:Notify for SafeCallback (still warns in the developer console)
    MascotLabel = nil;
    MascotURL = nil;

    -- addons --
    SaveManager = nil;
    ThemeManager = nil;

    -- search --
    SearchEntries = {};
    SearchSideFrames = {};
    SearchBar = nil;
    DragBlockers = {};

    -- popout windows --
    Popouts = {};
    PopoutFrames = {};
    PopoutLayout = {};

    -- for better usage --
    Toggles = Toggles;
    Options = Options;
    Labels = Labels;
    Buttons = Buttons;
    Dialogues = Dialogues;
    ActiveDialog = nil;

    ImageManager = CustomImageManager;
}

if RunService:IsStudio() then
   Library.IsMobile = InputService.TouchEnabled and not InputService.MouseEnabled 
else
    pcall(function() Library.DevicePlatform = InputService:GetPlatform() end) -- For safety so the UI library doesn't error.
    Library.IsMobile = (Library.DevicePlatform == Enum.Platform.Android or Library.DevicePlatform == Enum.Platform.IOS)
end

Library.MinSize = if Library.IsMobile then Vector2.new(550, 200) else Vector2.new(550, 300)

--// Functions \\--
local function ApplyDPIScale(Position)
    return UDim2.new(Position.X.Scale, Position.X.Offset * DPIScale, Position.Y.Scale, Position.Y.Offset * DPIScale)
end

local function ApplyTextScale(TextSize)
    return TextSize * DPIScale
end

local function GetTableSize(t)
    local n = 0
    for _, _ in pairs(t) do
        n = n + 1
    end
    return n
end

local function GetPlayers(ExcludeLocalPlayer, ReturnInstances)
    local PlayerList = Players:GetPlayers()

    if ExcludeLocalPlayer then
        local Idx = table.find(PlayerList, LocalPlayer)

        if Idx then
            table.remove(PlayerList, Idx)
        end
    end

    table.sort(PlayerList, function(Player1, Player2)
        return Player1.Name:lower() < Player2.Name:lower()
    end)

    if ReturnInstances == true then
        return PlayerList
    end

    local FixedPlayerList = {}
    for _, player in next, PlayerList do
        FixedPlayerList[#FixedPlayerList + 1] = player.Name
    end

    return FixedPlayerList
end

local function GetTeams(ReturnInstances)
    local TeamList = Teams:GetTeams()

    table.sort(TeamList, function(Team1, Team2)
        return Team1.Name:lower() < Team2.Name:lower()
    end)

    if ReturnInstances == true then
        return TeamList
    end

    local FixedTeamList = {}
    for _, team in next, TeamList do
        FixedTeamList[#FixedTeamList + 1] = team.Name
    end

    return FixedTeamList
end

local function Trim(Text: string)
    return Text:match("^%s*(.-)%s*$")
end

--// Icon Module \\--
type Icon = {
    Url: string,
    Id: number,
    IconName: string,
    ImageRectOffset: Vector2,
    ImageRectSize: Vector2,
}

type IconModule = {
    Icons: { string },
    GetAsset: (Name: string) -> Icon?,
}

local FetchIcons, Icons = pcall(function()
    return (loadstring(
        game:HttpGet("https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua")
    ) :: () -> IconModule)()
end)

function IsValidCustomIcon(Icon: string)
    return typeof(Icon) == "string"
        and (Icon:match("rbxasset") or Icon:match("roblox%.com/asset/%?id=") or Icon:match("rbxthumb://type="))
end

function Library:GetIcon(IconName: string)
    if not FetchIcons then
        return
    end

    local Success, Icon = pcall(Icons.GetAsset, IconName)
    if not Success then
        return
    end

    return Icon
end

function Library:GetImageAssetFromUrl(Url)
    if typeof(Url) ~= "string" or Url == "" then
        return nil
    end

    if typeof(getcustomasset) ~= "function" or typeof(writefile) ~= "function" then
        return nil
    end

    local Folder = "LinoriaLibSettings/themes/backgrounds"
    if Library.ThemeManager and typeof(Library.ThemeManager.Folder) == "string" and Library.ThemeManager.Folder ~= "" then
        Folder = Library.ThemeManager.Folder .. "/themes/backgrounds"
    end

    if typeof(makefolder) == "function" and typeof(isfolder) == "function" then
        pcall(function()
            if not isfolder(Folder) then
                makefolder(Folder)
            end
        end)
    end

    local Ext = (Url:match("%.([%w]+)%f[%W]") or "png"):lower()
    if Ext ~= "png" and Ext ~= "jpg" and Ext ~= "jpeg" and Ext ~= "webp" and Ext ~= "gif" then
        Ext = "png"
    end

    local Name = Url:gsub("[^%w]", ""):sub(1, 48)
    if Name == "" then
        Name = "image"
    end

    local Path = Folder .. "/" .. Name .. "." .. Ext

    local function Download(Target)
        local Req = request or http_request or (http and http.request)
        if typeof(Req) == "function" then
            local Ok, Res = pcall(Req, { Url = Target, Method = "GET" })
            if Ok and typeof(Res) == "table" and typeof(Res.Body) == "string" and #Res.Body > 0 then
                return Res.Body
            end
        end

        local Ok, Body = pcall(function()
            return game:HttpGet(Target)
        end)

        if Ok and typeof(Body) == "string" and #Body > 0 then
            return Body
        end

        return nil
    end

    local Exists = false
    if typeof(isfile) == "function" then
        local Ok, Result = pcall(isfile, Path)
        Exists = Ok and Result == true
    end

    if not Exists then
        local Body = Download(Url)
        if not Body then
            return nil
        end

        local Wrote = pcall(writefile, Path, Body)
        if not Wrote then
            return nil
        end
    end

    local AssetOk, Asset = pcall(getcustomasset, Path)
    if AssetOk and typeof(Asset) == "string" and Asset ~= "" then
        return Asset
    end

    return nil
end

function Library:SetBackgroundImage(Source)
    if typeof(Source) ~= "string" then
        Source = ""
    end

    Library.BackgroundImage = Source

    local Window = Library.Window
    if typeof(Window) == "table" and type(Window.SetBackgroundImage) == "function" then
        Window:SetBackgroundImage(Source)
    end
end

function Library:GetCustomIcon(IconName: string)
    if not IsValidCustomIcon(IconName) then
        return Library:GetIcon(IconName)
    else
        return {
            Url = IconName,
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
            Custom = true,
        }
    end
end

function Library:SetIconModule(module: IconModule)
    FetchIcons = true
    Icons = module
end

function Library:GetBetterColor(Color: Color3, Add: number): Color3
    Add = Add * 2
    return Color3.fromRGB(
        math.clamp(Color.R * 255 + Add, 0, 255),
        math.clamp(Color.G * 255 + Add, 0, 255),
        math.clamp(Color.B * 255 + Add, 0, 255)
    )
end

--// Library Functions \\--
function Library:Validate(Table: { [string]: any }, Template: { [string]: any }): { [string]: any }
    if typeof(Table) ~= "table" then
        return Template
    end

    for k, v in pairs(Template) do
        if typeof(k) == "number" then
            continue
        end

        if typeof(v) == "table" then
            Table[k] = Library:Validate(Table[k], v)
        elseif Table[k] == nil then
            Table[k] = v
        end
    end

    return Table
end

function Library:SetDPIScale(value: number) 
    assert(type(value) == "number", "Expected type number for DPI scale but got " .. typeof(value))
    
    DPIScale = value / 100
    Library.MinSize = (if Library.IsMobile then Vector2.new(550, 200) else Vector2.new(550, 300)) * DPIScale
end

function Library:SafeCallback(Func, ...)
    -- https://github.com/deividcomsono/Obsidian/blob/main/Library.lua#L1100
    if not (Func and typeof(Func) == "function") then
        return
    end

    local Result = table.pack(xpcall(Func, function(Error)
        task.defer(error, debug.traceback(Error, 2))
        if Library.NotifyOnError then
            Library:Notify(Error)
        end

        return Error
    end, ...))

    if not Result[1] then
        return nil
    end

    return table.unpack(Result, 2, Result.n)
end

function Library:AttemptSave()
    if (not Library.SaveManager) then return end
    Library.SaveManager:Save()
end

function Library:Create(Class, Properties)
    local _Instance = Class

    if typeof(Class) == "string" then
        _Instance = Instance.new(Class)
    end

    for Property, Value in next, Properties do
        if (Property == "Size" or Property == "Position") then
            Value = ApplyDPIScale(Value)
        elseif Property == "TextSize" then
            Value = ApplyTextScale(Value)
        end

        local success, err = pcall(function()
            _Instance[Property] = Value
        end)

        if (not success) then
            warn(err)
        end
    end

    return _Instance
end

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1

    return Library:Create("UIStroke", {
        Color = Color3.new(0, 0, 0);
        Thickness = 1;
        LineJoinMode = Enum.LineJoinMode.Miter;
        Parent = Inst;
    })
end

function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create("TextLabel", {
        BackgroundTransparency = 1;
        Font = Library.Font;
        TextColor3 = Library.FontColor;
        TextSize = 16;
        TextStrokeTransparency = 0;
    })

    Library:ApplyTextStroke(_Instance)

    Library:AddToRegistry(_Instance, {
        TextColor3 = "FontColor";
    }, IsHud)

    return Library:Create(_Instance, Properties)
end

local AlignGuides = {}

function Library:HideAlignGuides()
    for _, Line in next, AlignGuides do
        if typeof(Line) == "Instance" then
            Line.Visible = false
        end
    end
end

function Library:GetAlignGuide(Index)
    local Line = AlignGuides[Index]
    if typeof(Line) == "Instance" then
        Line.BackgroundColor3 = Library.AccentColor
        return Line
    end

    Line = Instance.new("Frame")
    Line.Name = "AlignGuide"
    Line.BorderSizePixel = 0
    Line.BackgroundColor3 = Library.AccentColor
    Line.ZIndex = 10000
    Line.Visible = false
    Line.Active = false
    Line.Parent = ScreenGui
    Library:AddToRegistry(Line, { BackgroundColor3 = "AccentColor" })
    AlignGuides[Index] = Line
    return Line
end

function Library:AlignTargets(Ignore)
    local List = {}

    local function Add(Frame)
        if typeof(Frame) ~= "Instance" or Frame == Ignore or not Frame.Visible or not Frame.Parent then
            return
        end

        local Size = Frame.AbsoluteSize
        if Size.X < 2 or Size.Y < 2 then
            return
        end

        local Pos = Frame.AbsolutePosition
        List[#List + 1] = {
            Left = Pos.X;
            Top = Pos.Y;
            Right = Pos.X + Size.X;
            Bottom = Pos.Y + Size.Y;
        }
    end

    if typeof(Library.Window) == "table" then
        Add(Library.Window.Holder)
    end

    for _, Popout in next, Library.Popouts or {} do
        if typeof(Popout) == "table" and not Popout.Destroyed then
            Add(Popout.Outer)
        end
    end

    Add(Library.KeybindFrame)
    Add(Library.Watermark)

    local Camera = workspace.CurrentCamera
    local View = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
    List[#List + 1] = {
        Left = 0;
        Top = 0;
        Right = View.X;
        Bottom = View.Y;
        Screen = true;
    }

    return List
end

function Library:DrawAlignGuides(Vertical, Horizontal)
    Library:HideAlignGuides()

    local Index = 0
    if Vertical then
        Index = Index + 1
        local Line = Library:GetAlignGuide(Index)
        Line.Position = UDim2.fromOffset(math.floor(Vertical.X + 0.5), math.floor(Vertical.Y1 + 0.5))
        Line.Size = UDim2.fromOffset(1, math.max(1, math.floor(Vertical.Y2 - Vertical.Y1 + 0.5)))
        Line.Visible = true
    end

    if Horizontal then
        Index = Index + 1
        local Line = Library:GetAlignGuide(Index)
        Line.Position = UDim2.fromOffset(math.floor(Horizontal.X1 + 0.5), math.floor(Horizontal.Y + 0.5))
        Line.Size = UDim2.fromOffset(math.max(1, math.floor(Horizontal.X2 - Horizontal.X1 + 0.5)), 1)
        Line.Visible = true
    end
end

-- Moving flags say which edges of Rect are allowed to snap (drag moves all
-- of them, a corner resize only moves the right and bottom).
function Library:SnapRect(Ignore, Rect, Moving)
    local Threshold = 8
    local BestX, BestXDist, GuideX = 0, Threshold + 1, nil
    local BestY, BestYDist, GuideY = 0, Threshold + 1, nil
    local Right = Rect.Left + Rect.Width
    local Bottom = Rect.Top + Rect.Height

    local SourcesX = {}
    if Moving.Left then
        SourcesX[#SourcesX + 1] = Rect.Left
    end
    if Moving.CenterX then
        SourcesX[#SourcesX + 1] = Rect.Left + Rect.Width * 0.5
    end
    if Moving.Right then
        SourcesX[#SourcesX + 1] = Right
    end

    local SourcesY = {}
    if Moving.Top then
        SourcesY[#SourcesY + 1] = Rect.Top
    end
    if Moving.CenterY then
        SourcesY[#SourcesY + 1] = Rect.Top + Rect.Height * 0.5
    end
    if Moving.Bottom then
        SourcesY[#SourcesY + 1] = Bottom
    end

    for _, Other in next, Library:AlignTargets(Ignore) do
        local TargetsX = { Other.Left, (Other.Left + Other.Right) * 0.5, Other.Right }
        local TargetsY = { Other.Top, (Other.Top + Other.Bottom) * 0.5, Other.Bottom }

        for _, Src in next, SourcesX do
            for _, Target in next, TargetsX do
                local Dist = math.abs(Src - Target)
                if Dist <= Threshold and Dist < BestXDist then
                    BestXDist = Dist
                    BestX = Target - Src
                    local Y1, Y2
                    if Other.Screen then
                        Y1, Y2 = 0, Other.Bottom
                    else
                        Y1 = math.min(Rect.Top, Other.Top) - 12
                        Y2 = math.max(Bottom, Other.Bottom) + 12
                    end
                    GuideX = { X = Target, Y1 = Y1, Y2 = Y2 }
                end
            end
        end

        for _, Src in next, SourcesY do
            for _, Target in next, TargetsY do
                local Dist = math.abs(Src - Target)
                if Dist <= Threshold and Dist < BestYDist then
                    BestYDist = Dist
                    BestY = Target - Src
                    local X1, X2
                    if Other.Screen then
                        X1, X2 = 0, Other.Right
                    else
                        X1 = math.min(Rect.Left, Other.Left) - 12
                        X2 = math.max(Right, Other.Right) + 12
                    end
                    GuideY = { Y = Target, X1 = X1, X2 = X2 }
                end
            end
        end
    end

    if BestXDist > Threshold then
        BestX, GuideX = 0, nil
    end
    if BestYDist > Threshold then
        BestY, GuideY = 0, nil
    end

    local Out = {
        Left = Rect.Left;
        Top = Rect.Top;
        Width = Rect.Width;
        Height = Rect.Height;
    }

    if Moving.Left and Moving.Right then
        Out.Left = Rect.Left + BestX
    elseif Moving.Right then
        Out.Width = Rect.Width + BestX
    elseif Moving.Left then
        Out.Left = Rect.Left + BestX
        Out.Width = Rect.Width - BestX
    end

    if Moving.Top and Moving.Bottom then
        Out.Top = Rect.Top + BestY
    elseif Moving.Bottom then
        Out.Height = Rect.Height + BestY
    elseif Moving.Top then
        Out.Top = Rect.Top + BestY
        Out.Height = Rect.Height - BestY
    end

    Library:DrawAlignGuides(GuideX, GuideY)
    return Out
end

function Library:PlaceFrameRect(Frame, Rect, Resize)
    if typeof(Frame) ~= "Instance" then
        return
    end

    local Width = Rect.Width
    local Height = Rect.Height
    if Resize then
        Width = math.max(1, math.floor(Width + 0.5))
        Height = math.max(1, math.floor(Height + 0.5))
        Frame.Size = UDim2.fromOffset(Width, Height)
    else
        Width = Frame.AbsoluteSize.X
        Height = Frame.AbsoluteSize.Y
    end

    local Anchor = Frame.AnchorPoint
    Frame.Position = UDim2.fromOffset(
        math.floor(Rect.Left + Width * Anchor.X + 0.5),
        math.floor(Rect.Top + Height * Anchor.Y + 0.5)
    )
end

local DragSnap = { Left = true, Right = true, CenterX = true, Top = true, Bottom = true, CenterY = true }

function Library:MakeDraggable(Instance, Cutoff, IsMainWindow)
    Instance.Active = true

    if Library.IsMobile == false then
        Instance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if Instance:GetAttribute("PositionLocked") then
                    return
                end

                if IsMainWindow == true and Library.CantDragForced == true then
                    return
                end

                if Library:IsOverDragBlocker(Input) then
                    return
                end

                local ObjPos = Vector2.new(
                    Mouse.X - Instance.AbsolutePosition.X,
                    Mouse.Y - Instance.AbsolutePosition.Y
                )

                if ObjPos.Y > (Cutoff or 40) then
                    return
                end

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    local Size = Instance.AbsoluteSize
                    local Snapped = Library:SnapRect(Instance, {
                        Left = Mouse.X - ObjPos.X;
                        Top = Mouse.Y - ObjPos.Y;
                        Width = Size.X;
                        Height = Size.Y;
                    }, DragSnap)
                    Library:PlaceFrameRect(Instance, Snapped, false)

                    RunService.RenderStepped:Wait()
                end

                Library:HideAlignGuides()
            end
        end)
    else
        local Dragging, DraggingInput, DraggingStart, StartPosition

        InputService.TouchStarted:Connect(function(Input)
            if Instance:GetAttribute("PositionLocked") then
                Dragging = false
                return
            end

            if IsMainWindow == true and Library.CantDragForced == true then
                Dragging = false
                return
            end

            if Library:IsOverDragBlocker(Input) then
                Dragging = false
                return
            end

            if not Dragging and Library:MouseIsOverFrame(Instance, Input) and (IsMainWindow == true and (Library.CanDrag == true and Library.Window.Holder.Visible == true) or true) then
                DraggingInput = Input
                DraggingStart = Input.Position
                StartPosition = Instance.AbsolutePosition

                local OffsetPos = Input.Position - DraggingStart
                if OffsetPos.Y > (Cutoff or 40) then
                    Dragging = false
                    return
                end

                Dragging = true
            end
        end)
        InputService.TouchMoved:Connect(function(Input)
            if IsMainWindow == true and Library.CantDragForced == true then
                Dragging = false
                return
            end

            if Input == DraggingInput and Dragging and (IsMainWindow == true and (Library.CanDrag == true and Library.Window.Holder.Visible == true) or true) then
                local OffsetPos = Input.Position - DraggingStart
                local Size = Instance.AbsoluteSize
                local Snapped = Library:SnapRect(Instance, {
                    Left = StartPosition.X + OffsetPos.X;
                    Top = StartPosition.Y + OffsetPos.Y;
                    Width = Size.X;
                    Height = Size.Y;
                }, DragSnap)
                Library:PlaceFrameRect(Instance, Snapped, false)
            end
        end)
        InputService.TouchEnded:Connect(function(Input)
            if Input == DraggingInput then 
                Dragging = false
                Library:HideAlignGuides()
            end
        end)
    end
end

function Library:MakeDraggableUsingParent(Instance, Parent, Cutoff, IsMainWindow)
    Instance.Active = true

    if Library.IsMobile == false then
        Instance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if IsMainWindow == true and Library.CantDragForced == true then
                    return
                end

                if Library:IsOverDragBlocker(Input) then
                    return
                end

                local ObjPos = Vector2.new(
                    Mouse.X - Parent.AbsolutePosition.X,
                    Mouse.Y - Parent.AbsolutePosition.Y
                )

                if ObjPos.Y > (Cutoff or 40) then
                    return
                end

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    local Size = Parent.AbsoluteSize
                    local Snapped = Library:SnapRect(Parent, {
                        Left = Mouse.X - ObjPos.X;
                        Top = Mouse.Y - ObjPos.Y;
                        Width = Size.X;
                        Height = Size.Y;
                    }, DragSnap)
                    Library:PlaceFrameRect(Parent, Snapped, false)

                    RunService.RenderStepped:Wait()
                end

                Library:HideAlignGuides()
            end
        end)
    else  
        Library:MakeDraggable(Parent, Cutoff, IsMainWindow)
    end
end

function Library:MakeResizable(Instance, MinSize)
    if Library.IsMobile then
        return
    end

    Instance.Active = true
    
    local ResizerImage_Size = 25 * DPIScale
    local ResizerImage_HoverTransparency = 0.5

    local Resizer = Library:Create("Frame", {
        SizeConstraint = Enum.SizeConstraint.RelativeXX;
        BackgroundColor3 = Color3.new(0, 0, 0);
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(0, 30, 0, 30);
        Position = UDim2.new(1, -30, 1, -30);
        Visible = true;
        ClipsDescendants = true;
        ZIndex = 1;
        Parent = Instance;--Library.ScreenGui;
    })

    local ResizerImage = Library:Create("ImageButton", {
        BackgroundColor3 = Library.AccentColor;
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(2, 0, 2, 0);
        Position = UDim2.new(1, -30, 1, -30);
        ZIndex = 2;
        Parent = Resizer;
    })

    local ResizerImageUICorner = Library:Create("UICorner", {
        CornerRadius = UDim.new(0.5, 0);
        Parent = ResizerImage;
    })

    Library:AddToRegistry(ResizerImage, { BackgroundColor3 = "AccentColor"; })

    Resizer.Size = UDim2.fromOffset(ResizerImage_Size, ResizerImage_Size)
    Resizer.Position = UDim2.new(1, -ResizerImage_Size, 1, -ResizerImage_Size)
    MinSize = MinSize or Library.MinSize

    local OffsetPos
    Resizer.Parent = Instance

    local function FinishResize(Transparency)
        ResizerImage.Position = UDim2.new()
        ResizerImage.Size = UDim2.new(2, 0, 2, 0)
        ResizerImage.Parent = Resizer
        ResizerImage.BackgroundTransparency = Transparency
        ResizerImageUICorner.Parent = ResizerImage
        OffsetPos = nil
        Library:HideAlignGuides()
    end

    ResizerImage.MouseButton1Down:Connect(function()
        if not OffsetPos then
            OffsetPos = Vector2.new(Mouse.X - (Instance.AbsolutePosition.X + Instance.AbsoluteSize.X), Mouse.Y - (Instance.AbsolutePosition.Y + Instance.AbsoluteSize.Y))

            ResizerImage.BackgroundTransparency = 1
            ResizerImage.Size = UDim2.fromOffset(Library.ScreenGui.AbsoluteSize.X, Library.ScreenGui.AbsoluteSize.Y)
            ResizerImage.Position = UDim2.new()
            ResizerImageUICorner.Parent = nil
            ResizerImage.Parent = Library.ScreenGui
        end
    end)

    ResizerImage.MouseMoved:Connect(function()
        if OffsetPos then		
            local MousePos = Vector2.new(Mouse.X - OffsetPos.X, Mouse.Y - OffsetPos.Y)
            local Left = Instance.AbsolutePosition.X
            local Top = Instance.AbsolutePosition.Y
            local FinalSize = Vector2.new(
                math.clamp(MousePos.X - Left, MinSize.X, math.huge),
                math.clamp(MousePos.Y - Top, MinSize.Y, math.huge)
            )
            local Snapped = Library:SnapRect(Instance, {
                Left = Left;
                Top = Top;
                Width = FinalSize.X;
                Height = FinalSize.Y;
            }, { Right = true, Bottom = true })
            Snapped.Width = math.max(Snapped.Width, MinSize.X)
            Snapped.Height = math.max(Snapped.Height, MinSize.Y)
            Library:PlaceFrameRect(Instance, Snapped, true)
        end
    end)

    ResizerImage.MouseEnter:Connect(function()
        FinishResize(ResizerImage_HoverTransparency)
    end)

    ResizerImage.MouseLeave:Connect(function()
        FinishResize(1)
    end)

    ResizerImage.MouseButton1Up:Connect(function()
        FinishResize(ResizerImage_HoverTransparency)
    end)
end

function Library:AddToolTip(InfoStr, DisabledInfoStr, HoverInstance)
    InfoStr = typeof(InfoStr) == "string" and InfoStr or nil
    DisabledInfoStr = typeof(DisabledInfoStr) == "string" and DisabledInfoStr or nil

    local Tooltip = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;

        ZIndex = 100;
        Parent = Library.ScreenGui;

        Visible = false;
    })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(3, 1);
        
        TextSize = 14;
        Text = InfoStr;
        TextColor3 = Library.FontColor;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = Tooltip.ZIndex + 1;

        Parent = Tooltip;
    })

    Library:AddToRegistry(Tooltip, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
    })

    Library:AddToRegistry(Label, {
        TextColor3 = "FontColor",
    })

    local TooltipTable = {
        Tooltip = Tooltip;
        Disabled = false;

        Signals = {};
    }
    local IsHovering = false

    local function UpdateText(Text)
        if Text == nil then return end

        local X, Y = Library:GetTextBounds(Text, Library.Font, 14 * DPIScale)

        Label.Text = Text
        Tooltip.Size = UDim2.fromOffset(X + 5, Y + 4)
        Label.Size = UDim2.fromOffset(X, Y)
    end

    local function GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal)
        local ConnectionType = typeof(Connection)
        if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
            table.insert(TooltipTable.Signals, Connection)
        end

        return Connection
    end

    UpdateText(InfoStr)

    GiveSignal(HoverInstance.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame() then
            Tooltip.Visible = false
            return
        end

        if not TooltipTable.Disabled then
            if InfoStr == nil or InfoStr == "" then
                Tooltip.Visible = false
                return
            end

            if Label.Text ~= InfoStr then
                UpdateText(InfoStr)
            end
        else
            if DisabledInfoStr == nil or DisabledInfoStr == "" then
                Tooltip.Visible = false
                return
            end

            if Label.Text ~= DisabledInfoStr then 
                UpdateText(DisabledInfoStr)
            end
        end

        IsHovering = true

        Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        Tooltip.Visible = true

        while IsHovering do
            if TooltipTable.Disabled == true and DisabledInfoStr == nil then break end

            RunService.Heartbeat:Wait()
            Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end

        IsHovering = false
        Tooltip.Visible = false
    end))

    GiveSignal(HoverInstance.MouseLeave:Connect(function()
        IsHovering = false
        Tooltip.Visible = false
    end))
    
    if LibraryMainOuterFrame then
        GiveSignal(LibraryMainOuterFrame:GetPropertyChangedSignal("Visible"):Connect(function()
            if LibraryMainOuterFrame.Visible == false then
                IsHovering = false
                Tooltip.Visible = false
            end
        end))
    end

    function TooltipTable:Destroy()
        for Idx = #TooltipTable.Signals, 1, -1 do
            local Connection = table.remove(TooltipTable.Signals, Idx)
            if Connection and Connection.Connected then
                Connection:Disconnect()
            end
        end

        Tooltip:Destroy()
    end

    table.insert(Tooltips, TooltipTable)
    return TooltipTable
end

function Library:MouseIsOverFrame(Frame, Input)
    if typeof(Frame) ~= "Instance" or not Frame.Parent or Frame.Visible == false then
        return false
    end

    local Pos
    if typeof(Input) == "Instance" and Input.UserInputType == Enum.UserInputType.Touch and typeof(Input.Position) == "Vector3" then
        Pos = Vector2.new(Input.Position.X, Input.Position.Y)
    else
        -- Same space as AbsolutePosition. Mouse.X/Y leaves out the topbar,
        -- which made popup hit tests miss and clicks land on the row behind.
        Pos = InputService:GetMouseLocation()
    end

    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
    if Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X
        and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y then

        return true
    end

    return false
end

function Library:IsOverDragBlocker(Input)
    for _, Blocker in next, Library.DragBlockers do
        if typeof(Blocker) == "Instance" and Blocker.Parent and Library:MouseIsOverFrame(Blocker, Input) then
            return true
        end
    end

    return false
end

function Library:AddSearchEntry(Entry)
    if typeof(Entry) ~= "table" or typeof(Entry.Text) ~= "string" or Entry.Text == "" then
        return
    end

    Entry.Keywords = typeof(Entry.Keywords) == "string" and string.lower(Entry.Keywords) or ""
    Entry.SearchText = string.lower(Entry.Text)
        .. "\0" .. string.lower(Entry.Type or "")
        .. "\0" .. string.lower(Entry.TabName or "")
        .. "\0" .. string.lower(Entry.GroupboxName or "")
        .. "\0" .. Entry.Keywords

    table.insert(Library.SearchEntries, Entry)
    return Entry
end

function Library:GetGroupboxSearchPath(Groupbox)
    if typeof(Groupbox) ~= "table" then
        return nil, nil
    end

    local TabName = Groupbox.Tab and Groupbox.Tab.Name or Groupbox.ParentTab and Groupbox.ParentTab.Name
    local GroupboxName = Groupbox.Name

    return TabName, GroupboxName
end

function Library:Search(Query)
    if typeof(Query) ~= "string" then
        return {}
    end

    Query = string.lower(Query):match("^%s*(.-)%s*$")
    if Query == "" then
        return {}
    end

    local Matches = {}

    for _, Entry in ipairs(Library.SearchEntries) do
        local Haystack = Entry.SearchText or ""
        local Score = 0

        if string.sub(Haystack, 1, #Query) == Query then
            Score = 3
        elseif string.find(Haystack, Query, 1, true) then
            Score = 2
        else
            local MatchedAll = true

            for Word in string.gmatch(Query, "%S+") do
                if not string.find(Haystack, Word, 1, true) then
                    MatchedAll = false
                    break
                end
            end

            if MatchedAll then
                Score = 1
            end
        end

        if Score > 0 then
            table.insert(Matches, { Entry = Entry, Score = Score })
        end
    end

    table.sort(Matches, function(A, B)
        if A.Score ~= B.Score then
            return A.Score > B.Score
        end

        return string.lower(A.Entry.Text) < string.lower(B.Entry.Text)
    end)

    local Results = {}
    for _, Match in ipairs(Matches) do
        table.insert(Results, Match.Entry)
    end

    return Results
end

function Library:GetSearchEntryTab(Entry)
    local Node = Entry.Holder

    while Node do
        local Owner = Library.SearchSideFrames[Node]
        if Owner then
            return Owner
        end

        Node = Node.Parent
    end

    return Entry.Tab
end

function Library:GetSearchEntrySideFrame(Entry)
    local Node = Entry.Holder

    while Node do
        if Node:IsA("ScrollingFrame") and Library.SearchSideFrames[Node] then
            return Node
        end

        Node = Node.Parent
    end

    return nil
end

function Library:GetSearchEntryPopout(Entry)
    local Node = Entry.Holder

    while Node do
        local Popout = Library.PopoutFrames[Node]
        if Popout then
            return Popout
        end


        Node = Node.Parent
    end

    return nil
end

function Library:RevealSearchEntry(Entry)
    local Holder = Entry.Holder
    if not (typeof(Holder) == "Instance" and Holder.Parent) then
        return
    end

    -- Build lookups so we can reveal any Dependency Box / Dependency Groupbox
    -- that is currently hiding the target element (e.g. gated behind a toggle/dropdown).
    local DepBoxLookup = {}
    for _, Depbox in next, Library.DependencyBoxes do
        if Depbox.Holder then
            DepBoxLookup[Depbox.Holder] = Depbox
        end
    end

    local DepGroupboxLookup = {}
    for _, DepGroupbox in next, Library.DependencyGroupboxes do
        if DepGroupbox.BoxOuter then
            DepGroupboxLookup[DepGroupbox.BoxOuter] = DepGroupbox
        end
    end

    local Node = Holder
    while Node do
        local Depbox = DepBoxLookup[Node]
        if Depbox and not Depbox.Holder.Visible then
            Depbox.Holder.Visible = true
        end

        local DepGroupbox = DepGroupboxLookup[Node]
        if DepGroupbox and not DepGroupbox.BoxOuter.Visible then
            DepGroupbox.BoxOuter.Visible = true
        end

        Node = Node.Parent
    end
end

function Library:NavigateToSearchEntry(Entry)
    if typeof(Entry) ~= "table" then
        return
    end

    if typeof(Entry.Callback) == "function" then
        Library:SafeCallback(Entry.Callback, Entry)
    end

    local Popout = Library:GetSearchEntryPopout(Entry)
    if Popout then
        Popout:SetVisible(true)
    end

    local Tab = Library:GetSearchEntryTab(Entry)
    if Tab and Tab.ShowTab then
        Tab:ShowTab()
    end

    local Holder = Entry.Holder
    if not (typeof(Holder) == "Instance" and Holder.Parent) then
        return
    end

    Library:RevealSearchEntry(Entry)

    task.spawn(function()
        -- Let the layout settle a frame so a freshly-revealed element has a real position/size.
        RunService.RenderStepped:Wait()

        if not (typeof(Holder) == "Instance" and Holder.Parent) then
            return
        end

        local Side = Library:GetSearchEntrySideFrame(Entry)

        if Side then
            local RelativeY = (Holder.AbsolutePosition.Y - Side.AbsolutePosition.Y) + Side.CanvasPosition.Y - (20 * DPIScale)
            TweenService:Create(Side, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                CanvasPosition = Vector2.new(0, math.max(RelativeY, 0)),
            }):Play()
        end

        local Flash = Library:Create("Frame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.fromOffset(Holder.AbsolutePosition.X, Holder.AbsolutePosition.Y);
            Size = UDim2.fromOffset(Holder.AbsoluteSize.X, Holder.AbsoluteSize.Y);
            ZIndex = 60;
            Parent = ScreenGui;
        })

        local Stroke = Library:Create("UIStroke", {
            Color = Library.AccentColor;
            Thickness = 2;
            Parent = Flash;
        })

        local Elapsed = 0

        while Elapsed < 1 do
            if not Holder.Parent then
                break
            end

            Flash.Position = UDim2.fromOffset(Holder.AbsolutePosition.X, Holder.AbsolutePosition.Y)
            Flash.Size = UDim2.fromOffset(Holder.AbsoluteSize.X, Holder.AbsoluteSize.Y)
            Flash.Visible = Holder.Visible and Holder.AbsoluteSize.Y > 0

            Elapsed = Elapsed + RunService.RenderStepped:Wait()
        end

        TweenService:Create(Stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
        task.wait(0.4)

        if Flash then
            Flash:Destroy()
        end
    end)
end

function Library:IsFrameInsideDialog(Frame)
    if not Library.ActiveDialog then return false end

    local Pos = Frame.AbsolutePosition
    local AbsPos, AbsSize = Library.ActiveDialog.Container.AbsolutePosition, Library.ActiveDialog.Container.AbsoluteSize
   
    if Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X
        and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y then

        return true
    end

    return false
end

function Library:MouseIsOverOpenedFrame(Input)
    -- Inside active dialog
    if Library.ActiveDialog then
        if Library:MouseIsOverFrame(Library.ActiveDialog.Container, Input) then
            return false
        end

        return true
    end

    local function hits(Frame, point)
        if typeof(Frame) ~= "Instance" or not Frame.Parent or Frame.Visible == false or typeof(point) ~= "Vector2" then
            return false
        end
        local screen = Frame:FindFirstAncestorOfClass("ScreenGui")
        if not screen then
            return false
        end
        local ok, list = pcall(function()
            return screen:GetGuiObjectsAtPosition(point.X, point.Y)
        end)
        if not ok or type(list) ~= "table" then
            return false
        end
        for _, obj in ipairs(list) do
            if obj == Frame or obj:IsDescendantOf(Frame) then
                return true
            end
        end
        return false
    end

    local points = {
        InputService:GetMouseLocation(),
        Vector2.new(Mouse.X, Mouse.Y),
    }

    for Frame, _ in next, Library.OpenedFrames do
        if Library:MouseIsOverFrame(Frame, Input) then
            return true
        end
        for _, point in ipairs(points) do
            if hits(Frame, point) then
                return true
            end
        end
    end

    return false
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault, condition)
    local function undoHighlight()
        local Reg = Library.RegistryMap[Instance]

        for Property, ColorIdx in next, PropertiesDefault do
            Instance[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end

        if Reg then
            Library:IndexRegistryColors(Reg)
        end
    end

    local function doHighlight()
        if condition and not condition() then 
            undoHighlight()
            return 
        end

        if Library.ActiveDialog and not Library:IsFrameInsideDialog(Instance) then
            undoHighlight()
            return
        end

        local Reg = Library.RegistryMap[Instance]

        for Property, ColorIdx in next, Properties do
            Instance[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end

        if Reg then
            Library:IndexRegistryColors(Reg)
        end
    end

    HighlightInstance.MouseEnter:Connect(doHighlight)
    HighlightInstance.MouseMoved:Connect(doHighlight)
    HighlightInstance.MouseLeave:Connect(undoHighlight)
end

function Library:UpdateDependencyBoxes()
    for _, Depbox in next, Library.DependencyBoxes do
        Depbox:Update()
    end
end

function Library:UpdateDependencyGroupboxes()
    for _, Depbox in next, Library.DependencyGroupboxes do
        Depbox:Update()
    end
end

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB
end

function Library:GetTextBounds(Text, Font, Size, Resolution)
    -- Ignores rich text formatting --
    if typeof(Resolution) == "number" then
        Resolution = Vector2.new(Resolution, 10000)
    end

    local Bounds = TextService:GetTextSize(Text:gsub("<%/?[%w:]+[^>]*>", ""), Size, Font, Resolution or Vector2.new(1920, 1080))
    return Bounds.X, Bounds.Y
end

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color)
    return Color3.fromHSV(H, S, V / 1.5)
end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

function Library:IsInPopout(Instance)
    local Current = Instance

    while typeof(Current) == "Instance" and not Current:IsA("ScreenGui") do
        if Current:IsA("GuiObject") and Current:GetAttribute("LinoriaPopout") then
            return true
        end

        Current = Current.Parent
    end

    return false
end

function Library:TransparencyIsOwned(Instance)
    if typeof(Instance) ~= "Instance" then
        return false
    end

    if Library:IsInPopout(Instance) then
        return true
    end

    local Current = Instance
    while Current and not Current:IsA("ScreenGui") do
        if Current:IsA("GuiObject") and Current:GetAttribute("LinoriaTransparencyOwner") then
            return true
        end

        Current = Current.Parent
    end

    return false
end

function Library:AddToRegistry(Instance, Properties, IsHud)
    -- The theme background color is the main window backdrop. Popouts keep
    -- the main UI color so that picker does not recolor them.
    if type(Properties) == "table" and Properties.BackgroundColor3 == "BackgroundColor" and Library:IsInPopout(Instance) then
        local Copy = {}

        for Key, Value in next, Properties do
            Copy[Key] = Value
        end

        Copy.BackgroundColor3 = "MainColor"
        Properties = Copy

        if Instance:IsA("GuiObject") then
            Instance.BackgroundColor3 = Library.MainColor
        end
    end

    local Idx = #Library.Registry + 1
    local Data = {
        Instance = Instance;
        Properties = Properties;
        Idx = Idx;
    }

    table.insert(Library.Registry, Data)
    Library.RegistryMap[Instance] = Data
    Library:IndexRegistryColors(Data)

    if IsHud then
        table.insert(Library.HudRegistry, Data)
    end
end

function Library:RemoveFromRegistry(Instance)
    local Data = Library.RegistryMap[Instance]

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx)
            end
        end

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx)
            end
        end

        Library.RegistryMap[Instance] = nil
        Library:UnindexRegistryColors(Data)
    end
end

function Library:UnindexRegistryColors(Data)
    local Links = Data and Data._ColorLinks
    local ByColor = Library.RegistryByColor
    if type(Links) ~= "table" or type(ByColor) ~= "table" then
        return
    end

    for _, Pair in next, Links do
        local Bucket = ByColor[Pair[1]]
        local Link = Pair[2]
        if type(Bucket) == "table" then
            for Index = #Bucket, 1, -1 do
                if Bucket[Index] == Link then
                    table.remove(Bucket, Index)
                    break
                end
            end
        end
    end

    table.clear(Links)
end

function Library:IndexRegistryColors(Data)
    if type(Data) ~= "table" or type(Data.Properties) ~= "table" then
        return
    end

    Library:UnindexRegistryColors(Data)
    Library.RegistryByColor = Library.RegistryByColor or {}
    Data._ColorLinks = Data._ColorLinks or {}

    for Property, ColorIdx in next, Data.Properties do
        if type(ColorIdx) == "string" and typeof(Data.Instance) == "Instance" then
            local Bucket = Library.RegistryByColor[ColorIdx]
            if not Bucket then
                Bucket = {}
                Library.RegistryByColor[ColorIdx] = Bucket
            end

            local Link = { Data.Instance, Property }
            Bucket[#Bucket + 1] = Link
            Data._ColorLinks[#Data._ColorLinks + 1] = { ColorIdx, Link }
        end
    end
end

function Library:PaintRegistryColor(Name)
    local Bucket = Library.RegistryByColor and Library.RegistryByColor[Name]
    local Color = Library[Name]
    if type(Bucket) ~= "table" or typeof(Color) ~= "Color3" then
        return
    end

    for Index = 1, #Bucket do
        local Link = Bucket[Index]
        local Inst = Link[1]
        if typeof(Inst) == "Instance" and Inst.Parent then
            Inst[Link[2]] = Color
        end
    end

    if Name ~= "AccentColor" and Name ~= "IconColor" then
        return
    end

    if type(Library.FavoriteRecords) == "table" then
        for _, Rec in next, Library.FavoriteRecords do
            if type(Rec) == "table" and type(Rec._PaintFavorite) == "function" then
                Rec._PaintFavorite()
            end
        end
    end
end

function Library:UpdateColorsUsingRegistry()
    -- TODO: Could have an "active" list of objects
    -- where the active list only contains Visible objects.

    -- IMPL: Could setup .Changed events on the AddToRegistry function
    -- that listens for the "Visible" propert being changed.
    -- Visible: true => Add to active list, and call UpdateColors function
    -- Visible: false => Remove from active list.

    -- The above would be especially efficient for a rainbow menu color or live color-changing.

    local FillTransparency = {
        BackgroundColor = "BackgroundColorTransparency";
        MainColor = "MainColorTransparency";
        AccentColor = "AccentColorTransparency";
    }

    local function ApplyTransparency(Object, Property, ColorIdx)
        local TransKey = nil
        local TransProp = nil

        if Property == "BackgroundColor3" then
            TransKey = FillTransparency[ColorIdx]
            TransProp = "BackgroundTransparency"
        elseif Property == "TextColor3" and ColorIdx == "FontColor" then
            TransKey = "FontColorTransparency"
            TransProp = "TextTransparency"
        elseif Property == "ImageColor3" and ColorIdx == "IconColor" then
            TransKey = "IconColorTransparency"
            TransProp = "ImageTransparency"
        end

        if not TransKey then
            return
        end

        -- The main window plates over a background picture are owned by the
        -- UI background slider. Theme color transparency must not fade them.
        if Object.Instance:GetAttribute("LinoriaBackdrop") then
            return
        end

        -- Popouts, the keybind list, the watermark, and tool windows keep
        -- their own transparency. The theme pass must not rewrite it.
        if TransProp == "BackgroundTransparency" and Library:TransparencyIsOwned(Object.Instance) then
            return
        end

        local Amount = Library[TransKey]
        if type(Amount) ~= "number" then
            return
        end

        -- Settings popups stay solid. Theme transparency is for the window
        -- behind them, and a faded settings panel is unreadable.
        local Solid = Object.Instance
        while Solid and not Solid:IsA("ScreenGui") do
            if Solid:IsA("GuiObject") and Solid:GetAttribute("LinoriaSolid") then
                return
            end
            Solid = Solid.Parent
        end

        Amount = math.clamp(Amount, 0, 1)
        Object.BaseTransparency = Object.BaseTransparency or {}

        -- The menu fade pushes every background to 1 while it is closed.
        -- Recording that as the base makes the next open stack a grey veil
        -- or an extra layer of transparency on top of the theme.
        local Live = Object.Instance[TransProp]
        if Library.Toggled == false and type(Live) == "number" and Live >= 0.999 then
            return
        end

        if Object.BaseTransparency[TransProp] == nil then
            Object.BaseTransparency[TransProp] = type(Live) == "number" and Live or 0
        end

        local Base = Object.BaseTransparency[TransProp]
        if Base >= 1 then
            return
        end

        pcall(function()
            Object.Instance[TransProp] = Base + (1 - Base) * Amount
        end)
    end

    for Idx, Object in next, Library.Registry do
        for Property, ColorIdx in next, Object.Properties do
            if typeof(ColorIdx) == "string" then
                local resolved = ColorIdx
                if Property == "BackgroundColor3" and ColorIdx == "BackgroundColor" and Library:IsInPopout(Object.Instance) then
                    resolved = "MainColor"
                end
                Object.Instance[Property] = Library[resolved]
                ApplyTransparency(Object, Property, resolved)
            elseif typeof(ColorIdx) == "function" then
                Object.Instance[Property] = ColorIdx()
            end
        end
    end

    -- Theme refresh writes background transparency back to the registry value.
    -- Put each popout's own transparency on again, including after autoload.
    if type(Library.Popouts) == "table" then
        for _, Popout in ipairs(Library.Popouts) do
            if not Popout.Destroyed and type(Popout.SetTransparency) == "function" then
                pcall(function()
                    Popout:SetTransparency(Popout.Transparency or 0)
                end)
            end
        end
    end

    if type(Library.SetKeybindTransparency) == "function" then
        pcall(function()
            Library:SetKeybindTransparency(Library.KeybindTransparency or 0, true)
        end)
    end

    if type(Library.SetWatermarkTransparency) == "function" then
        pcall(function()
            Library:SetWatermarkTransparency(Library.WatermarkTransparency or 0, true)
        end)
    end

    if type(Library.FavoriteRecords) == "table" then
        for _, Rec in next, Library.FavoriteRecords do
            if type(Rec) == "table" and type(Rec._PaintFavorite) == "function" then
                pcall(Rec._PaintFavorite)
            end
        end
    end
end

function Library:TrackBackdrop(Frame)
    if typeof(Frame) ~= "Instance" then
        return
    end

    Frame:SetAttribute("LinoriaBackdrop", true)
    Library.WindowBackdropFrames = Library.WindowBackdropFrames or {}

    if not table.find(Library.WindowBackdropFrames, Frame) then
        table.insert(Library.WindowBackdropFrames, Frame)
    end

    local Amount = Library.WindowBackgroundTransparency
    if type(Amount) == "number" then
        Frame.BackgroundTransparency = Amount
    end
end

function Library:SetWindowBackgroundTransparency(Value)
    Value = tonumber(Value) or 0
    if Value > 1 then
        Value = Value / 100
    end

    Value = math.clamp(Value, 0, 1)
    Library.WindowBackgroundTransparency = Value

    local Frames = Library.WindowBackdropFrames
    if type(Frames) ~= "table" then
        return
    end

    for _, Frame in next, Frames do
        if typeof(Frame) == "Instance" and not Library:TransparencyIsOwned(Frame) then
            Frame.BackgroundTransparency = Value
        end
    end
end

function Library:GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal) -- Only used for signals not attached to library instances, as those should be cleaned up on object destruction by Roblox
    local ConnectionType = typeof(Connection)
    if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
        table.insert(Library.Signals, Connection)
    end

    return Connection
end

function Library:Unload()
    for Idx = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Idx)
        if Connection and Connection.Connected then
            Connection:Disconnect()
        end
    end

    for _, UnloadCallback in Library.UnloadSignals do
        Library:SafeCallback(UnloadCallback)
    end

    for _, Tooltip in Tooltips do
        Library:SafeCallback(Tooltip.Destroy, Tooltip)
    end

    Library.Unloaded = true
    ScreenGui:Destroy()

    getgenv().Linoria = nil
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Instance)
    if Library.Unloaded then
        return
    end

    if Library.RegistryMap[Instance] then
        Library:RemoveFromRegistry(Instance)
    end
end))

--// Templates \\--
local Templates = { -- TO-DO: do it for missing elements.
    --// Window \\--
    Window = {
        Title = "No Title",
        AutoShow = false,
        Position = UDim2.fromOffset(175, 50),
        Size = UDim2.fromOffset(0, 0),
        AnchorPoint = Vector2.zero,
        TabPadding = 1,
        MenuFadeTime = 0.2,
        NotifySide = "Left",
        ShowCustomCursor = true,
        UnlockMouseWhileOpen = true,
        Center = false
    },

    --// Elements \\--
    Video = {
        Video = "",
        Looped = false,
        Playing = false,
        Volume = 1,
        Height = 200,
        Visible = true,
    },
    UIPassthrough = {
        Instance = nil,
        Height = 24,
        Visible = true,
    }
}

--// Addons \\--
local BaseAddons = {}
do
    local BaseAddonsFuncs = {}
    Library.__BaseAddonsFuncs = BaseAddonsFuncs --// exposed so pop-outs can replay keypickers/colorpickers

        function BaseAddonsFuncs:AddKeyPicker(Idx, Info)
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        --local Container = self.Container;

        assert(Info.Default, string.format("AddKeyPicker (IDX: %s): Missing default value.", tostring(Idx)))

        local KeyPicker = {
            Value = nil; -- Key
            Modifiers = {}; -- Modifiers
            DisplayValue = nil; -- Picker Text

            Toggled = false;
            Mode = Info.Mode or "Toggle"; -- Always, Toggle, Hold, Tap, Press
            Idx = Idx;
            Text = Info.Text; --// legacy save key; HiddenKeybinds is stored by Idx
            Type = "KeyPicker";
            Callback = Info.Callback or function(Value) end;
            ChangedCallback = Info.ChangedCallback or function(New) end;
            SyncToggleState = Info.SyncToggleState or false;
            ShowInKeybinds = if typeof(Info.ShowInKeybinds) == "boolean" then Info.ShowInKeybinds else true;
        }

        --// If this keybind was hidden ([-]) in the keybind menu before, keep it
        --// hidden. KeyPickers are created after Library:LoadKeybindFilters() ran,
        --// so the saved HiddenKeybinds state must be applied here on creation. \\--
        do
            local SavedHidden = nil

            if type(Library.GetSavedKeybindHidden) == "function" then
                SavedHidden = Library:GetSavedKeybindHidden(Idx, Info.Text)
            end

            --// nil = nothing saved, keep Info.ShowInKeybinds. true/false is the
            --// user's last choice and wins over the code default. \\--
            if SavedHidden ~= nil then
                KeyPicker.ShowInKeybinds = not SavedHidden
            end
        end

        -- A favorites or popout copy has its own listener. Letting it see the
        -- same key flips the toggle again, so one press turns it on and off.
        if type(Idx) == "string" and (string.sub(Idx, -4) == "_fav" or string.sub(Idx, -7) == "_popout") then
            KeyPicker._LinoriaMirror = true
            KeyPicker.ShowInKeybinds = false
        end

        if KeyPicker.Mode == "Press" then
            assert(ParentObj.Type == "Label", "KeyPicker with the mode \"Press\" can be only applied on Labels.")
            
            KeyPicker.SyncToggleState = false
            Info.Modes = { "Press" }
            Info.Mode = "Press"
        end

        if KeyPicker.SyncToggleState then
            Info.Modes = { "Always", "Toggle", "Hold", "Tap" }

            if not table.find(Info.Modes, Info.Mode) then
                Info.Mode = "Toggle"
            end
        end

        local Picking = false

        -- Special Keys
        local SpecialKeys = {
            ["MB1"] = Enum.UserInputType.MouseButton1,
            ["MB2"] = Enum.UserInputType.MouseButton2,
            ["MB3"] = Enum.UserInputType.MouseButton3
        }

        local SpecialKeysInput = {
            [Enum.UserInputType.MouseButton1] = "MB1",
            [Enum.UserInputType.MouseButton2] = "MB2",
            [Enum.UserInputType.MouseButton3] = "MB3"
        }

        -- Modifiers
        local Modifiers = {
            ["LAlt"] = Enum.KeyCode.LeftAlt,
            ["RAlt"] = Enum.KeyCode.RightAlt,

            ["LCtrl"] = Enum.KeyCode.LeftControl,
            ["RCtrl"] = Enum.KeyCode.RightControl,

            ["LShift"] = Enum.KeyCode.LeftShift,
            ["RShift"] = Enum.KeyCode.RightShift,

            ["Tab"] = Enum.KeyCode.Tab,
            ["CapsLock"] = Enum.KeyCode.CapsLock
        }

        local ModifiersInput = {
            [Enum.KeyCode.LeftAlt] = "LAlt",
            [Enum.KeyCode.RightAlt] = "RAlt",

            [Enum.KeyCode.LeftControl] = "LCtrl",
            [Enum.KeyCode.RightControl] = "RCtrl",

            [Enum.KeyCode.LeftShift] = "LShift",
            [Enum.KeyCode.RightShift] = "RShift",

            [Enum.KeyCode.Tab] = "Tab",
            [Enum.KeyCode.CapsLock] = "CapsLock"
        }

        local IsModifierInput = function(Input)
            return Input.UserInputType == Enum.UserInputType.Keyboard and ModifiersInput[Input.KeyCode] ~= nil
        end

        local GetActiveModifiers = function()
            local ActiveModifiers = {}

            for Name, Input in Modifiers do
                if table.find(ActiveModifiers, Name) then continue end
                if not InputService:IsKeyDown(Input) then continue end

                table.insert(ActiveModifiers, Name)
            end

            return ActiveModifiers
        end

        local AreModifiersHeld = function(Required)
            if not (typeof(Required) == "table" and GetTableSize(Required) > 0) then 
                return true
            end

            local ActiveModifiers = GetActiveModifiers()
            local Holding = true

            for _, Name in Required do
                if table.find(ActiveModifiers, Name) then continue end

                Holding = false
                break
            end

            return Holding
        end

        local IsInputDown = function(Input)
            if not Input then 
                return false
            end

            if SpecialKeysInput[Input.UserInputType] ~= nil then
                return InputService:IsMouseButtonPressed(Input.UserInputType) and not InputService:GetFocusedTextBox()
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                return InputService:IsKeyDown(Input.KeyCode) and not InputService:GetFocusedTextBox()
            else
                return false
            end
        end

        local ConvertToInputModifiers = function(CurrentModifiers)
            local InputModifiers = {}

            for _, name in CurrentModifiers do
                table.insert(InputModifiers, Modifiers[name])
            end

            return InputModifiers
        end

        local VerifyModifiers = function(CurrentModifiers)
            if typeof(CurrentModifiers) ~= "table" then
                return {}
            end

            local ValidModifiers = {}

            for _, name in CurrentModifiers do
                if not Modifiers[name] then continue end

                table.insert(ValidModifiers, name)
            end

            return ValidModifiers
        end

        local PickOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        local PickInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = PickOuter;
        })

        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 13;
            Text = Info.Default;
            TextWrapped = true;
            ZIndex = 8;
            Parent = PickInner;
        })

        -- Keybinds Text
        local KeybindsToggle = {}
        do
            local KeybindsToggleContainer = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 18);
                Visible = false;
                ZIndex = 110;
                Parent = KeyPicker._LinoriaMirror and nil or Library.KeybindContainer;
            })

            local KeybindsToggleOuter = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 13, 0, 13);
                Position = UDim2.new(0, 0, 0, 6);
                Visible = true;
                ZIndex = 110;
                Parent = KeybindsToggleContainer;
            })

            Library:AddToRegistry(KeybindsToggleOuter, {
                BorderColor3 = "Black";
            })

            local KeybindsToggleInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 111;
                Parent = KeybindsToggleOuter;
            })

            Library:AddToRegistry(KeybindsToggleInner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            local KeybindsToggleLabel = Library:CreateLabel({
                BackgroundTransparency = 1;
                Size = UDim2.new(0, 216, 1, 0);
                Position = UDim2.new(1, 6, 0, -1);
                TextSize = 14;
                Text = "";
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 111;
                Parent = KeybindsToggleInner;
            })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = KeybindsToggleLabel;
            })

            local KeybindsToggleRegion = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(0, 170, 1, 0);
                ZIndex = 113;
                Parent = KeybindsToggleOuter;
            })

            Library:OnHighlight(KeybindsToggleRegion, KeybindsToggleOuter,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" },
                function()
                    return true
                end
            )

            --// Per-row hide toggle: hides this keybind from the keybind menu \\--
            local RowHideButton = Library:Create("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5);
                AutoButtonColor = false;
                BackgroundTransparency = 1;
                Position = UDim2.new(1, -2, 0.5, 0);
                Size = UDim2.new(0, 16, 0, 16);
                Text = "";
                ZIndex = 130;
                Parent = KeybindsToggleContainer;
            })

            Library:OnHighlight(RowHideButton, RowHideButton,
                { TextColor3 = "AccentColor" },
                { TextColor3 = "FontColor" }
            )

            local function UpdateRowHideButton()
                if KeyPicker.ShowInKeybinds == false then
                    RowHideButton.Text = "[-]"
                else
                    RowHideButton.Text = "[+]"
                end
                RowHideButton.Font = Library.Font
                RowHideButton.TextSize = 10
                RowHideButton.TextColor3 = KeyPicker.ShowInKeybinds == false and Library.FontColor or Library.OutlineColor
            end

            UpdateRowHideButton()

            KeyPicker.KeybindHideButton = RowHideButton
            KeyPicker.UpdateHideButton = UpdateRowHideButton

            Library:GiveSignal(RowHideButton.InputBegan:Connect(function(Input)
                if Library.Unloaded then
                    return
                end

                if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                    KeyPicker:SetShowInKeybinds(KeyPicker.ShowInKeybinds == false)

                    if type(Library.SaveKeybindFilters) == "function" then
                        Library:SaveKeybindFilters()
                    end
                end
            end))

            function KeybindsToggle:Display(State)
                KeybindsToggleInner.BackgroundColor3 = State and Library.AccentColor or Library.MainColor
                KeybindsToggleInner.BorderColor3 = State and Library.AccentColorDark or Library.OutlineColor
                KeybindsToggleLabel.TextColor3 = State and Library.AccentColor or Library.FontColor

                Library.RegistryMap[KeybindsToggleInner].Properties.BackgroundColor3 = State and "AccentColor" or "MainColor"
                Library.RegistryMap[KeybindsToggleInner].Properties.BorderColor3 = State and "AccentColorDark" or "OutlineColor"
                Library.RegistryMap[KeybindsToggleLabel].Properties.TextColor3 = State and "AccentColor" or "FontColor"
            end

            function KeybindsToggle:SetText(Text)
                KeybindsToggleLabel.Text = Text
            end

            function KeybindsToggle:SetVisibility(bool)
                KeybindsToggleContainer.Visible = bool
            end

            function KeybindsToggle:SetNormal(bool)
                KeybindsToggle.Normal = bool

                KeybindsToggleOuter.BackgroundTransparency = if KeybindsToggle.Normal then 1 else 0

                KeybindsToggleInner.BackgroundTransparency = if KeybindsToggle.Normal then 1 else 0
                KeybindsToggleInner.BorderSizePixel = if KeybindsToggle.Normal then 0 else 1

                KeybindsToggleLabel.Position = if KeybindsToggle.Normal then UDim2.new(1, -13, 0, -1) else UDim2.new(1, 6, 0, -1)
            end

            KeyPicker.DoClick = function(...) end --// make luau lsp shut up
            Library:GiveSignal(KeybindsToggleRegion.InputBegan:Connect(function(Input)
                if Library.Unloaded then
                    return
                end

                if KeybindsToggle.Normal then return end
                                        
                if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                    KeyPicker.Toggled = not KeyPicker.Toggled
                    KeyPicker:DoClick()
                    KeyPicker:Update()
                end
            end))

            KeybindsToggle.Loaded = true

            if not Info.NoUI then
                KeyPicker.KeybindToggle = KeybindsToggle
                KeyPicker.KeybindContainer = KeybindsToggleContainer
            end
        end

        local ModeSelectOuter = Library:Create("Frame", {
            Active = true;
            BorderColor3 = Color3.new(0, 0, 0);
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 80, 0, 0);
            Visible = false;
            ZIndex = 14;
            Parent = ScreenGui;
        })

        local function UpdateMenuOuterPos()
            ModeSelectOuter.Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y)
        end

        UpdateMenuOuterPos()
        ToggleLabel:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdateMenuOuterPos)

        local ModeSelectInner = Library:Create("Frame", {
            Active = true;
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 0, 3);
            ZIndex = 15;
            Parent = ModeSelectOuter;
        })

        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ModeSelectInner;
        })

        local Modes = Info.Modes or { "Always", "Toggle", "Hold", "Tap" }
        local ModeButtons = {}
        local UnbindButton = {}

        for Idx, Mode in next, Modes do
            local ModeButton = {}

            local Label = Library:CreateLabel({
                Active = true;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = Mode;
                ZIndex = 16;
                Parent = ModeSelectInner;
            })
            ModeSelectInner.Size = ModeSelectInner.Size + UDim2.new(0, 0, 0, 15)
            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect()
                end

                KeyPicker.Mode = Mode

                Label.TextColor3 = Library.AccentColor
                Library.RegistryMap[Label].Properties.TextColor3 = "AccentColor"

                ModeSelectOuter.Visible = false
                Library.OpenedFrames[ModeSelectOuter] = nil

                -- Update is assigned further down. Right-click picks happen
                -- after that, so Always turns the toggle on as soon as you choose it.
                if type(KeyPicker.Update) == "function" then
                    KeyPicker:Update()
                end
            end

            function ModeButton:Deselect()
                KeyPicker.Mode = nil

                Label.TextColor3 = Library.FontColor
                Library.RegistryMap[Label].Properties.TextColor3 = "FontColor"
            end

            Label.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    ModeButton:Select()
                end
            end)

            if Mode == KeyPicker.Mode then
                ModeButton:Select()
            end

            ModeButtons[Mode] = ModeButton
        end

        -- Create Unbind button --
        do
            local UnbindInner = Library:Create("Frame", {
                Active = true;
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 0, 0, ModeSelectInner.Size.Y.Offset + 3);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 15;
                Parent = ModeSelectOuter;
            })

            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            Library:AddToRegistry(UnbindInner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            local UnbindLabel = Library:CreateLabel({
                Active = true;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = "Unbind Key";
                ZIndex = 16;
                Parent = UnbindInner;
            })

            KeyPicker.SetValue = function(...) end --// make luau lsp shut up
            function UnbindButton:UnbindKey()
                KeyPicker:SetValue({ nil, KeyPicker.Mode, {} })
                ModeSelectOuter.Visible = false
                Library.OpenedFrames[ModeSelectOuter] = nil
            end

            UnbindLabel.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    UnbindButton:UnbindKey()
                end
            end)
        end

        --// "Show in keybind UI" toggle (bool) â€” same right-click menu as the modes \\--
        do
            local ShowInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 0, 0, ModeSelectInner.Size.Y.Offset + 21);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 15;
                Parent = ModeSelectOuter;
            })

            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            Library:AddToRegistry(ShowInner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, -24, 0, 15);
                Position = UDim2.new(0, 6, 0, 0);
                TextSize = 13;
                Text = "Show in keybind UI";
                ZIndex = 16;
                Parent = ShowInner;
            })

            local ShowBox = Library:Create("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5);
                AutoButtonColor = false;
                Position = UDim2.new(1, -5, 0.5, 0);
                Size = UDim2.new(0, 14, 0, 14);
                Text = "";
                ZIndex = 17;
                Parent = ShowInner;
            })

            local ShowBoxInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 18;
                Parent = ShowBox;
            })

            local function UpdateShowBox()
                local On = KeyPicker.ShowInKeybinds ~= false

                ShowBoxInner.BackgroundColor3 = On and Library.AccentColor or Library.MainColor

                if Library.RegistryMap[ShowBoxInner] then
                    Library.RegistryMap[ShowBoxInner].Properties.BackgroundColor3 = On and "AccentColor" or "MainColor"
                end
            end

            KeyPicker.UpdateShowBox = UpdateShowBox

            UpdateShowBox()

            --// The box frame sits on top of the button and swallows the click,
            --// and the label is not clickable, so the row never toggled.
            --// One transparent button covers the whole row. \\--
            ShowBox.Active = false
            ShowBoxInner.Active = false

            local ShowHit = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                Text = "";
                ZIndex = 20;
                Parent = ShowInner;
            })

            ShowHit.MouseButton1Click:Connect(function()
                if Library.Unloaded then
                    return
                end

                KeyPicker:SetShowInKeybinds(not (KeyPicker.ShowInKeybinds ~= false))

                if type(Library.SaveKeybindFilters) == "function" then
                    Library:SaveKeybindFilters()
                end
            end)

            --// Keep the row inside the menu. With only one or two modes the
            --// row used to hang past the frame, so the click counted as
            --// "outside" and closed the menu instead of toggling. \\--
            ModeSelectOuter.Size = UDim2.fromOffset(156, ShowInner.Position.Y.Offset + ShowInner.Size.Y.Offset)
        end

        function KeyPicker:Display(Text)
            --// While picking a key we only want the placeholder text
            --// ("..." / "LShift + ...") on the picker button - NOT a rebuilt
            --// mode menu. Handle that here and bail out early. \\--
            if Text ~= nil then
                if typeof(DisplayLabel) == "Instance" then
                    DisplayLabel.Text = tostring(Text)
                end

                return
            end

            local Modes = (KeyPicker.Data and KeyPicker.Data.Modes) or KeyPicker.Modes
            if Modes == nil or typeof(Scrolling) ~= "Instance" or not Scrolling.Parent then
                return
            end

            UpdateMenuOuterPos()

            local Count = 0
            for _, Item in next, Scrolling:GetChildren() do
                if typeof(Item) == "Instance" and not Item:IsA("UIListLayout") then
                    Item:Destroy()
                end
            end

            for Idx, Mode in next, Modes do
                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -4, 0, 18);
                    Position = UDim2.new(0, 2, 0, (Count * 18) - 18 + 2);
                    ZIndex = 16;
                    AutoButtonColor = false;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                    BorderColor3 = "OutlineColor";
                })

                local Label = Library:CreateLabel({
                    Size = UDim2.new(1, -4, 1, 0);
                    Position = UDim2.new(0, 4, 0, 0);
                    Text = Mode.Name;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextSize = 14;
                    ZIndex = 17;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = "AccentColor" },
                    { BorderColor3 = "OutlineColor" }
                )

                Button.MouseButton1Click:Connect(function()
                    ModeSelectOuter.Visible = false
                    Library.OpenedFrames[ModeSelectOuter] = nil

                    KeyPicker.Data.CurrentMode = Mode.Mode
                    KeyPicker.Data.Value = Mode.Value

                    Library:SafeCallback(KeyPicker.Callback, KeyPicker.Data.Value, KeyPicker.Data.CurrentMode)
                    Library:SafeCallback(KeyPicker.Changed, KeyPicker.Data.Value, KeyPicker.Data.CurrentMode)

                    KeyPicker:SetValue(KeyPicker.Data)
                end)
            end

            Scrolling.CanvasSize = UDim2.new(0, 0, 0, Count * 18)
            ModeSelectOuter.Size = UDim2.new(0, 80, 0, Count * 18 + 4)

            ModeSelectOuter.Visible = true
            Library.OpenedFrames[ModeSelectOuter] = true
            if type(Library.BringToFront) == "function" then
                pcall(function() Library:BringToFront(ModeSelectOuter, 1000) end)
            end
        end

        function KeyPicker:Update()
            if Info.NoUI then
                return
            end

            local State = KeyPicker:GetState()
            local ShowToggle = Library.ShowToggleFrameInKeybinds and KeyPicker.Mode == "Toggle"

            -- Tap runs the toggle itself for one press. Pushing GetState
            -- here would turn that press back off before the callback runs.
            if KeyPicker.SyncToggleState and KeyPicker.Mode ~= "Tap" and ParentObj.Value ~= State then
                ParentObj:SetValue(State)
            end

            if KeybindsToggle.Loaded then
                KeybindsToggle:SetNormal(not ShowToggle)

                KeybindsToggle:SetVisibility(KeyPicker:ShouldShowInKeybinds())
                KeybindsToggle:SetText(string.format("[%s] %s (%s)", tostring(KeyPicker.DisplayValue), Info.Text, KeyPicker.Mode))
                KeybindsToggle:Display(State)
            end

            Library:UpdateKeybindFrameSize()
            UpdateMenuOuterPos()
        end

        --// Is a real key actually bound to this keybind?
        function KeyPicker:IsBound()
            local Value = KeyPicker.Value
            return Value ~= nil and Value ~= "None" and Value ~= "Unknown"
        end

        --// Is the feature this keybind controls currently switched on?
        function KeyPicker:IsEnabled()
            if KeyPicker.Mode == "Always" then
                return true
            end

            --// A keypicker synced to a toggle follows that toggle's on/off state,
            --// otherwise it uses its own keybind-menu toggled state
            if KeyPicker.SyncToggleState and typeof(ParentObj) == "table" and ParentObj.Value == true then
                return true
            end

            return KeyPicker.Toggled == true
        end

        --// Should this keybind be shown in the keybind menu? (respects the filter settings)
        function KeyPicker:ShouldShowInKeybinds()
            if KeyPicker._LinoriaMirror or KeyPicker.ShowInKeybinds == false then
                return false
            end

            local Filters = Library.KeybindFilters or {}

            if Filters.ShowBoundOnly and not KeyPicker:IsBound() then
                return false
            end

            if Filters.ShowEnabledOnly and not KeyPicker:IsEnabled() then
                return false
            end

            return true
        end

        --// Toggle whether this keybind appears in the keybind menu
        function KeyPicker:SetShowInKeybinds(Value)
            KeyPicker.ShowInKeybinds = Value ~= false

            if type(KeyPicker.UpdateHideButton) == "function" then
                KeyPicker.UpdateHideButton()
            end

            if type(KeyPicker.UpdateShowBox) == "function" then
                KeyPicker.UpdateShowBox()
            end

            if type(Library.UpdateKeybindFrameSize) == "function" then
                Library:UpdateKeybindFrameSize()
            end

            if type(Library.RefreshKeybindList) == "function" then
                Library:RefreshKeybindList()
            end

            return KeyPicker
        end

        function KeyPicker:GetState()
            if KeyPicker.Mode == "Always" then
                return true

            elseif KeyPicker.Mode == "Tap" then
                return false
            
            elseif KeyPicker.Mode == "Hold" then
                local Key = KeyPicker.Value
                if Key == "None" then
                    return false
                end

                if not AreModifiersHeld(KeyPicker.Modifiers) then
                    return false
                end

                if SpecialKeys[Key] ~= nil then
                    return InputService:IsMouseButtonPressed(SpecialKeys[Key]) and not InputService:GetFocusedTextBox()
                else
                    return InputService:IsKeyDown(Enum.KeyCode[Key]) and not InputService:GetFocusedTextBox()
                end

            else
                return KeyPicker.Toggled
            end
        end

        function KeyPicker:SetValue(Data, SkipCallback)
            local Key, Mode, Modifiers = Data[1], Data[2], Data[3]

            local IsKeyValid, UserInputType = pcall(function()
                if Key == "None" then
                    Key = nil
                    return nil
                end
                
                if SpecialKeys[Key] == nil then 
                    return Enum.KeyCode[Key]
                end

                return SpecialKeys[Key]
            end)

            if Key == nil then
                KeyPicker.Value = "None"
            elseif IsKeyValid then
                KeyPicker.Value = Key
            else
                KeyPicker.Value = "Unknown"
            end

            KeyPicker.Modifiers = VerifyModifiers(if typeof(Modifiers) == "table" then Modifiers else (KeyPicker.Modifiers or {}))
            local modCount = GetTableSize(KeyPicker.Modifiers)
            KeyPicker.DisplayValue = if modCount > 0 then (table.concat(KeyPicker.Modifiers, " + ") .. " + " .. tostring(KeyPicker.Value)) else tostring(KeyPicker.Value)

            if typeof(DisplayLabel) == "Instance" then
                DisplayLabel.Text = KeyPicker.DisplayValue
            end

            if Mode ~= nil and ModeButtons[Mode] ~= nil then 
                ModeButtons[Mode]:Select()
            end

            KeyPicker:Display()
            KeyPicker:Update()

            if SkipCallback == true then return end
            local NewModifiers = ConvertToInputModifiers(KeyPicker.Modifiers)
            Library:SafeCallback(KeyPicker.ChangedCallback, UserInputType, NewModifiers)
            Library:SafeCallback(KeyPicker.Changed, UserInputType, NewModifiers)
        end

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            -- Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        function KeyPicker:Tap()
            if KeyPicker._TapBusy then
                return
            end

            if KeyPicker.SyncToggleState and typeof(ParentObj) == "table" and type(ParentObj.SetValue) == "function" then
                local WasOn = ParentObj.Value == true
                KeyPicker._TapBusy = true
                ParentObj:SetValue(true)
                KeyPicker._TapBusy = false

                if WasOn then
                    return
                end

                task.spawn(function()
                    RunService.Heartbeat:Wait()
                    if Library.Unloaded or KeyPicker.Mode ~= "Tap" or KeyPicker._TapBusy then
                        return
                    end
                    if typeof(ParentObj) == "table" and type(ParentObj.SetValue) == "function" and ParentObj.Value == true then
                        ParentObj:SetValue(false)
                    end
                end)
                return
            end

            KeyPicker.Toggled = true
            Library:SafeCallback(KeyPicker.Callback, true)
            Library:SafeCallback(KeyPicker.Clicked, true)
            KeyPicker.Toggled = false
        end

        function KeyPicker:DoClick()
            if KeyPicker.Mode == "Press" then
                if KeyPicker.Toggled and Info.WaitForCallback == true then
                    return
                end

                KeyPicker.Toggled = true
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)

            if KeyPicker.Mode == "Press" then
                KeyPicker.Toggled = false
            end
        end

        function KeyPicker:SetModePickerVisibility(bool)
            ModeSelectOuter.Visible = bool
            if bool then
                Library.OpenedFrames[ModeSelectOuter] = true
                if type(Library.BringToFront) == "function" then
                    pcall(function() Library:BringToFront(ModeSelectOuter, 1000) end)
                end
            else
                Library.OpenedFrames[ModeSelectOuter] = nil
            end
        end

        function KeyPicker:GetModePickerVisibility()
            return ModeSelectOuter.Visible
        end

        PickOuter.InputBegan:Connect(function(PickerInput)
            if PickerInput.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame() then
                Picking = true

                KeyPicker:Display("...")

                -- Wait for an non modifier key --
                local Input
                local ActiveModifiers = {}

                local GetInput = function()
                    Input = InputService.InputBegan:Wait()
                    if InputService:GetFocusedTextBox() then
                        return true
                    end

                    return false
                end

                repeat
                    task.wait()

                    -- Wait for any input --
                    KeyPicker:Display("...")

                    if GetInput() then
                        Picking = false
                        KeyPicker:Update()
                        return
                    end

                    -- Escape --
                    if Input.KeyCode == Enum.KeyCode.Escape then
                        break
                    end

                    -- Handle modifier keys --
                    if IsModifierInput(Input) then
                        local StopLoop = false

                        repeat
                            task.wait()
                            if InputService:IsKeyDown(Input.KeyCode) then
                                task.wait(0.075)

                                if InputService:IsKeyDown(Input.KeyCode) then
                                    -- Add modifier to the key list --
                                    if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                        ActiveModifiers[#ActiveModifiers + 1] = ModifiersInput[Input.KeyCode]
                                        KeyPicker:Display(table.concat(ActiveModifiers, " + ") .. " + ...")
                                    end

                                    -- Wait for another input --
                                    if GetInput() then
                                        StopLoop = true
                                        break -- Invalid Input
                                    end

                                    -- Escape --
                                    if Input.KeyCode == Enum.KeyCode.Escape then
                                        break
                                    end

                                    -- Stop loop if its a normal key --
                                    if not IsModifierInput(Input) then
                                        break
                                    end
                                else
                                    if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                        break -- Modifier is meant to be used as a normal key --
                                    end
                                end
                            end
                        until false

                        if StopLoop then
                            Picking = false
                            KeyPicker:Update()
                            return
                        end
                    end

                    break -- Input found, end loop
                until false

                --// Mouse/touch/gamepad input during picking should NOT register
                --// as a key. Letting it through produced Value == "Unknown",
                --// which permanently deaded the keybind (the global input
                --// handler early-returns on "Unknown") until the user re-picked.
                --// Treat those inputs as "cancel picking, keep the binding". \\--
                if Input.UserInputType ~= Enum.UserInputType.Keyboard and SpecialKeysInput[Input.UserInputType] == nil then
                    Picking = false
                    KeyPicker:Update()
                    return
                end

                local Key = "Unknown"
                if SpecialKeysInput[Input.UserInputType] ~= nil then
                    Key = SpecialKeysInput[Input.UserInputType]
                elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                    Key = Input.KeyCode == Enum.KeyCode.Escape and "None" or Input.KeyCode.Name
                end

                ActiveModifiers = if Input.KeyCode == Enum.KeyCode.Escape or Key == "Unknown" then {} else ActiveModifiers

                KeyPicker.Toggled = false
                KeyPicker:SetValue({ Key, KeyPicker.Mode, ActiveModifiers })

                -- RunService.RenderStepped:Wait()
                repeat task.wait() until not IsInputDown(Input) or InputService:GetFocusedTextBox()
                Picking = false

            elseif PickerInput.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                local visible = KeyPicker:GetModePickerVisibility()
                
                if visible == false then
                    for _, option in next, Options do
                        if option.Type == "KeyPicker" then
                            option:SetModePickerVisibility(false)
                        end
                    end
                end

                KeyPicker:SetModePickerVisibility(not visible)
            end
        end)

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if KeyPicker.Value == "Unknown" then return end
        
            if (not Picking) and (not InputService:GetFocusedTextBox()) and not KeyPicker._LinoriaMirror then
                local Key = KeyPicker.Value
                local HoldingModifiers = AreModifiersHeld(KeyPicker.Modifiers)
                local HoldingKey = false

                if HoldingModifiers then
                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == Key then
                            HoldingKey = true
                        end
                    elseif SpecialKeysInput[Input.UserInputType] == Key then
                        HoldingKey = true
                    end
                end

                if KeyPicker.Mode == "Toggle" then
                    if HoldingKey then
                        KeyPicker.Toggled = not KeyPicker.Toggled
                        KeyPicker:DoClick()
                    end
                elseif KeyPicker.Mode == "Press" or KeyPicker.Mode == "Tap" then
                    if HoldingKey then
                        if KeyPicker.Mode == "Tap" then
                            KeyPicker:Tap()
                        else
                            KeyPicker:DoClick()
                        end
                    end
                end

                KeyPicker:Update()
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize
                local OverMenu = Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X
                    and Mouse.Y >= (AbsPos.Y - 20 - 1) and Mouse.Y <= AbsPos.Y + AbsSize.Y

                if not OverMenu then
                    KeyPicker:SetModePickerVisibility(false)
                end
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if (not Picking) and not KeyPicker._LinoriaMirror then
                KeyPicker:Update()
            end
        end))
        
        KeyPicker:SetValue({ Info.Default, Info.Mode or "Toggle", Info.DefaultModifiers }, true)
        KeyPicker.DisplayFrame = PickOuter

        KeyPicker.Default = KeyPicker.Value
        KeyPicker.DefaultModifiers = table.clone(KeyPicker.Modifiers or {})

        local Previous = Options[Idx]
        Options[Idx] = KeyPicker
        if Previous and Previous ~= KeyPicker and type(Library.BindElements) == "function" then
            pcall(function() Library:BindElements(Previous, KeyPicker) end)
        end

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(ParentObj.Groupbox)
            Library:AddSearchEntry({
                Text = Info.Text;
                Type = "Keybind";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = PickOuter;
                Element = KeyPicker;
                Keywords = tostring(Info.Default or "");
            })
        end

        return self
    end

    Library._ColorAnimList = Library._ColorAnimList or {}
    Library._ColorPickers = Library._ColorPickers or {}
    Library.ColorAnimSync = Library.ColorAnimSync == true
    Library.ColorAnimSyncSpeed = tonumber(Library.ColorAnimSyncSpeed) or 50

    function Library:SetColorAnimSyncSpeed(Speed)
        Library.ColorAnimSyncSpeed = math.clamp(tonumber(Speed) or 50, 0, 100)
        if Library.ColorAnimSync ~= true then
            return
        end

        for _, Picker in ipairs(Library._ColorPickers) do
            Picker.AnimSpeed = Library.ColorAnimSyncSpeed
            if type(Picker.RefreshAnimUi) == "function" then
                Picker:RefreshAnimUi()
            end
        end
    end

    function Library:SetColorAnimSync(On, Speed)
        if type(Speed) == "number" then
            Library.ColorAnimSyncSpeed = math.clamp(Speed, 0, 100)
        end

        Library.ColorAnimSync = On and true or false
        if Library.ColorAnimSync then
            Library:SetColorAnimSyncSpeed(Library.ColorAnimSyncSpeed)
            return
        end

        for _, Picker in ipairs(Library._ColorPickers) do
            if type(Picker.RefreshAnimUi) == "function" then
                Picker:RefreshAnimUi()
            end
        end
    end

    if not Library._ColorAnimConnected then
        Library._ColorAnimConnected = true
        RunService.RenderStepped:Connect(function()
            if Library.Unloaded then
                return
            end

            local now = os.clock()
            for picker in next, Library._ColorAnimList do
                if picker.Animate == true and type(picker.StepAnimation) == "function" then
                    picker:StepAnimation(now)
                end
            end
        end)
    end

    function BaseAddonsFuncs:AddColorPicker(Idx, Info)
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        --local Container = self.Container;

        assert(Info.Default, string.format("AddColorPicker (IDX: %s): Missing default value.", tostring(Idx)))

        if Info.Transparency == nil then
            Info.Transparency = 0
        end

        local ColorPicker = {
            Value = Info.Default;

            Transparency = Info.Transparency or 0;
            Type = "ColorPicker";
            Title = typeof(Info.Title) == "string" and Info.Title or "Color picker",
            Callback = Info.Callback or function(Color) end;
            Changed = nil,
        }

        local function formatRgbText(color)
            return string.format(
                "%d %d %d",
                math.floor(color.R * 255),
                math.floor(color.G * 255),
                math.floor(color.B * 255)
            )
        end

        local function parseRgbText(text)
            if type(text) ~= "string" or text == "" then
                return nil, nil, nil
            end
            local cleaned = text:gsub(",", " ")
            return cleaned:match("(%d+)%s+(%d+)%s+(%d+)")
        end

        local PreviousValues = {
            Value = nil,
            Transparency = nil
        }

        local function RunCallback()
            local NewValue = ColorPicker.Value
            local NewTransparency = ColorPicker.Transparency

            if NewValue == PreviousValues.Value and NewTransparency == PreviousValues.Transparency then
                return
            end

            PreviousValues.Value = ColorPicker.Value
            PreviousValues.Transparency = ColorPicker.Transparency

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value, ColorPicker.Transparency)
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value, ColorPicker.Transparency)
        end

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color:ToHSV()

            ColorPicker.Hue = H
            ColorPicker.Sat = S
            ColorPicker.Vib = V
        end

        ColorPicker:SetHSVFromRGB(ColorPicker.Value)
        ColorPicker.Animate = false
        ColorPicker.Animation = "Rainbow"
        ColorPicker.AnimSpeed = 50
        ColorPicker.EditSlot = 1
        ColorPicker.Slot1 = { ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib }
        ColorPicker.Slot2 = { 0, 0, 1 }
        Library._ColorPickers = Library._ColorPickers or {}
        table.insert(Library._ColorPickers, ColorPicker)

        function ColorPicker:RememberSlot()
            local pack = { ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib }
            if ColorPicker.EditSlot == 2 then
                ColorPicker.Slot2 = pack
            else
                ColorPicker.Slot1 = pack
            end
        end

        function ColorPicker:GetSlotColor(slot)
            ColorPicker:RememberSlot()
            local pack = slot == 2 and ColorPicker.Slot2 or ColorPicker.Slot1
            if type(pack) ~= "table" then
                return slot == 2 and Color3.new(1, 1, 1) or (ColorPicker.Value or Color3.new(1, 1, 1))
            end
            return Color3.fromHSV(pack[1] or 0, pack[2] or 0, pack[3] or 1)
        end

        function ColorPicker:SampleAnimation(now)
            local speed = Library.ColorAnimSync == true and (tonumber(Library.ColorAnimSyncSpeed) or 50) or (tonumber(ColorPicker.AnimSpeed) or 50)
            speed = math.clamp(speed, 0, 100)
            local rate = 0.35 + (speed / 100) * 2.4
            local phase = (now or os.clock()) * rate
            local mode = ColorPicker.Animation or "Rainbow"
            local first = ColorPicker:GetSlotColor(1)
            local second = ColorPicker:GetSlotColor(2)

            if mode == "Shadow" then
                local alpha = (math.sin(phase * math.pi * 2) + 1) / 2
                return first:Lerp(Color3.new(0, 0, 0), alpha)
            elseif mode == "Fading" then
                local alpha = (math.sin(phase * math.pi * 2) + 1) / 2
                return first:Lerp(second, alpha)
            elseif mode == "Oscillate" then
                local x = phase % 1
                local alpha = x < 0.5 and (x * 2) or (2 - x * 2)
                return first:Lerp(second, alpha)
            elseif mode == "Sawtooth" then
                return first:Lerp(second, phase % 1)
            elseif mode == "Strobe" then
                return (math.floor(phase * 2) % 2 == 0) and first or second
            end

            return Color3.fromHSV(phase % 1, 1, 1)
        end

        function ColorPicker:StepAnimation(now)
            if ColorPicker.Animate ~= true then
                return
            end

            local color = ColorPicker:SampleAnimation(now)
            if ColorPicker.Value == color then
                return
            end

            ColorPicker.Value = color
            if ColorPicker.DisplayFrame then
                ColorPicker.DisplayFrame.BackgroundColor3 = color
                ColorPicker.DisplayFrame.BackgroundTransparency = ColorPicker.Transparency or 0
                ColorPicker.DisplayFrame.BorderColor3 = Library:GetDarkerColor(color)
            end
            RunCallback()
        end

        function ColorPicker:SetAnimate(on)
            ColorPicker.Animate = on and true or false
            if ColorPicker.Animate then
                Library._ColorAnimList[ColorPicker] = true
            else
                Library._ColorAnimList[ColorPicker] = nil
                ColorPicker.Value = ColorPicker:GetSlotColor(1)
            end

            if type(ColorPicker.Display) == "function" then
                ColorPicker:Display()
            end
            if not ColorPicker.Animate then
                RunCallback()
            end
        end

        function ColorPicker:ApplyAnimation(data)
            if type(data) ~= "table" then
                return
            end

            if type(data.animation) == "string" and data.animation ~= "" then
                ColorPicker.Animation = data.animation
            end

            local speed = tonumber(data.speed)
            if speed then
                ColorPicker.AnimSpeed = math.clamp(speed, 0, 100)
            end

            if data.sync == true then
                Library:SetColorAnimSync(true, tonumber(data.speed) or ColorPicker.AnimSpeed)
            elseif data.sync == false then
                Library:SetColorAnimSync(false)
            end

            if type(data.color2) == "string" then
                local ok, col = pcall(Color3.fromHex, data.color2)
                if ok and typeof(col) == "Color3" then
                    local h, s, v = col:ToHSV()
                    ColorPicker.Slot2 = { h, s, v }
                end
            end

            ColorPicker:SetAnimate(data.animate == true)
        end

        function ColorPicker:EditColorSlot(slot)
            ColorPicker:RememberSlot()
            ColorPicker.EditSlot = slot == 2 and 2 or 1
            local pack = ColorPicker.EditSlot == 2 and ColorPicker.Slot2 or ColorPicker.Slot1
            if type(pack) == "table" then
                ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = pack[1] or 0, pack[2] or 0, pack[3] or 1
            end
            if type(ColorPicker.SetPage) == "function" then
                ColorPicker:SetPage("Color")
            end
            if type(ColorPicker.Display) == "function" then
                ColorPicker:Display()
            end
        end

        local DisplayFrame = Library:Create("Frame", {
            Active = true;
            BackgroundColor3 = ColorPicker.Value;
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        -- Transparency image taken from https://github.com/matas3535/SplixPrivateDrawingLibrary/blob/main/Library.lua cus i'm lazy
        -- local CheckerFrame = 
        Library:Create("ImageLabel", {
            BorderSizePixel = 0;
            Size = UDim2.new(0, 27, 0, 13);
            ZIndex = 5;
            Image = CustomImageManager.GetAsset("Checker");
            Visible = Info.Transparency ~= nil;
            Parent = DisplayFrame;
        })

        -- 1/16/23
        -- Rewrote this to be placed inside the Library ScreenGui
        -- There was some issue which caused RelativeOffset to be way off
        -- Thus the color picker would never show

        local PickerFrameOuter = Library:Create("Frame", {
            Name = "Color";
            Active = true;
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18),
            Size = UDim2.fromOffset(230, Info.Transparency ~= nil and 289 or 271);
            Visible = false;
            ZIndex = 15;
            Parent = ScreenGui,
        })

        DisplayFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
            PickerFrameOuter.Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18)
        end)

        local PickerFrameInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 16;
            Parent = PickerFrameOuter;
        })

        local Highlight = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local SatVibMapOuter = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 4, 0, 43);
            Size = UDim2.new(0, 200, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local SatVibMapInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = SatVibMapOuter;
        })

        local SatVibMap = Library:Create("ImageLabel", {
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Image = CustomImageManager.GetAsset("SaturationMap");
            Parent = SatVibMapInner;
        })

        local CursorOuter = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Size = UDim2.new(0, 6, 0, 6);
            BackgroundTransparency = 1;
            Image = CustomImageManager.GetAsset("Cursor");
            ImageColor3 = Color3.new(0, 0, 0);
            ZIndex = 19;
            Parent = SatVibMap;
        })

        -- local CursorInner = 
        Library:Create("ImageLabel", {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2);
            Position = UDim2.new(0, 1, 0, 1);
            BackgroundTransparency = 1;
            Image = CustomImageManager.GetAsset("Cursor");
            ZIndex = 20;
            Parent = CursorOuter;
        })

        local HueSelectorOuter = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 208, 0, 43);
            Size = UDim2.new(0, 15, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local HueSelectorInner = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = HueSelectorOuter;
        })

        local HueCursor = Library:Create("Frame", { 
            BackgroundColor3 = Color3.new(1, 1, 1);
            AnchorPoint = Vector2.new(0, 0.5);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, 0, 0, 1);
            ZIndex = 18;
            Parent = HueSelectorInner;
        })

        local HueBoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(4, 246),
            Size = UDim2.new(0.5, -6, 0, 20),
            ZIndex = 18,
            Parent = PickerFrameInner;
        })

        local HueBoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18,
            Parent = HueBoxOuter;
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = HueBoxInner;
        })

        local HueBox = Library:Create("TextBox", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = "Hex color",
            Text = "#FFFFFF",
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ClearTextOnFocus = false;
            ZIndex = 20,
            Parent = HueBoxInner;
        })
        HueBox:SetAttribute("LinoriaColorPickerField", true)

        Library:ApplyTextStroke(HueBox)

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 2, 0, 246),
            Size = UDim2.new(0.5, -6, 0, 20),
            Parent = PickerFrameInner
        })

        local RgbBox = Library:Create(RgbBoxBase:FindFirstChild("TextBox", true), {
            Text = "255 255 255",
            PlaceholderText = "R G B",
            TextColor3 = Library.FontColor,
            ClearTextOnFocus = false,
        })
        RgbBox:SetAttribute("LinoriaColorPickerField", true)

        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor, TransparencyChecker
        
        if Info.Transparency ~= nil then 
            TransparencyBoxOuter = Library:Create("Frame", {
                Active = true;
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromOffset(4, 269);
                Size = UDim2.new(1, -8, 0, 15);
                ZIndex = 19;
                Parent = PickerFrameInner;
            })

            TransparencyBoxInner = Library:Create("Frame", {
                Active = true;
                BackgroundColor3 = ColorPicker.Value;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 19;
                Parent = TransparencyBoxOuter;
            })

            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = "OutlineColor" })

            TransparencyChecker = Library:Create("ImageLabel", {
                Active = true;
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 1, 0);
                Image = CustomImageManager.GetAsset("CheckerLong");
                ZIndex = 20;
                Parent = TransparencyBoxInner;
            })

            TransparencyCursor = Library:Create("Frame", {
                Active = true;
                BackgroundColor3 = Color3.new(1, 1, 1);
                AnchorPoint = Vector2.new(0.5, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 1, 1, 0);
                ZIndex = 21;
                Parent = TransparencyBoxInner;
            })
        end

        -- local DisplayLabel = 
        Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14);
            Position = UDim2.fromOffset(5, 5);
            TextXAlignment = Enum.TextXAlignment.Left;
            TextSize = 14;
            Text = ColorPicker.Title,--Info.Default;
            TextWrapped = false;
            ZIndex = 16;
            Parent = PickerFrameInner;
        })

        local ColorTabButton, SettingsTabButton
        local ColorUnderline, SettingsUnderline
        local SettingsPage
        local AnimToggleFill
        local AnimModeButton
        local AnimList
        local SpeedFill
        local SpeedValueLabel
        local Slot1Swatch, Slot2Swatch

        local TabBar = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(4, 20);
            Size = UDim2.new(1, -8, 0, 16);
            ZIndex = 20;
            Parent = PickerFrameInner;
        })

        local function MakePickerTab(text, offset)
            local button = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundTransparency = 1;
                Position = UDim2.fromOffset(offset, 0);
                Size = UDim2.fromOffset(64, 16);
                Font = Library.Font;
                Text = text;
                TextColor3 = Library.FontColor;
                TextSize = 13;
                ZIndex = 21;
                Parent = TabBar;
            })
            Library:ApplyTextStroke(button)
            local line = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Position = UDim2.new(0, 0, 1, -1);
                Size = UDim2.new(1, 0, 0, 1);
                Visible = false;
                ZIndex = 22;
                Parent = button;
            })
            Library:AddToRegistry(button, { TextColor3 = "FontColor" })
            Library:AddToRegistry(line, { BackgroundColor3 = "AccentColor" })
            return button, line
        end

        ColorTabButton, ColorUnderline = MakePickerTab("Color", 0)
        SettingsTabButton, SettingsUnderline = MakePickerTab("Settings", 68)
        ColorUnderline.Visible = true

        SettingsPage = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(4, 42);
            Size = UDim2.new(1, -8, 1, -48);
            Visible = false;
            ZIndex = 20;
            Parent = PickerFrameInner;
        })

        local function FieldLabel(text, y)
            return Library:CreateLabel({
                Position = UDim2.fromOffset(0, y);
                Size = UDim2.fromOffset(80, 16);
                Text = text;
                TextSize = 13;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 21;
                Parent = SettingsPage;
            })
        end

        FieldLabel("Animate", 2)

        local AnimToggle = Library:Create("TextButton", {
            AutoButtonColor = false;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Position = UDim2.new(1, -28, 0, 2);
            Size = UDim2.fromOffset(28, 14);
            Text = "";
            ZIndex = 22;
            Parent = SettingsPage;
        })
        Library:AddToRegistry(AnimToggle, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor" })

        AnimToggleFill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.fromOffset(2, 2);
            Size = UDim2.new(1, -4, 1, -4);
            Visible = false;
            ZIndex = 23;
            Parent = AnimToggle;
        })
        Library:AddToRegistry(AnimToggleFill, { BackgroundColor3 = "AccentColor" })

        FieldLabel("Animation", 24)

        AnimModeButton = Library:Create("TextButton", {
            AutoButtonColor = false;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Position = UDim2.new(0, 84, 0, 22);
            Size = UDim2.new(1, -84, 0, 18);
            Font = Library.Font;
            Text = "Rainbow";
            TextColor3 = Library.FontColor;
            TextSize = 13;
            ZIndex = 22;
            Parent = SettingsPage;
        })
        Library:ApplyTextStroke(AnimModeButton)
        Library:AddToRegistry(AnimModeButton, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
            TextColor3 = "FontColor";
        })

        local AnimModes = { "Rainbow", "Shadow", "Fading", "Oscillate", "Sawtooth", "Strobe" }
        AnimList = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            Position = UDim2.new(0, 84, 0, 42);
            Size = UDim2.new(1, -84, 0, #AnimModes * 16);
            Visible = false;
            ZIndex = 40;
            Parent = SettingsPage;
        })
        Library:AddToRegistry(AnimList, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor" })
        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = AnimList;
        })

        for index, mode in ipairs(AnimModes) do
            local option = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Library.MainColor;
                BorderSizePixel = 0;
                LayoutOrder = index;
                Size = UDim2.new(1, 0, 0, 16);
                Font = Library.Font;
                Text = mode;
                TextColor3 = Library.FontColor;
                TextSize = 13;
                ZIndex = 41;
                Parent = AnimList;
            })
            Library:ApplyTextStroke(option)
            Library:AddToRegistry(option, { BackgroundColor3 = "MainColor"; TextColor3 = "FontColor" })
            option.MouseButton1Click:Connect(function()
                ColorPicker.Animation = mode
                AnimList.Visible = false
                AnimModeButton.Text = mode
                Library:AttemptSave()
            end)
        end

        FieldLabel("Speed", 48)

        SpeedValueLabel = Library:CreateLabel({
            Position = UDim2.new(1, -42, 0, 48);
            Size = UDim2.fromOffset(42, 16);
            Text = "50%";
            TextSize = 13;
            TextXAlignment = Enum.TextXAlignment.Right;
            ZIndex = 21;
            Parent = SettingsPage;
        })

        local SpeedTrack = Library:Create("TextButton", {
            AutoButtonColor = false;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Position = UDim2.fromOffset(0, 68);
            Size = UDim2.new(1, 0, 0, 12);
            Text = "";
            ZIndex = 22;
            Parent = SettingsPage;
        })
        Library:AddToRegistry(SpeedTrack, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor" })

        SpeedFill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(0.5, 0, 1, 0);
            ZIndex = 23;
            Parent = SpeedTrack;
        })
        Library:AddToRegistry(SpeedFill, { BackgroundColor3 = "AccentColor" })

        FieldLabel("Sync speed", 86)

        local SyncToggle = Library:Create("TextButton", {
            AutoButtonColor = false;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Position = UDim2.new(1, -28, 0, 86);
            Size = UDim2.fromOffset(28, 14);
            Text = "";
            ZIndex = 22;
            Parent = SettingsPage;
        })
        Library:AddToRegistry(SyncToggle, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor" })

        local SyncFill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.fromOffset(2, 2);
            Size = UDim2.new(1, -4, 1, -4);
            Visible = false;
            ZIndex = 23;
            Parent = SyncToggle;
        })
        Library:AddToRegistry(SyncFill, { BackgroundColor3 = "AccentColor" })

        FieldLabel("Color", 110)

        local function MakeAnimSwatch(offset)
            return Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Color3.new(1, 1, 1);
                BorderColor3 = Library.OutlineColor;
                Position = UDim2.new(1, offset, 0, 108);
                Size = UDim2.fromOffset(28, 16);
                Text = "";
                ZIndex = 22;
                Parent = SettingsPage;
            })
        end

        Slot2Swatch = MakeAnimSwatch(-28)
        Slot1Swatch = MakeAnimSwatch(-60)

        function ColorPicker:SetPage(page)
            local showColor = page ~= "Settings"
            SatVibMapOuter.Visible = showColor
            HueSelectorOuter.Visible = showColor
            HueBoxOuter.Visible = showColor
            RgbBoxBase.Visible = showColor
            if TransparencyBoxOuter then
                TransparencyBoxOuter.Visible = showColor
            end
            SettingsPage.Visible = not showColor
            ColorUnderline.Visible = showColor
            SettingsUnderline.Visible = not showColor
            if showColor then
                AnimList.Visible = false
            end
        end

        function ColorPicker:RefreshAnimUi()
            AnimToggleFill.Visible = ColorPicker.Animate == true
            SyncFill.Visible = Library.ColorAnimSync == true
            AnimModeButton.Text = ColorPicker.Animation or "Rainbow"
            local speed = Library.ColorAnimSync == true and (tonumber(Library.ColorAnimSyncSpeed) or 50) or (tonumber(ColorPicker.AnimSpeed) or 50)
            speed = math.clamp(speed, 0, 100)
            SpeedFill.Size = UDim2.new(speed / 100, 0, 1, 0)
            SpeedValueLabel.Text = tostring(math.floor(speed + 0.5)) .. "%"

            local first = ColorPicker:GetSlotColor(1)
            local second = ColorPicker:GetSlotColor(2)
            Slot1Swatch.BackgroundColor3 = first
            Slot2Swatch.BackgroundColor3 = second
            Slot1Swatch.BorderColor3 = ColorPicker.EditSlot == 1 and Library.AccentColor or Library.OutlineColor
            Slot2Swatch.BorderColor3 = ColorPicker.EditSlot == 2 and Library.AccentColor or Library.OutlineColor
        end

        ColorTabButton.MouseButton1Click:Connect(function()
            ColorPicker:SetPage("Color")
        end)
        SettingsTabButton.MouseButton1Click:Connect(function()
            ColorPicker:SetPage("Settings")
        end)
        AnimToggle.MouseButton1Click:Connect(function()
            ColorPicker:SetAnimate(ColorPicker.Animate ~= true)
            Library:AttemptSave()
        end)
        SyncToggle.MouseButton1Click:Connect(function()
            local speed = Library.ColorAnimSync == true and Library.ColorAnimSyncSpeed or ColorPicker.AnimSpeed
            Library:SetColorAnimSync(Library.ColorAnimSync ~= true, speed)
            Library:AttemptSave()
        end)
        AnimModeButton.MouseButton1Click:Connect(function()
            AnimList.Visible = not AnimList.Visible
        end)

        local function ApplyAnimSpeed(mouseX)
            local minX = SpeedTrack.AbsolutePosition.X
            local width = math.max(SpeedTrack.AbsoluteSize.X, 1)
            local alpha = math.clamp((mouseX - minX) / width, 0, 1)
            local speed = math.floor(alpha * 100 + 0.5)
            if Library.ColorAnimSync == true then
                Library:SetColorAnimSyncSpeed(speed)
                return
            end

            ColorPicker.AnimSpeed = speed
            SpeedFill.Size = UDim2.new(alpha, 0, 1, 0)
            SpeedValueLabel.Text = tostring(ColorPicker.AnimSpeed) .. "%"
        end

        SpeedTrack.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                ApplyAnimSpeed(Mouse.X)
                RunService.RenderStepped:Wait()
            end

            Library:AttemptSave()
        end)

        Slot1Swatch.MouseButton1Click:Connect(function()
            ColorPicker:EditColorSlot(1)
        end)
        Slot2Swatch.MouseButton1Click:Connect(function()
            ColorPicker:EditColorSlot(2)
        end)

        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create("Frame", {
                Active = true;
                BorderColor3 = Color3.new(),
                ZIndex = 14,

                Visible = false,
                Parent = ScreenGui
            })

            ContextMenu.Inner = Library:Create("Frame", {
                Active = true;
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.fromScale(1, 1);
                ZIndex = 15;
                Parent = ContextMenu.Container;
            })

            Library:Create("UIListLayout", {
                Name = "Layout",
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ContextMenu.Inner;
            })

            Library:Create("UIPadding", {
                Name = "Padding",
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            })

            local function updateMenuPosition()
                ContextMenu.Container.Position = UDim2.fromOffset(
                    (DisplayFrame.AbsolutePosition.X + DisplayFrame.AbsoluteSize.X) + 4,
                    DisplayFrame.AbsolutePosition.Y + 1
                )
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA("TextLabel") then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size = UDim2.fromOffset(
                    menuWidth + 8,
                    ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4
                )
            end

            DisplayFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateMenuPosition)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            function ContextMenu:Show()
                if Library.IsMobile then
                    Library.CanDrag = false
                end

                self.Container.Visible = true
                Library.OpenedFrames[self.Container] = true

                if type(Library.BringToFront) == "function" then
                    pcall(function()
                        Library:BringToFront(self.Container, 1000)
                    end)
                end
            end

            function ContextMenu:Hide()
                if Library.IsMobile then
                    Library.CanDrag = true
                end
                
                self.Container.Visible = false
                Library.OpenedFrames[self.Container] = nil
            end

            function ContextMenu:AddOption(Str, Callback)
                if typeof(Callback) ~= "function" then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = true;
                    Size = UDim2.new(1, 0, 0, 15);
                    TextSize = 13;
                    Text = Str;
                    ZIndex = 16;
                    Parent = self.Inner;
                    TextXAlignment = Enum.TextXAlignment.Left,
                })

                Library:OnHighlight(Button, Button, 
                    { TextColor3 = "AccentColor" },
                    { TextColor3 = "FontColor" }
                )

                Button.InputBegan:Connect(function(Input)
                    if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                        return
                    end

                    self:Hide()
                    Callback()
                end)
            end

            ContextMenu:AddOption("Copy color", function()
                Library.ColorClipboard = { Color = ColorPicker.Value, Transparency = ColorPicker.Transparency }
                Library:Notify("Copied color!", 2)
            end)

            ColorPicker.SetValueRGB = function(...) end --// make luau lsp shut up
            ContextMenu:AddOption("Paste color", function()
                if not Library.ColorClipboard then
                    Library:Notify("You have not copied a color!", 2)
                    return
                end

                local Data = Library.ColorClipboard
                local Color = typeof(Data) == "table" and Data.Color or Data
                local Transparency = typeof(Data) == "table" and Data.Transparency or nil
                ColorPicker:SetValueRGB(Color, Transparency)
            end)

            ContextMenu:AddOption("Copy HEX", function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify("Copied hex code to clipboard!", 2)
            end)

            ContextMenu:AddOption("Copy RGB", function()
                pcall(setclipboard, formatRgbText(ColorPicker.Value))
                Library:Notify("Copied RGB values to clipboard!", 2)
            end)
        end
        ColorPicker.ContextMenu = ContextMenu

        Library:AddToRegistry(PickerFrameOuter, { BackgroundColor3 = "BackgroundColor"; })
        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(SatVibMapOuter, { BackgroundColor3 = "BackgroundColor"; })
        Library:AddToRegistry(HueSelectorOuter, { BackgroundColor3 = "BackgroundColor"; })
        Library:AddToRegistry(HueBoxOuter, { BackgroundColor3 = "BackgroundColor"; })
        if TransparencyBoxOuter then
            Library:AddToRegistry(TransparencyBoxOuter, { BackgroundColor3 = "BackgroundColor"; })
        end
        Library:AddToRegistry(Highlight, { BackgroundColor3 = "AccentColor"; })
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor"; })

        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(RgbBoxBase, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(RgbBox, { TextColor3 = "FontColor", })
        Library:AddToRegistry(HueBox, { TextColor3 = "FontColor", })

        local SequenceTable = {}

        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
        end

        -- local HueSelectorGradient =
        Library:Create("UIGradient", {
            Color = ColorSequence.new(SequenceTable);
            Rotation = 90;
            Parent = HueSelectorInner;
        })

        function ColorPicker:Display()
            ColorPicker:RememberSlot()

            local editing = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)
            if ColorPicker.Animate ~= true then
                ColorPicker.Value = ColorPicker:GetSlotColor(1)
            end

            local output = ColorPicker.Animate == true and ColorPicker.Value or ColorPicker:GetSlotColor(1)

            Library:Create(DisplayFrame, {
                BackgroundColor3 = output;
                BackgroundTransparency = ColorPicker.Transparency;
                BorderColor3 = Library:GetDarkerColor(output);
            })

            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)

            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = editing
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0)
            end

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0)
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0)

            HueBox.Text = "#" .. editing:ToHex()
            RgbBox.Text = formatRgbText(editing)

            if type(ColorPicker.RefreshAnimUi) == "function" then
                ColorPicker:RefreshAnimUi()
            end
        end

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, ColorPicker)
        end

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == "Color" then
                    Frame.Visible = false
                    Library.OpenedFrames[Frame] = nil
                end
            end

            PickerFrameOuter.Visible = true
            Library.OpenedFrames[PickerFrameOuter] = true
            Library._SuppressPickerOutsideCloseUntil = tick() + 0.12
            if type(Library.BringToFront) == "function" then
                pcall(function() Library:BringToFront(PickerFrameOuter, 1000) end)
            end
        end

        local function colorPickerFieldFocused()
            local focused = InputService:GetFocusedTextBox()
            return focused == HueBox or focused == RgbBox
        end

        local function clickOnPickerValueField(Input)
            return Library:MouseIsOverFrame(HueBox, Input)
                or Library:MouseIsOverFrame(RgbBox, Input)
                or Library:MouseIsOverFrame(HueBoxOuter, Input)
                or Library:MouseIsOverFrame(RgbBoxBase, Input)
        end

        local function clickInsidePickerBounds()
            local inset = game:GetService("GuiService"):GetGuiInset()
            local loc = InputService:GetMouseLocation()
            local spots = {
                loc,
                Vector2.new(loc.X - inset.X, loc.Y - inset.Y),
                Vector2.new(Mouse.X, Mouse.Y),
                Vector2.new(Mouse.X + inset.X, Mouse.Y + inset.Y),
            }
            local function over(gui, pos)
                if typeof(gui) ~= "Instance" or not gui.Parent or gui.Visible == false then
                    return false
                end
                local p, s = gui.AbsolutePosition, gui.AbsoluteSize
                return pos.X >= p.X and pos.X <= p.X + s.X
                    and pos.Y >= p.Y and pos.Y <= p.Y + s.Y + inset.Y
            end
            local widgets = { PickerFrameOuter, TransparencyBoxOuter, TransparencyBoxInner }
            local screen = PickerFrameOuter:FindFirstAncestorOfClass("ScreenGui")
            for _, pos in ipairs(spots) do
                for _, gui in ipairs(widgets) do
                    if over(gui, pos) then
                        return true
                    end
                end
                if screen then
                    local ok, list = pcall(function()
                        return screen:GetGuiObjectsAtPosition(pos.X, pos.Y)
                    end)
                    if ok and type(list) == "table" then
                        for _, obj in ipairs(list) do
                            if obj == PickerFrameOuter or obj:IsDescendantOf(PickerFrameOuter) then
                                return true
                            end
                        end
                    end
                end
            end
            return false
        end

        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false
            Library.OpenedFrames[PickerFrameOuter] = nil
        end

        function ColorPicker:SetValue(HSV, Transparency)
            if typeof(HSV) == "Color3" then
                ColorPicker:SetValueRGB(HSV, Transparency)
                return
            end

            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])

            ColorPicker.Transparency = Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()

            RunCallback()
        end

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.EditSlot = 1
            ColorPicker.Transparency = Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()

            RunCallback()
        end

        HueBox.FocusLost:Connect(function(enter)
            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == "Color3" then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = parseRgbText(RgbBox.Text)
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
        end)

        SatVibMap.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local MinX = SatVibMap.AbsolutePosition.X
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X
                    local MouseX = math.clamp(Mouse.X, MinX, MaxX)

                    local MinY = SatVibMap.AbsolutePosition.Y
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX)
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RunCallback()

                    RunService.RenderStepped:Wait()
                end

                Library:AttemptSave()
            end
        end)

        HueSelectorInner.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local MinY = HueSelectorInner.AbsolutePosition.Y
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RunCallback()

                    RunService.RenderStepped:Wait()
                end

                Library:AttemptSave()
            end
        end)

        local contextOpenClick = nil

        local function pointerOver(gui)
            if typeof(gui) ~= "Instance" or not gui.Parent or gui.Visible == false then
                return false
            end
            local inset = game:GetService("GuiService"):GetGuiInset()
            local loc = InputService:GetMouseLocation()
            local spots = {
                loc,
                Vector2.new(loc.X - inset.X, loc.Y - inset.Y),
                Vector2.new(Mouse.X, Mouse.Y),
                Vector2.new(Mouse.X + inset.X, Mouse.Y + inset.Y),
            }
            local absPos, absSize = gui.AbsolutePosition, gui.AbsoluteSize
            for _, pos in ipairs(spots) do
                if pos.X >= absPos.X and pos.X <= absPos.X + absSize.X
                    and pos.Y >= absPos.Y and pos.Y <= absPos.Y + absSize.Y then
                    return true
                end
            end
            return false
        end

        DisplayFrame.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton2 then
                contextOpenClick = Input
                ContextMenu:Show()
                ColorPicker:Hide()
                return
            end

            if Library:MouseIsOverOpenedFrame(Input) then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end
            end
        end)

        local holdingTransparency = false
        local function dragTransparency(Input)
            if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            holdingTransparency = true
            while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                local MinX = TransparencyBoxInner.AbsolutePosition.X
                local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X
                local inset = game:GetService("GuiService"):GetGuiInset().X
                local locX = InputService:GetMouseLocation().X
                local MouseX = Mouse.X
                if locX < MinX or locX > MaxX then
                    if MouseX >= MinX and MouseX <= MaxX then
                        locX = MouseX
                    else
                        locX = locX - inset
                    end
                end
                MouseX = math.clamp(locX, MinX, MaxX)

                ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX))
                ColorPicker:Display()

                RunCallback()

                RunService.RenderStepped:Wait()
            end
            holdingTransparency = false
            Library:AttemptSave()
        end

        if TransparencyBoxInner then
            TransparencyBoxOuter.InputBegan:Connect(dragTransparency)
            TransparencyBoxInner.InputBegan:Connect(dragTransparency)
            if TransparencyChecker then
                TransparencyChecker.InputBegan:Connect(dragTransparency)
            end
            if TransparencyCursor then
                TransparencyCursor.InputBegan:Connect(dragTransparency)
            end
        end

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                if not PickerFrameOuter.Visible then
                    if not pointerOver(ContextMenu.Container) then
                        ContextMenu:Hide()
                    end
                    return
                end

                task.defer(function()
                    if holdingTransparency or not PickerFrameOuter.Visible then
                        return
                    end
                    if Library._SuppressPickerOutsideCloseUntil and tick() < Library._SuppressPickerOutsideCloseUntil then
                        return
                    end
                    if colorPickerFieldFocused() or clickOnPickerValueField(Input) then
                        return
                    end
                    if not clickInsidePickerBounds() then
                        ColorPicker:Hide()
                    end
                end)

                if not pointerOver(ContextMenu.Container) then
                    ContextMenu:Hide()
                end
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton2 and ContextMenu.Container.Visible then
                if Input == contextOpenClick then
                    return
                end
                if not pointerOver(ContextMenu.Container) and not pointerOver(DisplayFrame) then
                    ContextMenu:Hide()
                end
            end
        end))

        ColorPicker:Display()
        ColorPicker.DisplayFrame = DisplayFrame

        ColorPicker.Default = ColorPicker.Value

        local Previous = Options[Idx]
        Options[Idx] = ColorPicker
        if Previous and Previous ~= ColorPicker and type(Library.BindElements) == "function" then
            pcall(function() Library:BindElements(Previous, ColorPicker) end)
        end

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(ParentObj.Groupbox)
            Library:AddSearchEntry({
                Text = Info.Title or "Color Picker";
                Type = "Colorpicker";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = DisplayFrame;
                Element = ColorPicker;
            })
        end

        return self
    end

    function BaseAddonsFuncs:AddDropdown(Idx, Info)
        Info.ReturnInstanceInstead = if typeof(Info.ReturnInstanceInstead) == "boolean" then Info.ReturnInstanceInstead else false

        if Info.SpecialType == "Player" then
            Info.ExcludeLocalPlayer = if typeof(Info.ExcludeLocalPlayer) == "boolean" then Info.ExcludeLocalPlayer else false

            Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams(Info.ReturnInstanceInstead)
            Info.AllowNull = true
        end

        assert(Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))
        if not (Info.AllowNull or Info.Default) then
            Info.Default = 1
            warn(string.format("AddDropdown (IDX: %s): Missing default value, selected the first index instead. Pass `AllowNull` as true if this was intentional.", tostring(Idx)))
        end

        Info.Searchable = if typeof(Info.Searchable) == "boolean" then Info.Searchable else false
        Info.FormatDisplayValue = if typeof(Info.FormatDisplayValue) == "function" then Info.FormatDisplayValue else nil
        Info.FormatListValue = if typeof(Info.FormatListValue) == "function" then Info.FormatListValue else nil

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            DisabledValues = Info.DisabledValues or {};

            Multi = Info.Multi;
            Type = "Dropdown";
            SpecialType = Info.SpecialType; -- can be either "Player" or "Team"
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Callback = Info.Callback or function(Value) end;
            Changed = Info.Changed or function(Value) end;

            OriginalText = Info.Text; Text = Info.Text;
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer;
            ReturnInstanceInstead = Info.ReturnInstanceInstead;
        }

        local Tooltip

        local ParentObj = self
        local ToggleLabel = self.TextLabel
        local Container = self.Container

        local RelativeOffset = 0

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA("UIListLayout") then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 60, 0, 18);
            Visible = Dropdown.Visible;
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = "Black";
        })

        local DropdownInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        })

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        })

        local DropdownInnerSearch
        if Info.Searchable then
            DropdownInnerSearch = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                Visible = false;

                Position = UDim2.new(0, 5, 0, 0);
                Size = UDim2.new(0.9, -5, 1, 0);

                Font = Library.Font;
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
                PlaceholderText = "Search...";

                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                TextXAlignment = Enum.TextXAlignment.Left;

                ClearTextOnFocus = false;

                ZIndex = 7;
                Parent = DropdownOuter;
            })

            Library:ApplyTextStroke(DropdownInnerSearch)

            Library:AddToRegistry(DropdownInnerSearch, {
                TextColor3 = "FontColor";
            })
        end

        local DropdownArrow = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = CustomImageManager.GetAsset("DropdownArrow");
            ImageColor3 = Library.IconColor;
            ZIndex = 8;
            Parent = DropdownInner;
        })

        Library:AddToRegistry(DropdownArrow, { ImageColor3 = "IconColor" })

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = 14;
            Text = "--";
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = false;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = DropdownInner;
        })

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Dropdown.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, DropdownOuter)
            Tooltip.Disabled = Dropdown.Disabled
        end

        local MAX_DROPDOWN_ITEMS = if typeof(Info.MaxVisibleDropdownItems) == "number" then math.clamp(Info.MaxVisibleDropdownItems, 4, 16) else 8

        local ListOuter = Library:Create("Frame", {
            Active = true;
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        })

        local OpenedXSizeForList = 0

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1)
        end

        local function RecalculateListSize(YSize)
            local Y = YSize or math.clamp(GetTableSize(Dropdown.Values) * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            ListOuter.Size = UDim2.fromOffset(ListOuter.Visible and OpenedXSizeForList or DropdownOuter.AbsoluteSize.X + 0.5, Y)
        end

        RecalculateListPosition()
        RecalculateListSize()

        DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)
        DropdownOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(RecalculateListSize)

        local ListInner = Library:Create("Frame", {
            Active = true;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        })

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local Scrolling = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = "AccentColor"
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        })

        function Dropdown:UpdateColors()
            ItemList.TextColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            DropdownArrow.ImageColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Library.IconColor
        end

        function Dropdown:GenerateDisplayText(SelectedValue)
            local Str = ""

            if Info.Multi and typeof(SelectedValue) == "table" then
                for Idx, Value in next, Dropdown.Values do
                    if SelectedValue[Value] then
                        Str = Str .. tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Value) or Value) .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
                Str = (Str == "" and "--" or Str)
            else
                if not SelectedValue then
                    return "--"
                end

                Str = tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(SelectedValue) or SelectedValue)
            end

            return Str
        end

        function Dropdown:Display()
            local Str = Dropdown:GenerateDisplayText(Dropdown.Value)
            ItemList.Text = Str

            local X = ListOuter.Visible and OpenedXSizeForList or Library:GetTextBounds(ItemList.Text, Library.Font, ItemList.TextSize, Vector2.new(ToggleLabel.AbsoluteSize.X, math.huge)) + 26
            DropdownOuter.Size = UDim2.new(0, X, 0, 18)
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues
            local Buttons = {}

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA("UIListLayout") then
                    Element:Destroy()
                end
            end

            local Count = 0
            OpenedXSizeForList = DropdownOuter.AbsoluteSize.X + 0.5

            for Idx, Value in next, Values do
                local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)
                if Info.Searchable and not string.lower(StringValue):match(string.lower(DropdownInnerSearch.Text)) then
                    continue
                end

                local IsDisabled = table.find(DisabledValues, StringValue)
                local Table = {}

                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    Text = "";
                    ZIndex = 23;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                    BorderColor3 = "OutlineColor";
                })

                local ButtonLabel = Library:CreateLabel({
                    Active = true;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(StringValue)) or StringValue;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    RichText = true;
                    ZIndex = 25;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = IsDisabled and "DisabledAccentColor" or "AccentColor", ZIndex = 24 },
                    { BorderColor3 = "OutlineColor", ZIndex = 23 }
                )

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or (IsDisabled and Library.DisabledAccentColor or Library.FontColor)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and "AccentColor" or (IsDisabled and "DisabledAccentColor" or "FontColor")
                end

                if not IsDisabled then
                    local lastPick = 0
                    local function Pick()
                        local now = os.clock()
                        if now - lastPick < 0.05 then
                            return
                        end
                        lastPick = now
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try

                                if Selected then
                                    Dropdown.Value[Value] = true
                                else
                                    Dropdown.Value[Value] = nil
                                end
                            else
                                Selected = Try

                                if Selected then
                                    Dropdown.Value = Value
                                else
                                    Dropdown.Value = nil
                                end

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton()
                                end
                            end

                            Table:UpdateButton()
                            Dropdown:Display()
                            
                            Library:UpdateDependencyBoxes()
                            Library:UpdateDependencyGroupboxes()
                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                            Library:AttemptSave()
                        end
                    end
                    Button.MouseButton1Click:Connect(Pick)
                    ButtonLabel.InputBegan:Connect(function(Input)
                        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                            Pick()
                        end
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                local Str = Dropdown:GenerateDisplayText(Value)
                local X = Library:GetTextBounds(Str, Library.Font, ItemList.TextSize, Vector2.new(ToggleLabel.AbsoluteSize.X, math.huge)) + 26
                if X > OpenedXSizeForList then
                    OpenedXSizeForList = X
                end

                Buttons[Button] = Table
            end
            
            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * (20 * DPIScale)) + 1)

            -- Workaround for silly roblox bug - not sure why it happens but sometimes the dropdown list will be empty
            -- ... and for some reason refreshing the Visible property fixes the issue??????? thanks roblox!
            Scrolling.Visible = false
            Scrolling.Visible = true

            local Y = math.clamp(Count * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            RecalculateListSize(Y)

            if ListOuter.Visible then
                Library:BringToFront(ListOuter, 1000)
            end

            if ListOuter.Visible then
                Library:BringToFront(ListOuter, 1000)
            end
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(NewValues)
            if typeof(NewValues) == "table" then
                for _, val in pairs(NewValues) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(NewValues) == "string" then
                table.insert(Dropdown.Values, NewValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(NewValues)
            if NewValues then
                Dropdown.DisabledValues = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetVisible(Visibility)
            Dropdown.Visible = Visibility

            DropdownOuter.Visible = Dropdown.Visible
            if not Dropdown.Visible then 
                Dropdown:CloseDropdown()
            end
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            if Disabled then
                Dropdown:CloseDropdown()
            end

            Dropdown:Display()
            Dropdown:UpdateColors()
        end

        function Dropdown:OpenDropdown()
            if Dropdown.Disabled then
                return
            end

            if Library.IsMobile then
                Library.CanDrag = false
            end

            if Info.Searchable then
                ItemList.Visible = false
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = true
            end
            
            ListOuter.Visible = true
            Library:BringToFront(ListOuter, 1000)
            Library.OpenedFrames[ListOuter] = true
            DropdownArrow.Rotation = 180

            Dropdown:Display()
            RecalculateListSize()
        end

        function Dropdown:CloseDropdown()
            if Library.IsMobile then         
                Library.CanDrag = true
            end

            if Info.Searchable then
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = false
                ItemList.Visible = true
            end
        
            ListOuter.Visible = false
            Library.OpenedFrames[ListOuter] = nil
            DropdownArrow.Rotation = 0

            Dropdown:Display()
            RecalculateListSize()
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func

            -- if Dropdown.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Dropdown.Value);
        end

        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:BuildDropdownList()

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetText(...)
            -- This is an Compat dropdown for Toggles, it doesn't have an TextLabel --
            return
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                if ListOuter.Visible then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)

        if Info.Searchable then
            DropdownInnerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                Dropdown:BuildDropdownList()
            end)
        end

        InputService.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - (20 * DPIScale) - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown()
                end
            end
        end)

        Dropdown:BuildDropdownList()
        Dropdown:Display()

        local Defaults = {}

        if typeof(Info.Default) == "string" then
            local DefaultIdx = table.find(Dropdown.Values, Info.Default)
            if DefaultIdx then
                table.insert(Defaults, DefaultIdx)
            end

        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local DefaultIdx = table.find(Dropdown.Values, Value)
                if DefaultIdx then
                    table.insert(Defaults, DefaultIdx)
                end
            end

        elseif typeof(Info.Default) == "number" and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList()
            Dropdown:Display()
        end

        task.delay(0.1, Dropdown.UpdateColors, Dropdown)

        Dropdown.DisplayFrame = DropdownOuter
        if ParentObj.Addons then
            table.insert(ParentObj.Addons, Dropdown)
        end

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        Options[Idx] = Dropdown
        local Previous = Options[Idx]
        if Previous and Previous ~= Dropdown and type(Library.BindElements) == "function" then
            pcall(function() Library:BindElements(Previous, Dropdown) end)
        end
        Options[Idx] = Dropdown

        return self
    end

    BaseAddons.__index = BaseAddonsFuncs
    BaseAddons.__namecall = function(Table, Key, ...)
        return BaseAddonsFuncs[Key](...)
    end
end

--// Groupbox Addons \\--
local BaseGroupbox = {}
do
    local BaseGroupboxFuncs = {}

    -- Hoisted so file-tail code (the pop-out mirror recorder) can wrap these
    -- methods after this do-block has closed.
    Library.__BaseGroupboxFuncs = BaseGroupboxFuncs

    function BaseGroupboxFuncs:AddBlank(Size, Visible)
        local Groupbox = self
        local Container = Groupbox.Container

        return Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, Size);
            Visible = if typeof(Visible) == "boolean" then Visible else true;
            ZIndex = 1;
            Parent = Container;
        })
    end

    function BaseGroupboxFuncs:AddDivider(...)
        local Params = select(1, ...)
        local Text
        local MarginTop = 2
        local MarginBottom = 9

        if typeof(Params) == "table" then
            Text = Params.Text
            MarginTop = Params.MarginTop or Params.Margin or 2
            MarginBottom = Params.MarginBottom or Params.Margin or 9
        elseif typeof(Params) == "string" then
            Text = Params
        end

        local Groupbox = self
        local Container = self.Container

        Groupbox:AddBlank(MarginTop)

        local DividerOuter
        if Text then
            DividerOuter = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, -4, 0, 14);
                ZIndex = 5;
                Parent = Container;
            })

            Library:CreateLabel({
                AutomaticSize = Enum.AutomaticSize.X;
                BackgroundTransparency = 1;
                Position = UDim2.fromScale(0.5, 0.5);
                AnchorPoint = Vector2.new(0.5, 0.5);
                Size = UDim2.fromScale(1, 0);
                Text = Text;
                TextSize = 14;
                TextTransparency = 0.5;
                TextXAlignment = Enum.TextXAlignment.Center;
                ZIndex = 6;
                Parent = DividerOuter;
                RichText = true;
            })

            local X = select(1, Library:GetTextBounds(Text, Library.Font, 14 * DPIScale))
            local SizeX = math.floor(X / 2) + (10 * DPIScale)

            local LeftOuter = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5);
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromScale(0, 0.5);
                Size = UDim2.new(0.5, -SizeX, 0, 5);
                ZIndex = 5;
                Parent = DividerOuter;
            })
            local LeftInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = LeftOuter;
            })

            local RightOuter = Library:Create("Frame", {
                AnchorPoint = Vector2.new(1, 0.5);
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromScale(1, 0.5);
                Size = UDim2.new(0.5, -SizeX, 0, 5);
                ZIndex = 5;
                Parent = DividerOuter;
            })
            local RightInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = RightOuter;
            })

            Library:AddToRegistry(LeftOuter, { BorderColor3 = "Black"; })
            Library:AddToRegistry(LeftInner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
            Library:AddToRegistry(RightOuter, { BorderColor3 = "Black"; })
            Library:AddToRegistry(RightInner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        else
            DividerOuter = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, 5);
                ZIndex = 5;
                Parent = Container;
            })

            local DividerInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = DividerOuter;
            })

            Library:AddToRegistry(DividerOuter, {
                BorderColor3 = "Black";
            })

            Library:AddToRegistry(DividerInner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })
        end

        Groupbox:AddBlank(MarginBottom)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, {
            Holder = DividerOuter,
            Type = "Divider",
        })
    end

    function BaseGroupboxFuncs:AddLabel(...)
        local Data = {}

        if select(2, ...) ~= nil and typeof(select(2, ...)) == "table" then
            if select(1, ...) ~= nil then
                assert(typeof(select(1, ...)) == "string", "Expected string for Idx, got " .. typeof(select(1, ...)))
            end
            
            local Params = select(2, ...)

            Data.Text = Params.Text or ""
            Data.DoesWrap = Params.DoesWrap or false
            Data.Idx = select(1, ...)
        else
            Data.Text = select(1, ...) or ""
            Data.DoesWrap = select(2, ...) or false
            Data.Idx = select(3, ...) or nil
        end

        Data.OriginalText = Data.Text
        
        local Label = {
            Type = "Label"
        }

        -- local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -4, 0, 15);
            TextSize = 14;
            Text = Data.Text;
            TextWrapped = Data.DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
            RichText = true;
        })

        if Data.DoesWrap then
            local Y = select(2, Library:GetTextBounds(Data.Text, Library.Font, 14 * DPIScale, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
            TextLabel.Size = UDim2.new(1, -4, 0, Y)
        else
            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4 * DPIScale);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TextLabel;
            })
        end

        Label.TextLabel = TextLabel
        Label.Container = Container

        function Label:SetText(Text)
            TextLabel.Text = Text

            if Data.DoesWrap then
                local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14 * DPIScale, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
                TextLabel.Size = UDim2.new(1, -4, 0, Y)
            end

            Groupbox:Resize()
        end

        if (not Data.DoesWrap) then
            setmetatable(Label, BaseAddons)
        end

        Label.Groupbox = Groupbox

        -- Blank = 
        Groupbox:AddBlank(5)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Label)
        
        if Data.Idx then
            -- Options[Data.Idx] = Label;
            Labels[Data.Idx] = Label
        else
            table.insert(Labels, Label)
        end

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Data.Idx and tostring(Data.Idx) or Data.Text;
                Type = "Label";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = TextLabel;
                Element = Label;
                Keywords = Data.Text or "";
            })
        end

        return Label
    end
    
    function BaseGroupboxFuncs:AddButton(...)
        local Button = typeof(select(1, ...)) == "table" and select(1, ...) or {
            Text = select(1, ...),
            Func = select(2, ...)
        }
        Button.OriginalText = Button.Text
        Button.Func = Button.Func or Button.Callback
        assert(typeof(Button.Func) == "function", "AddButton: `Func` callback is missing.")

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container
        local IsVisible = if typeof(Button.Visible) == "boolean" then Button.Visible else true

        local function CreateBaseButton(Button)
            local Outer = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, 20);
                Visible = IsVisible;
                ZIndex = 5;
            })

            local Inner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = Outer;
            })

            local Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = 14;
                Text = Button.Text;
                ZIndex = 6;
                Parent = Inner;
                RichText = true;
            })

            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
                });
                Rotation = 90;
                Parent = Inner;
            })

            Library:AddToRegistry(Outer, {
                BorderColor3 = "Black";
            })

            Library:AddToRegistry(Inner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            Library:OnHighlight(Outer, Outer,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" }
            )

            return Outer, Inner, Label
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new("BindableEvent")
                local connection = event:Once(function(...)

                    if typeof(validator) == "function" and validator(...) then
                        bindable:Fire(true)
                    else
                        bindable:Fire(false)
                    end
                end)
                task.delay(timeout, function()
                    connection:disconnect()
                    bindable:Fire(false)
                end)
                return bindable.Event:Wait()
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame(Input) then
                    return false
                end

                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    return true
                elseif Input.UserInputType == Enum.UserInputType.Touch then
                    return true
                else
                    return false
                end
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if Button.Disabled then
                    return
                end

                -- The star sits on the right edge of the button. A click there
                -- only toggles the pin; it must not run Func as well.
                if Button.FavoriteButton then
                    local Pos = Mouse
                    if Library.IsMobile and Input then
                        Pos = Input.Position
                    end

                    local AbsPos, AbsSize = Button.Outer.AbsolutePosition, Button.Outer.AbsoluteSize
                    if Pos and AbsSize.X > 0 and Pos.X >= AbsPos.X + AbsSize.X - 18 and Pos.X <= AbsPos.X + AbsSize.X + 6
                        and Pos.Y >= AbsPos.Y - 4 and Pos.Y <= AbsPos.Y + AbsSize.Y + 4 then
                        return
                    end

                    if Library:MouseIsOverFrame(Button.FavoriteButton, Input) then
                        return
                    end
                end

                if not ValidateClick(Input) then return end
                if Button.Locked then return end

                if Button.DoubleClick then
                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = "AccentColor" })

                    Button.Label.TextColor3 = Library.AccentColor
                    Button.Label.Text = "Are you sure?"
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = "FontColor" })

                    Button.Label.TextColor3 = Library.FontColor
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, "Locked", false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func)
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)

        function Button:AddButton(...)
            local SubButton = typeof(select(1, ...)) == "table" and select(1, ...) or {
                Text = select(1, ...),
                Func = select(2, ...)
            }
            SubButton.OriginalText = SubButton.Text
            SubButton.Func = SubButton.Func or SubButton.Callback
            assert(typeof(SubButton.Func) == "function", "AddButton: `Func` callback is missing.")

            self.Outer.Size = UDim2.new(0.5, -2, 0, 20 * DPIScale)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(1, 3, 0, 0)
            SubButton.Outer.Size = UDim2.new(1, -3, 0, self.Outer.AbsoluteSize.Y)
            SubButton.Outer.Parent = self.Outer

            function SubButton:UpdateColors()
                SubButton.Label.TextColor3 = SubButton.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            end

            function SubButton:AddToolTip(tooltip, disabledTooltip)
                if typeof(tooltip) == "string" or typeof(disabledTooltip) == "string" then
                    if SubButton.TooltipTable then
                        SubButton.TooltipTable:Destroy()
                    end
                
                    SubButton.TooltipTable = Library:AddToolTip(tooltip, disabledTooltip, self.Outer)
                    SubButton.TooltipTable.Disabled = SubButton.Disabled
                end

                return SubButton
            end

            function SubButton:SetDisabled(Disabled)
                SubButton.Disabled = Disabled

                if SubButton.TooltipTable then
                    SubButton.TooltipTable.Disabled = Disabled
                end

                SubButton:UpdateColors()
            end

            function SubButton:SetText(Text)
                if typeof(Text) == "string" then
                    SubButton.Text = Text
                    SubButton.Label.Text = SubButton.Text
                end
            end

            if typeof(SubButton.Tooltip) == "string" or typeof(SubButton.DisabledTooltip) == "string" then
                SubButton.TooltipTable = SubButton:AddToolTip(SubButton.Tooltip, SubButton.DisabledTooltip, SubButton.Outer)
                SubButton.TooltipTable.Disabled = SubButton.Disabled
            end

            task.delay(0.1, SubButton.UpdateColors, SubButton)
            InitEvents(SubButton)

            table.insert(Buttons, SubButton)
            return SubButton
        end

        function Button:UpdateColors()
            Button.Label.TextColor3 = Button.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
        end

        function Button:AddToolTip(tooltip, disabledTooltip)
            if typeof(tooltip) == "string" or typeof(disabledTooltip) == "string" then
                if Button.TooltipTable then
                    Button.TooltipTable:Destroy()
                end

                Button.TooltipTable = Library:AddToolTip(tooltip, disabledTooltip, self.Outer)
                Button.TooltipTable.Disabled = Button.Disabled
            end

            return Button
        end

        if typeof(Button.Tooltip) == "string" or typeof(Button.DisabledTooltip) == "string" then
            Button.TooltipTable = Button:AddToolTip(Button.Tooltip, Button.DisabledTooltip, Button.Outer)
            Button.TooltipTable.Disabled = Button.Disabled
        end

        function Button:SetVisible(Visibility)
            IsVisible = Visibility

            Button.Outer.Visible = IsVisible
            if Blank then Blank.Visible = IsVisible end

            Groupbox:Resize()
        end

        function Button:SetText(Text)
            if typeof(Text) == "string" then
                Button.Text = Text
                Button.Label.Text = Button.Text
            end
        end

        function Button:SetDisabled(Disabled)
            Button.Disabled = Disabled

            if Button.TooltipTable then
                Button.TooltipTable.Disabled = Disabled
            end

            Button:UpdateColors()
        end

        task.delay(0.1, Button.UpdateColors, Button)
        Blank = Groupbox:AddBlank(5, IsVisible)
        Groupbox:Resize()

        -- Favorite copies must stay visible above the pop-out (global ZIndex)
        -- and both the button and its spacer have to be removable later.
        if Library._CollectMirrorFrames then
            Button.Visible = true
            Button.Outer.Visible = true
            Button.Outer.ZIndex = 520
            if Blank then
                Blank.Visible = true
            end

            for _, Desc in next, Button.Outer:GetDescendants() do
                if Desc:IsA("GuiObject") and Desc.ZIndex < 520 then
                    Desc.ZIndex = 520 + Desc.ZIndex
                end
            end

            Button._FavParts = { Button.Outer, Blank }
            Library._MirrorFrames = Library._MirrorFrames or {}
            table.insert(Library._MirrorFrames, Button.Outer)
            if Blank then
                table.insert(Library._MirrorFrames, Blank)
            end
        end

        table.insert(Groupbox.Elements, Button)
        table.insert(Buttons, Button)

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Button.Text;
                Type = "Button";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = Button.Outer;
                Element = Button;
            })
        end

        return Button
    end

    function BaseGroupboxFuncs:AddInput(Idx, Info)
        assert(Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

        Info.ClearTextOnFocus = if typeof(Info.ClearTextOnFocus) == "boolean" then Info.ClearTextOnFocus else true

        local Textbox = {
            Value = Info.Default or "";
            Numeric = Info.Numeric or false;
            Finished = Info.Finished or false;
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            AllowEmpty = if typeof(Info.AllowEmpty) == "boolean" then Info.AllowEmpty else true;
            EmptyReset = if typeof(Info.EmptyReset) == "string" then Info.EmptyReset else "---";
            Type = "Input";

            Callback = Info.Callback or function(Value) end;
        }

        local Groupbox = self
        local Container = Groupbox.Container
        local Blank

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        })

        Groupbox:AddBlank(1)

        local TextBoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        })

        local TextBoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = TextBoxOuter;
        })

        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:OnHighlight(TextBoxOuter, TextBoxOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" }
        )

        local TooltipTable
        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            TooltipTable = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, TextBoxOuter)
            TooltipTable.Disabled = Textbox.Disabled
        end

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = TextBoxInner;
        })

        local TextBoxContainer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            ClipsDescendants = true;

            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);

            ZIndex = 7;
            Parent = TextBoxInner;
        })

        local Box = Library:Create("TextBox", {
            BackgroundTransparency = 1;

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = Info.Placeholder or "";

            Text = Info.Default or (if Textbox.AllowEmpty == false then Textbox.EmptyReset else "---");
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;

            TextEditable = not Textbox.Disabled;
            ClearTextOnFocus = not Textbox.Disabled and Info.ClearTextOnFocus;

            ZIndex = 7;
            Parent = TextBoxContainer;
        })

        Library:ApplyTextStroke(Box)

        Library:AddToRegistry(Box, {
            TextColor3 = "FontColor";
        })

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func

            -- if Textbox.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Textbox.Value);
        end

        function Textbox:UpdateColors()
            Box.TextColor3 = Textbox.Disabled and Library.DisabledAccentColor or Library.FontColor

            Library.RegistryMap[Box].Properties.TextColor3 = Textbox.Disabled and "DisabledAccentColor" or "FontColor"
        end

        function Textbox:Display()
            TextBoxOuter.Visible = Textbox.Visible
            InputLabel.Visible = Textbox.Visible
            if Blank then Blank.Visible = Textbox.Visible end

            Groupbox:Resize()
        end

        function Textbox:SetValue(Text)
            if not Textbox.AllowEmpty and Trim(Text) == "" then
                Text = Textbox.EmptyReset
            end

            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength)
            end

            if Textbox.Numeric then
                if #tostring(Text) > 0 and not tonumber(Text) then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text
            Box.Text = Text

            if not Textbox.Disabled then
                Library:SafeCallback(Textbox.Callback, Textbox.Value)
                Library:SafeCallback(Textbox.Changed, Textbox.Value)
            end
        end

        function Textbox:SetVisible(Visibility)
            Textbox.Visible = Visibility

            Textbox:Display()
        end

        function Textbox:SetDisabled(Disabled)
            Textbox.Disabled = Disabled

            Box.TextEditable = not Disabled
            Box.ClearTextOnFocus = not Disabled and Info.ClearTextOnFocus

            if TooltipTable then
                TooltipTable.Disabled = Disabled
            end

            Textbox:UpdateColors()
        end

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter then return end

                Textbox:SetValue(Box.Text)
                Library:AttemptSave()
            end)
        else
            Box:GetPropertyChangedSignal("Text"):Connect(function()
                Textbox:SetValue(Box.Text)
                Library:AttemptSave()
            end)
        end

        -- https://devforum.roblox.com/t/how-to-make-textboxes-follow-current-cursor-position/1368429/6
        -- thank you nicemike40 :)

        local function Update()
            local PADDING = 2
            local reveal = TextBoxContainer.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                -- we aren't focused, or we fit so be normal
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                -- we are focused and don't fit, so adjust position
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    -- calculate pixel width of text from start to cursor
                    local subtext = string.sub(Box.Text, 1, cursor-1)
                    local width = TextService:GetTextSize(subtext, Box.TextSize, Box.Font, Vector2.new(math.huge, math.huge)).X

                    -- check if we're inside the box with the cursor
                    local currentCursorPos = Box.Position.X.Offset + width

                    -- adjust if necessary
                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING-width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal-width-PADDING-1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal("Text"):Connect(Update)
        Box:GetPropertyChangedSignal("CursorPosition"):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Blank = Groupbox:AddBlank(5, Textbox.Visible)
        task.delay(0.1, Textbox.UpdateColors, Textbox)
        Textbox:Display()
        Groupbox:Resize()

        Textbox.Default = Textbox.Value

        table.insert(Groupbox.Elements, Textbox)
        Options[Idx] = Textbox
        local Previous = Options[Idx]
        if Previous and Previous ~= Textbox and type(Library.BindElements) == "function" then
            pcall(function() Library:BindElements(Previous, Textbox) end)
        end
        Options[Idx] = Textbox

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Info.Text;
                Type = "Input";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = TextBoxOuter;
                Element = Textbox;
            })
        end

        Textbox.TextLabel = InputLabel

        return Textbox
    end

    function BaseGroupboxFuncs:AddToggle(Idx, Info)
        assert(Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

        local Toggle = {
            Value = Info.Default or false;
            Type = "Toggle";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Risky = if typeof(Info.Risky) == "boolean" then Info.Risky else false;
            OriginalText = Info.Text; Text = Info.Text;

            Callback = Info.Callback or function(Value) end;
            Addons = {};
        }

        local Blank
        local Tooltip
        local Groupbox = self
        local Container = Groupbox.Container

        local ToggleContainer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, -4, 0, 13);
            Visible = Toggle.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        local ToggleOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 13, 0, 13);
            Visible = Toggle.Visible;
            ZIndex = 5;
            Parent = ToggleContainer;
        })

        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = "Black";
        })

        local ToggleInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = ToggleOuter;
        })

        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(1, -19, 0, 11); -- size of toggle box (13) + size offset of previous layout (6)
            Position = UDim2.new(0, 19, 0, 0);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 6;
            Parent = ToggleContainer;
            RichText = true;
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 4);
            FillDirection = Enum.FillDirection.Horizontal;
            HorizontalAlignment = Enum.HorizontalAlignment.Right;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ToggleLabel;
        })

        local ToggleRegion = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 170, 1, 0);
            ZIndex = 8;
            Parent = ToggleOuter;
        })

        Library:OnHighlight(ToggleRegion, ToggleOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                if Toggle.Disabled then
                    return false
                end

                for _, Addon in next, Toggle.Addons do
                    if type(Addon) == "table" and Addon.DisplayFrame and Library:MouseIsOverFrame(Addon.DisplayFrame) then return false end
                end
                return true
            end
        )

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, ToggleRegion)
            Tooltip.Disabled = Toggle.Disabled
        end

        function Toggle:Display()
            if Toggle.Disabled then
                ToggleLabel.TextColor3 = Library.DisabledTextColor

                ToggleInner.BackgroundColor3 = Toggle.Value and Library.DisabledAccentColor or Library.MainColor
                ToggleInner.BorderColor3 = Library.DisabledOutlineColor

                Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and "DisabledAccentColor" or "MainColor"
                Library.RegistryMap[ToggleInner].Properties.BorderColor3 = "DisabledOutlineColor"
                Library.RegistryMap[ToggleLabel].Properties.TextColor3 = "DisabledTextColor"

                return
            end

            ToggleLabel.TextColor3 = Toggle.Risky and Library.RiskColor or Color3.new(1, 1, 1)

            ToggleInner.BackgroundColor3 = Toggle.Value and Library.AccentColor or Library.MainColor
            ToggleInner.BorderColor3 = Toggle.Value and Library.AccentColorDark or Library.OutlineColor

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and "AccentColor" or "MainColor"
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Toggle.Value and "AccentColorDark" or "OutlineColor"

            Library.RegistryMap[ToggleLabel].Properties.TextColor3 = Toggle.Risky and "RiskColor" or nil
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func

            -- if Toggle.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Toggle.Value);
        end

        function Toggle:SetValue(Bool)
            if Toggle.Disabled then
                return
            end

            Bool = (not not Bool)

            Toggle.Value = Bool
            Toggle:Display()

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Bool
                    Addon:Update()
                end
            end

            if not Toggle.Disabled then
                Library:SafeCallback(Toggle.Callback, Toggle.Value)
                Library:SafeCallback(Toggle.Changed, Toggle.Value)
            end

            Library:UpdateDependencyBoxes()
            Library:UpdateDependencyGroupboxes()
        end

        function Toggle:SetVisible(Visibility)
            Toggle.Visible = Visibility

            ToggleOuter.Visible = Toggle.Visible
            if Blank then Blank.Visible = Toggle.Visible end

            Groupbox:Resize()
        end

        function Toggle:SetDisabled(Disabled)
            Toggle.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            Toggle:Display()
        end

        function Toggle:SetText(Text)
            if typeof(Text) == "string" then
                Toggle.Text = Text
                ToggleLabel.Text = Toggle.Text
            end
        end

        ToggleRegion.InputBegan:Connect(function(Input)
            if Toggle.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                for _, Addon in next, Toggle.Addons do
                    if Library:MouseIsOverFrame(Addon.DisplayFrame) then return end
                end

                Toggle:SetValue(not Toggle.Value) -- Why was it not like this from the start?
                Library:AttemptSave()
            end
        end)

        if Toggle.Risky == true then
            Library:RemoveFromRegistry(ToggleLabel)

            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = "RiskColor" })
        end

        Toggle:Display()
        Blank = Groupbox:AddBlank(Info.BlankSize or 5 + 2, Toggle.Visible)
        Groupbox:Resize()

        Toggle.TextLabel = ToggleLabel
        Toggle.Container = Container
        Toggle.Groupbox = Groupbox
        setmetatable(Toggle, BaseAddons)

        Toggle.Default = Toggle.Value

        table.insert(Groupbox.Elements, Toggle)
        Toggles[Idx] = Toggle

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Info.Text;
                Type = "Toggle";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = ToggleContainer;
                Element = Toggle;
            })
        end

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Toggle
    end

    function BaseGroupboxFuncs:AddSlider(Idx, Info)
        assert(Info.Default ~= nil, string.format("AddSlider (IDX: %s): Missing default value.", tostring(Idx)))
        assert(Info.Text,       string.format("AddSlider (IDX: %s): Missing slider text.", tostring(Idx)))
        assert(Info.Min ~= nil, string.format("AddSlider (IDX: %s): Missing minimum value.", tostring(Idx)))
        assert(Info.Max ~= nil, string.format("AddSlider (IDX: %s): Missing maximum value.", tostring(Idx)))
        assert(Info.Rounding ~= nil, string.format("AddSlider (IDX: %s): Missing rounding value.", tostring(Idx)))

        local Slider = {
            Value = Info.Default;

            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding;
            MaxSize = 232;
            Type = "Slider";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            OriginalText = Info.Text; Text = Info.Text;

            Prefix = typeof(Info.Prefix) == "string" and Info.Prefix or "";
            Suffix = typeof(Info.Suffix) == "string" and Info.Suffix or "";

            Callback = Info.Callback or function(Value) end;
        }

        local Blanks = {}
        local SliderText = nil
        local Groupbox = self
        local Container = Groupbox.Container
        local Tooltip

        if not Info.Compact then
            SliderText = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                Visible = Slider.Visible;
                ZIndex = 5;
                Parent = Container;
                RichText = true;
            })

            table.insert(Blanks, Groupbox:AddBlank(3, Slider.Visible))
        end

        local SliderOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 13);
            Visible = Slider.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        SliderOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            local Width = SliderOuter.AbsoluteSize.X - 2
            if Width > 1 then
                Slider.MaxSize = Width
            end
        end)

        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = "Black";
        })

        local SliderInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SliderOuter;
        })

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local Fill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderColor3 = Library.AccentColorDark;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        })

        Library:AddToRegistry(Fill, {
            BackgroundColor3 = "AccentColor";
            BorderColor3 = "AccentColorDark";
        })

        local HideBorderRight = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.new(1, 0, 0, 0);
            Size = UDim2.new(0, 1, 1, 0);
            ZIndex = 8;
            Parent = Fill;
        })

        Library:AddToRegistry(HideBorderRight, {
            BackgroundColor3 = "AccentColor";
        })

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 14;
            Text = "Infinite";
            ZIndex = 9;
            Parent = SliderInner;
            RichText = true;
        })

        Library:OnHighlight(SliderOuter, SliderOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Slider.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, SliderOuter)
            Tooltip.Disabled = Slider.Disabled
        end

        function Slider:UpdateColors()
            if SliderText then
                SliderText.TextColor3 = Slider.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            end
            DisplayLabel.TextColor3 = Slider.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)

            HideBorderRight.BackgroundColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.AccentColor

            Fill.BackgroundColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.AccentColor
            Fill.BorderColor3 = Slider.Disabled and Library.DisabledOutlineColor or Library.AccentColorDark

            Library.RegistryMap[HideBorderRight].Properties.BackgroundColor3 = Slider.Disabled and "DisabledAccentColor" or "AccentColor"

            Library.RegistryMap[Fill].Properties.BackgroundColor3 = Slider.Disabled and "DisabledAccentColor" or "AccentColor"
            Library.RegistryMap[Fill].Properties.BorderColor3 = Slider.Disabled and "DisabledOutlineColor" or "AccentColorDark"
        end
        
        function Slider:Display()
            local CustomDisplayText = nil
            if Info.FormatDisplayValue then
                CustomDisplayText = Info.FormatDisplayValue(Slider, Slider.Value)
            end

            if CustomDisplayText then
                DisplayLabel.Text = tostring(CustomDisplayText)
            else
                local FormattedValue = (Slider.Value == 0 or Slider.Value == -0) and "0" or tostring(Slider.Value)
                if Info.Compact then
                    DisplayLabel.Text = string.format("%s: %s%s%s", Slider.Text, Slider.Prefix, FormattedValue, Slider.Suffix)

                elseif Info.HideMax then
                    DisplayLabel.Text = string.format("%s%s%s", Slider.Prefix, FormattedValue, Slider.Suffix)

                else
                    DisplayLabel.Text = string.format("%s%s%s/%s%s%s", 
                        Slider.Prefix, FormattedValue, Slider.Suffix,
                        Slider.Prefix, tostring(Slider.Max), Slider.Suffix)
                end
            end

            local X = Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, 1)
            Fill.Size = UDim2.new(X, 0, 1, 0)

            -- I have no idea what this is
            HideBorderRight.Visible = not (X == 1 or X == 0)
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func

            -- if Slider.Disabled then
            --     return;
            -- end;
            
            -- Library:SafeCallback(Func, Slider.Value);
        end

        local function Round(Value)
            if Slider.Rounding == 0 then
                return math.floor(Value)
            end

            return tonumber(string.format("%." .. Slider.Rounding .. "f", Value))
        end

        function Slider:GetValueFromXScale(X)
            return Round(Library:MapValue(X, 0, 1, Slider.Min, Slider.Max))
        end
        
        function Slider:SetMax(Value)
            assert(Value > Slider.Min, "Max value cannot be less than the current min value.")
            
            Slider.Value = math.clamp(Slider.Value, Slider.Min, Value)
            Slider.Max = Value
            Slider:Display()
        end
        
        function Slider:SetMin(Value)
            assert(Value < Slider.Max, "Min value cannot be greater than the current max value.")

            Slider.Value = math.clamp(Slider.Value, Value, Slider.Max)
            Slider.Min = Value
            Slider:Display()
        end

        function Slider:SetValue(Str)
            if Slider.Disabled then
                return
            end

            local Num = tonumber(Str)

            if (not Num) then
                return
            end

            Num = math.clamp(Num, Slider.Min, Slider.Max)

            Slider.Value = Num
            Slider:Display()

            if not Slider.Disabled then
                Library:SafeCallback(Slider.Callback, Slider.Value)
                Library:SafeCallback(Slider.Changed, Slider.Value)
            end
        end

        function Slider:SetVisible(Visibility)
            Slider.Visible = Visibility

            if SliderText then SliderText.Visible = Slider.Visible end
            SliderOuter.Visible = Slider.Visible

            for _, Blank in pairs(Blanks) do
                Blank.Visible = Slider.Visible
            end

            Groupbox:Resize()
        end

        function Slider:SetDisabled(Disabled)
            Slider.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            Slider:UpdateColors()
        end

        function Slider:SetText(Text)
            if typeof(Text) == "string" then
                Slider.Text = Text

                if SliderText then SliderText.Text = Slider.Text end
                Slider:Display()
            end
        end

        function Slider:SetPrefix(Prefix)
            if typeof(Prefix) == "string" then
                Slider.Prefix = Prefix
                Slider:Display()
            end
        end

        function Slider:SetSuffix(Suffix)
            if typeof(Suffix) == "string" then
                Slider.Suffix = Suffix
                Slider:Display()
            end
        end

        local ValueBox = Library:Create("TextBox", {
            Name = "SliderValueBox";
            BackgroundColor3 = Color3.fromRGB(18, 18, 18);
            BackgroundTransparency = 0;
            BorderSizePixel = 0;
            ClearTextOnFocus = false;
            Font = Library.Font;
            PlaceholderText = "Value";
            Size = UDim2.fromScale(1, 1);
            Text = "";
            TextColor3 = Color3.new(1, 1, 1);
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Center;
            Visible = false;
            ZIndex = 10000;
            Parent = SliderInner;
        })

        local cancelValueEdit = false
        local holdValueFocus = false

        local function closeValueBox(apply)
            local text = ValueBox.Text
            ValueBox.Visible = false
            ValueBox.Parent = SliderInner
            ValueBox.Position = UDim2.fromOffset(0, 0)
            ValueBox.Size = UDim2.fromScale(1, 1)
            DisplayLabel.Visible = true
            if apply then
                local num = tonumber((tostring(text):gsub("[^%d%-%.]", "")))
                if num then
                    Slider:SetValue(Round(num))
                    Library:AttemptSave()
                    return
                end
            end
            Slider:Display()
        end

        local function openValueBox()
            if Slider.Disabled then
                return
            end
            cancelValueEdit = false
            holdValueFocus = true
            ValueBox.Text = tostring(Slider.Value)
            local Gui = SliderOuter:FindFirstAncestorOfClass("ScreenGui")
            if Gui then
                ValueBox.Parent = Gui
                local Pos = SliderOuter.AbsolutePosition
                local Size = SliderOuter.AbsoluteSize
                ValueBox.Position = UDim2.fromOffset(Pos.X, Pos.Y)
                ValueBox.Size = UDim2.fromOffset(math.max(Size.X, 48), math.max(Size.Y, 16))
            end
            ValueBox.Visible = true
            DisplayLabel.Visible = false
            task.defer(function()
                if ValueBox.Visible then
                    ValueBox:CaptureFocus()
                    pcall(function()
                        ValueBox.CursorPosition = #ValueBox.Text + 1
                        ValueBox.SelectionStart = 1
                    end)
                end
                task.delay(0.2, function()
                    holdValueFocus = false
                end)
            end)
        end

        ValueBox.FocusLost:Connect(function()
            if holdValueFocus and ValueBox.Visible then
                task.defer(function()
                    if holdValueFocus and ValueBox.Visible then
                        ValueBox:CaptureFocus()
                    end
                end)
                return
            end
            local cancel = cancelValueEdit
            cancelValueEdit = false
            closeValueBox(not cancel)
        end)

        ValueBox.InputBegan:Connect(function(Input)
            if Input.KeyCode == Enum.KeyCode.Escape then
                cancelValueEdit = true
                holdValueFocus = false
                ValueBox:ReleaseFocus()
            elseif Input.KeyCode == Enum.KeyCode.Return then
                holdValueFocus = false
                ValueBox:ReleaseFocus()
            end
        end)

        SliderInner.InputBegan:Connect(function(Input)
            if Slider.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                if Library.IsMobile then
                    Library.CanDrag = false
                end

                local Sides = {}
                if Library.Window then
                    Sides = Library.Window.Tabs[Library.ActiveTab]:GetSides()
                end

                for _, Side in pairs(Sides) do
                    if typeof(Side) == "Instance" then
                        if Side:IsA("ScrollingFrame") then
                            Side.ScrollingEnabled = false
                        end
                    end
                end

                local mPos = Mouse.X
                local gPos = Fill.AbsoluteSize.X
                local Diff = mPos - (Fill.AbsolutePosition.X + gPos)

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local nMPos = Mouse.X
                    local MaxSize = Slider.MaxSize
                    if MaxSize <= 1 then
                        MaxSize = math.max(SliderOuter.AbsoluteSize.X - 2, 1)
                    end
                    local nXOffset = math.clamp(gPos + (nMPos - mPos) + Diff, 0, MaxSize) -- what in tarnation are these variable names
                    local nXScale = Library:MapValue(nXOffset, 0, MaxSize, 0, 1)

                    local nValue = Slider:GetValueFromXScale(nXScale)
                    -- SetValue is what the favorites copy listens to. Writing
                    -- .Value here updates the popout and leaves the real option behind.
                    if nValue ~= Slider.Value then
                        Slider:SetValue(nValue)
                    end

                    RunService.RenderStepped:Wait()
                end

                if Library.IsMobile then
                    Library.CanDrag = true
                end
                
                for _, Side in pairs(Sides) do
                    if typeof(Side) == "Instance" then
                        if Side:IsA("ScrollingFrame") then
                            Side.ScrollingEnabled = true
                        end
                    end
                end

                Library:AttemptSave()
            end
        end)

        task.delay(0.1, Slider.UpdateColors, Slider)
        Slider:Display()
        table.insert(Blanks, Groupbox:AddBlank(Info.BlankSize or 6, Slider.Visible))
        Groupbox:Resize()

        Slider.Default = Slider.Value

        table.insert(Groupbox.Elements, Slider)
        Options[Idx] = Slider

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Info.Text;
                Type = "Slider";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = SliderOuter;
                Element = Slider;
            })
        end

        Slider.TextLabel = SliderText

        return Slider
    end

    function BaseGroupboxFuncs:AddRangeSlider(Idx, Info)
        assert(Info.Text, string.format("AddRangeSlider (IDX: %s): Missing slider text.", tostring(Idx)))
        assert(Info.Min ~= nil, string.format("AddRangeSlider (IDX: %s): Missing minimum value.", tostring(Idx)))
        assert(Info.Max ~= nil, string.format("AddRangeSlider (IDX: %s): Missing maximum value.", tostring(Idx)))

        local Rounding = Info.Rounding
        if Rounding == nil then
            Rounding = 0
        end

        local function Round(Value)
            if Rounding == 0 then
                return math.floor(Value + 0.5)
            end
            return tonumber(string.format("%." .. Rounding .. "f", Value))
        end

        local Low = Round(Info.DefaultMin ~= nil and Info.DefaultMin or Info.Min)
        local High = Round(Info.DefaultMax ~= nil and Info.DefaultMax or Info.Max)

        local Slider = {
            Min = Info.Min;
            Max = Info.Max;
            MinValue = Low;
            MaxValue = High;
            Rounding = Rounding;
            MaxSize = 232;
            Type = "RangeSlider";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            OriginalText = Info.Text;
            Text = Info.Text;
            Suffix = typeof(Info.Suffix) == "string" and Info.Suffix or "";
            Callback = Info.Callback or function() end;
        }

        local Groupbox = self
        local Container = Groupbox.Container
        local Blanks = {}

        local SliderText = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 10);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextYAlignment = Enum.TextYAlignment.Bottom;
            Visible = Slider.Visible;
            ZIndex = 5;
            Parent = Container;
            RichText = true;
        })
        table.insert(Blanks, Groupbox:AddBlank(3, Slider.Visible))

        local SliderOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 13);
            Visible = Slider.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        SliderOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            local Width = SliderOuter.AbsoluteSize.X - 2
            if Width > 1 then
                Slider.MaxSize = Width
            end
        end)

        Library:AddToRegistry(SliderOuter, { BorderColor3 = "Black" })

        local SliderInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SliderOuter;
        })

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local Fill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        })

        Library:AddToRegistry(Fill, { BackgroundColor3 = "AccentColor" })

        local function MakeKnob()
            local Knob = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(1, 1, 1);
                BorderSizePixel = 0;
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.new(0, 0, 0.5, 0);
                Size = UDim2.new(0, 5, 1, 6);
                ZIndex = 9;
                Parent = SliderInner;
            })
            return Knob
        end

        local LowKnob = MakeKnob()
        local HighKnob = MakeKnob()

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 14;
            Text = "";
            ZIndex = 8;
            Parent = SliderInner;
            RichText = true;
        })

        Library:OnHighlight(SliderOuter, SliderOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Slider.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" then
            Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, SliderOuter)
        end

        local function Alpha(Value)
            return Library:MapValue(Value, Slider.Min, Slider.Max, 0, 1)
        end

        local function FromAlpha(X)
            return Round(Library:MapValue(X, 0, 1, Slider.Min, Slider.Max))
        end

        local function Gap()
            if Rounding == 0 then
                return 1
            end
            return 10 ^ -Rounding
        end

        local function Publish()
            if Slider.Disabled then
                Slider:Display()
                return
            end
            Library:SafeCallback(Slider.Callback, Slider.MinValue, Slider.MaxValue)
            Library:SafeCallback(Slider.Changed, Slider.MinValue, Slider.MaxValue)
        end

        function Slider:Display()
            local LowAlpha = math.clamp(Alpha(Slider.MinValue), 0, 1)
            local HighAlpha = math.clamp(Alpha(Slider.MaxValue), 0, 1)
            if HighAlpha < LowAlpha then
                HighAlpha = LowAlpha
            end

            Fill.Position = UDim2.new(LowAlpha, 0, 0, 0)
            Fill.Size = UDim2.new(math.max(HighAlpha - LowAlpha, 0), 0, 1, 0)
            LowKnob.Position = UDim2.new(LowAlpha, 0, 0.5, 0)
            HighKnob.Position = UDim2.new(HighAlpha, 0, 0.5, 0)
            DisplayLabel.Text = string.format("%s – %s%s", tostring(Slider.MinValue), tostring(Slider.MaxValue), Slider.Suffix)
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func
        end

        function Slider:SetMinValue(Value)
            Value = Round(tonumber(Value) or Slider.Min)
            Value = math.clamp(Value, Slider.Min, Slider.MaxValue - Gap())
            if Value == Slider.MinValue then
                Slider:Display()
                return
            end
            Slider.MinValue = Value
            Slider:Display()
            Publish()
        end

        function Slider:SetMaxValue(Value)
            Value = Round(tonumber(Value) or Slider.Max)
            Value = math.clamp(Value, Slider.MinValue + Gap(), Slider.Max)
            if Value == Slider.MaxValue then
                Slider:Display()
                return
            end
            Slider.MaxValue = Value
            Slider:Display()
            Publish()
        end

        function Slider:SetMax(Value)
            Value = tonumber(Value)
            if not Value or Value <= Slider.Min then
                return
            end
            local Step = Gap()
            local WasFull = math.abs(Slider.MaxValue - Slider.Max) <= Step
            Slider.Max = Value
            if WasFull then
                Slider.MaxValue = Value
            end
            Slider.MaxValue = math.clamp(Slider.MaxValue, Slider.Min + Step, Slider.Max)
            Slider.MinValue = math.clamp(Slider.MinValue, Slider.Min, Slider.MaxValue - Step)
            Slider:Display()
        end

        function Slider:SetValue(LowValue, HighValue)
            if type(LowValue) == "string" and HighValue == nil then
                local A, B = tostring(LowValue):match("([^,]+),([^,]+)")
                LowValue, HighValue = tonumber(A), tonumber(B)
            end
            LowValue = Round(tonumber(LowValue) or Slider.Min)
            HighValue = Round(tonumber(HighValue) or Slider.Max)
            local Step = Gap()
            LowValue = math.clamp(LowValue, Slider.Min, Slider.Max - Step)
            HighValue = math.clamp(HighValue, LowValue + Step, Slider.Max)
            Slider.MinValue = LowValue
            Slider.MaxValue = HighValue
            Slider:Display()
            Publish()
        end

        SliderInner.InputBegan:Connect(function(Input)
            if Slider.Disabled then
                return
            end
            if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if Library:MouseIsOverOpenedFrame() then
                return
            end

            local function Read()
                local Width = math.max(SliderInner.AbsoluteSize.X, 1)
                local X = math.clamp((Mouse.X - SliderInner.AbsolutePosition.X) / Width, 0, 1)
                return FromAlpha(X)
            end

            local Start = Read()
            local Side = "high"
            if math.abs(Start - Slider.MinValue) <= math.abs(Start - Slider.MaxValue) then
                Side = "low"
            end

            local function Apply()
                local Next = Read()
                if Side == "low" then
                    Slider:SetMinValue(Next)
                else
                    Slider:SetMaxValue(Next)
                end
            end

            Apply()
            while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                Apply()
                RunService.RenderStepped:Wait()
            end

            Library:AttemptSave()
        end)

        Slider:Display()
        table.insert(Blanks, Groupbox:AddBlank(Info.BlankSize or 6, Slider.Visible))
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Slider)
        Options[Idx] = Slider
        Slider.TextLabel = SliderText

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Info.Text;
                Type = "Range Slider";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = SliderOuter;
                Element = Slider;
            })
        end

        return Slider
    end

    function BaseGroupboxFuncs:AddDropdown(Idx, Info)
        Info.ReturnInstanceInstead = if typeof(Info.ReturnInstanceInstead) == "boolean" then Info.ReturnInstanceInstead else false

        if Info.SpecialType == "Player" then
            Info.ExcludeLocalPlayer = if typeof(Info.ExcludeLocalPlayer) == "boolean" then Info.ExcludeLocalPlayer else false

            Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams(Info.ReturnInstanceInstead)
            Info.AllowNull = true
        end

        assert(Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))
        if not (Info.AllowNull or Info.Default) then
            Info.Default = 1
            warn(string.format("AddDropdown (IDX: %s): Missing default value, selected the first index instead. Pass `AllowNull` as true if this was intentional.", tostring(Idx)))
        end
        
        Info.Searchable = if typeof(Info.Searchable) == "boolean" then Info.Searchable else false
        Info.FormatDisplayValue = if typeof(Info.FormatDisplayValue) == "function" then Info.FormatDisplayValue else nil
        Info.FormatListValue = if typeof(Info.FormatListValue) == "function" then Info.FormatListValue else nil

        if (not Info.Text) then
            Info.Compact = true
        end

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            DisabledValues = Info.DisabledValues or {};

            Multi = Info.Multi;
            Type = "Dropdown";
            SpecialType = Info.SpecialType; -- can be either "Player" or "Team"
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Callback = Info.Callback or function(Value) end;
            Changed = Info.Changed or function(Value) end;

            OriginalText = Info.Text; Text = Info.Text;
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer;
            ReturnInstanceInstead = Info.ReturnInstanceInstead;
        }

        local DropdownLabel
        local Blank
        local CompactBlank
        local Tooltip
        local Groupbox = self
        local Container = Groupbox.Container

        local RelativeOffset = 0

        if not Info.Compact then
            DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                Visible = Dropdown.Visible;
                ZIndex = 5;
                Parent = Container;
                RichText = true;
            })

            CompactBlank = Groupbox:AddBlank(3, Dropdown.Visible)
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA("UIListLayout") then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            Visible = Dropdown.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = "Black";
        })

        local DropdownInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        })

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        })

        local DropdownInnerSearch
        if Info.Searchable then
            DropdownInnerSearch = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                Visible = false;

                Position = UDim2.new(0, 5, 0, 0);
                Size = UDim2.new(0.9, -5, 1, 0);

                Font = Library.Font;
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
                PlaceholderText = "Search...";

                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                TextXAlignment = Enum.TextXAlignment.Left;

                ClearTextOnFocus = false;

                ZIndex = 7;
                Parent = DropdownOuter;
            })

            Library:ApplyTextStroke(DropdownInnerSearch)

            Library:AddToRegistry(DropdownInnerSearch, {
                TextColor3 = "FontColor";
            })
        end

        local DropdownArrow = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = CustomImageManager.GetAsset("DropdownArrow");
            ImageColor3 = Library.IconColor;
            ZIndex = 8;
            Parent = DropdownInner;
        })

        Library:AddToRegistry(DropdownArrow, { ImageColor3 = "IconColor" })

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = 14;
            Text = "--";
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = false;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = DropdownInner;
        })

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Dropdown.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, DropdownOuter)
            Tooltip.Disabled = Dropdown.Disabled
        end

        local MAX_DROPDOWN_ITEMS = if typeof(Info.MaxVisibleDropdownItems) == "number" then math.clamp(Info.MaxVisibleDropdownItems, 4, 16) else 8

        local ListOuter = Library:Create("Frame", {
            Active = true;
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        })

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1)
        end

        local function RecalculateListSize(YSize)
            local Y = YSize or math.clamp(GetTableSize(Dropdown.Values) * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            ListOuter.Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X + 0.5, Y)
        end

        RecalculateListPosition()
        RecalculateListSize()

        DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)

        local ListInner = Library:Create("Frame", {
            Active = true;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        })

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local Scrolling = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = "AccentColor"
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        })

        function Dropdown:UpdateColors()
            if DropdownLabel then
                DropdownLabel.TextColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            end

            ItemList.TextColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            DropdownArrow.ImageColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Library.IconColor
        end

        function Dropdown:Display()
            local Values = Dropdown.Values
            local Str = ""

            if Info.Multi then
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        Str = Str .. tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Value) or Value) .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
                ItemList.Text = (Str == "" and "--" or Str)
            else
                if not Dropdown.Value then
                    ItemList.Text = "--"
                    return
                end

                ItemList.Text = tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Dropdown.Value) or Dropdown.Value)
            end
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues
            local Buttons = {}

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA("UIListLayout") then
                    Element:Destroy()
                end
            end

            local Count = 0
            for Idx, Value in next, Values do
                local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)
                if Info.Searchable and not string.lower(StringValue):match(string.lower(DropdownInnerSearch.Text)) then
                    continue
                end

                local IsDisabled = table.find(DisabledValues, StringValue)
                local Table = {}

                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    Text = "";
                    ZIndex = 23;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                    BorderColor3 = "OutlineColor";
                })

                local ButtonLabel = Library:CreateLabel({
                    Active = true;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(StringValue)) or StringValue;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    RichText = true;
                    ZIndex = 25;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = IsDisabled and "DisabledAccentColor" or "AccentColor", ZIndex = 24 },
                    { BorderColor3 = "OutlineColor", ZIndex = 23 }
                )

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or (IsDisabled and Library.DisabledAccentColor or Library.FontColor)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and "AccentColor" or (IsDisabled and "DisabledAccentColor" or "FontColor")
                end

                if not IsDisabled then
                    local lastPick = 0
                    local function Pick()
                        local now = os.clock()
                        if now - lastPick < 0.05 then
                            return
                        end
                        lastPick = now
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try

                                if Selected then
                                    Dropdown.Value[Value] = true
                                else
                                    Dropdown.Value[Value] = nil
                                end
                            else
                                Selected = Try

                                if Selected then
                                    Dropdown.Value = Value
                                else
                                    Dropdown.Value = nil
                                end

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton()
                                end
                            end

                            Table:UpdateButton()
                            Dropdown:Display()
                            
                            Library:UpdateDependencyBoxes()
                            Library:UpdateDependencyGroupboxes()
                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                            Library:AttemptSave()
                        end
                    end
                    Button.MouseButton1Click:Connect(Pick)
                    ButtonLabel.InputBegan:Connect(function(Input)
                        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                            Pick()
                        end
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                Buttons[Button] = Table
            end

            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * (20 * DPIScale)) + 1)

            -- Workaround for silly roblox bug - not sure why it happens but sometimes the dropdown list will be empty
            -- ... and for some reason refreshing the Visible property fixes the issue??????? thanks roblox!
            Scrolling.Visible = false
            Scrolling.Visible = true

            local Y = math.clamp(Count * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            RecalculateListSize(Y)

            if ListOuter.Visible then
                Library:BringToFront(ListOuter, 1000)
            end

            if ListOuter.Visible then
                Library:BringToFront(ListOuter, 1000)
            end
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(NewValues)
            if typeof(NewValues) == "table" then
                for _, val in pairs(NewValues) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(NewValues) == "string" then
                table.insert(Dropdown.Values, NewValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(NewValues)
            if NewValues then
                Dropdown.DisabledValues = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetVisible(Visibility)
            Dropdown.Visible = Visibility

            DropdownOuter.Visible = Dropdown.Visible
            if DropdownLabel then DropdownLabel.Visible = Dropdown.Visible end

            if Blank then Blank.Visible = Dropdown.Visible end
            if CompactBlank then CompactBlank.Visible = Dropdown.Visible end

            if not Dropdown.Visible then Dropdown:CloseDropdown() end

            Groupbox:Resize()
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            if Disabled then
                Dropdown:CloseDropdown()
            end

            Dropdown:Display()
            Dropdown:UpdateColors()
        end

        function Dropdown:OpenDropdown()
            if Dropdown.Disabled then
                return
            end

            if Library.IsMobile then
                Library.CanDrag = false
            end

            if Info.Searchable then
                ItemList.Visible = false
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = true
            end

            ListOuter.Visible = true
            Library:BringToFront(ListOuter, 1000)
            Library.OpenedFrames[ListOuter] = true
            DropdownArrow.Rotation = 180

            RecalculateListSize()
        end

        function Dropdown:CloseDropdown()
            if Library.IsMobile then            
                Library.CanDrag = true
            end

            if Info.Searchable then
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = false
                ItemList.Visible = true
            end

            ListOuter.Visible = false
            Library.OpenedFrames[ListOuter] = nil
            DropdownArrow.Rotation = 0
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func

            -- if Dropdown.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Dropdown.Value);
        end

        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:BuildDropdownList()

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetText(Text)
            if typeof(Text) == "string" then
                if Info.Compact then Info.Compact = false end
                Dropdown.Text = Text

                if DropdownLabel then DropdownLabel.Text = Dropdown.Text end
                Dropdown:Display()
            end
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                if ListOuter.Visible then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)

        if Info.Searchable then
            DropdownInnerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                Dropdown:BuildDropdownList()
            end)
        end

        InputService.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - (20 * DPIScale) - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown()
                end
            end
        end)

        Dropdown:BuildDropdownList()
        Dropdown:Display()

        local Defaults = {}

        if typeof(Info.Default) == "string" then
            local DefaultIdx = table.find(Dropdown.Values, Info.Default)
            if DefaultIdx then
                table.insert(Defaults, DefaultIdx)
            end
        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local DefaultIdx = table.find(Dropdown.Values, Value)
                if DefaultIdx then
                    table.insert(Defaults, DefaultIdx)
                end
            end
        elseif typeof(Info.Default) == "number" and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList()
            Dropdown:Display()
        end

        task.delay(0.1, Dropdown.UpdateColors, Dropdown)
        Blank = Groupbox:AddBlank(Info.BlankSize or 5, Dropdown.Visible)
        Groupbox:Resize()

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        table.insert(Groupbox.Elements, Dropdown)
        Options[Idx] = Dropdown
        local Previous = Options[Idx]
        if Previous and Previous ~= Dropdown and type(Library.BindElements) == "function" then
            pcall(function() Library:BindElements(Previous, Dropdown) end)
        end
        Options[Idx] = Dropdown

        do
            local SearchTabName, SearchGroupboxName = Library:GetGroupboxSearchPath(Groupbox)
            Library:AddSearchEntry({
                Text = Info.Text;
                Type = "Dropdown";
                TabName = SearchTabName;
                GroupboxName = SearchGroupboxName;
                Holder = DropdownOuter;
                Element = Dropdown;
                Keywords = typeof(Info.Default) == "string" and Info.Default or "";
            })
        end

        Dropdown.TextLabel = DropdownLabel

        return Dropdown
    end

    function BaseGroupboxFuncs:AddViewport(Idx, Info)
        local Dragging, Pinching = false, false
        local LastMousePos, LastPinchDist = nil, 0

        local Viewport = {
            Object = if Info.Clone then Info.Object:Clone() else Info.Object,
            Camera = if not Info.Camera then Instance.new("Camera") else Info.Camera,
            Interactive = Info.Interactive,
            AutoFocus = Info.AutoFocus,
            Height = if typeof(Info.Height) == "number" and Info.Height > 0 then Info.Height else 200,
            Visible = Info.Visible,
            Type = "Viewport",
        }

        assert(
            typeof(Viewport.Object) == "Instance" and (Viewport.Object:IsA("BasePart") or Viewport.Object:IsA("Model")),
            "Instance must be a BasePart or Model."
        )

        assert(
            typeof(Viewport.Camera) == "Instance" and Viewport.Camera:IsA("Camera"),
            "Camera must be a valid Camera instance."
        )

        local function GetModelSize(model)
            if model:IsA("BasePart") then
                return model.Size
            end

            return select(2, model:GetBoundingBox())
        end

        local function FocusCamera()
            local ModelSize = GetModelSize(Viewport.Object)
            local MaxExtent = math.max(ModelSize.X, ModelSize.Y, ModelSize.Z)
            local CameraDistance = MaxExtent * 2
            local ModelPosition = Viewport.Object:GetPivot().Position

            Viewport.Camera.CFrame =
                CFrame.new(ModelPosition + Vector3.new(0, MaxExtent / 2, CameraDistance), ModelPosition)
        end

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Viewport.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ViewportFrame = Library:Create("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Box,
            CurrentCamera = Viewport.Camera,
            Active = Viewport.Interactive,
            ZIndex = 7
        })

        ViewportFrame.MouseEnter:Connect(function()
            if not Viewport.Interactive then
                return
            end
            
            for _, Side in pairs(Library.Window.Tabs[Library.ActiveTab]:GetSides()) do
                if typeof(Side) == "Instance" then
                    if Side:IsA("ScrollingFrame") then
                        Side.ScrollingEnabled = false
                    end
                end
            end
        end)

        ViewportFrame.MouseLeave:Connect(function()
            if not Viewport.Interactive then
                return
            end

            for _, Side in pairs(Library.Window.Tabs[Library.ActiveTab]:GetSides()) do
                if typeof(Side) == "Instance" then
                    if Side:IsA("ScrollingFrame") then
                        Side.ScrollingEnabled = true
                    end
                end
            end
        end)

        ViewportFrame.InputBegan:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = true
                LastMousePos = input.Position
            elseif input.UserInputType == Enum.UserInputType.Touch and not Pinching then
                Dragging = true
                LastMousePos = input.Position
            end
        end)

        Library:GiveSignal(InputService.InputEnded:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = false
            elseif input.UserInputType == Enum.UserInputType.Touch then
                Dragging = false
            end
        end))

        Library:GiveSignal(InputService.InputChanged:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Dragging or Pinching then
                return
            end

            if
                input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch
            then
                local MouseDelta = input.Position - LastMousePos
                LastMousePos = input.Position

                local Position = Viewport.Object:GetPivot().Position
                local Camera = Viewport.Camera

                local RotationY = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), -MouseDelta.X * 0.01)
                Camera.CFrame = CFrame.new(Position) * RotationY * CFrame.new(-Position) * Camera.CFrame

                local RotationX = CFrame.fromAxisAngle(Camera.CFrame.RightVector, -MouseDelta.Y * 0.01)
                local PitchedCFrame = CFrame.new(Position) * RotationX * CFrame.new(-Position) * Camera.CFrame

                if PitchedCFrame.UpVector.Y > 0.1 then
                    Camera.CFrame = PitchedCFrame
                end
            end
        end))

        ViewportFrame.InputChanged:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local ZoomAmount = input.Position.Z * 2
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * ZoomAmount
            end
        end)

        Library:GiveSignal(InputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Library:MouseIsOverFrame(ViewportFrame, touchPositions[1]) then
                return
            end

            if state == Enum.UserInputState.Begin then
                Pinching = true
                Dragging = false
                LastPinchDist = (touchPositions[1] - touchPositions[2]).Magnitude
            elseif state == Enum.UserInputState.Change then
                local currentDist = (touchPositions[1] - touchPositions[2]).Magnitude
                local delta = (currentDist - LastPinchDist) * 0.1
                LastPinchDist = currentDist
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * delta
            elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                Pinching = false
            end
        end))

        Viewport.Object.Parent = ViewportFrame
        if Viewport.AutoFocus then
            FocusCamera()
        end

        function Viewport:SetObject(Object: Instance, Clone: boolean?)
            assert(Object, "Object cannot be nil.")

            if Clone then
                Object = Object:Clone()
            end

            if Viewport.Object then
                Viewport.Object:Destroy()
            end

            Viewport.Object = Object
            Viewport.Object.Parent = ViewportFrame

            Groupbox:Resize()
        end

        function Viewport:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")
            Viewport.Height = Height

            Holder.Size = UDim2.new(1, -4, 0, Viewport.Height)
            Groupbox:Resize()
        end

        function Viewport:Focus()
            if not Viewport.Object then
                return
            end

            FocusCamera()
        end

        function Viewport:SetCamera(Camera: Instance)
            assert(
                Camera and typeof(Camera) == "Instance" and Camera:IsA("Camera"),
                "Camera must be a valid Camera instance."
            )

            Viewport.Camera = Camera
            ViewportFrame.CurrentCamera = Camera
        end

        function Viewport:SetInteractive(Interactive: boolean)
            Viewport.Interactive = Interactive
            ViewportFrame.Active = Interactive
        end

        function Viewport:SetVisible(Visible: boolean)
            Viewport.Visible = Visible

            Holder.Visible = Viewport.Visible
            if Blank then Blank.Visible = Viewport.Visible end

            Groupbox:Resize()
        end

        Viewport:SetHeight(Viewport.Height)

        Blank = Groupbox:AddBlank(10, Viewport.Visible)
        Groupbox:Resize()

        Viewport.Holder = Holder
        Viewport.Container = Container

        table.insert(Groupbox.Elements, Viewport)
        Options[Idx] = Viewport

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Viewport
    end

    function BaseGroupboxFuncs:AddImage(Idx, Info)
        local Image = {
            Image = Info.Image,
            Color = Info.Color,
            RectOffset = Info.RectOffset,
            RectSize = Info.RectSize,
            Height = if typeof(Info.Height) == "number" and Info.Height > 0 then Info.Height else 200,
            ScaleType = Info.ScaleType,
            Transparency = Info.Transparency,
            BackgroundTransparency = tonumber(Info.BackgroundTransparency) or 0,

            Visible = Info.Visible,
            Type = "Image",
        }

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Image.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BackgroundTransparency = Image.BackgroundTransparency,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ImageProperties = {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = Image.Image,
            ImageTransparency = Image.Transparency,
            ImageColor3 = Image.Color,
            ImageRectOffset = Image.RectOffset,
            ImageRectSize = Image.RectSize,
            ScaleType = Image.ScaleType,
            ZIndex = 7,
            Parent = Box,
        }

        local Icon = Library:GetCustomIcon(ImageProperties.Image)
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        ImageProperties.Image = Icon.Url
        ImageProperties.ImageRectOffset = Icon.ImageRectOffset
        ImageProperties.ImageRectSize = Icon.ImageRectSize

        local ImageLabel = Library:Create("ImageLabel", ImageProperties)

        function Image:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")
            Image.Height = Height

            Holder.Size = UDim2.new(1, -4, 0, Image.Height)
            Groupbox:Resize()
        end

        function Image:SetImage(NewImage: string)
            assert(typeof(NewImage) == "string", "Image must be a string.")

            local Icon = Library:GetCustomIcon(NewImage)
            assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

            NewImage = Icon.Url
            Image.RectOffset = Icon.ImageRectOffset
            Image.RectSize = Icon.ImageRectSize

            ImageLabel.Image = NewImage
            Image.Image = NewImage
        end

        function Image:SetColor(Color: Color3)
            assert(typeof(Color) == "Color3", "Color must be a Color3 value.")

            ImageLabel.ImageColor3 = Color
            Image.Color = Color
        end

        function Image:SetRectOffset(RectOffset: Vector2)
            assert(typeof(RectOffset) == "Vector2", "RectOffset must be a Vector2 value.")

            ImageLabel.ImageRectOffset = RectOffset
            Image.RectOffset = RectOffset
        end

        function Image:SetRectSize(RectSize: Vector2)
            assert(typeof(RectSize) == "Vector2", "RectSize must be a Vector2 value.")

            ImageLabel.ImageRectSize = RectSize
            Image.RectSize = RectSize
        end

        function Image:SetScaleType(ScaleType: Enum.ScaleType)
            assert(
                typeof(ScaleType) == "EnumItem" and ScaleType:IsA("ScaleType"),
                "ScaleType must be a valid Enum.ScaleType."
            )

            ImageLabel.ScaleType = ScaleType
            Image.ScaleType = ScaleType
        end

        function Image:SetTransparency(Transparency: number)
            assert(typeof(Transparency) == "number", "Transparency must be a number between 0 and 1.")
            assert(Transparency >= 0 and Transparency <= 1, "Transparency must be between 0 and 1.")

            ImageLabel.ImageTransparency = Transparency
            Image.Transparency = Transparency
        end

        function Image:SetVisible(Visible: boolean)
            Image.Visible = Visible

            Holder.Visible = Image.Visible
            if Blank then Blank.Visible = Image.Visible end

            Groupbox:Resize()
        end

        Image:SetHeight(Image.Height)

        Blank = Groupbox:AddBlank(10, Image.Visible)
        Groupbox:Resize()

        Image.Holder = Holder
        Image.Container = Container

        table.insert(Groupbox.Elements, Image)
        Options[Idx] = Image

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Image
    end

    function BaseGroupboxFuncs:AddVideo(Idx, Info)
        Info = Library:Validate(Info, Templates.Video)

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Video = {
            Video = Info.Video,
            Looped = Info.Looped,
            Playing = Info.Playing,
            Volume = Info.Volume,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "Video",
        }

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Video.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local VideoFrameInstance = Library:Create("VideoFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Video = Video.Video,
            Looped = Video.Looped,
            Volume = Video.Volume,
            ZIndex = 7,
            Parent = Box,
        })

        VideoFrameInstance.Playing = Video.Playing

        function Video:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Video.Height = Height
            Holder.Size = UDim2.new(1, -4, 0, Height)
            Groupbox:Resize()
        end

        function Video:SetVideo(NewVideo: string)
            assert(typeof(NewVideo) == "string", "Video must be a string.")

            VideoFrameInstance.Video = NewVideo
            Video.Video = NewVideo
        end

        function Video:SetLooped(Looped: boolean)
            assert(typeof(Looped) == "boolean", "Looped must be a boolean.")

            VideoFrameInstance.Looped = Looped
            Video.Looped = Looped
        end

        function Video:SetVolume(Volume: number)
            assert(typeof(Volume) == "number", "Volume must be a number between 0 and 10.")

            VideoFrameInstance.Volume = Volume
            Video.Volume = Volume
        end

        function Video:SetPlaying(Playing: boolean)
            assert(typeof(Playing) == "boolean", "Playing must be a boolean.")

            VideoFrameInstance.Playing = Playing
            Video.Playing = Playing
        end

        function Video:Play()
            VideoFrameInstance.Playing = true
            Video.Playing = true
        end

        function Video:Pause()
            VideoFrameInstance.Playing = false
            Video.Playing = false
        end

        function Video:SetVisible(Visible: boolean)
            Video.Visible = Visible

            Holder.Visible = Video.Visible
            if Blank then Blank.Visible = Video.Visible end

            Groupbox:Resize()
        end

        Video:SetHeight(Video.Height)

        Blank = Groupbox:AddBlank(10, Video.Visible)
        Groupbox:Resize()

        Video.Holder = Holder
        Video.Container = Container
        Video.VideoFrame = VideoFrameInstance

        table.insert(Groupbox.Elements, Video)
        Options[Idx] = Video

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Video
    end

    function BaseGroupboxFuncs:AddUIPassthrough(Idx, Info)
        Info = Library:Validate(Info, Templates.UIPassthrough)

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        assert(Info.Instance, "Instance must be provided.")
        assert(
            typeof(Info.Instance) == "Instance" and Info.Instance:IsA("GuiBase2d"),
            "Instance must inherit from GuiBase2d."
        )
        assert(typeof(Info.Height) == "number" and Info.Height > 0, "Height must be a number greater than 0.")

        local Passthrough = {
            Instance = Info.Instance,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "UIPassthrough",
        }

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Passthrough.Visible,
            Parent = Container,
        })

        Passthrough.Instance.Parent = Holder
        pcall(function() Passthrough.Instance.ZIndex = 7 end)

        function Passthrough:SetHeight(Height: number)
            assert(typeof(Height) == "number" and Height > 0, "Height must be a number greater than 0.")

            Passthrough.Height = Height
            Holder.Size = UDim2.new(1, -4, 0, Height)
            Groupbox:Resize()
        end

        function Passthrough:SetInstance(Instance: Instance)
            assert(Instance, "Instance must be provided.")
            assert(
                typeof(Instance) == "Instance" and Instance:IsA("GuiBase2d"),
                "Instance must inherit from GuiBase2d."
            )

            if Passthrough.Instance then
                Passthrough.Instance.Parent = nil
            end

            Passthrough.Instance = Instance
            Passthrough.Instance.Parent = Holder
            pcall(function() Passthrough.Instance.ZIndex = 7 end)
        end

        function Passthrough:SetVisible(Visible: boolean)
            Passthrough.Visible = Visible

            Holder.Visible = Passthrough.Visible
            if Blank then Blank.Visible = Passthrough.Visible end

            Groupbox:Resize()
        end

        Passthrough:SetHeight(Passthrough.Height)

        Blank = Groupbox:AddBlank(10, Passthrough.Visible)
        Groupbox:Resize()

        Passthrough.Holder = Holder
        Passthrough.Container = Container

        table.insert(Groupbox.Elements, Passthrough)
        Options[Idx] = Passthrough

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Passthrough
    end

    function BaseGroupboxFuncs:AddDependencyBox()
        local Depbox = {
            Elements = {};
            Dependencies = {};
            TableType = "DepBox";
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, 0);
            Visible = false;
            Parent = Container;
        })

        local Frame = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Visible = true;
            Parent = Holder;
        })

        local Layout = Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Frame;
        })

        function Depbox:Resize()
            Holder.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y)
            Groupbox:Resize()
        end

        Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Depbox:Resize()
        end)

        Holder:GetPropertyChangedSignal("Visible"):Connect(function()
            Depbox:Resize()
        end)

        function Depbox:Update()
            for _, Dependency in next, Depbox.Dependencies do
                local Elem = Dependency[1]
                local Value = Dependency[2]

                if if Elem.Multi then not table.find(Elem:GetActiveValues(), Value) else Elem.Value ~= Value then
                    Holder.Visible = false
                    Depbox:Resize()
                    return
                end
            end

            Holder.Visible = true
            Depbox:Resize()
        end

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in next, Dependencies do
                assert(typeof(Dependency) == "table", "SetupDependencies: Dependency is not of type `table`.")
                assert(Dependency[1], "SetupDependencies: Dependency is missing element argument.")
                assert(Dependency[2] ~= nil, "SetupDependencies: Dependency is missing value argument.")
            end

            Depbox.Dependencies = Dependencies
            Depbox:Update()
        end

        Depbox.Container = Frame
        Depbox.Holder = Holder

        setmetatable(Depbox, BaseGroupbox)

        table.insert(Groupbox.Elements, Depbox)
        table.insert(Library.DependencyBoxes, Depbox)

        return Depbox
    end

    function BaseGroupboxFuncs:AddDependencyGroupbox()
        local ParentGroupbox = self
        local Tab = ParentGroupbox.Tab

        local DepGroupbox = {
            Elements = {};
            Dependencies = {};
            TableType = "DepGroupbox";
        }

        local BoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 0, 507 + 2);
            ZIndex = 2;
            Parent = ParentGroupbox.Side == 1 and Tab.LeftSideFrame or Tab.RightSideFrame;
        })

        Library:AddToRegistry(BoxOuter, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })
        Library:TrackBackdrop(BoxOuter)

        local BoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Color3.new(0, 0, 0);
            -- BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, -2, 1, -2);
            Position = UDim2.new(0, 1, 0, 1);
            ZIndex = 4;
            Parent = BoxOuter;
        })

        Library:AddToRegistry(BoxInner, {
            BackgroundColor3 = "BackgroundColor";
        })
        Library:TrackBackdrop(BoxInner)

        local Highlight = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 5;
            Parent = BoxInner;
        })

        Library:AddToRegistry(Highlight, {
            BackgroundColor3 = "AccentColor";
        })

        local Container = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 4, 0, 10);
            Size = UDim2.new(1, -4, 1, -10);
            ZIndex = 1;
            Parent = BoxInner;
        })

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Container;
        })

        function DepGroupbox:Resize()
            local Size = 0

            for _, Element in next, DepGroupbox.Container:GetChildren() do
                if (not Element:IsA("UIListLayout")) and Element.Visible then
                    Size = Size + Element.Size.Y.Offset
                end
            end

            BoxOuter.Size = UDim2.new(1, 0, 0, (10 * DPIScale + Size) + 2 + 2)
        end

        function DepGroupbox:Update()
            for _, Dependency in next, DepGroupbox.Dependencies do
                local Elem = Dependency[1]
                local Value = Dependency[2]

                if if Elem.Multi then not table.find(Elem:GetActiveValues(), Value) else Elem.Value ~= Value then
                    BoxOuter.Visible = false
                    DepGroupbox:Resize()
                    return
                end
            end

            BoxOuter.Visible = true
            DepGroupbox:Resize()
        end

        function DepGroupbox:SetupDependencies(Dependencies)
            for _, Dependency in pairs(Dependencies) do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            DepGroupbox.Dependencies = Dependencies
            DepGroupbox:Update()
        end

        DepGroupbox.Container = Container
        DepGroupbox.BoxOuter = BoxOuter
        setmetatable(DepGroupbox, BaseGroupbox)

        DepGroupbox:Resize()

        table.insert(Tab.DependencyGroupboxes, DepGroupbox)
        table.insert(Library.DependencyGroupboxes, DepGroupbox)

        return DepGroupbox
    end

    BaseGroupbox.__index = BaseGroupboxFuncs
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return BaseGroupboxFuncs[Key](Table, ...)
    end
end

--// Per-script settings folder \\--
--// Library-level settings (popout layouts, keybind filters, transparencies)
--// belong to the script that created them, so they are stored in the same
--// config folder the script configured via SaveManager:SetFolder (falls back
--// to the shared LinoriaLibSettings folder when no SaveManager is used). \\--
do
    function Library:GetLibrarySettingsFolder()
        local SM = Library.SaveManager

        if typeof(SM) == "table" and typeof(SM.Folder) == "string" and SM.Folder ~= "" then
            local Folder = SM.Folder

            -- UI files (popout layout, keybind filters) stay out of the
            -- config list, which reads Folder/settings.
            return Folder .. "/ui"
        end

        return "LinoriaLibSettings"
    end

    --// Creates every missing part of a "/"-separated folder path \\--
    function Library:EnsureSettingsFolder(Path)
        if typeof(isfolder) ~= "function" or typeof(makefolder) ~= "function" then
            return
        end

        local Traversed = ""

        for _, Segment in ipairs(tostring(Path):split("/")) do
            if Segment ~= "" then
                local Full = Traversed .. Segment

                if not isfolder(Full) then
                    pcall(makefolder, Full)
                end

                Traversed = Full .. "/"
            end
        end
    end
end

--// Popout Windows \\--
do
    local HttpService = game:GetService("HttpService")

    --// Legacy shared path (kept only for reading, so existing layouts survive
    --// until the script saves its own per-script file) \\--
    local LegacyPopoutSaveFile = "LinoriaLibSettings/popouts.json"

    local function GetPopoutSaveFile()
        return Library:GetLibrarySettingsFolder() .. "/popouts.json"
    end

    local function TryWriteFile(Contents)
        if typeof(writefile) ~= "function" then
            return false
        end

        local Ok = pcall(function()
            Library:EnsureSettingsFolder(Library:GetLibrarySettingsFolder())

            writefile(GetPopoutSaveFile(), Contents)
        end)

        return Ok
    end

    local function ReadFile(Path)
        if typeof(isfile) == "function" then
            local Ok, Exists = pcall(isfile, Path)

            if Ok and not Exists then
                return nil
            end
        end

        local Success, Contents = pcall(readfile, Path)
        if not Success or typeof(Contents) ~= "string" then
            return nil
        end

        return Contents
    end

    local function LegacySettingsPaths(FileName)
        local Paths = {}
        local SM = Library.SaveManager

        if typeof(SM) == "table" and type(SM.Folder) == "string" and SM.Folder ~= "" then
            if type(SM.SubFolder) == "string" and SM.SubFolder ~= "" then
                Paths[#Paths + 1] = SM.Folder .. "/settings/" .. SM.SubFolder .. "/" .. FileName
            end

            Paths[#Paths + 1] = SM.Folder .. "/settings/" .. FileName
        end

        return Paths
    end

    local function AdoptLegacy(Contents, OldPath, NewPath)
        if typeof(Contents) ~= "string" then
            return nil
        end

        pcall(function()
            Library:EnsureSettingsFolder(Library:GetLibrarySettingsFolder())
            writefile(NewPath, Contents)

            if OldPath and typeof(delfile) == "function" and OldPath ~= NewPath then
                delfile(OldPath)
            end
        end)

        return Contents
    end

    local function TryReadFile()
        --// Prefer this script's own settings file \\--
        local Current = GetPopoutSaveFile()
        local Contents = ReadFile(Current)

        if Contents then
            return Contents
        end

        for _, OldPath in next, LegacySettingsPaths("popouts.json") do
            Contents = ReadFile(OldPath)
            if Contents then
                return AdoptLegacy(Contents, OldPath, Current)
            end
        end

        --// Fall back to the legacy shared file \\--
        Contents = ReadFile(LegacyPopoutSaveFile)
        if Contents then
            return AdoptLegacy(Contents, nil, Current)
        end

        return nil
    end

    function Library:LoadPopouts()
        local Contents = TryReadFile()
        if not Contents then
            return
        end

        local Success, Data = pcall(function()
            return HttpService:JSONDecode(Contents)
        end)

        if Success and typeof(Data) == "table" then
            Library.PopoutLayout = Data
        end
    end

    function Library:SavePopouts()
        local Data = {}

        -- Keep layouts for popouts that are not open yet, so a save does not forget them.
        if typeof(Library.PopoutLayout) == "table" then
            for Name, Layout in next, Library.PopoutLayout do
                if typeof(Name) == "string" and typeof(Layout) == "table" then
                    Data[Name] = Layout
                end
            end
        end

        for _, Popout in ipairs(Library.Popouts) do
            if Popout.Destroyed then
                continue
            end

            local Ok, Layout = pcall(function()
                return Popout:GetLayout()
            end)

            if Ok and typeof(Layout) == "table" then
                Data[Popout.Name] = Layout
            end
        end

        Library.PopoutLayout = Data

        local Success, Encoded = pcall(function()
            return HttpService:JSONEncode(Data)
        end)

        if Success then
            TryWriteFile(Encoded)
        end
    end

    function Library:ApplyPopoutLayouts()
        if typeof(Library.PopoutLayout) ~= "table" then
            return
        end

        for _, Popout in ipairs(Library.Popouts) do
            local Saved = Library.PopoutLayout[Popout.Name]

            if typeof(Saved) == "table" and type(Popout.ApplyLayout) == "function" then
                pcall(function()
                    Popout:ApplyLayout(Saved)
                end)
            end
        end

        --// Groupboxes only exist as floating windows after you press P.
        --// Open the ones that were popped out when this layout was saved. \\--
        if typeof(Library.GroupboxByPopoutName) == "table" then
            for Name, Saved in next, Library.PopoutLayout do
                if typeof(Name) == "string" and typeof(Saved) == "table" and Saved.Visible == true then
                    local Existing = type(Library.GetPopout) == "function" and Library:GetPopout(Name) or nil

                    if not Existing or Existing.Destroyed then
                        local Groupbox = Library.GroupboxByPopoutName[Name]

                        if type(Groupbox) == "table" and type(Groupbox.Popout) == "function" then
                            pcall(function()
                                Groupbox:Popout()
                            end)
                        end
                    end
                end
            end
        end
    end

    local function PackFrame(Frame, IncludeSize)
        if typeof(Frame) ~= "Instance" then
            return nil
        end

        local Layout = {
            Position = { Frame.Position.X.Scale, Frame.Position.X.Offset, Frame.Position.Y.Scale, Frame.Position.Y.Offset };
        }

        if IncludeSize then
            Layout.Size = { Frame.Size.X.Scale, Frame.Size.X.Offset, Frame.Size.Y.Scale, Frame.Size.Y.Offset }
        end

        return Layout
    end

    local function ApplyPackedFrame(Frame, Saved, IncludeSize)
        if typeof(Frame) ~= "Instance" or typeof(Saved) ~= "table" then
            return
        end

        local Position = Saved.Position
        if typeof(Position) == "table" then
            Frame.Position = UDim2.new(Position[1] or 0, Position[2] or 0, Position[3] or 0, Position[4] or 0)
        end

        if IncludeSize then
            local Size = Saved.Size
            if typeof(Size) == "table" then
                Frame.Size = UDim2.new(Size[1] or 0, Size[2] or 0, Size[3] or 0, Size[4] or 0)
            end
        end
    end

    --// Positions of the pieces you drag around. Saved inside every config. \\--
    function Library:GetHudLayout()
        return {
            Window = PackFrame(Library.Window and Library.Window.Holder, true);
            KeybindMenu = PackFrame(Library.KeybindFrame, false);
            Watermark = PackFrame(Library.Watermark, false);
            ToggleUI = PackFrame(Library.ToggleUI, false);
            LockUI = PackFrame(Library.LockUI, false);
        }
    end

    function Library:ApplyHudLayout(Data)
        if typeof(Data) ~= "table" then
            return
        end

        ApplyPackedFrame(Library.Window and Library.Window.Holder, Data.Window, true)
        ApplyPackedFrame(Library.KeybindFrame, Data.KeybindMenu, false)
        ApplyPackedFrame(Library.Watermark, Data.Watermark, false)
        ApplyPackedFrame(Library.ToggleUI, Data.ToggleUI, false)
        ApplyPackedFrame(Library.LockUI, Data.LockUI, false)
    end

    function Library:UpdatePopouts()
        for _, Popout in ipairs(Library.Popouts) do
            Popout:UpdateVisibility()
        end
    end

    Library:LoadPopouts()

    --// ONE consistent settings-wheel button used everywhere: popout headers, the
    --// keybind menu, and the window title bar all call this, so they look identical.
    --// Uses the "settings" icon when available, otherwise draws a frame-based gear.
    function Library:CreateSettingsWheelButton(Parent, Info)
        Info = Info or {}

        local BaseZ = Info.ZIndex or 205

        local Button = Library:Create("TextButton", {
            AnchorPoint = Info.AnchorPoint or Vector2.new(1, 0);
            AutoButtonColor = false;
            BackgroundTransparency = 1;
            Position = Info.Position or UDim2.new(1, -3, 0, 2);
            Size = Info.Size or UDim2.fromOffset(18, 18);
            Text = "";
            Font = Library.Font;
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            ZIndex = BaseZ;
            Parent = Parent;
        })

        Library:ApplyTextStroke(Button)

        local IconData = Library.GetCustomIcon and Library:GetCustomIcon("settings") or nil

        if IconData then
            local Icon = Library:Create("ImageLabel", {
                BackgroundTransparency = 1;
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromScale(0.72, 0.72);
                Image = IconData.Url;
                ImageRectOffset = IconData.ImageRectOffset;
                ImageRectSize = IconData.ImageRectSize;
                ImageColor3 = Library.IconColor;
                ZIndex = BaseZ + 1;
                Parent = Button;
            })

            Library:AddToRegistry(Icon, { ImageColor3 = "IconColor" })

            Library:OnHighlight(Button, Icon,
                { ImageColor3 = "AccentColor" },
                { ImageColor3 = "IconColor" },
                function() return true end
            )
        else
            local Gear = Library:Create("Frame", {
                BackgroundTransparency = 1;
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromOffset(14, 14);
                ZIndex = BaseZ + 1;
                Parent = Button;
            })

            local Parts = {}

            local Circle = Library:Create("Frame", {
                BackgroundColor3 = Library.IconColor;
                BorderSizePixel = 0;
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromOffset(11, 11);
                ZIndex = BaseZ + 1;
                Parent = Gear;
            })

            Library:Create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = Circle })
            table.insert(Parts, Circle)

            for i = 0, 7 do
                local Angle = math.rad(i * 45)

                local Tooth = Library:Create("Frame", {
                    BackgroundColor3 = Library.IconColor;
                    BorderSizePixel = 0;
                    AnchorPoint = Vector2.new(0.5, 0.5);
                    Position = UDim2.new(0.5, math.cos(Angle) * 5.5, 0.5, math.sin(Angle) * 5.5);
                    Size = UDim2.fromOffset(4, 4);
                    ZIndex = BaseZ + 1;
                    Parent = Gear;
                })

                table.insert(Parts, Tooth)
            end

            Library:Create("Frame", {
                BackgroundColor3 = Library:IsInPopout(Parent) and Library.MainColor or Library.BackgroundColor;
                BorderSizePixel = 0;
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromOffset(4, 4);
                ZIndex = BaseZ + 2;
                Parent = Gear;
            })

            for _, Part in next, Parts do
                Library:AddToRegistry(Part, { BackgroundColor3 = "IconColor" })
                Library:OnHighlight(Button, Part,
                    { BackgroundColor3 = "AccentColor" },
                    { BackgroundColor3 = "IconColor" },
                    function() return true end
                )
            end
        end

        return Button
    end

    -- Puts a settings popup fully outside its window, on the side of the
    -- screen the window is not occupying, and shifts it up when the lower
    -- half of the screen would clip it.
    function Library:PlacePopupBeside(Popup, Host)
        if typeof(Popup) ~= "Instance" or typeof(Host) ~= "Instance" then
            return
        end

        local Gui = Host:FindFirstAncestorOfClass("ScreenGui")
        local Screen = Gui and Gui.AbsoluteSize or Vector2.new(1280, 720)
        local HostPos = Host.AbsolutePosition
        local HostSize = Host.AbsoluteSize
        local PopSize = Popup.AbsoluteSize

        if PopSize.X < 2 then
            PopSize = Vector2.new(math.max(Popup.Size.X.Offset, 160), math.max(Popup.Size.Y.Offset, 80))
        end

        local Gap = 8
        local OpenLeft = (HostPos.X + HostSize.X * 0.5) > (Screen.X * 0.5)
        local X = OpenLeft and (HostPos.X - PopSize.X - Gap) or (HostPos.X + HostSize.X + Gap)
        local Y = HostPos.Y

        if X < 4 then
            X = HostPos.X + HostSize.X + Gap
        elseif X + PopSize.X > Screen.X - 4 then
            X = HostPos.X - PopSize.X - Gap
        end

        if Y + PopSize.Y > Screen.Y - 4 then
            Y = math.max(4, Screen.Y - PopSize.Y - 4)
        end

        if Y < 4 then
            Y = 4
        end

        local Parent = Popup.Parent
        local Origin = (Parent and Parent:IsA("GuiObject")) and Parent.AbsolutePosition or Vector2.zero

        Popup.AnchorPoint = Vector2.zero
        Popup.Position = UDim2.fromOffset(math.floor(X - Origin.X), math.floor(Y - Origin.Y))
    end

    function Library:CreatePopout(Info)
        Info = Info or {}

        local Popout = {
            Elements = {};
            Name = Info.Title or "Popout";
            Title = Info.Title or "Popout";
            TableType = "Popout";
            Side = 1;
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else false;
            ShowWhenMenuClosed = if typeof(Info.ShowWhenMenuClosed) == "boolean" then Info.ShowWhenMenuClosed else false;
            ShowWhenTab = typeof(Info.ShowWhenTab) == "string" and Info.ShowWhenTab or nil;
            Resizable = if typeof(Info.Resizable) == "boolean" then Info.Resizable else true;
            Locked = false;
            Transparency = tonumber(Library.PopoutTransparency) or 0;
            TransparencyCustom = false;
            Destroyed = false;
            Keybind = typeof(Info.Keybind) == "string" and Info.Keybind or nil;
        }

        local Saved = Library.PopoutLayout[Popout.Name]

        local Outer = Library:Create("Frame", {
            Active = true;
            AnchorPoint = Vector2.new(0.5, 0.5);
            Position = Info.Position or UDim2.fromScale(0.5, 0.5);
            Size = Info.Size or UDim2.fromOffset(320, 260);
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Visible = false;
            ZIndex = 200;
            Parent = ScreenGui;
        })

        Outer:SetAttribute("LinoriaPopout", true)

        local Inner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.fromScale(1, 1);
            ZIndex = 201;
            Parent = Outer;
        })

        Library:AddToRegistry(Inner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local TitleBar = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Middle;
            Size = UDim2.new(1, 0, 0, 22);
            ZIndex = 202;
            Parent = Inner;
        })

        Library:AddToRegistry(TitleBar, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:CreateLabel({
            Position = UDim2.fromOffset(6, 0);
            Size = UDim2.new(1, -58, 0, 22);
            Text = Popout.Title;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 203;
            Parent = TitleBar;
        })

        local ContentOuter = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(6, 26);
            Size = UDim2.new(1, -12, 1, -32);
            ZIndex = 202;
            Parent = Inner;
        })

        local Content = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Size = UDim2.fromScale(1, 1);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            ScrollBarThickness = 4;
            ZIndex = 202;
            Parent = ContentOuter;
        })

        -- ViewportFrame and VideoFrame do not draw inside a clipping
        -- ScrollingFrame. The outer frame clips instead.
        Content.ClipsDescendants = false
        ContentOuter.ClipsDescendants = true

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Content;
        })

        local ResizeGrip = Library:Create("TextButton", {
            AnchorPoint = Vector2.new(1, 1);
            AutoButtonColor = false;
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -2, 1, -2);
            Size = UDim2.fromOffset(16, 16);
            Text = "";
            TextTransparency = 1;
            ZIndex = 206;
            Parent = Inner;
        })

        do
            local GripIcon = Library:GetCustomIcon("move-diagonal")
            if GripIcon then
                local Icon = Library:Create("ImageLabel", {
                    BackgroundTransparency = 1;
                    Size = UDim2.fromScale(0.7, 0.7);
                    Position = UDim2.fromScale(0.3, 0.3);
                    Image = GripIcon.Url;
                    ImageRectOffset = GripIcon.ImageRectOffset;
                    ImageRectSize = GripIcon.ImageRectSize;
                    ImageColor3 = Library.OutlineColor;
                    ZIndex = 207;
                    Parent = ResizeGrip;
                })

                Library:AddToRegistry(Icon, { ImageColor3 = "OutlineColor" })
            elseif Library.Font then
                ResizeGrip.Text = "//"
                ResizeGrip.Font = Library.Font
                ResizeGrip.TextColor3 = Library.OutlineColor
                ResizeGrip.TextSize = 12
                ResizeGrip.TextTransparency = 0
                ResizeGrip.TextXAlignment = Enum.TextXAlignment.Right
                ResizeGrip.TextYAlignment = Enum.TextYAlignment.Bottom
                Library:ApplyTextStroke(ResizeGrip)
                Library:AddToRegistry(ResizeGrip, { TextColor3 = "OutlineColor" })
            end
        end

        local function CreateHeaderButton(FallbackText, IconName, XOffset)
            local Button = Library:Create("TextButton", {
                AnchorPoint = Vector2.new(1, 0);
                AutoButtonColor = false;
                BackgroundTransparency = 1;
                Position = UDim2.new(1, XOffset, 0, 2);
                Size = UDim2.fromOffset(18, 18);
                Text = FallbackText;
                Font = Library.Font;
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                ZIndex = 205;
                Parent = TitleBar;
            })

            Library:ApplyTextStroke(Button)
            Library:AddToRegistry(Button, { TextColor3 = "FontColor" })

            local ButtonIcon = Library:GetCustomIcon(IconName)
            if ButtonIcon then
                Button.Text = ""

                local Icon = Library:Create("ImageLabel", {
                    BackgroundTransparency = 1;
                    Size = UDim2.fromScale(0.72, 0.72);
                    Position = UDim2.fromScale(0.14, 0.14);
                    Image = ButtonIcon.Url;
                    ImageRectOffset = ButtonIcon.ImageRectOffset;
                    ImageRectSize = ButtonIcon.ImageRectSize;
                    ImageColor3 = Library.IconColor;
                    ZIndex = 206;
                    Parent = Button;
                })

                Library:AddToRegistry(Icon, { ImageColor3 = "IconColor" })
            end

            Library:OnHighlight(Button, Button,
                { TextColor3 = "AccentColor" },
                { TextColor3 = "FontColor" }
            )

            table.insert(Library.DragBlockers, Button)

            return Button
        end

        local CloseButton = CreateHeaderButton("X", "x", -3)
        local SettingsButton = Library:CreateSettingsWheelButton(TitleBar, {
            Position = UDim2.new(1, -23, 0, 2);
            Size = UDim2.fromOffset(18, 18);
            ZIndex = 205;
        })

        -- Settings panel
        local SettingsOuter = Library:Create("Frame", {
            AnchorPoint = Vector2.new(1, 0);
            Position = UDim2.new(1, -3, 0, 22);
            Size = UDim2.fromOffset(190, 210);
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Visible = false;
            ZIndex = 210;
            Parent = Inner;
        })

        SettingsOuter:SetAttribute("LinoriaSolid", true)

        local SettingsInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.fromScale(1, 1);
            ZIndex = 211;
            Parent = SettingsOuter;
        })

        Library:AddToRegistry(SettingsInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Padding = UDim.new(0, 2);
            Parent = SettingsInner;
        })

        Library:Create("UIPadding", {
            PaddingTop = UDim.new(0, 3);
            PaddingBottom = UDim.new(0, 3);
            PaddingLeft = UDim.new(0, 3);
            PaddingRight = UDim.new(0, 3);
            Parent = SettingsInner;
        })

        local SettingOrder = 0
        local function NextOrder()
            SettingOrder = SettingOrder + 1
            return SettingOrder
        end

        local SettingRefreshes = {}

        local function CreateSettingRow(Text, GetValue, OnClick)
            local Row = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Middle;
                LayoutOrder = NextOrder();
                Size = UDim2.new(1, 0, 0, 18);
                Text = "";
                ZIndex = 212;
                Parent = SettingsInner;
            })

            Library:AddToRegistry(Row, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            local Label = Library:CreateLabel({
                Position = UDim2.fromOffset(22, 0);
                Size = UDim2.new(1, -26, 1, 0);
                Text = Text;
                TextSize = 13;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 213;
                Parent = Row;
            })

            local Box = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5);
                Position = UDim2.fromOffset(4, 9);
                Size = UDim2.fromOffset(12, 12);
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                ZIndex = 214;
                Parent = Row;
            })

            Library:AddToRegistry(Box, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            local Fill = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromScale(0.6, 0.6);
                BackgroundColor3 = Library.AccentColor;
                BackgroundTransparency = GetValue() and 0 or 1;
                BorderSizePixel = 0;
                ZIndex = 215;
                Parent = Box;
            })

            Library:AddToRegistry(Fill, { BackgroundColor3 = "AccentColor" })

            local function RefreshRow()
                Fill.BackgroundTransparency = GetValue() and 0 or 1
            end

            SettingRefreshes[#SettingRefreshes + 1] = RefreshRow

            Row.MouseButton1Click:Connect(function()
                OnClick()
                RefreshRow()
            end)

            return Row, Label
        end

        local ListeningForKey = false

        CreateSettingRow("Visible if menu closed", function()
            return Popout.ShowWhenMenuClosed
        end, function()
            Popout.ShowWhenMenuClosed = not Popout.ShowWhenMenuClosed
            Popout:UpdateVisibility()
            Popout:Save()
        end)

        --// Show this pop-out only when a specific tab is open (dropdown) \\--
        do
            local TabRow = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Middle;
                LayoutOrder = NextOrder();
                Size = UDim2.new(1, 0, 0, 18);
                Font = Library.Font;
                Text = "Show on tab: Any";
                TextColor3 = Library.FontColor;
                TextSize = 13;
                ZIndex = 212;
                Parent = SettingsInner;
            })

            Library:ApplyTextStroke(TabRow)
            Library:AddToRegistry(TabRow, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
                TextColor3 = "FontColor";
            })

            local TabList = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 0, 1, 2);
                Size = UDim2.new(1, 0, 0, 0);
                Visible = false;
                ZIndex = 215;
                Parent = TabRow;
            })

            Library:AddToRegistry(TabList, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabList;
            })

            local function TabNames()
                local Names = { "Any" }
                if Library.Window and Library.Window.Tabs then
                    for Name, _ in next, Library.Window.Tabs do
                        Names[#Names + 1] = Name
                    end
                end
                return Names
            end

            local function UpdateTabRow()
                local Current = Popout.ShowWhenTab
                if type(Current) ~= "string" or Current == "" then
                    Current = "Any"
                end

                TabRow.Text = "Show on tab: " .. Current
            end

            local function RebuildTabList()
                for _, Child in next, TabList:GetChildren() do
                    if Child:IsA("GuiObject") and not Child:IsA("UIListLayout") then
                        Child:Destroy()
                    end
                end

                local Names = TabNames()
                local Count = 0

                for _, Name in next, Names do
                    Count = Count + 1

                    local Option = Library:Create("TextButton", {
                        AutoButtonColor = false;
                        BackgroundColor3 = Library.MainColor;
                        BorderColor3 = Library.OutlineColor;
                        BorderMode = Enum.BorderMode.Middle;
                        Size = UDim2.new(1, 0, 0, 18);
                        Font = Library.Font;
                        Text = Name;
                        TextColor3 = Library.FontColor;
                        TextSize = 13;
                        ZIndex = 216;
                        Parent = TabList;
                    })

                    Library:ApplyTextStroke(Option)
                    Library:AddToRegistry(Option, {
                        BackgroundColor3 = "MainColor";
                        BorderColor3 = "OutlineColor";
                        TextColor3 = "FontColor";
                    })

                    Option.MouseButton1Click:Connect(function()
                        if Name == "Any" then
                            Popout.ShowWhenTab = nil
                        else
                            Popout.ShowWhenTab = Name
                        end

                        UpdateTabRow()
                        Popout:UpdateVisibility()
                        Popout:Save()
                        TabList.Visible = false
                    end)
                end

                TabList.Size = UDim2.new(1, 0, 0, Count * 18)
            end

            UpdateTabRow()
            RebuildTabList()
            Popout.SyncTabRow = UpdateTabRow

            TabRow.MouseButton1Click:Connect(function()
                TabList.Visible = not TabList.Visible

                if TabList.Visible then
                    RebuildTabList()
                    if type(Library.BringToFront) == "function" then
                        pcall(function()
                            Library:BringToFront(TabList, 1000)
                        end)
                    end
                end
            end)
        end

        CreateSettingRow("Resizable", function()
            return Popout.Resizable
        end, function()
            Popout.Resizable = not Popout.Resizable
            Popout:Save()
        end)

        CreateSettingRow("Lock position", function()
            return Popout.Locked
        end, function()
            Popout.Locked = not Popout.Locked
            Popout:Save()
        end)

        local _, KeybindLabel = CreateSettingRow("", function()
            return ListeningForKey
        end, function()
            ListeningForKey = not ListeningForKey
            KeybindLabel.Text = ListeningForKey and "Keybind: press a key..." or ("Keybind: " .. (Popout.Keybind or "None"))
        end)

        KeybindLabel.Text = "Keybind: " .. (Popout.Keybind or "None")

        --// Per-popout transparency, dragged from 0% to 100% \\--
        do
            local TransparencyLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 14);
                Text = "Transparency: 0%";
                TextSize = 13;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 213;
                LayoutOrder = NextOrder();
                Parent = SettingsInner;
            })

            local Track = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                LayoutOrder = NextOrder();
                Size = UDim2.new(1, 0, 0, 12);
                Text = "";
                ZIndex = 212;
                Parent = SettingsInner;
            })

            Library:AddToRegistry(Track, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            local Fill = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(0, 0, 1, 0);
                ZIndex = 213;
                Parent = Track;
            })

            Library:AddToRegistry(Fill, { BackgroundColor3 = "AccentColor" })

            local function UpdateTransparencySlider()
                local Value = math.clamp(tonumber(Popout.Transparency) or 0, 0, 1)
                TransparencyLabel.Text = string.format("Transparency: %d%%", math.floor(Value * 100 + 0.5))
                Fill.Size = UDim2.new(Value, 0, 1, 0)
            end

            Popout.SyncTransparencyRow = UpdateTransparencySlider

            local function ApplyFromMouse()
                local Width = math.max(Track.AbsoluteSize.X, 1)
                local Alpha = math.clamp((Mouse.X - Track.AbsolutePosition.X) / Width, 0, 1)
                Popout.TransparencyCustom = true
                Popout:SetTransparency(Alpha)
                UpdateTransparencySlider()
            end

            Track.InputBegan:Connect(function(Input)
                if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end

                ApplyFromMouse()

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    ApplyFromMouse()
                    RunService.RenderStepped:Wait()
                end

                Popout:Save()
            end)

            UpdateTransparencySlider()
        end

        do
            local ResetRow = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Middle;
                LayoutOrder = NextOrder();
                Size = UDim2.new(1, 0, 0, 18);
                Font = Library.Font;
                Text = "Reset position & size";
                TextColor3 = Library.FontColor;
                TextSize = 13;
                ZIndex = 212;
                Parent = SettingsInner;
            })

            Library:ApplyTextStroke(ResetRow)
            Library:AddToRegistry(ResetRow, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
                TextColor3 = "FontColor";
            })

            ResetRow.MouseButton1Click:Connect(function()
                Outer.Position = Popout.DefaultPosition
                Outer.Size = Popout.DefaultSize
                Popout:Resize()
                Popout:Save()
            end)
        end

        -- Core behaviour
        function Popout:GetLayout()
            return {
                Position = { Outer.Position.X.Scale, Outer.Position.X.Offset, Outer.Position.Y.Scale, Outer.Position.Y.Offset };
                Size = { Outer.Size.X.Offset, Outer.Size.Y.Offset };
                Visible = Popout.Visible;
                ShowWhenMenuClosed = Popout.ShowWhenMenuClosed;
                ShowWhenTab = Popout.ShowWhenTab;
                Keybind = Popout.Keybind;
                Transparency = Popout.Transparency;
                Resizable = Popout.Resizable;
                Locked = Popout.Locked;
            }
        end

        -- Global ZIndex draws a child behind its parent. The window fill sits
        -- at 201, and new rows are created around 5, so an opaque popout hides
        -- its own text until something raises the content.
        local function RaisePopoutContent()
            if type(Library.BringToFront) ~= "function" then
                return
            end

            Library:BringToFront(Content, 300)
            Library:BringToFront(TitleBar, 400)
            Library:BringToFront(SettingsOuter, 500)
        end

        Content.ChildAdded:Connect(function()
            RaisePopoutContent()
        end)

        function Popout:Resize()
            local Total = 0

            for _, Element in next, Content:GetChildren() do
                if (not Element:IsA("UIListLayout")) and Element.Visible then
                    Total = Total + Element.Size.Y.Offset
                end
            end

            Content.CanvasSize = UDim2.new(0, 0, 0, Total + 10)
            RaisePopoutContent()
        end

        function Popout:UpdateVisibility()
            if Popout.Destroyed then
                return
            end

            local Show = Popout.Visible

            if not Popout.ShowWhenMenuClosed and Library.Toggled ~= true then
                Show = false
            end

            --// Only show when a specific tab is active (if set) \\--
            if Show and type(Popout.ShowWhenTab) == "string" and Popout.ShowWhenTab ~= "" then
                if Library.ActiveTab ~= Popout.ShowWhenTab then
                    Show = false
                end
            end

            Outer.Visible = Show and true or false

            if not Outer.Visible then
                SettingsOuter.Visible = false
            end
        end

        function Popout:Save()
            Library:SavePopouts()
        end

        function Popout:ApplyLayout(Saved)
            if typeof(Saved) ~= "table" then
                return
            end

            local Position = Saved.Position
            local Size = Saved.Size

            if typeof(Position) == "table" and #Position >= 4 then
                Outer.Position = UDim2.new(Position[1], Position[2], Position[3], Position[4])
            end

            if typeof(Size) == "table" and #Size >= 2 then
                Outer.Size = UDim2.fromOffset(Size[1], Size[2])
                Popout.HasSavedSize = true
            end

            if typeof(Saved.ShowWhenMenuClosed) == "boolean" then
                Popout.ShowWhenMenuClosed = Saved.ShowWhenMenuClosed
            end

            if typeof(Saved.ShowWhenTab) == "string" and Saved.ShowWhenTab ~= "" then
                Popout.ShowWhenTab = Saved.ShowWhenTab
            else
                Popout.ShowWhenTab = nil
            end

            if typeof(Saved.Keybind) == "string" and Saved.Keybind ~= "" and Saved.Keybind ~= "None" then
                Popout.Keybind = Saved.Keybind
            else
                Popout.Keybind = nil
            end

            if typeof(Saved.Transparency) == "number" then
                -- SetTransparency is defined further down. Keep the number
                -- either way so the apply after that definition still runs.
                Popout.Transparency = math.clamp(Saved.Transparency, 0, 1)
                Popout.TransparencyCustom = true

                if type(Popout.SetTransparency) == "function" then
                    Popout:SetTransparency(Popout.Transparency)
                end
            end

            if typeof(Saved.Resizable) == "boolean" then
                Popout.Resizable = Saved.Resizable
            end

            if typeof(Saved.Locked) == "boolean" then
                Popout.Locked = Saved.Locked
            end

            --// Only apply Visible if the popout is not driven by a toggle \\--
            if typeof(Saved.Visible) == "boolean" and not Popout.LinkedToggle then
                Popout.Visible = Saved.Visible
            end

            if type(Popout.SyncSettings) == "function" then
                Popout:SyncSettings()
            else
                Popout:UpdateVisibility()
            end
        end

        function Popout:SyncSettings()
            for _, Refresh in ipairs(SettingRefreshes) do
                Refresh()
            end

            if type(Popout.SyncTabRow) == "function" then
                Popout.SyncTabRow()
            end

            if type(Popout.SyncTransparencyRow) == "function" then
                Popout.SyncTransparencyRow()
            end

            KeybindLabel.Text = ListeningForKey and "Keybind: press a key..." or ("Keybind: " .. (Popout.Keybind or "None"))
            Popout:UpdateVisibility()
        end

        Popout.DefaultPosition = Outer.Position
        Popout.DefaultSize = Outer.Size

        if Saved then
            Popout:ApplyLayout(Saved)
            pcall(function() Library:Notify("Restored layout: " .. tostring(Popout.Name), 2) end)
        end

        function Popout:SetVisible(Value)
            if Popout.Destroyed then
                return
            end

            Popout.Visible = Value and true or false
            Popout:UpdateVisibility()

            if Popout.LinkedToggle and Popout.LinkedToggle.SetValue and Popout.LinkedToggle.Value ~= Popout.Visible then
                Popout.LinkedToggle:SetValue(Popout.Visible)
            end

            if Popout.OnChanged then
                Library:SafeCallback(Popout.OnChanged, Popout.Visible)
            end

            Popout:Save()
        end

        function Popout:ToggleVisibility()
            Popout:SetVisible(not Popout.Visible)
        end

        function Popout:OnChanged(Func)
            Popout.OnChanged = Func
        end

        function Popout:LinkToggle(Toggle)
            Popout.LinkedToggle = Toggle

            --// Chain onto the existing OnChanged handler instead of replacing
            --// it, so a callback registered before this isn't lost. \\--
            local PreviousChanged = Toggle.Changed

            Toggle:OnChanged(function(Value, ...)
                if type(PreviousChanged) == "function" then
                    pcall(PreviousChanged, Value, ...)
                end

                Popout.Visible = Value and true or false
                Popout:UpdateVisibility()

                if Popout.OnChanged then
                    Library:SafeCallback(Popout.OnChanged, Popout.Visible)
                end

                Popout:Save()
            end)

            if typeof(Toggle.Value) == "boolean" then
                Popout.Visible = Toggle.Value
                Popout:UpdateVisibility()
            end

            return Popout
        end


        function Popout:Destroy()
            Popout.Destroyed = true

            for Idx = #Library.Popouts, 1, -1 do
                if Library.Popouts[Idx] == Popout then
                    table.remove(Library.Popouts, Idx)
                end
            end

            Library.PopoutFrames[Outer] = nil
            Outer:Destroy()
        end

        CloseButton.MouseButton1Click:Connect(function()
            Popout:SetVisible(false)
        end)

        local function PlaceSettings()
            if SettingsOuter.Visible then
                Library:PlacePopupBeside(SettingsOuter, Outer)
            end
        end

        SettingsButton.MouseButton1Click:Connect(function()
            SettingsOuter.Visible = not SettingsOuter.Visible
            PlaceSettings()
        end)

        Outer:GetPropertyChangedSignal("Position"):Connect(PlaceSettings)
        Outer:GetPropertyChangedSignal("Size"):Connect(PlaceSettings)

        -- Dragging
        local Dragging = false
        local DragStartMouse, DragStartAbsolute

        TitleBar.InputBegan:Connect(function(Input)
            if Popout.Locked or Library:IsOverDragBlocker(Input) then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Dragging = true
                DragStartMouse = Vector2.new(Input.Position.X, Input.Position.Y)
                DragStartAbsolute = Outer.AbsolutePosition
            end
        end)

        -- Resizing
        local Resizing = false
        local ResizeStartMouse, ResizeStartSize, ResizeStartAbsolute

        ResizeGrip.InputBegan:Connect(function(Input)
            if not Popout.Resizable then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Resizing = true
                ResizeStartMouse = Vector2.new(Input.Position.X, Input.Position.Y)
                ResizeStartSize = Vector2.new(Outer.AbsoluteSize.X, Outer.AbsoluteSize.Y)
                ResizeStartAbsolute = Outer.AbsolutePosition
            end
        end)

        Library:GiveSignal(InputService.InputChanged:Connect(function(Input)
            if Popout.Destroyed then
                return
            end

            if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            if Dragging then
                local Delta = Vector2.new(Input.Position.X, Input.Position.Y) - DragStartMouse
                local Size = Outer.AbsoluteSize
                local Snapped = Library:SnapRect(Outer, {
                    Left = DragStartAbsolute.X + Delta.X;
                    Top = DragStartAbsolute.Y + Delta.Y;
                    Width = Size.X;
                    Height = Size.Y;
                }, DragSnap)
                Library:PlaceFrameRect(Outer, Snapped, false)
            elseif Resizing then
                local Delta = Vector2.new(Input.Position.X, Input.Position.Y) - ResizeStartMouse
                local NewW = math.max(ResizeStartSize.X + Delta.X, 180 * DPIScale)
                local NewH = math.max(ResizeStartSize.Y + Delta.Y, 120 * DPIScale)
                local Snapped = Library:SnapRect(Outer, {
                    Left = ResizeStartAbsolute.X;
                    Top = ResizeStartAbsolute.Y;
                    Width = NewW;
                    Height = NewH;
                }, { Right = true, Bottom = true })
                Snapped.Width = math.max(Snapped.Width, 180 * DPIScale)
                Snapped.Height = math.max(Snapped.Height, 120 * DPIScale)
                Library:PlaceFrameRect(Outer, Snapped, true)
                Popout:Resize()
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if Popout.Destroyed then
                return
            end

            if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            if Dragging then
                Dragging = false
                Library:HideAlignGuides()
                Popout:Save()
            elseif Resizing then
                Resizing = false
                Library:HideAlignGuides()
                Popout.HasSavedSize = true
                Popout:Resize()
                Popout:Save()
            end
        end))

        -- Keybind
        Library:GiveSignal(InputService.InputBegan:Connect(function(Input, GameProcessed)
            if GameProcessed or Library.Unloaded or Popout.Destroyed then
                return
            end

            if Input.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end

            if InputService:GetFocusedTextBox() then
                return
            end

            if ListeningForKey then
                local KeyName = Input.KeyCode.Name
                Popout.Keybind = (Popout.Keybind ~= KeyName) and KeyName or nil
                ListeningForKey = false
                KeybindLabel.Text = "Keybind: " .. (Popout.Keybind or "None")
                Popout:Save()
                return
            end

            if Popout.Keybind and Input.KeyCode.Name == Popout.Keybind then
                Popout:SetVisible(not Popout.Visible)
            end
        end))

        function Popout:SetKeybind(Key)
            Popout.Keybind = typeof(Key) == "string" and Key or nil
            KeybindLabel.Text = "Keybind: " .. (Popout.Keybind or "None")
            Popout:Save()
            return Popout
        end


        --// Individual background transparency for this pop-out (0 = opaque, 1 = invisible)
        function Popout:SetTransparency(Value)
            Popout.Transparency = typeof(Value) == "number" and math.clamp(Value, 0, 1) or 0

            local function TransparencyAppliesTo(Inst)
                if Inst == SettingsOuter or Inst:IsDescendantOf(SettingsOuter) then
                    return false
                end

                -- Fade the window chrome only. Fading mirrored controls in the
                -- content scroll area washes them out with a grey veil.
                if typeof(Content) == "Instance" and (Inst == Content or Inst:IsDescendantOf(Content)) then
                    return false
                end

                return true
            end

            local function Apply(Inst)
                if not Inst:IsA("GuiObject") or not TransparencyAppliesTo(Inst) then
                    return
                end

                -- Store the original background transparency once, so we can
                -- restore it (and never push a fully-transparent element above
                -- its intended value) when the transparency changes.
                local Original = Inst:GetAttribute("OrigBgTrans")
                if Original == nil then
                    Original = Inst.BackgroundTransparency
                    Inst:SetAttribute("OrigBgTrans", Original)
                end

                Inst.BackgroundTransparency = math.max(Original, Popout.Transparency)
            end

            if typeof(Outer) == "Instance" then
                Apply(Outer)

                for _, Desc in next, Outer:GetDescendants() do
                    Apply(Desc)
                end
            end

            return Popout
        end


        --// Rows (favorites, popped-out controls) are parented after this
        --// window is built. Give them the same background transparency. \\--
        if not Popout._TransparencyBound then
            Popout._TransparencyBound = true

            Outer.DescendantAdded:Connect(function(Inst)
                if Popout.Destroyed or typeof(Inst) ~= "Instance" or not Inst:IsA("GuiObject") then
                    return
                end

                if Inst == SettingsOuter or Inst:IsDescendantOf(SettingsOuter) then
                    return
                end

                if typeof(Content) == "Instance" and (Inst == Content or Inst:IsDescendantOf(Content)) then
                    return
                end

                local Amount = tonumber(Popout.Transparency) or 0
                local Original = Inst:GetAttribute("OrigBgTrans")

                if typeof(Original) ~= "number" then
                    Original = Inst.BackgroundTransparency
                    Inst:SetAttribute("OrigBgTrans", Original)
                end

                Inst.BackgroundTransparency = math.max(Original, Amount)
            end)
        end

        --// ApplyLayout runs before SetTransparency exists, so the saved
        --// number is stored on the popout and applied here. \\--
        if Saved and typeof(Saved.Transparency) == "number" then
            Popout.TransparencyCustom = true
            Popout:SetTransparency(Saved.Transparency)

            if type(Popout.SyncTransparencyRow) == "function" then
                Popout.SyncTransparencyRow()
            end
        else
            Popout:SetTransparency(Popout.Transparency or 0)
        end

        Popout.Outer = Outer
        Popout.Inner = Inner
        Popout.Content = Content
        Popout.Container = Content
        Popout.TitleBar = TitleBar
        Popout.SettingsPanel = SettingsOuter

        setmetatable(Popout, BaseGroupbox)

        Popout:Resize()

        table.insert(Library.Popouts, Popout)
        Library.PopoutFrames[Outer] = Popout

        if Info.Contents then
            Library:SafeCallback(Info.Contents, Popout)
        end

        Popout:UpdateVisibility()

        return Popout
    end

    function Library:GetPopout(Name)
        for _, Popout in ipairs(Library.Popouts) do
            if Popout.Name == Name then
                return Popout
            end
        end

        return nil
    end
end

--// Keybinds UI \\--
do
    local KeybindOuter = Library:Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5);
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.new(0, 210, 0, 20);
        Visible = false;
        ZIndex = 100;
        Parent = ScreenGui;
    })

    Library:AddToRegistry(KeybindOuter, { BackgroundColor3 = "BackgroundColor" })

    local KeybindInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = KeybindOuter;
    })

    Library:AddToRegistry(KeybindInner, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
    }, true)

    local ColorFrame = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 2);
        ZIndex = 102;
        Parent = KeybindInner;
    })

    Library:AddToRegistry(ColorFrame, {
        BackgroundColor3 = "AccentColor";
    }, true)

    local _KeybindLabel = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 20);
        Position = UDim2.fromOffset(5, 2),
        TextXAlignment = Enum.TextXAlignment.Left,

        Text = "Keybinds";
        ZIndex = 104;
        Parent = KeybindInner;
    })
    Library:MakeDraggable(KeybindOuter)

    local KeybindContainer = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, -20);
        Position = UDim2.new(0, 0, 0, 20);
        ZIndex = 1;
        Parent = KeybindInner;
    })

    Library:Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = KeybindContainer;
    })

    Library:Create("UIPadding", {
        PaddingLeft = UDim.new(0, 5),
        Parent = KeybindContainer,
    })

    Library.KeybindFrame = KeybindOuter
    Library.KeybindContainer = KeybindContainer
    Library.KeybindInner = KeybindInner
    KeybindOuter:SetAttribute("LinoriaTransparencyOwner", true)
    Library:MakeDraggable(KeybindOuter)

    --// Keybind filters popup (opened with the little settings wheel) \\--
    local KeybindSettingsOpen = false

    --// Refresh callbacks for the settings popup so we can re-render the
    --// checkboxes/labels once the saved filter values are loaded \\--
    local KeybindSettingsRefreshers = {}

    local SettingsPopup = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        AnchorPoint = Vector2.new(1, 0);
        Position = UDim2.new(1, -2, 0, 21);
        Size = UDim2.new(0, 158, 0, 122);
        Visible = false;
        ZIndex = 300;
        Parent = KeybindInner;
    })

    SettingsPopup:SetAttribute("LinoriaSolid", true)

    Library:AddToRegistry(SettingsPopup, {
        BackgroundColor3 = "BackgroundColor";
        BorderColor3 = "OutlineColor";
    }, true)

    local SettingsStrip = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 2);
        ZIndex = 301;
        Parent = SettingsPopup;
    })

    Library:AddToRegistry(SettingsStrip, { BackgroundColor3 = "AccentColor" }, true)

    Library:CreateLabel({
        BackgroundTransparency = 1;
        Position = UDim2.fromOffset(6, 4);
        Size = UDim2.new(1, -12, 0, 16);
        TextSize = 14;
        Text = "Keybind Filter";
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 302;
        Parent = SettingsPopup;
    })

    local function AddKeybindFilterRow(Text, Order, Setter, Getter)
        local Row = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(6, 22 + (Order * 18));
            Size = UDim2.new(1, -12, 0, 16);
            ZIndex = 302;
            Parent = SettingsPopup;
        })

        local BoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 13, 0, 13);
            Position = UDim2.new(0, 0, 0, 1);
            ZIndex = 303;
            Parent = Row;
        })

        Library:AddToRegistry(BoxOuter, { BorderColor3 = "Black" })

        local BoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 304;
            Parent = BoxOuter;
        })

        Library:AddToRegistry(BoxInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local RowLabel = Library:CreateLabel({
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(19, -1);
            Size = UDim2.new(1, -19, 1, 0);
            TextSize = 14;
            Text = Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 304;
            Parent = Row;
        })

        local Region = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 305;
            Parent = Row;
        })

        Library:OnHighlight(Region, BoxOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return true
            end
        )

        local function Refresh()
            local On = Getter()

            BoxInner.BackgroundColor3 = On and Library.AccentColor or Library.MainColor
            BoxInner.BorderColor3 = On and Library.AccentColorDark or Library.OutlineColor
            RowLabel.TextColor3 = On and Library.AccentColor or Library.FontColor

            Library.RegistryMap[BoxInner].Properties.BackgroundColor3 = On and "AccentColor" or "MainColor"
            Library.RegistryMap[BoxInner].Properties.BorderColor3 = On and "AccentColorDark" or "OutlineColor"
            Library.RegistryMap[RowLabel].Properties.TextColor3 = On and "AccentColor" or "FontColor"
        end

        Library:GiveSignal(Region.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                Setter(not Getter())
                Refresh()
                Library:RefreshKeybindList()
            end
        end))

        table.insert(KeybindSettingsRefreshers, Refresh)

        Refresh()
    end

    AddKeybindFilterRow("Show bound only", 0,
        function(Value)
            Library.KeybindFilters.ShowBoundOnly = Value
            Library:SaveKeybindFilters()
        end,
        function() return Library.KeybindFilters.ShowBoundOnly end
    )

    AddKeybindFilterRow("Show enabled only", 1,
        function(Value)
            Library.KeybindFilters.ShowEnabledOnly = Value
            Library:SaveKeybindFilters()
        end,
        function() return Library.KeybindFilters.ShowEnabledOnly end
    )

    AddKeybindFilterRow("Lock position", 2,
        function(Value)
            Library.KeybindFilters.KeybindLocked = Value == true
            if Library.KeybindFrame then
                Library.KeybindFrame:SetAttribute("PositionLocked", Value == true)
            end
            Library:SaveKeybindFilters()
        end,
        function() return Library.KeybindFilters.KeybindLocked == true end
    )

    --// Same drag slider the other popouts use. Stays in sync with the options slider. \\--
    do
        local TransparencyLabel = Library:CreateLabel({
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(6, 22 + (3 * 18));
            Size = UDim2.new(1, -12, 0, 14);
            Text = "Transparency: 0%";
            TextSize = 13;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 302;
            Parent = SettingsPopup;
        })

        local Track = Library:Create("TextButton", {
            AutoButtonColor = false;
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Position = UDim2.fromOffset(6, 22 + (3 * 18) + 16);
            Size = UDim2.new(1, -12, 0, 12);
            Text = "";
            ZIndex = 302;
            Parent = SettingsPopup;
        })

        Library:AddToRegistry(Track, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local Fill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 303;
            Parent = Track;
        })

        Library:AddToRegistry(Fill, { BackgroundColor3 = "AccentColor" })

        local function UpdateTransRow()
            local Value = math.clamp(tonumber(Library.KeybindTransparency) or 0, 0, 1)
            TransparencyLabel.Text = string.format("Transparency: %d%%", math.floor(Value * 100 + 0.5))
            Fill.Size = UDim2.new(Value, 0, 1, 0)
        end

        local function ApplyFromMouse()
            local Width = math.max(Track.AbsoluteSize.X, 1)
            local Alpha = math.clamp((Mouse.X - Track.AbsolutePosition.X) / Width, 0, 1)

            if type(Library.SetKeybindTransparency) == "function" then
                Library:SetKeybindTransparency(Alpha, true)
            end
        end

        Track.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            ApplyFromMouse()

            while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                ApplyFromMouse()
                RunService.RenderStepped:Wait()
            end

            if type(Library.SetKeybindTransparency) == "function" then
                Library:SetKeybindTransparency(Library.KeybindTransparency or 0)
            end
        end)

        table.insert(KeybindSettingsRefreshers, UpdateTransRow)

        UpdateTransRow()
    end

    --// Re-renders the keybind settings popup from the CURRENT
    --// Library.KeybindFilters values (used after saved filters are loaded) \\--
    function Library:RefreshKeybindSettingsUI()
        for _, Func in next, KeybindSettingsRefreshers do
            if type(Func) == "function" then
                pcall(Func)
            end
        end
    end

    --// One writer for keybind-menu transparency so the popup label, the frame,
    --// and the options slider all show the same value. \\--
    function Library:SetKeybindTransparency(Value, SkipSave)
        Value = tonumber(Value)

        if Value == nil then
            return
        end

        Value = math.clamp(Value, 0, 1)
        Library.KeybindTransparency = Value

        if Library.KeybindFrame then
            Library.KeybindFrame.BackgroundTransparency = Value
        end

        if Library.KeybindInner then
            Library.KeybindInner.BackgroundTransparency = Value
        end

        if type(Library.RefreshKeybindSettingsUI) == "function" then
            Library:RefreshKeybindSettingsUI()
        end

        local Slider = Options and Options.Options_KeybindTransparency
        local Percent = math.floor(Value * 100 + 0.5)

        if type(Slider) == "table" and Slider.Value ~= Percent and type(Slider.Display) == "function" then
            Slider.Value = Percent
            Slider:Display()
        end

        if SkipSave ~= true and type(Library.SaveKeybindFilters) == "function" then
            Library:SaveKeybindFilters()
        end
    end

    --// Settings wheel â€” shared helper so it matches the popout/window wheels \\--
    local SettingsButton = Library:CreateSettingsWheelButton(KeybindInner, {
        AnchorPoint = Vector2.new(0, 0);
        Position = UDim2.new(1, -21, 0, 1);
        Size = UDim2.fromOffset(18, 18);
        ZIndex = 106;
    })

    table.insert(Library.DragBlockers, SettingsButton)
    table.insert(Library.DragBlockers, SettingsPopup)

    local function SetKeybindSettingsOpen(Open)
        KeybindSettingsOpen = Open
        SettingsPopup.Visible = Open

        if Open then
            Library:PlacePopupBeside(SettingsPopup, KeybindOuter)
            if type(Library.RefreshKeybindSettingsUI) == "function" then
                Library:RefreshKeybindSettingsUI()
            end
        end
    end

    KeybindOuter:GetPropertyChangedSignal("Position"):Connect(function()
        if KeybindSettingsOpen then
            Library:PlacePopupBeside(SettingsPopup, KeybindOuter)
        end
    end)

    SettingsButton.MouseButton1Click:Connect(function()
        if Library.Unloaded then
            return
        end

        SetKeybindSettingsOpen(not KeybindSettingsOpen)
    end)

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
        if Library.Unloaded then
            return
        end

        if KeybindSettingsOpen and Input.UserInputType == Enum.UserInputType.MouseButton1 then
            if not Library:MouseIsOverFrame(SettingsPopup, Input) and not Library:MouseIsOverFrame(SettingsButton, Input) then
                SetKeybindSettingsOpen(false)
            end
        end
    end))

    --// Recalculates the keybind menu size based on the entries that are currently visible \\--
    function Library:UpdateKeybindFrameSize()
        if not Library.KeybindContainer or not Library.KeybindFrame then
            return
        end

        local YSize = 0
        local XSize = 0

        for _, Frame in next, Library.KeybindContainer:GetChildren() do
            if Frame:IsA("Frame") and Frame.Visible then
                YSize = YSize + 18

                local Label = Frame:FindFirstChild("TextLabel", true)
                if Label then
                    local LabelSize = Label.TextBounds.X + 20
                    if LabelSize > XSize then
                        XSize = LabelSize
                    end
                end
            end
        end

        Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 10, 220), 0, (YSize + 23 + 6) * DPIScale)
    end

    --// Re-applies the "show bound only" / "show enabled only" filters to every keybind \\--
    function Library:RefreshKeybindList()
        for _, Option in next, Options do
            if type(Option) == "table" and Option.Type == "KeyPicker" and Option.KeybindToggle then
                Option.KeybindToggle:SetVisibility(Option:ShouldShowInKeybinds())
            end
        end

        Library:UpdateKeybindFrameSize()
    end

    --// Re-applies the current values of every element to its on-screen controls.
    --// Called when the menu (re)opens so toggles/sliders/keybind rows always
    --// show their real state (e.g. after autoload or keybind-only changes). \\--
    function Library:ResyncMenuElements()
        for _, Element in next, Toggles do
            if type(Element) == "table" and type(Element.Display) == "function" then
                pcall(function()
                    Element:Display()
                end)
            end
        end

        for _, Option in next, Options do
            if type(Option) == "table" then
                if Option.Type == "KeyPicker" then
                    if type(Option.Update) == "function" then
                        pcall(function()
                            Option:Update()
                        end)
                    end

                elseif Option.Type == "Slider" and type(Option.Display) == "function" then
                    pcall(function()
                        Option:Display()
                    end)

                elseif Option.Type == "Dropdown" and type(Option.Display) == "function" then
                    pcall(function()
                        Option:Display()
                    end)

                elseif Option.Type == "Toggle" and type(Option.Display) == "function" then
                    pcall(function()
                        Option:Display()
                    end)
                end
            end
        end
    end

    --// Keybind filter persistence (per script, survives rejoins) \\--
    local FilterHttp = game:GetService("HttpService")

    --// Legacy workspace-root file (kept only for reading, so existing filter
    --// settings survive until the script saves its own per-script file) \\--
    local LegacyFilterSaveFile = "library_keybindfilters.json"

    local function GetFilterSaveFile()
        return Library:GetLibrarySettingsFolder() .. "/keybindfilters.json"
    end

    --// true/false if this keybind was saved, nil if this file has no opinion.
    --// Flag name wins. Display text is only used for older saves, and only
    --// when that text belongs to a single keybind. \\--
    function Library:GetSavedKeybindHidden(Idx, Text)
        local Hidden = Library.KeybindFilters and Library.KeybindFilters.HiddenKeybinds

        if type(Hidden) ~= "table" then
            return nil
        end

        if Idx ~= nil then
            local ByIdx = Hidden[tostring(Idx)]

            if type(ByIdx) == "boolean" then
                return ByIdx
            end
        end

        if type(Text) ~= "string" or Text == "" or type(Hidden[Text]) ~= "boolean" then
            return nil
        end

        local SharesText = false

        for OtherIdx, Option in next, Options do
            if type(Option) == "table" and Option.Type == "KeyPicker" and Option.Text == Text and tostring(OtherIdx) ~= tostring(Idx) then
                SharesText = true
                break
            end
        end

        if SharesText then
            return nil
        end

        return Hidden[Text]
    end

    function Library:SaveKeybindFilters()
        if typeof(writefile) ~= "function" then
            return
        end

        Library.KeybindFilters = Library.KeybindFilters or {}

        --// Persist per-keybind visibility by flag name. Display text is not
        --// unique, so two keybinds labeled the same used to overwrite each
        --// other and the hidden one never came back. \\--
        local Hidden = {}

        for Index, Option in next, Options do
            if type(Option) == "table" and Option.Type == "KeyPicker" and Index ~= nil and not Option._LinoriaMirror then
                Hidden[tostring(Index)] = Option.ShowInKeybinds == false
            end
        end

        Library.KeybindFilters.HiddenKeybinds = Hidden

        --// Persist transparency settings \\--
        Library.KeybindFilters.KeybindLocked = Library.KeybindFrame and Library.KeybindFrame:GetAttribute("PositionLocked") == true or false
        Library.KeybindFilters.KeybindTransparency = Library.KeybindTransparency
        Library.KeybindFilters.PopoutTransparency = Library.PopoutTransparency
        Library.KeybindFilters.WatermarkTransparency = Library.WatermarkTransparency
        Library.KeybindFilters.WatermarkVisible = Library.WatermarkVisible == true
        Library.KeybindFilters.WatermarkFormat = type(Library.WatermarkFormat) == "string" and Library.WatermarkFormat or ""

        Library.KeybindFilters.Favorites = Library:GetFavoriteList()

        local Ok, Encoded = pcall(function()
            return FilterHttp:JSONEncode(Library.KeybindFilters or {})
        end)

        if Ok and typeof(Encoded) == "string" then
            pcall(function()
                Library:EnsureSettingsFolder(Library:GetLibrarySettingsFolder())

                writefile(GetFilterSaveFile(), Encoded)
            end)
        end
    end

    function Library:LoadKeybindFilters()
        if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then
            return
        end

        --// Prefer this script's own settings file, fall back to the legacy
        --// workspace-root file \\--
        local Contents = nil

        do
            local File = GetFilterSaveFile()

            local Ok, Exists = pcall(isfile, File)

            local function ReadExisting(Path)
                local ExistsOk, DoesExist = pcall(isfile, Path)
                if ExistsOk and DoesExist then
                    local ReadOk, Text = pcall(readfile, Path)
                    if ReadOk and typeof(Text) == "string" then
                        return Text
                    end
                end
                return nil
            end

            Contents = ReadExisting(File)

            if not Contents then
                local OldPaths = {}
                local SM = Library.SaveManager
                if typeof(SM) == "table" and type(SM.Folder) == "string" and SM.Folder ~= "" then
                    if type(SM.SubFolder) == "string" and SM.SubFolder ~= "" then
                        OldPaths[#OldPaths + 1] = SM.Folder .. "/settings/" .. SM.SubFolder .. "/keybindfilters.json"
                    end
                    OldPaths[#OldPaths + 1] = SM.Folder .. "/settings/keybindfilters.json"
                end
                OldPaths[#OldPaths + 1] = LegacyFilterSaveFile

                for _, OldPath in next, OldPaths do
                    local Text = ReadExisting(OldPath)
                    if Text then
                        Contents = Text
                        pcall(function()
                            Library:EnsureSettingsFolder(Library:GetLibrarySettingsFolder())
                            writefile(File, Text)
                            if OldPath ~= LegacyFilterSaveFile and typeof(delfile) == "function" then
                                delfile(OldPath)
                            end
                        end)
                        break
                    end
                end
            end
        end

        if typeof(Contents) ~= "string" then
            return
        end

        local DecodeOk, Data = pcall(function()
            return FilterHttp:JSONDecode(Contents)
        end)

        if DecodeOk and typeof(Data) == "table" then
            Library.KeybindFilters = {
                ShowBoundOnly = Data.ShowBoundOnly == true;
                ShowEnabledOnly = Data.ShowEnabledOnly == true;
                KeybindLocked = Data.KeybindLocked == true;
                HiddenKeybinds = (typeof(Data.HiddenKeybinds) == "table" and Data.HiddenKeybinds) or {};
                KeybindTransparency = (typeof(Data.KeybindTransparency) == "number" and Data.KeybindTransparency) or 0;
                PopoutTransparency = (typeof(Data.PopoutTransparency) == "number" and Data.PopoutTransparency) or 0;
                WatermarkTransparency = (typeof(Data.WatermarkTransparency) == "number" and Data.WatermarkTransparency) or 0;
                WatermarkVisible = Data.WatermarkVisible == true;
                WatermarkFormat = (typeof(Data.WatermarkFormat) == "string" and Data.WatermarkFormat) or "";
                Favorites = (typeof(Data.Favorites) == "table" and Data.Favorites) or {};
                ToolWindows = (typeof(Data.ToolWindows) == "table" and Data.ToolWindows) or {};
            }

            Library.FavoriteKeys = {}
            Library.FavoriteOrder = {}
            if typeof(Data.Favorites) == "table" then
                for _, FavKey in ipairs(Data.Favorites) do
                    if type(FavKey) == "string" and string.find(FavKey, "/", 1, true) and not Library.FavoriteKeys[FavKey] then
                        Library.FavoriteKeys[FavKey] = true
                        Library.FavoriteOrder[#Library.FavoriteOrder + 1] = FavKey
                    end
                end
            end

            --// Apply per-keybind visibility \\--
            for Index, Option in next, Options do
                if type(Option) == "table" and Option.Type == "KeyPicker" and not Option._LinoriaMirror then
                    local SavedHidden = Library:GetSavedKeybindHidden(Index, Option.Text)

                    if SavedHidden ~= nil then
                        Option.ShowInKeybinds = not SavedHidden
                    end

                    if type(Option.UpdateHideButton) == "function" then
                        pcall(Option.UpdateHideButton)
                    end

                    if type(Option.UpdateShowBox) == "function" then
                        pcall(Option.UpdateShowBox)
                    end
                end
            end

            --// A loaded config owns these. The filter file is only the
            --// fallback for a session that has not loaded one yet. \\--
            if Library.KeybindFrame then
                Library.KeybindFrame:SetAttribute("PositionLocked", Library.KeybindFilters.KeybindLocked == true)
            end
            if type(Library.RefreshKeybindSettingsUI) == "function" then
                Library:RefreshKeybindSettingsUI()
            end

            Library.WatermarkVisible = Library.KeybindFilters.WatermarkVisible == true
            Library.WatermarkFormat = Library.KeybindFilters.WatermarkFormat or ""

            if Library._ChromeFromConfig ~= true then
                Library.PopoutTransparency = Library.KeybindFilters.PopoutTransparency or 0
                Library.WatermarkTransparency = Library.KeybindFilters.WatermarkTransparency or 0

                if type(Library.SetKeybindTransparency) == "function" then
                    Library:SetKeybindTransparency(Library.KeybindFilters.KeybindTransparency or 0, true)
                end

                if type(Library.SetWatermarkTransparency) == "function" then
                    Library:SetWatermarkTransparency(Library.WatermarkTransparency, true)
                end
            end

            if type(Library.RefreshWatermark) == "function" then
                Library:RefreshWatermark()
            end

            Library:RefreshKeybindList()
        end
    end

    Library:LoadKeybindFilters()
end

--// Watermark \\--
do
    local WatermarkOuter = Library:Create("Frame", {
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 100, 0, -25);
        Size = UDim2.new(0, 213, 0, 20);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    })

    local WatermarkInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 201;
        Parent = WatermarkOuter;
    })

    Library:AddToRegistry(WatermarkInner, {
        BorderColor3 = "AccentColor";
    })

    local InnerFrame = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 202;
        Parent = WatermarkInner;
    })

    local Gradient = Library:Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    })

    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            })
        end
    })

    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.new(0, 5, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 203;
        Parent = InnerFrame;
    })

    Library.Watermark = WatermarkOuter
    Library.WatermarkInner = WatermarkInner
    Library.WatermarkFill = InnerFrame
    WatermarkOuter:SetAttribute("LinoriaTransparencyOwner", true)
    Library.WatermarkText = WatermarkLabel
    Library.WatermarkVisible = Library.WatermarkVisible == true
    Library.WatermarkFormat = type(Library.WatermarkFormat) == "string" and Library.WatermarkFormat or ""
    Library._WatermarkBase = ""
    Library:MakeDraggable(Library.Watermark)

    local WatermarkFps = 60
    local WatermarkFrames = 0
    local WatermarkFpsAt = os.clock()
    local WatermarkGameName = "Game"

    task.spawn(function()
        local Ok, Info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)

        if Ok and type(Info) == "table" and type(Info.Name) == "string" and Info.Name ~= "" then
            WatermarkGameName = Info.Name
        end
    end)

    local function WatermarkPing()
        local Ok, Value = pcall(function()
            return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
        end)

        if Ok and type(Value) == "number" then
            return tostring(math.floor(Value + 0.5))
        end

        return "0"
    end

    function Library:FormatWatermark(Text)
        Text = tostring(Text or "")

        local Tokens = {
            fps = tostring(WatermarkFps);
            ping = WatermarkPing();
            ms = WatermarkPing();
            time = os.date("%H:%M");
            player = LocalPlayer and LocalPlayer.Name or "";
            name = LocalPlayer and LocalPlayer.DisplayName or "";
            game = WatermarkGameName;
            place = WatermarkGameName;
        }

        return (Text:gsub("{(.-)}", function(Key)
            local Value = Tokens[string.lower(Key)]
            if Value == nil then
                return "{" .. Key .. "}"
            end
            return Value
        end))
    end

    function Library:WatermarkSource()
        local Format = Library.WatermarkFormat

        if type(Format) == "string" then
            Format = Format:gsub("^%s+", ""):gsub("%s+$", "")
            if Format ~= "" and Format ~= "---" then
                return Format
            end
        end

        if type(Library._WatermarkBase) == "string" and Library._WatermarkBase ~= "" then
            return Library._WatermarkBase
        end

        local Title = "Linoria"
        if Library.Window and type(Library.Window.Title) == "string" and Library.Window.Title ~= "" then
            Title = Library.Window.Title
        end

        return Title .. " | {fps} fps"
    end

    function Library:RefreshWatermark()
        if not Library.Watermark or not Library.WatermarkText then
            return
        end

        if Library.WatermarkVisible ~= true then
            Library.Watermark.Visible = false
            return
        end

        local Text = Library:FormatWatermark(Library:WatermarkSource())
        if Library.WatermarkText.Text ~= Text then
            local X, Y = Library:GetTextBounds(Text, Library.Font, 14)
            Library.Watermark.Size = UDim2.new(0, X + 15, 0, (Y * 1.5) + 3)
            Library.WatermarkText.Text = Text
        end

        Library.Watermark.Visible = true
    end

    function Library:SetWatermarkVisibility(Bool)
        Library.WatermarkVisible = Bool and true or false
        Library:RefreshWatermark()
    end

    function Library:SetWatermark(Text)
        Library._WatermarkBase = tostring(Text or "")
        Library.WatermarkVisible = true
        Library:RefreshWatermark()
    end

    function Library:SetWatermarkFormat(Text)
        Text = tostring(Text or "")
        if Text == "---" then
            Text = ""
        end

        Library.WatermarkFormat = Text
        Library:RefreshWatermark()

        if type(Library.SaveKeybindFilters) == "function" then
            Library:SaveKeybindFilters()
        end
    end

    Library:GiveSignal(RunService.RenderStepped:Connect(function()
        WatermarkFrames += 1
        local Now = os.clock()

        if Now - WatermarkFpsAt < 0.5 then
            return
        end

        WatermarkFps = math.floor(WatermarkFrames / (Now - WatermarkFpsAt) + 0.5)
        WatermarkFrames = 0
        WatermarkFpsAt = Now

        if Library.WatermarkVisible then
            Library:RefreshWatermark()
        end
    end))

    function Library:SetWatermarkTransparency(Value, SkipSave)
        Value = tonumber(Value)
        if Value == nil then
            return
        end

        Value = math.clamp(Value, 0, 1)
        Library.WatermarkTransparency = Value

        if Library.Watermark then
            Library.Watermark.BackgroundTransparency = Value
        end
        if Library.WatermarkInner then
            Library.WatermarkInner.BackgroundTransparency = Value
        end
        if Library.WatermarkFill then
            Library.WatermarkFill.BackgroundTransparency = Value
        end

        local Slider = Options and Options.Options_WatermarkTransparency
        local Percent = math.floor(Value * 100 + 0.5)
        if type(Slider) == "table" and Slider.Value ~= Percent and type(Slider.Display) == "function" then
            Slider.Value = Percent
            Slider:Display()
        end

        if SkipSave ~= true and type(Library.SaveKeybindFilters) == "function" then
            Library:SaveKeybindFilters()
        end
    end

    if Library.KeybindFilters and typeof(Library.KeybindFilters.WatermarkTransparency) == "number" then
        Library:SetWatermarkTransparency(Library.KeybindFilters.WatermarkTransparency, true)
    end

    Library:RefreshWatermark()
end

--// Notifications \\--
do
    Library.LeftNotificationArea = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 0, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 11000;
        Parent = ScreenGui;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.LeftNotificationArea;
    })


    Library.RightNotificationArea = Library:Create("Frame", {
        AnchorPoint = Vector2.new(1, 0);
        BackgroundTransparency = 1;
        Position = UDim2.new(1, 0, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 11000;
        Parent = ScreenGui;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        HorizontalAlignment = Enum.HorizontalAlignment.Right;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.RightNotificationArea;
    })
        
    function Library:SetNotifySide(Side: string)
        Library.NotifySide = Side
    end

    function Library:Notify(...)
        local Data = {}
        local Info = select(1, ...)

        if typeof(Info) == "table" then
            Data.Title = Info.Title and tostring(Info.Title) or ""
            Data.Description = tostring(Info.Description)
            Data.Time = Info.Time or 5
            Data.SoundId = Info.SoundId
            Data.Steps = Info.Steps
            Data.Persist = Info.Persist
            Data.Icon = Info.Icon
            Data.IconColor = Info.IconColor
        else
            Data.Title = ""
            Data.Description = tostring(Info)
            Data.Time = select(2, ...) or 5
            Data.SoundId = select(3, ...)
        end
        Data.Destroyed = false

        local DeletedInstance = false
        local DeleteConnection = nil
        if typeof(Data.Time) == "Instance" then
            DeleteConnection = Data.Time.Destroying:Connect(function()
                DeletedInstance = true
                DeleteConnection:Disconnect()
                DeleteConnection = nil
            end)
        end

        local Side = string.lower(Library.NotifySide)
        local XSize, YSize = Library:GetTextBounds(Data.Description, Library.Font, 14)
        YSize = YSize + 7

        local NotifyOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 0, 0, YSize);
            ClipsDescendants = true;
            ZIndex = 11000;
            Visible = false;
            Name = "Notif";
            Parent = Side == "left" and Library.LeftNotificationArea or Library.RightNotificationArea;
        })

        local NotifyInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 11001;
            Parent = NotifyOuter;
        })

        Library:AddToRegistry(NotifyInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        }, true)

        local InnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 11002;
            Parent = NotifyInner;
        })

        local Gradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = InnerFrame;
        })

        Library:AddToRegistry(Gradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })

        local ExtraWidth = 0
        local TextPosition = Side == "left" and UDim2.new(0, 4, 0, 0) or UDim2.new(1, -4, 0, 0)
        local TextSizeOffsetX = -4
        local TextSizeOffsetY = 0

        local IconLabel
        if Data.Icon then
            local ParsedIcon = Library:GetCustomIcon(Data.Icon)
            if ParsedIcon then
                ExtraWidth = ExtraWidth + 20
                TextSizeOffsetX = TextSizeOffsetX - 20
                TextSizeOffsetY = TextSizeOffsetY - 2

                if Side == "left" then
                    TextPosition = UDim2.new(0, 24, 0, 0)
                end

                IconLabel = Library:Create("ImageLabel", {
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = if Side == "left" then UDim2.new(0, 6, 0.5, 0) else UDim2.new(0, 4, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    Image = ParsedIcon.Url,
                    ImageColor3 = Data.IconColor or Library.IconColor,
                    ImageRectOffset = ParsedIcon.ImageRectOffset,
                    ImageRectSize = ParsedIcon.ImageRectSize,
                    ZIndex = 11004,
                    Parent = InnerFrame,
                })
                
                if not Data.IconColor then
                    Library:AddToRegistry(IconLabel, {
                        ImageColor3 = "IconColor";
                    }, true)
                end
                
                if Side == "right" then
                    TextPosition = UDim2.new(1, -8, 0, 0)
                end
            end
        end

        local NotifyLabel = Library:CreateLabel({
            AnchorPoint = Side == "left" and Vector2.new(0, 0) or Vector2.new(1, 0);
            Position = TextPosition;
            Size = UDim2.new(1, TextSizeOffsetX, 1, TextSizeOffsetY);
            Text = (Data.Title == "" and "" or "[" .. Data.Title .. "] ") .. tostring(Data.Description);
            TextXAlignment = Side == "left" and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right;
            TextSize = 14;
            ZIndex = 11003;
            RichText = true;
            Parent = InnerFrame;
        })

        local SideColor = Library:Create("Frame", {
            AnchorPoint = Side == "left" and Vector2.new(0, 0) or Vector2.new(1, 0);
            Position = Side == "left" and UDim2.new(0, -1, 0, -1) or UDim2.new(1, -1, 0, -1);
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(0, 3, 1, 2);
            ZIndex = 11004;
            Parent = NotifyOuter;
        })

        Library:AddToRegistry(SideColor, {
            BackgroundColor3 = "AccentColor";
        }, true)

        function Data:Resize()
            XSize, YSize = Library:GetTextBounds(NotifyLabel.Text, Library.Font, 14)
            YSize = YSize + 7
            
            pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, XSize * DPIScale + 8 + 4 + ExtraWidth, 0, YSize), "Out", "Quad", 0.4, true)
        end

        function Data:ChangeTitle(NewText)
            NewText = NewText == nil and "" or tostring(NewText)
            Data.Title = NewText
            NotifyLabel.Text = (Data.Title == "" and "" or "[" .. Data.Title .. "] ") .. tostring(Data.Description)
            Data:Resize()
        end

        function Data:ChangeDescription(NewText)
            if NewText == nil then return end
            NewText = tostring(NewText)
            Data.Description = NewText
            NotifyLabel.Text = (Data.Title == "" and "" or "[" .. Data.Title .. "] ") .. tostring(Data.Description)
            Data:Resize()
        end

        function Data:ChangeStep(...)
        end

        function Data:Destroy()
            Data.Destroyed = true

            if typeof(Data.Time) == "Instance" then
                pcall(Data.Time.Destroy, Data.Time)
            end
            
            if DeleteConnection then
                DeleteConnection:Disconnect()
            end

            pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, 0, 0, YSize), "Out", "Quad", 0.4, true)
            task.wait(0.4)
            NotifyOuter:Destroy()
        end

        Data:Resize()

        if Data.SoundId then
            Library:Create("Sound", {
                SoundId = "rbxassetid://" .. tostring(Data.SoundId):gsub("rbxassetid://", "");
                Volume = 3;
                PlayOnRemove = true;
                Parent = game:GetService("SoundService");
            }):Destroy()
        end

        NotifyOuter.Visible = true
        pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, XSize * DPIScale + 8 + 4 + ExtraWidth, 0, YSize), "Out", "Quad", 0.4, true)

        task.delay(0.4, function()
            if Data.Persist then
                return
            elseif typeof(Data.Time) == "Instance" then
                repeat
                    task.wait()
                until DeletedInstance or Data.Destroyed
            else
                task.wait(Data.Time or 5)
            end

            if not Data.Destroyed then
                Data:Destroy()
            end
        end)

        return Data
    end

    function Library:SetMascot(Url, Info)
        Info = Info or {}
        local Size = Info.Size or UDim2.fromOffset(300, 300)
        local Position = Info.Position or UDim2.new(1, -100, 0, 15)
        local AnchorPoint = Info.AnchorPoint or Vector2.new(0.5, 1)

        if Library.MascotLabel then
            Library.MascotLabel:Destroy()
        end

        Library.MascotURL = Url

        local Mascot = Library:Create("ImageLabel", {
            BackgroundTransparency = 1,
            Size = Size,
            Position = Position,
            AnchorPoint = AnchorPoint,
            Image = "",
            ZIndex = 10,
            ScaleType = Info.ScaleType or Enum.ScaleType.Fit,
            Parent = LibraryMainOuterFrame,
            Name = "Mascot",
            Visible = true
        })

        pcall(function()
            Mascot.ResampleMode = Info.ResampleMode or Enum.ResamplerMode.Default
        end)

        Library.MascotLabel = Mascot

        task.spawn(function()
            local AssetID = Url
            if getcustomasset and writefile then
                local Name = "spectre_mascot_v2.png" -- Changed name to bypass any old low-quality cache
                local success, content = pcall(game.HttpGet, game, Url)
                if success then
                    pcall(writefile, Name, content)
                    AssetID = getcustomasset(Name)
                end
            end
            Mascot.Image = AssetID
        end)

        return Mascot
    end
end

--// Window \\--
function Library:CreateWindow(...)
    local Arguments = { ... }
    local WindowInfo = Templates.Window

    if typeof(Arguments[1]) == "table" then
        WindowInfo = Library:Validate(Arguments[1], Templates.Window)
    else
        WindowInfo = Library:Validate({
            Title = Arguments[1],
            AutoShow = Arguments[2] or false
        }, Templates.Window)
    end

    local ViewportSize: Vector2 = workspace.CurrentCamera.ViewportSize
    if RunService:IsStudio() and ViewportSize.X <= 5 and ViewportSize.Y <= 5 then
        repeat
            ViewportSize = workspace.CurrentCamera.ViewportSize
            task.wait()
        until ViewportSize.X > 5 and ViewportSize.Y > 5
    end

    if WindowInfo.Size == UDim2.fromOffset(0, 0) then
        WindowInfo.Size = if Library.IsMobile then UDim2.fromOffset(550, math.clamp(ViewportSize.Y - 35, 200, 600)) else UDim2.fromOffset(550, 600)
    end

    Library.NotifySide = WindowInfo.NotifySide
    Library.ShowCustomCursor = WindowInfo.ShowCustomCursor

    if WindowInfo.TabPadding <= 0 then WindowInfo.TabPadding = 1 end
    if WindowInfo.Center then WindowInfo.Position = UDim2.new(0.5, -WindowInfo.Size.X.Offset / 2, 0.5, -WindowInfo.Size.Y.Offset / 2) end

    local Window = {
        Tabs = {};

        OriginalTitle = WindowInfo.Title; 
        Title = WindowInfo.Title;
    }

    local Outer = Library:Create("Frame", {
        AnchorPoint = WindowInfo.AnchorPoint;
        BackgroundColor3 = Color3.new(0, 0, 0);
        BorderSizePixel = 0;
        Position = WindowInfo.Position;
        Size = WindowInfo.Size;
        Visible = false;
        ZIndex = 1;
        Parent = ScreenGui;
        Name = "Window";
    })
    LibraryMainOuterFrame = Outer
    Library:MakeDraggable(Outer, 25, true)
    if WindowInfo.Resizable then Library:MakeResizable(Outer, Library.MinSize) end

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Parent = Outer;
    })

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "AccentColor";
    })

    -- Drawn first so every later control paints over it. Crop fills the
    -- whole window instead of the tab page only.
    local InnerVideoBackground = Library:Create("VideoFrame", {
        BackgroundColor3 = Library.MainColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Visible = false;
        Volume = 0;
        Looped = true;
        Active = false;
        Parent = Inner;
    })
    Library.InnerVideoBackground = InnerVideoBackground

    local BackgroundImage = Library:Create("ImageLabel", {
        Image = "";
        ImageColor3 = Color3.new(1, 1, 1);
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ScaleType = Enum.ScaleType.Crop;
        ZIndex = 1;
        BackgroundTransparency = 1;
        ImageTransparency = 0.75;
        Active = false;
        Parent = Inner;
        Visible = false;
    })

    local WindowLabel = Library:CreateLabel({
        Position = UDim2.new(0, 7, 0, 0);
        Size = UDim2.new(0, 0, 0, 25);
        Text = WindowInfo.Title or "";
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 1;
        Parent = Inner;
    })

    --// Search bar \\--
    Library.SearchBar = Library:Create("Frame", {
        AnchorPoint = Vector2.new(1, 0);
        Position = UDim2.new(1, -7, 0, 3);
        Size = UDim2.fromOffset(150, 19);
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        ZIndex = 4;
        Parent = Inner;
    })

    Library:AddToRegistry(Library.SearchBar, {
        BackgroundColor3 = "BackgroundColor";
        BorderColor3 = "OutlineColor";
    })

    local SearchBox = Library:Create("TextBox", {
        BackgroundTransparency = 1;
        Position = UDim2.fromOffset(5, 0);
        Size = UDim2.new(1, -22, 1, 0);
        Font = Library.Font;
        PlaceholderText = "Search...";
        PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
        Text = "";
        TextColor3 = Library.FontColor;
        TextSize = 14;
        TextStrokeTransparency = 0;
        TextXAlignment = Enum.TextXAlignment.Left;
        ClearTextOnFocus = false;
        ZIndex = 5;
        Parent = Library.SearchBar;
    })

    Library:ApplyTextStroke(SearchBox)
    Library:AddToRegistry(SearchBox, { TextColor3 = "FontColor" })

    local SearchIcon = Library:Create("ImageLabel", {
        AnchorPoint = Vector2.new(1, 0.5);
        BackgroundTransparency = 1;
        Position = UDim2.new(1, -4, 0.5, 0);
        Size = UDim2.fromOffset(12, 12);
        Image = "";
        ImageColor3 = Library.IconColor;
        ZIndex = 5;
        Parent = Library.SearchBar;
    })

    do
        local Icon = Library:GetCustomIcon("search")
        if Icon then
            SearchIcon.Image = Icon.Url
            SearchIcon.ImageRectOffset = Icon.ImageRectOffset
            SearchIcon.ImageRectSize = Icon.ImageRectSize
        end
    end

    Library:AddToRegistry(SearchIcon, { ImageColor3 = "IconColor" })

    table.insert(Library.DragBlockers, Library.SearchBar)

    --// Makes any popout's content render correctly: raises content ZIndex above
    --// the popout frames (this ScreenGui uses GLOBAL ZIndexBehavior) and sizes the
    --// content canvas so nothing gets clipped.
    --// Raises an element and ALL of its descendants above the pop-out layers.
    --// Dropdown lists live on the root ScreenGui with a low ZIndex, and with
    --// the global ZIndexBehavior every child needs its own bump to escape the
    --// pop-out window. The original ZIndex is stored as an attribute so
    --// repeated opens don't keep pushing values higher and higher. \\--
    function Library:BringToFront(Root, Base)
        if typeof(Root) ~= "Instance" then
            return
        end

        Base = Base or 1000

        local function Apply(Inst)
            if not Inst:IsA("GuiObject") then
                return
            end

            local Original = Inst:GetAttribute("OriginalZIndex")
            if Original == nil then
                Original = Inst.ZIndex
                Inst:SetAttribute("OriginalZIndex", Original)
            end

            Inst.ZIndex = Base + Original
        end

        Apply(Root)

        -- Global ZIndex draws a child behind its parent when the child's
        -- value is lower. The content frame itself is raised, so descendants
        -- have to sit above that, or a newly added row stays invisible until
        -- something else refreshes the window.
        local Floor = Root:IsA("GuiObject") and Root.ZIndex or (Base or 0)

        local Media = {}

        for _, Inst in next, Root:GetDescendants() do
            Apply(Inst)

            if Inst:IsA("GuiObject") and Inst.ZIndex <= Floor then
                local Original = Inst:GetAttribute("OriginalZIndex") or 1
                Inst.ZIndex = Floor + math.max(Original, 1)
            end

            if (Inst:IsA("ViewportFrame") or Inst:IsA("VideoFrame")) and Inst:GetAttribute("LinoriaMediaShown") ~= true then
                Inst:SetAttribute("LinoriaMediaShown", true)
                table.insert(Media, Inst)
            end
        end

        if #Media > 0 then
            task.defer(function()
                for _, Inst in next, Media do
                    local Parent = Inst.Parent
                    if typeof(Parent) ~= "Instance" then
                        continue
                    end

                    local Camera = Inst:IsA("ViewportFrame") and Inst.CurrentCamera or nil
                    local Playing = Inst:IsA("VideoFrame") and Inst.Playing or false
                    Inst.Parent = nil
                    Inst.Parent = Parent

                    if Camera then
                        Inst.CurrentCamera = Camera
                    end

                    if Inst:IsA("VideoFrame") then
                        Inst.Playing = Playing
                    end
                end
            end)
        end
    end

    function Library:RefreshPopoutLayout(Panel)
        if typeof(Panel) ~= "table" then
            return Panel
        end

        local Content = Panel.Container or Panel.Content

        if typeof(Content) == "Instance" then
            Library:BringToFront(Content, 300)

            if Content:IsA("ScrollingFrame") then
                local Layout = Content:FindFirstChildOfClass("UIListLayout")
                local Height = if Layout then Layout.AbsoluteContentSize.Y else 0

                if Height < 120 then
                    Height = 0
                    for _, Child in next, Content:GetChildren() do
                        if not Child:IsA("UIListLayout") and not Child:IsA("UIGridLayout") then
                            Height = Height + 30
                        end
                    end
                end

                Content.CanvasSize = UDim2.fromOffset(0, Height + 16)
            end
        end

        local Settings = Panel.SettingsPanel
        if typeof(Settings) == "Instance" then
            Library:BringToFront(Settings, 500)
        end

        return Panel
    end

    --// Options gear (top right corner of the window) â€” same shared wheel style \\--
    local OptionsButton = Library:CreateSettingsWheelButton(Inner, {
        AnchorPoint = Vector2.new(1, 0);
        Position = UDim2.new(1, -159, 0, 3);
        Size = UDim2.fromOffset(19, 19);
        ZIndex = 5;
    })

    table.insert(Library.DragBlockers, OptionsButton)

    --// Integrated server browser (button left of the options gear) \\--
    local ServerButton = Library:Create("TextButton", {
        AnchorPoint = Vector2.new(1, 0);
        AutoButtonColor = false;
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(1, -181, 0, 3);
        Size = UDim2.fromOffset(19, 19);
        Font = Library.Font;
        Text = "S";
        TextColor3 = Library.FontColor;
        TextSize = 12;
        ZIndex = 5;
        Parent = Inner;
    })

    Library:AddToRegistry(ServerButton, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
        TextColor3 = "FontColor";
    })

    Library:OnHighlight(ServerButton, ServerButton,
        { BorderColor3 = "AccentColor" },
        { BorderColor3 = "OutlineColor" },
        function() return true end
    )

    table.insert(Library.DragBlockers, ServerButton)

    --// Lists the public servers for this place and teleports to one on click. \\--
    function Library:OpenServerBrowser()
        if Library.Unloaded then
            return nil
        end

        if typeof(Library.ServerBrowserPanel) == "table" and not Library.ServerBrowserPanel.Destroyed then
            Library.ServerBrowserPanel:SetVisible(true)
            return Library.ServerBrowserPanel
        end

        local HttpService = game:GetService("HttpService")
        local TeleportService = game:GetService("TeleportService")
        local PlaceId = game.PlaceId
        local BrowsePlaceId = PlaceId
        local BrowseUsername = ""
        local UsernameInput = nil
        local Subplaces = {}
        local SubplaceNames = {}
        local SubplacesByName = {}
        local SelectedPlaceName = nil

        local Panel = Library:CreatePopout({
            Title = "Server Browser";
            Size = UDim2.fromOffset(300, 420);
            Position = UDim2.new(0.5, 0, 0.5, 0);
            Visible = true;
            ShowWhenMenuClosed = true;
            Resizable = true;
        })

        Library.ServerBrowserPanel = Panel

        local Servers = {}
        local SortMode = "Highest players"
        local FetchServers = nil
        local SortOptions = { "Highest players", "Lowest players", "Most full", "Least full" }

        local function SortServers()
            table.sort(Servers, function(a, b)
                local FillA = (a.playing or 0) / math.max(a.maxPlayers or 1, 1)
                local FillB = (b.playing or 0) / math.max(b.maxPlayers or 1, 1)

                if SortMode == "Lowest players" then
                    return (a.playing or 0) < (b.playing or 0)
                elseif SortMode == "Most full" then
                    return FillA > FillB
                elseif SortMode == "Least full" then
                    return FillA < FillB
                end

                return (a.playing or 0) > (b.playing or 0)
            end)
        end

        local function JoinServer(JobId)
            Library:Notify("Joining server...", 2)
            pcall(function()
                TeleportService:TeleportToPlaceInstance(BrowsePlaceId, JobId, LocalPlayer)
            end)
        end

        local function JoinPlayer(Username, TargetPlaceId)
            Username = type(Username) == "string" and Username or ""
            Username = Username:gsub("^%s+", ""):gsub("%s+$", "")

            if Username == "" then
                Library:Notify("Enter a username.", 3)
                return
            end

            TargetPlaceId = tonumber(TargetPlaceId) or BrowsePlaceId or game.PlaceId

            Library:Notify("Resolving " .. Username .. "...", 2)

            task.spawn(function()
                local UserId = nil

                -- resolve username -> userId (GET endpoint, no auth needed)
                local Ok, Res = pcall(function()
                    return game:HttpGet("https://api.roblox.com/users/get-by-username?username=" .. HttpService:UrlEncode(Username))
                end)

                if Ok and type(Res) == "string" then
                    local DecodeOk, Data = pcall(function()
                        return HttpService:JSONDecode(Res)
                    end)

                    if DecodeOk and type(Data) == "table" then
                        UserId = Data.Id or Data.id
                    end
                end

                if not UserId then
                    Library:Notify("Could not find user: " .. Username, 4)
                    return
                end

                Library:Notify("Looking for " .. Username .. " in servers...", 2)

                -- fetch servers for the target place and find one containing the user
                local ServersOk, ServersRes = pcall(function()
                    return game:HttpGet("https://games.roblox.com/v1/games/" .. TargetPlaceId .. "/servers/Public?limit=100")
                end)

                if not ServersOk or type(ServersRes) ~= "string" then
                    Library:Notify("Could not fetch server list.", 4)
                    return
                end

                local DecodeOk, Data = pcall(function()
                    return HttpService:JSONDecode(ServersRes)
                end)

                if not (DecodeOk and type(Data) == "table" and type(Data.data) == "table") then
                    Library:Notify("Could not parse server list.", 4)
                    return
                end

                for _, Server in next, Data.data do
                    if type(Server) == "table" and Server.id then
                        local Players = Server.players or {}

                        for _, PId in next, Players do
                            if PId == UserId then
                                Library:Notify("Joining " .. Username .. "'s server...", 2)
                                pcall(function()
                                    TeleportService:TeleportToPlaceInstance(TargetPlaceId, Server.id, LocalPlayer)
                                end)
                                return
                            end
                        end
                    end
                end

                Library:Notify(Username .. " not found in public servers (may be in a private server).", 4)
            end)
        end

        local function FetchSubplaces()
            task.spawn(function()
                local AssetService = game:GetService("AssetService")
                local Found = {}
                local Success, Pages = pcall(function()
                    return AssetService:GetGamePlacesAsync()
                end)

                if Success and Pages then
                    while true do
                        local PageOk, Page = pcall(function()
                            return Pages:GetCurrentPage()
                        end)

                        if not PageOk or type(Page) ~= "table" then
                            break
                        end

                        for _, Place in ipairs(Page) do
                            local Name, Id = nil, nil
                            pcall(function()
                                Name = Place.Name or Place.name
                                Id = Place.PlaceId or Place.placeId or Place.id
                            end)

                            Id = tonumber(Id)
                            if Id then
                                table.insert(Found, {
                                    name = (type(Name) == "string" and Name ~= "" and Name) or ("Place " .. tostring(Id));
                                    id = Id;
                                })
                            end
                        end

                        if Pages.IsFinished then
                            break
                        end

                        local Advanced = pcall(function()
                            Pages:AdvanceToNextPageAsync()
                        end)
                        if not Advanced then
                            break
                        end
                    end
                else
                    Success = false
                end

                Subplaces = {}
                SubplaceNames = {}
                SubplacesByName = {}

                local Seen = {}
                local function AddPlace(Name, Id)
                    Id = tonumber(Id)
                    if not Id or Seen[Id] then
                        return
                    end

                    Seen[Id] = true
                    Name = (type(Name) == "string" and Name ~= "" and Name) or ("Place " .. tostring(Id))

                    local Label = Name
                    if SubplacesByName[Label] then
                        Label = string.format("%s (%d)", Name, Id)
                    end

                    local Entry = { name = Label, id = Id }
                    table.insert(Subplaces, Entry)
                    table.insert(SubplaceNames, Label)
                    SubplacesByName[Label] = Entry
                end

                for _, Place in ipairs(Found) do
                    AddPlace(Place.name, Place.id)
                end

                if not Seen[game.PlaceId] then
                    AddPlace("Current place", game.PlaceId)
                end

                for Index, Entry in ipairs(Subplaces) do
                    if Entry.id == game.PlaceId and Index ~= 1 then
                        table.remove(Subplaces, Index)
                        table.remove(SubplaceNames, Index)
                        table.insert(Subplaces, 1, Entry)
                        table.insert(SubplaceNames, 1, Entry.name)
                        break
                    end
                end

                SelectedPlaceName = nil
                for _, Entry in ipairs(Subplaces) do
                    if Entry.id == BrowsePlaceId then
                        SelectedPlaceName = Entry.name
                        break
                    end
                end

                if not SelectedPlaceName and Subplaces[1] then
                    SelectedPlaceName = Subplaces[1].name
                    BrowsePlaceId = Subplaces[1].id
                end

                if #Found == 0 then
                    Library:Notify("Could not load places.", 3)
                end

                pcall(RebuildList)
            end)
        end
        local function RebuildList()
            local Container = Panel.Container or Panel.Content

            if typeof(Container) == "Instance" then
                for _, Child in next, Container:GetChildren() do
                    if Child:IsA("GuiObject") then
                        Child:Destroy()
                    end
                end
            end

            local PlaceValues = #SubplaceNames > 0 and SubplaceNames or { "Loading places..." }
            local PlaceDropdown = Panel:AddDropdown("ServerBrowserSubplace", {
                Values = PlaceValues;
                Default = SelectedPlaceName or PlaceValues[1];
                Multi = false;
                Searchable = #PlaceValues > 8;
                Text = "Place";
            })

            PlaceDropdown:OnChanged(function(Value)
                local Place = SubplacesByName[Value]
                if not Place or Place.id == BrowsePlaceId then
                    return
                end

                BrowsePlaceId = Place.id
                SelectedPlaceName = Value
                Servers = {}
                FetchServers()
            end)

            Panel:AddButton("Join Place", function()
                if not BrowsePlaceId then
                    Library:Notify("Pick a place first.", 3)
                    return
                end

                Library:Notify("Joining place...", 2)
                pcall(function()
                    TeleportService:Teleport(BrowsePlaceId, LocalPlayer)
                end)
            end)

            UsernameInput = Panel:AddInput("ServerBrowserUsername", {
                Text = "Username (join player)";
                Default = BrowseUsername;
                Finished = true;
            })
            UsernameInput:OnChanged(function(Value)
                BrowseUsername = Value
            end)

            Panel:AddButton("Join Player", function()
                JoinPlayer(BrowseUsername, BrowsePlaceId)
            end)

            Panel:AddButton("Refresh Server List", function()
                RebuildList()
                FetchServers()
            end)

            Panel:AddDivider()
            local SortDropdown = Panel:AddDropdown("ServerBrowserSort", {
                Values = SortOptions;
                Default = SortMode;
                Multi = false;
                Text = "Sort By";
            })

            SortDropdown:OnChanged(function(Value)
                if Value == SortMode then return end

                SortMode = Value
                SortServers()
                RebuildList()
            end)


            if #Servers == 0 then
                Panel:AddLabel("No servers found.")
            end

            for _, Server in next, Servers do
                local JobId = Server.id

                Panel:AddButton({
                    Text = string.format("%d/%d players - Join", Server.playing or 0, Server.maxPlayers or 0);
                    Func = function()
                        JoinServer(JobId)
                    end,
                })
            end

            pcall(function()
                Library:RefreshPopoutLayout(Panel)
            end)
        end

        FetchServers = function()
            task.spawn(function()
                local Ok, Response = pcall(function()
                    return game:HttpGet("https://games.roblox.com/v1/games/" .. BrowsePlaceId .. "/servers/Public?limit=100")
                end)

                Servers = {}

                if Ok and type(Response) == "string" then
                    local DecodeOk, Data = pcall(function()
                        return HttpService:JSONDecode(Response)
                    end)

                    if DecodeOk and type(Data) == "table" and type(Data.data) == "table" then
                        for _, Server in next, Data.data do
                            -- skip the server we are already in
                            if type(Server) == "table" and Server.id and Server.id ~= game.JobId then
                                table.insert(Servers, Server)
                            end
                        end
                    end
                end

                SortServers()
                RebuildList()

                if #Servers == 0 then
                    Library:Notify("Could not fetch server list (API may require auth).", 4)
                    return
                end
            end)
        end

        RebuildList()
        FetchServers()

        --// Auto-discover subplaces (Da Hood, Da Hood VC, ...) \\--
        FetchSubplaces()

        return Panel
    end

    ServerButton.MouseButton1Click:Connect(function()
        if not Library.Unloaded then
            Library:OpenServerBrowser()
        end
    end)

    --// Opens the options panel (theme settings, keybind filters, unload, rejoin).
    --// Add your own controls with:  Library.OptionsPanel:AddToggle(...)
    function Library:OpenOptionsMenu()
        if Library.Unloaded then
            return nil
        end

        if typeof(Library.OptionsPanel) == "table" and not Library.OptionsPanel.Destroyed then
            Library.OptionsPanel:SetVisible(true)
            local Host = Library.Window and Library.Window.Holder
            if Host and Library.OptionsPanel.Outer then
                Library:PlacePopupBeside(Library.OptionsPanel.Outer, Host)
            end
            return Library.OptionsPanel
        end

        local Panel = Library:CreatePopout({
            Title = "Options";
            Size = UDim2.fromOffset(340, 520);
            Position = UDim2.new(0.5, 0, 0.5, 0);
            Visible = true;
            ShowWhenMenuClosed = true;
            Resizable = true;
        })

        Library.OptionsPanel = Panel

        --// The theme + config managers live here in the settings wheel.
        --// Make the panel behave like a tab section for SaveManager.
        Panel.AddRightGroupbox = function(self, Name)
            if type(Name) == "string" and Name ~= "" then
                self:AddLabel(Name)
            end
            return self
        end
        Panel.AddLeftGroupbox = Panel.AddRightGroupbox

        -- Theme settings (only when the ThemeManager addon has been loaded)
        local ThemeManager = Library.ThemeManager or getgenv().ThemeManager or getgenv().LinoriaThemeManager
        if typeof(ThemeManager) == "table" and type(ThemeManager.CreateThemeManager) == "function" then
            local ok = pcall(function()
                ThemeManager:CreateThemeManager(Panel)
            end)
            if not ok then
                Panel:AddLabel("Theme controls failed to load")
            end
        else
            Panel:AddLabel("Load the ThemeManager addon for theme settings")
        end

        -- Config management (only when the SaveManager addon has been loaded)
        local SaveManager = Library.SaveManager or getgenv().SaveManager or getgenv().LinoriaSaveManager
        if typeof(SaveManager) == "table" and type(SaveManager.BuildConfigSection) == "function" then
            local ok = pcall(function()
                SaveManager:BuildConfigSection(Panel)
            end)
            if not ok then
                Panel:AddLabel("Config controls failed to load")
            end
        else
            Panel:AddLabel("Load the SaveManager addon for config settings")
        end

        -- Menu keybind (UI toggle key) lives in the settings wheel
        Panel:AddLabel("Menu keybind"):AddKeyPicker("MenuKeybind", { Default = "End", NoUI = true, Text = "Menu keybind" })
        if Options.MenuKeybind then
            Options.MenuKeybind:OnChanged(function()
                Library.ToggleKeybind = Options.MenuKeybind
            end)
            Library.ToggleKeybind = Options.MenuKeybind
        end

        local KeybindMenuToggle = Panel:AddToggle("Options_KeybindMenuOpen", {
            Text = "Open Keybind Menu";
            Default = Library.KeybindFrame and Library.KeybindFrame.Visible or false;
            Callback = function(Value)
                if Library.KeybindFrame then
                    Library.KeybindFrame.Visible = Value and true or false
                end
            end;
        })

        local ExistingKeybindMenu = Toggles.KeybindMenuOpen
        if ExistingKeybindMenu and ExistingKeybindMenu ~= KeybindMenuToggle and type(Library.BindElements) == "function" then
            Library:BindElements(ExistingKeybindMenu, KeybindMenuToggle)

            if ExistingKeybindMenu.Value ~= KeybindMenuToggle.Value then
                KeybindMenuToggle:SetValue(ExistingKeybindMenu.Value)
            end
        end

        local CursorToggle = Panel:AddToggle("Options_ShowCustomCursor", {
            Text = "Custom Cursor";
            Default = Library.ShowCustomCursor ~= false;
            Callback = function(Value)
                Library.ShowCustomCursor = Value and true or false
            end;
        })

        local ExistingCursor = Toggles.ShowCustomCursor
        if ExistingCursor and ExistingCursor ~= CursorToggle and type(Library.BindElements) == "function" then
            Library:BindElements(ExistingCursor, CursorToggle)

            if ExistingCursor.Value ~= CursorToggle.Value then
                ExistingCursor:SetValue(CursorToggle.Value)
            end
        end

        local WatermarkDefault = Library.WatermarkFormat
        if type(WatermarkDefault) ~= "string" or WatermarkDefault == "" then
            local Title = (Library.Window and Library.Window.Title) or "Linoria"
            WatermarkDefault = Title .. " | {fps} fps"
        end

        Panel:AddToggle("Options_ShowWatermark", {
            Text = "Show Watermark";
            Default = Library.WatermarkVisible == true;
            Callback = function(Value)
                Library.WatermarkVisible = Value and true or false
                if type(Library.RefreshWatermark) == "function" then
                    Library:RefreshWatermark()
                end
                if type(Library.SaveKeybindFilters) == "function" then
                    Library:SaveKeybindFilters()
                end
            end;
        })

        Panel:AddInput("Options_WatermarkText", {
            Text = "Watermark";
            Default = WatermarkDefault;
            Finished = false;
            Placeholder = "Spectre.cc | Universal | {fps} fps";
            Tooltip = "Tokens: {fps} {ping} {time} {player} {name} {game}";
            Callback = function(Value)
                if type(Library.SetWatermarkFormat) == "function" then
                    Library:SetWatermarkFormat(Value)
                end
            end;
        })

        Panel:AddSlider("Options_PopoutTransparency", {
            Text = "Popout Transparency";
            Default = math.floor((Library.PopoutTransparency or 0) * 100 + 0.5);
            Min = 0; Max = 100; Rounding = 0; Suffix = "%";
        }):OnChanged(function(Value)
            Library.PopoutTransparency = Value / 100
            if type(Library.Popouts) == "table" then
                for _, Popout in ipairs(Library.Popouts) do
                    if Popout.Destroyed or type(Popout.SetTransparency) ~= "function" then
                        continue
                    end

                    if Popout == Panel or Popout.TransparencyCustom ~= true then
                        Popout:SetTransparency(Library.PopoutTransparency)
                    end
                end
            end
            if type(Library.SaveKeybindFilters) == "function" then
                Library:SaveKeybindFilters()
            end
            if type(Panel.Save) == "function" then
                Panel:Save()
            end
        end)

        Panel:AddSlider("Options_KeybindTransparency", {
            Text = "Keybind Menu Transparency";
            Default = math.floor((Library.KeybindTransparency or 0) * 100 + 0.5);
            Min = 0; Max = 100; Rounding = 0; Suffix = "%";
        }):OnChanged(function(Value)
            if type(Library.SetKeybindTransparency) == "function" then
                Library:SetKeybindTransparency(Value / 100)
            end
        end)

        Panel:AddSlider("Options_WatermarkTransparency", {
            Text = "Watermark Transparency";
            Default = math.floor((Library.WatermarkTransparency or 0) * 100 + 0.5);
            Min = 0; Max = 100; Rounding = 0; Suffix = "%";
        }):OnChanged(function(Value)
            if type(Library.SetWatermarkTransparency) == "function" then
                Library:SetWatermarkTransparency(Value / 100)
            end
        end)

        Panel:AddButton({
            Text = "Unload";
            Func = function()
                Library:Unload()
            end;
        })

        Panel:AddButton({
            Text = "Rejoin";
            Func = function()
                task.spawn(function()
                    local TeleportService = game:GetService("TeleportService")
                    local LocalPlayer = game:GetService("Players").LocalPlayer
                    local PlaceId = game.PlaceId
                    local JobId = game.JobId

                    if typeof(LocalPlayer) ~= "Instance" then
                        return
                    end

                    -- Teleport(placeId) lets Roblox pick any server. Same server needs the job id.
                    if type(JobId) ~= "string" or JobId == "" then
                        Library:Notify("No server id. Joining a new one.", 3)
                        pcall(function()
                            TeleportService:Teleport(PlaceId, LocalPlayer)
                        end)
                        return
                    end

                    Library:Notify("Rejoining this server...", 2)

                    local triedAsync = false
                    local failedConn
                    failedConn = TeleportService.TeleportInitFailed:Connect(function(Player)
                        if Player ~= LocalPlayer or not failedConn then
                            return
                        end
                        if not triedAsync then
                            triedAsync = true
                            task.defer(function()
                                local Options = Instance.new("TeleportOptions")
                                Options.ServerInstanceId = JobId
                                pcall(function()
                                    TeleportService:TeleportAsync(PlaceId, { LocalPlayer }, Options)
                                end)
                            end)
                            return
                        end
                        failedConn:Disconnect()
                        failedConn = nil
                        Library:Notify("Couldn't rejoin this server.", 4)
                    end)

                    task.delay(20, function()
                        if failedConn then
                            failedConn:Disconnect()
                            failedConn = nil
                        end
                    end)

                    local ok = pcall(function()
                        TeleportService:TeleportToPlaceInstance(PlaceId, JobId, LocalPlayer)
                    end)
                    if not ok and not triedAsync then
                        triedAsync = true
                        local Options = Instance.new("TeleportOptions")
                        Options.ServerInstanceId = JobId
                        pcall(function()
                            TeleportService:TeleportAsync(PlaceId, { LocalPlayer }, Options)
                        end)
                    end
                end)
            end;
        })

        Library:RefreshPopoutLayout(Panel)

        local Host = Library.Window and Library.Window.Holder
        if Host and Panel.Outer then
            Library:PlacePopupBeside(Panel.Outer, Host)
        end

        return Panel
    end

    OptionsButton.MouseButton1Click:Connect(function()
        if Library.Unloaded then
            return
        end

        Library:OpenOptionsMenu()
    end)

    local SearchResultsOuter = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0);
        BorderColor3 = Color3.new(0, 0, 0);
        Visible = false;
        ZIndex = 600;
        Parent = ScreenGui;
    })

    local SearchResultsInner = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.fromScale(1, 1);
        ZIndex = 601;
        Parent = SearchResultsOuter;
    })

    Library:AddToRegistry(SearchResultsInner, {
        BackgroundColor3 = "BackgroundColor";
        BorderColor3 = "OutlineColor";
    })

    local SearchResultsScroll = Library:Create("ScrollingFrame", {
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Position = UDim2.fromOffset(2, 2);
        Size = UDim2.new(1, -4, 1, -4);
        CanvasSize = UDim2.new(0, 0, 0, 0);
        ScrollBarThickness = 0;
        ZIndex = 602;
        Parent = SearchResultsInner;
    })

    Library:Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = SearchResultsScroll;
    })

    local SearchResultRows = {}

    local function ClearSearchResults()
        for _, Row in ipairs(SearchResultRows) do
            Row:Destroy()
        end

        SearchResultRows = {}
    end

    local function HideSearchResults()
        SearchResultsOuter.Visible = false
        Library.OpenedFrames[SearchResultsOuter] = nil
    end

    local SearchResultsWidth = 240

    local function UpdateSearchResultsPosition()
        local ScreenWidth = workspace.CurrentCamera.ViewportSize.X

        -- Anchor the dropdown to the right edge of the search bar (it lives in the
        -- top-right corner) and keep it clamped on-screen instead of overflowing right.
        local AnchorRight = Library.SearchBar.AbsolutePosition.X + Library.SearchBar.AbsoluteSize.X
        local X = math.clamp(AnchorRight - SearchResultsWidth, 4, math.max(4, ScreenWidth - SearchResultsWidth - 4))

        SearchResultsOuter.Position = UDim2.fromOffset(
            math.floor(X),
            math.floor(SearchBox.AbsolutePosition.Y + SearchBox.AbsoluteSize.Y + 1)
        )
    end

    local function ShowSearchResults(Entries)
        ClearSearchResults()

        if #Entries == 0 then
            HideSearchResults()
            return
        end

        local MaxItems = 8
        local RowHeight = 20
        local ScaledRowHeight = RowHeight * DPIScale
        local Count = math.min(#Entries, MaxItems)

        -- Size the dropdown to fit its content (clamped) so text isn't clipped.
        local MaxTextWidth = 0
        for Index = 1, Count do
            local Entry = Entries[Index]
            local Path = string.format("%s \u{203A} %s", Entry.TabName or "Misc", Entry.GroupboxName or "General")
            local PlainText = string.format("%s  (%s \u{00B7} %s)", Entry.Text, Entry.Type or "Element", Path)

            MaxTextWidth = math.max(MaxTextWidth, select(1, Library:GetTextBounds(PlainText, Library.Font, 14 * DPIScale)))
        end

        SearchResultsWidth = math.clamp(MaxTextWidth + 16 * DPIScale, Library.SearchBar.AbsoluteSize.X, 420 * DPIScale)

        for Index = 1, Count do
            local Entry = Entries[Index]

            local Row = Library:Create("TextButton", {
                AutoButtonColor = false;
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Middle;
                Size = UDim2.new(1, 0, 0, RowHeight);
                Text = "";
                ZIndex = 603;
                Parent = SearchResultsScroll;
            })

            Library:AddToRegistry(Row, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            local Path = string.format("%s \u{203A} %s", Entry.TabName or "Misc", Entry.GroupboxName or "General")

            Library:CreateLabel({
                Size = UDim2.new(1, -8, 1, 0);
                Position = UDim2.fromOffset(4, 0);
                TextSize = 14;
                Text = string.format("%s  <font color=\"#8e8e8e\">(%s \u{00B7} %s)</font>", Entry.Text, Entry.Type or "Element", Path);
                TextXAlignment = Enum.TextXAlignment.Left;
                TextTruncate = Enum.TextTruncate.AtEnd;
                RichText = true;
                ZIndex = 604;
                Parent = Row;
            })

            Library:OnHighlight(Row, Row,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "OutlineColor" }
            )

            Row.MouseButton1Click:Connect(function()
                HideSearchResults()
                SearchBox.Text = ""
                Library:NavigateToSearchEntry(Entry)
            end)

            table.insert(SearchResultRows, Row)
        end

        SearchResultsScroll.CanvasSize = UDim2.fromOffset(0, Count * ScaledRowHeight)
        SearchResultsOuter.Size = UDim2.fromOffset(SearchResultsWidth, Count * ScaledRowHeight + 4 * DPIScale)
        UpdateSearchResultsPosition()
        SearchResultsOuter.Visible = true
        Library.OpenedFrames[SearchResultsOuter] = true
    end

    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        if SearchBox.Text == "" then
            HideSearchResults()
            return
        end

        ShowSearchResults(Library:Search(SearchBox.Text))
    end)

    SearchBox.FocusLost:Connect(function()
        task.delay(0.1, function()
            if not SearchBox:IsFocused() and not Library:MouseIsOverFrame(SearchResultsOuter) then
                HideSearchResults()
            end
        end)
    end)

    Library.SearchBar:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdateSearchResultsPosition)

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
        if Library.Unloaded then
            return
        end

        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            if SearchResultsOuter.Visible and not Library:MouseIsOverFrame(SearchResultsOuter) and not Library:MouseIsOverFrame(Library.SearchBar) then
                HideSearchResults()
            end
        end
    end))

    Library:GiveSignal(Outer:GetPropertyChangedSignal("Visible"):Connect(function()
        if not Outer.Visible then
            HideSearchResults()
        end
    end))

    local MainSectionOuter = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 25);
        Size = UDim2.new(1, -16, 1, -33);
        ZIndex = 1;
        Parent = Inner;
    })

    Library:AddToRegistry(MainSectionOuter, {
        BackgroundColor3 = "BackgroundColor";
        BorderColor3 = "OutlineColor";
    })

    local MainSectionInner = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 0, 0, 0);
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = MainSectionOuter;
    })

    Library:AddToRegistry(MainSectionInner, {
        BackgroundColor3 = "BackgroundColor";
    })

    local TabArea = Library:Create("ScrollingFrame", {
        ScrollingDirection = Enum.ScrollingDirection.X;
        CanvasSize = UDim2.new(0, 0, 2, 0);
        HorizontalScrollBarInset = Enum.ScrollBarInset.Always;
        AutomaticCanvasSize = Enum.AutomaticSize.XY;
        ScrollBarThickness = 0;
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 8 - WindowInfo.TabPadding, 0, 4);
        Size = UDim2.new(1, -10, 0, 26);
        ZIndex = 1;
        Parent = MainSectionInner;
    })

    local TabListLayout = Library:Create("UIListLayout", {
        Padding = UDim.new(0, WindowInfo.TabPadding);
        FillDirection = Enum.FillDirection.Horizontal;
        SortOrder = Enum.SortOrder.LayoutOrder;
        VerticalAlignment = Enum.VerticalAlignment.Center;
        Parent = TabArea;
    })

    Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(0, 0, 0, 0);
        LayoutOrder = -1;
        BackgroundTransparency = 1;
        ZIndex = 1;
        Parent = TabArea;
    })
    Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(0, 0, 0, 0);
        LayoutOrder = 9999999;
        BackgroundTransparency = 1;
        ZIndex = 1;
        Parent = TabArea;
    })

    local TabContainer = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 30);
        Size = UDim2.new(1, -16, 1, -38);
        ZIndex = 2;
        Parent = MainSectionInner;
    })
    
    Library:AddToRegistry(TabContainer, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
    })

    function Window:SetWindowTitle(Title)
        if typeof(Title) == "string" then
            Window.Title = Title
            WindowLabel.Text = Window.Title
        end
    end

    for _, Frame in next, { Inner, MainSectionOuter, MainSectionInner, TabContainer } do
        Library:TrackBackdrop(Frame)
    end

    local function WallpaperShowing()
        local ImageOn = BackgroundImage.Visible and BackgroundImage.Image ~= ""
        local VideoOn = InnerVideoBackground.Visible == true
        return ImageOn or VideoOn
    end

    local function SyncWallpaper()
        Library:SetWindowBackgroundTransparency(Library.WindowBackgroundTransparency or 0)
    end

    Library.SyncWallpaper = SyncWallpaper
    InnerVideoBackground:GetPropertyChangedSignal("Visible"):Connect(SyncWallpaper)

    function Window:SetBackgroundImage(NewImage)
        if NewImage == nil then
            NewImage = ""
        end

        if tonumber(NewImage) then
            NewImage = "rbxassetid://" .. tostring(NewImage)
        end

        if typeof(NewImage) ~= "string" then
            return
        end

        Library.BackgroundImage = NewImage

        local Trimmed = NewImage:match("^%s*(.-)%s*$") or ""

        local function paintImage()
            local Trans = Library.BackgroundImageTransparency
            if typeof(Trans) ~= "number" then
                Trans = 0.75
            end

            BackgroundImage.ImageTransparency = math.clamp(Trans, 0, 1)
            BackgroundImage.ImageColor3 = Color3.new(1, 1, 1)
            BackgroundImage.BackgroundTransparency = 1
        end

        if Trimmed == "" then
            BackgroundImage:SetAttribute("LinoriaSource", "")
            BackgroundImage.Image = ""
            BackgroundImage.Visible = false
            SyncWallpaper()
            return
        end

        if Trimmed == (BackgroundImage:GetAttribute("LinoriaSource") or "") and BackgroundImage.Visible and BackgroundImage.Image ~= "" then
            paintImage()
            SyncWallpaper()
            return
        end

        local Resolved = Trimmed
        local Lower = Trimmed:lower()

        if Lower:match("^https?://") then
            Resolved = Library:GetImageAssetFromUrl(Trimmed) or Trimmed
        elseif typeof(isfile) == "function" and typeof(getcustomasset) == "function" then
            local ExistsOk, Exists = pcall(isfile, Trimmed)
            if ExistsOk and Exists then
                local AssetOk, Asset = pcall(getcustomasset, Trimmed)
                if AssetOk and typeof(Asset) == "string" and Asset ~= "" then
                    Resolved = Asset
                end
            end
        end

        local Icon = Library:GetCustomIcon(Resolved)
        if not Icon or typeof(Icon.Url) ~= "string" or Icon.Url == "" then
            if BackgroundImage.Visible and BackgroundImage.Image ~= "" then
                paintImage()
                SyncWallpaper()
                return
            end

            BackgroundImage.Visible = false
            SyncWallpaper()
            return
        end

        BackgroundImage:SetAttribute("LinoriaSource", Trimmed)
        BackgroundImage.Image = Icon.Url
        BackgroundImage.ImageRectOffset = Icon.ImageRectOffset or Vector2.zero
        BackgroundImage.ImageRectSize = Icon.ImageRectSize or Vector2.zero
        paintImage()
        BackgroundImage.Visible = true
        SyncWallpaper()
    end

    function Window:AddDialog(Idx, Info)
        assert(Info.Title, "AddDialog: Missing `Title` string.")
        assert(Info.Description, "AddDialog: Missing `Description` string.")

        local DialogFrame
        local DialogOverlay
        local DialogContainer
        local ButtonsHolder
        local FooterButtonsList = {}

        DialogOverlay = Library:Create("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            Active = false,
            ZIndex = 9000,
            Visible = true,
            Parent = LibraryMainOuterFrame,
        })
        TweenService:Create(DialogOverlay, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.5,
        }):Play()

        DialogFrame = Library:Create("TextButton", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(300, 0),
            ZIndex = 9001,
            Visible = true,
            Parent = DialogOverlay,
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            AutoButtonColor = false,
        })

        local DialogInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.AccentColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9002,
            Parent = DialogFrame,
        })

        Library:AddToRegistry(DialogFrame, {
            BackgroundColor3 = "BackgroundColor",
        })

        Library:AddToRegistry(DialogInner, {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "AccentColor",
        })

        local InnerContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9003,
            Parent = DialogInner,
        })
        local DialogScale = Library:Create("UIScale", {
            Scale = 0.95,
            Parent = DialogFrame,
        })
        TweenService:Create(DialogScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Scale = 1
        }):Play()

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 15),
            PaddingRight = UDim.new(0, 15),
            PaddingTop = UDim.new(0, 15),
            Parent = InnerContainer,
        })
        local _InnerListLayout = Library:Create("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = InnerContainer,
        })

        local HeaderContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = HeaderContainer,
        })
        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 5),
            Parent = HeaderContainer,
        })

        local TitleRow = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9003,
            Parent = HeaderContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = TitleRow,
        })

        local TitleLabel = Library:CreateLabel({
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Title or "Dialog",
            TextSize = 18,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 9003,
            Parent = TitleRow,
            RichText = true,
        })
        if Info.TitleColor then
            TitleLabel.TextColor3 = Info.TitleColor
        else
            Library:AddToRegistry(TitleLabel, { TextColor3 = "FontColor" })
        end

        local DescriptionLabel = Library:CreateLabel({
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Description or "Description",
            TextSize = 14,
            TextTransparency = Info.DescriptionColor and 0 or 0.2,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            ZIndex = 9003,
            LayoutOrder = 2,
            Parent = HeaderContainer,
            RichText = true,
        })
        if Info.DescriptionColor then
            DescriptionLabel.TextColor3 = Info.DescriptionColor
        else
            Library:AddToRegistry(DescriptionLabel, { TextColor3 = "FontColor" })
        end

        DialogContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 4,
            Visible = false,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 1),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = DialogContainer,
        })
        
        local _Sep2 = Library:Create("Frame", {
            BackgroundColor3 = Library.OutlineColor,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 1),
            LayoutOrder = 5,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:AddToRegistry(_Sep2, {
            BackgroundColor3 = "OutlineColor",
        })

        ButtonsHolder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 6,
            ZIndex = 9002,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Wraps = true,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ButtonsHolder,
        })
        Library:Create("UIPadding", {
            PaddingTop = UDim.new(0, 0),
            Parent = ButtonsHolder,
        })

        local Dialog = {
            Elements = {},
            Container = DialogContainer,
        }

        function Dialog:Resize()
            local MaxWidth = LibraryMainOuterFrame.AbsoluteSize.X * 0.75
            local MinWidth = 400 * DPIScale

            local TotalButtonWidth = 0
            local ButtonCount = 0
            local HasButtons = false

            for _, BtnWrap in pairs(FooterButtonsList) do
                HasButtons = true
                ButtonCount = ButtonCount + 1
                TotalButtonWidth = TotalButtonWidth + BtnWrap.Container.Size.X.Offset
            end

            local TargetWidth = MinWidth
            if HasButtons then
                local RequiredWidth = TotalButtonWidth + ((ButtonCount - 1) * 8 * DPIScale) + (30 * DPIScale)
                TargetWidth = math.max(MinWidth, math.min(RequiredWidth, MaxWidth))
            end

            local DescY = select(2, Library:GetTextBounds(DescriptionLabel.Text, Library.Font, 14 * DPIScale, TargetWidth - (30 * DPIScale)))
            DescriptionLabel.Size = UDim2.new(1, 0, 0, DescY)

            local HasElements = false
            for _, v in pairs(DialogContainer:GetChildren()) do
                if not v:IsA("UIListLayout") and not v:IsA("UIPadding") then
                    HasElements = true
                    break
                end
            end

            if HasElements then
                for _, v in pairs(DialogContainer:GetDescendants()) do
                    if not v:IsA("GuiObject") then continue end
                    if v:GetAttribute("ZIndexApplied") then continue end
                    
                    v:SetAttribute("ZIndexApplied", true)
                    v.ZIndex = v.ZIndex + 9003
                end
            end

            DialogContainer.Visible = HasElements

            ButtonsHolder.Visible = HasButtons
            _Sep2.Visible = HasButtons

            DialogFrame.Size = UDim2.fromOffset(TargetWidth, 0)
        end

        function Dialog:SetTitle(Title)
            TitleLabel.Text = Title
            Dialog:Resize()
        end

        function Dialog:SetDescription(Description)
            DescriptionLabel.Text = Description
            Dialog:Resize()
        end

        function Dialog:Dismiss()
            TweenService:Create(DialogScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.95 }):Play()
            TweenService:Create(DialogOverlay, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
            
            task.delay(0.1, function()
                DialogOverlay:Destroy()
            end)

            if Library.Dialogues then Library.Dialogues[Idx] = nil end
            Library.ActiveDialog = nil
        end

        DialogOverlay.MouseButton1Click:Connect(function()
            if Info.OutsideClickDismiss then
                Dialog:Dismiss()
            end
        end)

        function Dialog:RemoveFooterButton(ButtonIdx)
            if FooterButtonsList[ButtonIdx] then
                FooterButtonsList[ButtonIdx].Container:Destroy()
                FooterButtonsList[ButtonIdx] = nil
            end
        end

        function Dialog:SetButtonDisabled(ButtonIdx, Disabled)
            if FooterButtonsList[ButtonIdx] and type(FooterButtonsList[ButtonIdx].SetDisabled) == "function" then
                FooterButtonsList[ButtonIdx]:SetDisabled(Disabled)
            end
        end

        function Dialog:SetButtonOrder(ButtonIdx, Order)
            if FooterButtonsList[ButtonIdx] and FooterButtonsList[ButtonIdx].Container then
                FooterButtonsList[ButtonIdx].Container.LayoutOrder = Order
            end
        end

        function Dialog:AddFooterButton(ButtonIdx, ButtonInfo)
            Dialog:RemoveFooterButton(ButtonIdx)

            local WaitTime = ButtonInfo.WaitTime or 0
            local Variant = ButtonInfo.Variant or "Primary"

            local BtnInnerColor = Library.MainColor
            local BtnBorderColor = Library.OutlineColor
            local DestructiveColor = Color3.fromRGB(220, 38, 38)

            if Variant == "Primary" then
                BtnBorderColor = Library.AccentColor
            elseif Variant == "Secondary" then
                BtnInnerColor = Library.BackgroundColor
                BtnBorderColor = Library.OutlineColor
            elseif Variant == "Destructive" then
                BtnBorderColor = DestructiveColor
            elseif Variant == "Ghost" then
                BtnBorderColor = Library.MainColor
            end

            local LabelX = select(1, Library:GetTextBounds(ButtonInfo.Title or ButtonIdx, Library.Font, 14 * DPIScale))
            local BtnW = LabelX + (24 * DPIScale)
            local BtnH = 20 * DPIScale

            local ButtonContainer = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.fromOffset(BtnW, BtnH),
                LayoutOrder = ButtonInfo.Order or 0,
                ZIndex = 9003,
                Parent = ButtonsHolder,
            })
            Library:AddToRegistry(ButtonContainer, { BorderColor3 = "Black" })

            local TextBtn = Library:Create("TextButton", {
                BackgroundColor3 = BtnInnerColor,
                BorderColor3 = BtnBorderColor,
                BorderMode = Enum.BorderMode.Inset,
                BackgroundTransparency = WaitTime > 0 and 0.5 or 0,
                Size = UDim2.new(1, 0, 1, 0),
                Text = "",
                AutoButtonColor = false,
                ZIndex = 9004,
                Parent = ButtonContainer,
            })

            if Variant == "Primary" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "AccentColor" })
            elseif Variant == "Secondary" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })
            elseif Variant == "Ghost" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "MainColor" })
            end

            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
                }),
                Rotation = 90,
                Parent = TextBtn,
            })

            local HighlightBorderColor = Variant == "Destructive" and DestructiveColor or Library.AccentColor
            ButtonContainer.MouseEnter:Connect(function()
                ButtonContainer.BorderColor3 = HighlightBorderColor
            end)
            ButtonContainer.MouseLeave:Connect(function()
                ButtonContainer.BorderColor3 = Color3.new(0, 0, 0)
            end)

            local TextColor = Library.FontColor
            if Variant == "Destructive" then
                TextColor = Color3.new(1, 1, 1)
            end

            local BtnLabel = Library:CreateLabel({
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = ButtonInfo.Title or ButtonIdx,
                TextColor3 = TextColor,
                TextTransparency = WaitTime > 0 and 0.5 or 0,
                TextSize = 14 * DPIScale,
                ZIndex = 9005,
                Parent = TextBtn,
            })

            if Variant ~= "Destructive" then
                Library:AddToRegistry(BtnLabel, { TextColor3 = "FontColor" })
            end

            local ProgressBar
            if WaitTime > 0 then
                ProgressBar = Library:Create("Frame", {
                    BackgroundColor3 = Library.AccentColor,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 0, 1, -2),
                    Size = UDim2.new(0, 0, 0, 2),
                    ZIndex = 2,
                    Parent = TextBtn,
                })
                Library:AddToRegistry(ProgressBar, { BackgroundColor3 = "AccentColor" })
            end

            local IsActive = WaitTime <= 0

            local ButtonWrap = {
                Container = ButtonContainer,
                SetDisabled = function(self, Disabled)
                    IsActive = not Disabled
                    if Disabled then
                        TweenService:Create(TextBtn, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.5 }):Play()
                        TweenService:Create(BtnLabel, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0.5 }):Play()
                    else
                        TweenService:Create(TextBtn, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
                        TweenService:Create(BtnLabel, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
                    end
                end
            }

            TextBtn.MouseButton1Click:Connect(function()
                if not IsActive then return end

                if ButtonInfo.Callback then
                    ButtonInfo.Callback(Dialog)
                end

                if Info.AutoDismiss ~= false then
                    Dialog:Dismiss()
                end
            end)

            if WaitTime > 0 then
                TweenService:Create(ProgressBar, TweenInfo.new(WaitTime, Enum.EasingStyle.Linear), {
                    Size = UDim2.new(1, 0, 0, 2)
                }):Play()
                
                task.delay(WaitTime, function()
                    ButtonWrap:SetDisabled(false)

                    if ProgressBar then
                        TweenService:Create(ProgressBar, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                            BackgroundTransparency = 1
                        }):Play()
                    end
                end)
            end

            FooterButtonsList[ButtonIdx] = ButtonWrap
        end

        if Info.FooterButtons then
            for BIdx, BInfo in pairs(Info.FooterButtons) do
                if type(BIdx) == "number" and BInfo.Id then BIdx = BInfo.Id end
                Dialog:AddFooterButton(BIdx, BInfo)
            end
        end

        setmetatable(Dialog, BaseGroupbox)

        Library.Dialogues[Idx] = Dialog
        Library.ActiveDialog = Dialog

        Dialog:Resize()

        return Dialog
    end

    function Window:AddTab(Name)
        local Tab = {
            Groupboxes = {};
            Tabboxes = {};
            DependencyGroupboxes = {};
            WarningBox = {
                Bottom = false,
                IsNormal = false,
                LockSize = false,
                Visible = false,
                Title = "WARNING",
                Text = ""
            };
            OriginalName = Name; 
            Name = Name;
            TableType = "Tab";
        }

        local TabButtonWidth = Library:GetTextBounds(Tab.Name, Library.Font, 16)

        local TabButton = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            Size = UDim2.new(0, TabButtonWidth + 8 + 4, 0.85, 0);
            ZIndex = 1;
            Parent = TabArea;
        })

        Library:AddToRegistry(TabButton, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        local TabButtonLabel = Library:CreateLabel({
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, -1);
            Text = Tab.Name;
            ZIndex = 1;
            Parent = TabButton;
        })

        local Blocker = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 0, 1, 0);
            Size = UDim2.new(1, 0, 0, 1);
            BackgroundTransparency = 1;
            ZIndex = 3;
            Parent = TabButton;
        })

        Library:AddToRegistry(Blocker, {
            BackgroundColor3 = "MainColor";
        })

        local TabFrame = Library:Create("Frame", {
            Name = "TabFrame",
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            Visible = false;
            ZIndex = 2;
            Parent = TabContainer;
        })

        local TopBarLabelStroke
        local TopBarHighlight
        local TopBar, TopBarInner, TopBarLabel, TopBarTextLabel, TopBarScrollingFrame
do
            TopBar = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.fromRGB(248, 51, 51);
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 7, 0, 7);
                Size = UDim2.new(1, -13, 0, 0);
                ZIndex = 2;
                Parent = TabFrame;
                Visible = false;
            })

            TopBarInner = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(117, 22, 17);
                BorderColor3 = Color3.new();
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = TopBar;
            })

            TopBarHighlight = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(255, 75, 75);
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = TopBarInner;
            })

            TopBarScrollingFrame = Library:Create("ScrollingFrame", {
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                Size = UDim2.new(1, -8, 1, 0);
                CanvasSize = UDim2.new(0, 0, 0, 0);
                AutomaticCanvasSize = Enum.AutomaticSize.Y;
                ScrollBarThickness = 3;
                ZIndex = 5;
                Parent = TopBarInner;
            })

            TopBarLabel = Library:Create("TextLabel", {
                BackgroundTransparency = 1;
                Font = Library.Font;
                TextStrokeTransparency = 0;
                RichText = true;

                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = "Text";
                TextXAlignment = Enum.TextXAlignment.Left;
                TextColor3 = Color3.fromRGB(255, 55, 55);
                ZIndex = 5;
                Parent = TopBarScrollingFrame;
            })

            TopBarLabelStroke = Library:ApplyTextStroke(TopBarLabel)
            TopBarLabelStroke.Color = Color3.fromRGB(174, 3, 3)

            TopBarTextLabel = Library:CreateLabel({
                RichText = true;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, 0, 0, 14);
                TextSize = 14;
                Text = "Text";
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Top;
                ZIndex = 5;
                Parent = TopBarScrollingFrame;
            })
            
            Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 5);
                Visible = true;
                ZIndex = 1;
                Parent = TopBarInner;
            })
        end
        
        local LeftSide = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 7, 0, 7);
            Size = UDim2.new(0.5, -10, 1, -14);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = "";
            TopImage = "";
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        })

        local RightSide = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0.5, 5, 0, 7);
            Size = UDim2.new(0.5, -10, 1, -14);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = "";
            TopImage = "";
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        })

        Tab.LeftSideFrame = LeftSide
        Tab.RightSideFrame = RightSide

        Library.SearchSideFrames[LeftSide] = Tab
        Library.SearchSideFrames[RightSide] = Tab

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = LeftSide;
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = RightSide;
        })

        if Library.IsMobile then
            local SidesValues = {
                ["Left"] = tick(),
                ["Right"] = tick(),
            }

            LeftSide:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                Library.CanDrag = false

                local ChangeTick = tick()
                SidesValues.Left = ChangeTick
                task.wait(0.15)

                if SidesValues.Left == ChangeTick then
                    Library.CanDrag = true
                end
            end)

            RightSide:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                Library.CanDrag = false

                local ChangeTick = tick()
                SidesValues.Right = ChangeTick
                task.wait(0.15)
                
                if SidesValues.Right == ChangeTick then
                    Library.CanDrag = true
                end
            end)
        end

        for _, Side in next, { LeftSide, RightSide } do
            Side:WaitForChild("UIListLayout"):GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y)
            end)
        end

        function Tab:Resize()
            if TopBar.Visible == true then
                local MaximumSize = math.floor(TabFrame.AbsoluteSize.Y / 3.25)
                local Size = 27 + select(2, Library:GetTextBounds(TopBarTextLabel.Text, Library.Font, 14, Vector2.new(TopBarTextLabel.AbsoluteSize.X, math.huge)))

                if Tab.WarningBox.LockSize == true and Size >= MaximumSize then 
                    Size = MaximumSize
                end

                if Tab.WarningBox.Bottom == true then
                    TopBar.Position = UDim2.new(0, 7, 1, -(Size + 7))
                else
                    TopBar.Position = UDim2.new(0, 7, 0, 7)
                end

                TopBar.Size = UDim2.new(1, -13, 0, Size)
                Size = Size + 10
                
                if TopBar.Position.Y.Offset > 0 then
                    LeftSide.Position = UDim2.new(0, 7, 0, 7 + Size)
                    LeftSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
            
                    RightSide.Position = UDim2.new(0.5, 5, 0, 7 + Size)
                    RightSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
                else
                    LeftSide.Position = UDim2.new(0, 7, 0, 7)
                    LeftSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
            
                    RightSide.Position = UDim2.new(0.5, 5, 0, 7)
                    RightSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
                end
            else
                LeftSide.Position = UDim2.new(0, 7, 0, 7)
                LeftSide.Size = UDim2.new(0.5, -10, 1, -14)
        
                RightSide.Position = UDim2.new(0.5, 5, 0, 7)
                RightSide.Size = UDim2.new(0.5, -10, 1, -14)
            end
        end

        function Tab:UpdateWarningBox(Info)
            if typeof(Info.Bottom) == "boolean"     then Tab.WarningBox.Bottom      = Info.Bottom end
            if typeof(Info.IsNormal) == "boolean"   then Tab.WarningBox.IsNormal      = Info.IsNormal end
            if typeof(Info.LockSize) == "boolean"   then Tab.WarningBox.LockSize    = Info.LockSize end
            if typeof(Info.Visible) == "boolean"    then Tab.WarningBox.Visible     = Info.Visible end
            if typeof(Info.Title) == "string"       then Tab.WarningBox.Title       = Info.Title end
            if typeof(Info.Text) == "string"        then Tab.WarningBox.Text        = Info.Text end

            TopBar.Visible = Tab.WarningBox.Visible
            TopBarLabel.Text = Tab.WarningBox.Title
            TopBarTextLabel.Text = Tab.WarningBox.Text
            if TopBar.Visible then Tab:Resize()
end

            TopBar.BorderColor3 = Tab.WarningBox.IsNormal == true and Color3.fromRGB(27, 42, 53) or Color3.fromRGB(248, 51, 51)
            TopBarInner.BorderColor3 = Tab.WarningBox.IsNormal == true and Library.OutlineColor or Color3.fromRGB(0, 0, 0)
            TopBarInner.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.BackgroundColor or Color3.fromRGB(117, 22, 17)
            TopBarHighlight.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.AccentColor or Color3.fromRGB(255, 75, 75)
             
            TopBarLabel.TextColor3 = Tab.WarningBox.IsNormal == true and Library.FontColor or Color3.fromRGB(255, 55, 55)
            TopBarLabelStroke.Color = Tab.WarningBox.IsNormal == true and Library.Black or Color3.fromRGB(174, 3, 3)

            if not Library.RegistryMap[TopBarInner] then Library:AddToRegistry(TopBarInner, {}) end
            if not Library.RegistryMap[TopBarHighlight] then Library:AddToRegistry(TopBarHighlight, {}) end
            if not Library.RegistryMap[TopBarLabel] then Library:AddToRegistry(TopBarLabel, {}) end
            if not Library.RegistryMap[TopBarLabelStroke] then Library:AddToRegistry(TopBarLabelStroke, {}) end

            Library.RegistryMap[TopBarInner].Properties.BorderColor3 = Tab.WarningBox.IsNormal == true and "OutlineColor" or nil
            Library.RegistryMap[TopBarInner].Properties.BackgroundColor3 = Tab.WarningBox.IsNormal == true and "BackgroundColor" or nil
            Library.RegistryMap[TopBarHighlight].Properties.BackgroundColor3 = Tab.WarningBox.IsNormal == true and "AccentColor" or nil

            Library.RegistryMap[TopBarLabel].Properties.TextColor3 = Tab.WarningBox.IsNormal == true and "FontColor" or nil
            Library.RegistryMap[TopBarLabelStroke].Properties.Color = Tab.WarningBox.IsNormal == true and "Black" or nil
        end

        function Tab:ShowTab()
            Library.ActiveTab = Name
            for _, Tab in next, Window.Tabs do
                Tab:HideTab()
            end

            Blocker.BackgroundTransparency = 0
            TabButton.BackgroundColor3 = Library.MainColor
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = "MainColor"
            TabFrame.Visible = true

            Tab:Resize()

            Library:UpdatePopouts()
        end
        Tab.Show = Tab.ShowTab

        function Tab:HideTab()
            Blocker.BackgroundTransparency = 1
            TabButton.BackgroundColor3 = Library.BackgroundColor
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = "BackgroundColor"
            TabFrame.Visible = false
        end
        Tab.Hide = Tab.HideTab

        function Tab:SetLayoutOrder(Position)
            TabButton.LayoutOrder = Position
            TabListLayout:ApplyLayout()
        end

        function Tab:GetSides()
            return { ["Left"] = LeftSide, ["Right"] = RightSide }
        end

        function Tab:SetName(Name)
            if typeof(Name) == "string" then
                Tab.Name = Name

                local TabButtonWidth = Library:GetTextBounds(Tab.Name, Library.Font, 16)

                TabButton.Size = UDim2.new(0, TabButtonWidth + 8 + 4, 0.85, 0)
                TabButtonLabel.Text = Tab.Name
            end
        end

        function Tab:AddGroupbox(Info)
            local Groupbox = {
                Elements = {};
                Side = Info.Side;
                Tab = Tab;
                Name = Info.Name;
                TableType = "Groupbox";
            }

            local BoxOuter = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 507 + 2);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            })

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })
            Library:TrackBackdrop(BoxOuter)

            local BoxInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            })

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = "BackgroundColor";
            })
            Library:TrackBackdrop(BoxInner)

            local Highlight = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = BoxInner;
            })

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = "AccentColor";
            })

            -- local GroupboxLabel = 
            Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = Info.Name;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 5;
                Parent = BoxInner;
            })

            local Container = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, -4, 1, -20);
                ZIndex = 1;
                Parent = BoxInner;
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Container;
            })

            function Groupbox:Resize()
                local Container = Groupbox.Container
                if typeof(Container) ~= "Instance" then
                    return
                end
                local Size = 0

                for _, Element in next, Container:GetChildren() do
                    if (not Element:IsA("UIListLayout")) and Element.Visible then
                        local yOff = Element.Size and Element.Size.Y and Element.Size.Y.Offset
                        if type(yOff) == "number" then
                            Size = Size + yOff
                        end
                    end
                end

                local dpi = DPIScale or 1
                BoxOuter.Size = UDim2.new(1, 0, 0, (20 * dpi + Size) + 2 + 2)
            end

            Groupbox.Container = Container
            setmetatable(Groupbox, BaseGroupbox)

            --// P detaches this groupbox into its own floating panel.
            local PopoutButton = Library:Create("TextButton", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                AutoButtonColor = false;
                Font = Library.Font;
                TextColor3 = Library.FontColor;
                TextSize = 10;
                Text = "P";
                Size = UDim2.new(0, 14, 0, 14);
                Position = UDim2.new(1, -18, 0, 3);
                ZIndex = 6;
                Parent = BoxInner;
            })

            Library:AddToRegistry(PopoutButton, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
                TextColor3 = "FontColor";
            })

            Library:OnHighlight(PopoutButton, PopoutButton,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "OutlineColor" },
                function() return true end
            )

            function Groupbox:Popout(Info)
                Info = Info or {}

                if typeof(Groupbox._PopoutPanel) == "table" and not Groupbox._PopoutPanel.Destroyed then
                    pcall(function() Library:FitPopoutToContent(Groupbox._PopoutPanel) end)
                    Groupbox._PopoutPanel:SetVisible(true)
                    return Groupbox._PopoutPanel
                end

                if Info.Title == nil then
                    if type(self.Name) == "string" and self.Name ~= "" then
                        Info.Title = self.Name
                    else
                        for _, Inst in next, BoxInner:GetChildren() do
                            if Inst:IsA("TextLabel") and Inst.Text ~= "" then
                                Info.Title = Inst.Text
                                break
                            end
                        end
                    end
                end

                local Recorded = Groupbox.RecordedElements or {}
                local PanelHeight = math.clamp(46 + #Recorded * 26, 120, 560)

                local Panel = Library:CreatePopout({
                    Title = Info.Title or "Popout",
                    Size = Info.Size or UDim2.fromOffset(280, PanelHeight),
                    Position = Info.Position or UDim2.new(0.5, 0, 0.5, 0),
                    Visible = true,
                    ShowWhenMenuClosed = true,
                    Resizable = true,
                })

                local Mirrored = 0

                -- Re-create every element through the REAL library API inside
                -- the panel (correct layout/theming), then bind original <->
                -- mirror so both copies are live and fully interactive.
                for _, Rec in next, Recorded do
                    if Library:MirrorRecordIntoPanel(Panel, Rec) then
                        Mirrored = Mirrored + 1
                    end
                end

                -- Clone fallback only if NOTHING could be re-created via the API
                -- (avoids duplicating the mirrored elements).
                if Mirrored == 0 then
                    local Target = Panel.Container or Panel.Content or Panel.Inner

                    if typeof(Target) ~= "Instance" then
                        Target = (Panel.Outer and Panel.Outer.Parent) or Panel.Outer or Panel
                    end

                    for _, Element in next, Groupbox.Container:GetChildren() do
                        if Element:IsA("UIListLayout") then
                            continue
                        end

                        pcall(function()
                            local Copy = Element:Clone()
                            Copy.Visible = true
                            Copy.Parent = Target
                        end)
                    end

                    pcall(function()
                        if typeof(Target) == "Instance" and Target:IsA("ScrollingFrame") then
                            local Total = 0
                            for _, Child in next, Target:GetChildren() do
                                if not Child:IsA("UIListLayout") and not Child:IsA("UIGridLayout") then
                                    Total = Total + 26 + 4
                                end
                            end
                            Target.CanvasSize = UDim2.fromOffset(0, math.max(Total + 16, 120))
                        end
                    end)
                end

                -- Render fix: raise content above the popout frames + size the canvas.
                pcall(function()
                    Library:FitPopoutToContent(Panel)
                end)

                pcall(function()
                    Library:UpdateColorsUsingRegistry()
                    if type(Panel.SetTransparency) == "function" then
                        Panel:SetTransparency(Panel.Transparency or 0)
                    end
                end)

                Groupbox.Controls = Panel
                Groupbox._PopoutPanel = Panel
                Panel:SetVisible(true)

                if type(Groupbox.Resize) == "function" then
                    Groupbox:Resize()
                end

                return Panel
            end

            PopoutButton.MouseButton1Click:Connect(function()
                if Library.Unloaded then
                    return
                end

                -- Always create/focus popout; don't drop children silently.
                Groupbox:Popout()
            end)

            Groupbox:AddBlank(3)
            Groupbox:Resize()

            Tab.Groupboxes[Info.Name] = Groupbox

            Library.GroupboxByPopoutName = Library.GroupboxByPopoutName or {}
            if type(Groupbox.Name) == "string" and Groupbox.Name ~= "" then
                Library.GroupboxByPopoutName[Groupbox.Name] = Groupbox
            end

            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name)
            return Tab:AddGroupbox({ Side = 1; Name = Name; })
        end

        function Tab:AddRightGroupbox(Name)
            return Tab:AddGroupbox({ Side = 2; Name = Name; })
        end

        function Tab:AddTabbox(Info)
            local Tabbox = {
                Tabs = {};
                Tab = Tab;
                Name = Info.Name;
            }

            local BoxOuter = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 0);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            })

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })
            Library:TrackBackdrop(BoxOuter)

            local BoxInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            })

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = "BackgroundColor";
            })
            Library:TrackBackdrop(BoxInner)

            local Highlight = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 10;
                Parent = BoxInner;
            })

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = "AccentColor";
            })

            local TabboxButtons = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 1);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 5;
                Parent = BoxInner;
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabboxButtons;
            })

            function Tabbox:AddTab(Name)
                local Tab = {
                    Elements = {};
                    Container = nil;
                    TableType = "TabboxTab";
                }

                local Button = Library:Create("Frame", {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Color3.new(0, 0, 0);
                    Size = UDim2.new(0.5, 0, 1, 0);
                    ZIndex = 6;
                    Parent = TabboxButtons;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                })

                -- local ButtonLabel = 
                Library:CreateLabel({
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = 14;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 7;
                    Parent = Button;
                    RichText = true;
                })

                local Block = Library:Create("Frame", {
                    BackgroundColor3 = Library.BackgroundColor;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0, 0, 1, 0);
                    Size = UDim2.new(1, 0, 0, 1);
                    Visible = false;
                    ZIndex = 9;
                    Parent = Button;
                })

                Library:AddToRegistry(Block, {
                    BackgroundColor3 = "BackgroundColor";
                })

                local Container = Library:Create("Frame", {
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 4, 0, 20);
                    Size = UDim2.new(1, -4, 1, -20);
                    ZIndex = 1;
                    Visible = false;
                    Parent = BoxInner;
                })

                Library:Create("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Parent = Container;
                })

                function Tab:Show()
                    for _, Tab in next, Tabbox.Tabs do
                        Tab:Hide()
                    end

                    Container.Visible = true
                    Block.Visible = true

                    Button.BackgroundColor3 = Library.BackgroundColor
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = "BackgroundColor"

                    Tab:Resize()
                end

                function Tab:Hide()
                    Container.Visible = false
                    Block.Visible = false

                    Button.BackgroundColor3 = Library.MainColor
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = "MainColor"
                end

                function Tab:Resize()
                    local TabCount = 0

                    for _, Tab in next, Tabbox.Tabs do
                        TabCount = TabCount + 1
                    end

                    for _, Button in next, TabboxButtons:GetChildren() do
                        if not Button:IsA("UIListLayout") then
                            Button.Size = UDim2.new(1 / TabCount, 0, 1, 0)
                        end
                    end

                    if (not Container.Visible) then
                        return
                    end

                    local Size = 0

                    for _, Element in next, Tab.Container:GetChildren() do
                        if (not Element:IsA("UIListLayout")) and Element.Visible then
                            Size = Size + Element.Size.Y.Offset
                        end
                    end

                    BoxOuter.Size = UDim2.new(1, 0, 0, (20 * DPIScale + Size) + 2 + 2)
                end

                Button.InputBegan:Connect(function(Input)
                    if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                        Tab:Show()
                        Tab:Resize()
                    end
                end)

                Tab.Container = Container
                Tab.Name = Name
                Tab.ParentTab = Tabbox.Tab
                Tabbox.Tabs[Name] = Tab

                setmetatable(Tab, BaseGroupbox)

                Tab:AddBlank(3)
                Tab:Resize()

                -- Show first tab (number is 2 cus of the UIListLayout that also sits in that instance)
                if #TabboxButtons:GetChildren() == 2 then
                    Tab:Show()
                end

                return Tab
            end

            Tab.Tabboxes[Info.Name or ""] = Tabbox

            return Tabbox
        end

        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 1; })
        end

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 2; })
        end

        TabButton.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Tab:ShowTab()
            end
        end)

        TopBar:GetPropertyChangedSignal("Visible"):Connect(function()
            Tab:Resize()
        end)

        -- This was the first tab added, so we show it by default.
        Library.TotalTabs = Library.TotalTabs + 1
        if Library.TotalTabs == 1 then
            Tab:ShowTab()
        end

        Window.Tabs[Name] = Tab
        return Tab
    end

    local TransparencyCache = {}
    local Toggled = false
    local Fading = false
    
    function Window:Toggle(Toggling)
        if typeof(Toggling) == "boolean" and Toggling == Toggled then return end
        if Fading then return end

        local FadeTime = WindowInfo.MenuFadeTime
        Fading = true
        Toggled = (not Toggled)

        Library.Toggled = Toggled
        if WindowInfo.UnlockMouseWhileOpen then
            ModalElement.Modal = Library.Toggled
        end

        Library:UpdatePopouts()

        if Toggled then
            -- A bit scuffed, but if we're going from not toggled -> toggled we want to show the frame immediately so that the fade is visible.
            Outer.Visible = true

            --// Make sure every control shows its real value when the menu
            --// (re)opens, even if values changed while it was closed \\--
            task.spawn(function()
                pcall(function()
                    Library:ResyncMenuElements()
                end)
            end)

            if DrawingLib.drawing_replaced ~= true and IsBadDrawingLib ~= true then
                IsBadDrawingLib = not (pcall(function()
                    local Cursor = DrawingLib.new("Triangle")
                    Cursor.Thickness = 1
                    Cursor.Filled = true
                    Cursor.Visible = Library.ShowCustomCursor

                    local CursorOutline = DrawingLib.new("Triangle")
                    CursorOutline.Thickness = 1
                    CursorOutline.Filled = false
                    CursorOutline.Color = Color3.new(0, 0, 0)
                    CursorOutline.Visible = Library.ShowCustomCursor
                    
                    local OldMouseIconState = InputService.MouseIconEnabled
                    pcall(function() RunService:UnbindFromRenderStep("LinoriaCursor") end)
                    RunService:BindToRenderStep("LinoriaCursor", Enum.RenderPriority.Camera.Value - 1, function()
                        InputService.MouseIconEnabled = not Library.ShowCustomCursor
                        local mPos = InputService:GetMouseLocation()
                        local X, Y = mPos.X, mPos.Y
                        Cursor.Color = Library.AccentColor
                        Cursor.PointA = Vector2.new(X, Y)
                        Cursor.PointB = Vector2.new(X + 16, Y + 6)
                        Cursor.PointC = Vector2.new(X + 6, Y + 16)
                        Cursor.Visible = Library.ShowCustomCursor
                        CursorOutline.PointA = Cursor.PointA
                        CursorOutline.PointB = Cursor.PointB
                        CursorOutline.PointC = Cursor.PointC
                        CursorOutline.Visible = Library.ShowCustomCursor

                        if not Toggled or (not ScreenGui or not ScreenGui.Parent) then
                            InputService.MouseIconEnabled = OldMouseIconState
                            if Cursor then Cursor:Destroy() end
                            if CursorOutline then CursorOutline:Destroy() end
                            RunService:UnbindFromRenderStep("LinoriaCursor")
                        end
                    end)
                end))
            end
        end

        for _, Option in Options do
            task.spawn(function()
                if Option.Type == "Dropdown" then
                    Option:CloseDropdown()

                elseif Option.Type == "KeyPicker" then
                    Option:SetModePickerVisibility(false)

                elseif Option.Type == "ColorPicker" then
                    Option.ContextMenu:Hide()
                    Option:Hide()
                end
            end)
        end

        for _, Desc in next, Outer:GetDescendants() do
            local Properties = {}

            if Desc:IsA("ImageLabel") then
                table.insert(Properties, "ImageTransparency")
                table.insert(Properties, "BackgroundTransparency")

            elseif Desc:IsA("TextLabel") or Desc:IsA("TextBox") then
                table.insert(Properties, "TextTransparency")

            elseif Desc:IsA("Frame") or Desc:IsA("ScrollingFrame") then
                table.insert(Properties, "BackgroundTransparency")
                
            elseif Desc:IsA("UIStroke") then
                table.insert(Properties, "Transparency")
            end

            local Cache = TransparencyCache[Desc]

            if (not Cache) then
                Cache = {}
                TransparencyCache[Desc] = Cache
            end

            local KeepClear = Desc:GetAttribute("LinoriaBackdrop") == true and not Library:TransparencyIsOwned(Desc)

            for _, Prop in next, Properties do
                -- Snapshot the open look when closing. Sampling on the way
                -- back in used to store the faded value and stack a grey veil.
                if not Toggled and type(Desc[Prop]) == "number" and Desc[Prop] < 0.999 then
                    Cache[Prop] = Desc[Prop]
                elseif Cache[Prop] == nil and type(Desc[Prop]) == "number" then
                    Cache[Prop] = Desc[Prop]
                end

                local Target = Toggled and Cache[Prop] or 1
                if KeepClear and Prop == "BackgroundTransparency" then
                    Target = Toggled and (Library.WindowBackgroundTransparency or 0) or 1
                end

                if Target == nil or Target == Desc[Prop] or (Target == 1 and Cache[Prop] == 1 and Toggled) then
                    continue
                end

                TweenService:Create(Desc, TweenInfo.new(FadeTime, Enum.EasingStyle.Linear), { [Prop] = Target }):Play()
            end
        end

        task.wait(FadeTime)
        Outer.Visible = Toggled
        Fading = false
        if Toggled then
            SyncWallpaper()
        end
    end

    function Library:Toggle(Toggling)
        return Window:Toggle(Toggling)
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed) -- :sob:
        if Library.Unloaded then
            return
        end
        
        if typeof(Library.ToggleKeybind) == "table" and Library.ToggleKeybind.Type == "KeyPicker" then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end

        elseif Input.KeyCode == Enum.KeyCode.RightControl or (Input.KeyCode == Enum.KeyCode.RightShift and (not Processed)) then
            task.spawn(Library.Toggle)
        end
    end))

    if Library.IsMobile then
        local ToggleUIOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0.008, 0, 0.018, 0);
            Size = UDim2.new(0, 77, 0, 30);
            ZIndex = 200;
            Visible = true;
            Parent = ScreenGui;
        })
        Library.ToggleUI = ToggleUIOuter
    
        local ToggleUIInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.AccentColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 201;
            Parent = ToggleUIOuter;
        })
    
        Library:AddToRegistry(ToggleUIInner, {
            BorderColor3 = "AccentColor";
        })
    
        local ToggleUIInnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 202;
            Parent = ToggleUIInner;
        })
    
        local ToggleUIGradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = ToggleUIInnerFrame;
        })
    
        Library:AddToRegistry(ToggleUIGradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })
    
        local ToggleUIButton = Library:Create("TextButton", {
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -4, 1, 0);
            BackgroundTransparency = 1;
            Font = Library.Font;
            Text = "Toggle UI";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextStrokeTransparency = 0;
            ZIndex = 203;
            Parent = ToggleUIInnerFrame;
        })
    
        Library:MakeDraggableUsingParent(ToggleUIButton, ToggleUIOuter)

        ToggleUIButton.MouseButton1Down:Connect(function()
            Library:Toggle()
        end)

        -- Lock
        local LockUIOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0.008, 0, 0.075, 0);
            Size = UDim2.new(0, 77, 0, 30);
            ZIndex = 200;
            Visible = true;
            Parent = ScreenGui;
        })
        Library.LockUI = LockUIOuter
    
        local LockUIInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.AccentColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 201;
            Parent = LockUIOuter;
        })
    
        Library:AddToRegistry(LockUIInner, {
            BorderColor3 = "AccentColor";
        })
    
        local LockUIInnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 202;
            Parent = LockUIInner;
        })
    
        local LockUIGradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = LockUIInnerFrame;
        })
    
        Library:AddToRegistry(LockUIGradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })
    
        local LockUIButton = Library:Create("TextButton", {
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -4, 1, 0);
            BackgroundTransparency = 1;
            Font = Library.Font;
            Text = "Lock UI";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextStrokeTransparency = 0;
            ZIndex = 203;
            Parent = LockUIInnerFrame;
        })
    
        Library:MakeDraggableUsingParent(LockUIButton, LockUIOuter)
        
        LockUIButton.MouseButton1Down:Connect(function()
            Library.CantDragForced = not Library.CantDragForced
            LockUIButton.Text = Library.CantDragForced and "Unlock UI" or "Lock UI"
        end)
    end

    Window.Holder = Outer
    Library.Window = Window

    Window:SetBackgroundImage(WindowInfo.BackgroundImage or Library.BackgroundImage or "")
    if WindowInfo.AutoShow then task.spawn(Library.Toggle) end

    return Window
end

local function OnPlayerChange()
    if Library.Unloaded then
        return
    end

    local PlayerList, ExcludedPlayerList = GetPlayers(false, true), GetPlayers(true, true)
    local StringPlayerList, StringExcludedPlayerList = GetPlayers(false, false), GetPlayers(true, false)

    for _, Value in next, Options do
        if Value.SetValues and Value.Type == "Dropdown" and Value.SpecialType == "Player" then
            Value:SetValues(
                if Value.ReturnInstanceInstead then
                    (if Value.ExcludeLocalPlayer then ExcludedPlayerList else PlayerList)
                else
                    (if Value.ExcludeLocalPlayer then StringExcludedPlayerList else StringPlayerList)
            )
        end
    end
end

local function OnTeamChange()
    if Library.Unloaded then
        return
    end
    
    local TeamList = GetTeams(false)
    local StringTeamList = GetTeams(true)

    for _, Value in next, Options do
        if Value.SetValues and Value.Type == "Dropdown" and Value.SpecialType == "Team" then
            Value:SetValues(if Value.ReturnInstanceInstead then TeamList else StringTeamList)
        end
    end
end

Library:GiveSignal(Players.PlayerAdded:Connect(OnPlayerChange))
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange))

Library:GiveSignal(Teams.ChildAdded:Connect(OnTeamChange))
Library:GiveSignal(Teams.ChildRemoved:Connect(OnTeamChange))

--// Rainbow Handler \\--
local RainbowStep = 0
local Hue = 0

Library:GiveSignal(RunService.RenderStepped:Connect(function(Delta)
    if Library.Unloaded then
        return
    end

    RainbowStep = RainbowStep + Delta
    if RainbowStep >= (1 / 60) then
        RainbowStep = 0

        Hue = Hue + (1 / 400)

        if Hue > 1 then
            Hue = 0
        end

        Library.CurrentRainbowHue = Hue
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1)
    end
end))

----
--// Favorites: one shared window that mirrors any section marked with the star.
do
    local function Snapshot(Container)
        local Seen = {}

        if typeof(Container) == "Instance" then
            for _, Child in next, Container:GetChildren() do
                Seen[Child] = true
            end
        end

        return Seen
    end

    local function CollectNew(Container, Seen, Into)
        if typeof(Container) ~= "Instance" then
            return
        end

        for _, Child in next, Container:GetChildren() do
            if not Seen[Child] then
                table.insert(Into, Child)
            end
        end
    end

    function Library:SyncFavoritesHint()
        local Hint = Library.FavoritesHint
        if typeof(Hint) ~= "Instance" then
            return
        end

        local Any = false
        for _, On in next, Library.FavoriteKeys or {} do
            if On then
                Any = true
                break
            end
        end

        Hint.Visible = not Any
        Hint.Size = Any and UDim2.new(1, -8, 0, 0) or UDim2.new(1, -8, 0, 36)
    end

    function Library:EnsureFavoritesPopout()
        if typeof(Library.FavoritesPanel) == "table" and not Library.FavoritesPanel.Destroyed then
            return Library.FavoritesPanel
        end

        local Panel = Library:CreatePopout({
            Title = "Favorites";
            Size = UDim2.fromOffset(300, 380);
            Position = UDim2.new(0.78, 0, 0.42, 0);
            Visible = false;
            ShowWhenMenuClosed = true;
            Resizable = true;
        })

        Library.FavoritesHint = Library:CreateLabel({
            Size = UDim2.new(1, -8, 0, 36);
            Text = "Click the star on a toggle, slider, or button to pin it here.";
            TextSize = 14;
            TextWrapped = true;
            TextXAlignment = Enum.TextXAlignment.Left;
            LayoutOrder = -1;
            ZIndex = 5;
            Parent = Panel.Container or Panel.Content;
        })

        Library.FavoritesPanel = Panel

        local PreviousChanged = Panel.OnChanged
        Panel.OnChanged = function(Visible)
            if type(PreviousChanged) == "function" then
                pcall(PreviousChanged, Visible)
            end

            local Toggle = Toggles and Toggles.Options_ShowFavorites
            if Toggle and Toggle.Value ~= Visible and type(Toggle.SetValue) == "function" then
                Library._FavToggleSync = true
                pcall(function()
                    Toggle:SetValue(Visible and true or false)
                end)
                Library._FavToggleSync = false
            end
        end

        return Panel
    end

    function Library:ShowFavorites()
        local Panel = Library:EnsureFavoritesPopout()

        if typeof(Panel) == "table" and not Panel.Destroyed then
            Panel:SetVisible(true)
            pcall(function()
                Library:FitPopoutToContent(Panel)
            end)
        end

        return Panel
    end

    local FavMethods = {
        AddToggle = true;
        AddSlider = true;
        AddDropdown = true;
        AddInput = true;
        AddButton = true;
    }

    function Library:FavoriteKey(Groupbox, Method, Element, Args)
        local Id = nil
        if Method == "AddButton" then
            local Info = Args and Args[1]
            if type(Info) == "table" then
                Id = Info.Text
            else
                Id = Info
            end
        else
            Id = Args and Args[1]
        end

        if type(Id) ~= "string" or Id == "" then
            Id = (type(Element) == "table" and (Element.Text or Element.OriginalText)) or Method
        end

        local Section = (type(Groupbox) == "table" and Groupbox.Name) or ""
        return tostring(Section) .. "/" .. tostring(Method) .. ":" .. tostring(Id)
    end

    function Library:AttachFavoriteStar(Groupbox, Rec, Element)
        if typeof(Rec) ~= "table" or typeof(Element) ~= "table" or Rec._Star or not FavMethods[Rec.Method] then
            return
        end

        if type(Groupbox) == "table" and (Groupbox.TableType == "Popout" or Groupbox == Library.FavoritesPanel) then
            return
        end

        local Row = nil
        if Rec.Method == "AddButton" then
            Row = Element.Outer
        else
            Row = Element.TextLabel
        end

        if typeof(Row) ~= "Instance" then
            return
        end

        Rec._FavKey = Library:FavoriteKey(Groupbox, Rec.Method, Element, Rec.Args)
        Library.FavoriteRecords = Library.FavoriteRecords or {}
        Library.FavoriteRecords[Rec._FavKey] = Rec

        local Star = Library:Create("TextButton", {
            BackgroundTransparency = 1;
            AutoButtonColor = false;
            Text = "";
            Size = UDim2.fromOffset(12, 12);
            ZIndex = (Row.ZIndex or 5) + 3;
            Parent = Row;
        })

        local Icon = nil
        local Asset = Library:GetCustomIcon("star")
        if typeof(Asset) == "table" and type(Asset.Url) == "string" then
            Icon = Library:Create("ImageLabel", {
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                Image = Asset.Url;
                ImageRectOffset = Asset.ImageRectOffset;
                ImageRectSize = Asset.ImageRectSize;
                ImageColor3 = Library.IconColor;
                ZIndex = Star.ZIndex + 1;
                Parent = Star;
            })
        else
            Star.Font = Enum.Font.GothamBold
            Star.TextSize = 13
            Star.Text = "★"
            Star.TextColor3 = Library.IconColor
        end

        if Row:FindFirstChildOfClass("UIListLayout") then
            Star.LayoutOrder = 1000
        else
            Star.AnchorPoint = Vector2.new(1, 0.5)
            Star.Position = UDim2.new(1, -1, 0.5, 0)
            if Rec.Method == "AddButton" and typeof(Element.Label) == "Instance" then
                Element.Label.Size = UDim2.new(1, -16, 1, 0)
            elseif Row:IsA("TextLabel") then
                local Y = Row.Size.Y
                Row.Size = UDim2.new(1, -14, Y.Scale, Y.Offset)
            end
        end

        local function Paint()
            local On = Rec._Favorited == true
            local Color = On and Library.AccentColor or Library.IconColor
            if Icon then
                Icon.ImageColor3 = Color
                Icon.ImageTransparency = On and 0 or 0.55
            else
                Star.TextColor3 = Color
                Star.TextTransparency = On and 0 or 0.55
            end
        end

        Rec._Star = Star
        Rec._PaintFavorite = Paint
        Element.FavoriteButton = Star
        Paint()

        Star.MouseButton1Click:Connect(function()
            if Library.Unloaded then
                return
            end
            Library:SetElementFavorite(Rec, not Rec._Favorited)
        end)

        if Library.FavoriteKeys and Library.FavoriteKeys[Rec._FavKey] then
            Library:SetElementFavorite(Rec, true)
        end
    end

    local function RememberNode(Rec, Node)
        if typeof(Node) ~= "Instance" then
            return
        end

        Rec._FavNodes = Rec._FavNodes or {}

        for _, Existing in next, Rec._FavNodes do
            if Existing == Node then
                Node.Visible = true
                return
            end
        end

        table.insert(Rec._FavNodes, Node)
        Node.Visible = true
    end

    function Library:ReleaseFavoriteNodes(Rec)
        if typeof(Rec) ~= "table" then
            return
        end

        local Seen = {}

        local function Kill(Node)
            if typeof(Node) ~= "Instance" or Seen[Node] then
                return
            end

            Seen[Node] = true
            pcall(function()
                Node:Destroy()
            end)
        end

        for _, Node in next, Rec._FavNodes or {} do
            Kill(Node)
        end

        local Mirror = Rec._FavMirror
        if typeof(Mirror) == "table" then
            Kill(Mirror.Outer)
            if type(Mirror._FavParts) == "table" then
                for _, Part in next, Mirror._FavParts do
                    Kill(Part)
                end
            end
        end

        Kill(Rec._FavRow)
        Rec._FavNodes = nil
        Rec._FavMirror = nil
        Rec._FavRow = nil
        Rec._FavMirrored = false
    end

    local function RevealFavorites(Panel)
        if typeof(Panel) ~= "table" or Panel.Destroyed then
            return
        end

        local Content = Panel.Container or Panel.Content
        if typeof(Content) == "Instance" then
            pcall(function()
                Library:BringToFront(Content, 300)
            end)
        end

        pcall(function()
            if type(Panel.Resize) == "function" then
                Panel:Resize()
            end
        end)

        pcall(function()
            Library:FitPopoutToContent(Panel)
        end)
    end

    function Library:MirrorFavoriteRecord(Rec)
        if typeof(Rec) ~= "table" or Rec._FavMirrored or not Rec._Favorited then
            return
        end

        local Panel = Library:EnsureFavoritesPopout()
        local Container = Panel and (Panel.Container or Panel.Content)
        if typeof(Panel) ~= "table" or Panel.Destroyed or typeof(Container) ~= "Instance" then
            return
        end

        Rec._FavNodes = Rec._FavNodes or {}

        local Before = Snapshot(Container)
        Library._MirrorFrames = {}
        Library._CollectMirrorFrames = true

        local Ok, Mirrored = pcall(function()
            return Library:MirrorRecordIntoPanel(Panel, Rec, "_fav")
        end)

        Library._CollectMirrorFrames = false
        local Frames = Library._MirrorFrames or {}
        Library._MirrorFrames = nil

        if not Ok then
            Mirrored = nil
        end

        if typeof(Rec._FavMirror) == "table" then
            Mirrored = Rec._FavMirror
        end

        CollectNew(Container, Before, Rec._FavNodes)

        for _, Node in next, Rec._FavNodes do
            if typeof(Node) == "Instance" then
                Node.Visible = true
            end
        end

        for _, Node in next, Frames do
            RememberNode(Rec, Node)
        end

        if typeof(Mirrored) == "table" then
            RememberNode(Rec, Mirrored.Outer)
            if type(Mirrored._FavParts) == "table" then
                for _, Part in next, Mirrored._FavParts do
                    RememberNode(Rec, Part)
                end
            end
            Rec._FavMirror = Mirrored
        end

        if #Rec._FavNodes == 0 then
            Rec._FavNodes = nil
            return
        end

        -- One row per favorite. Pieces of a slider (label, gap, bar) used to
        -- share a LayoutOrder, and the list then tie-breaks by instance name,
        -- which groups every Frame, TextButton, and TextLabel together.
        local Parts = {}
        for _, Node in ipairs(Rec._FavNodes) do
            if typeof(Node) == "Instance" and Node.Parent == Container and Node ~= Library.FavoritesHint then
                Parts[#Parts + 1] = Node
            end
        end

        if #Parts > 0 then
            local Row = Library:Create("Frame", {
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 0);
                ClipsDescendants = false;
                ZIndex = 5;
                Parent = Container;
            })
            Row:SetAttribute("LinoriaFavRow", true)

            local RowLayout = Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Row;
            })

            for Index, Node in ipairs(Parts) do
                Node.LayoutOrder = Index
                Node.Parent = Row
            end

            local function FitRow()
                Row.Size = UDim2.new(1, 0, 0, RowLayout.AbsoluteContentSize.Y)
            end

            RowLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(FitRow)
            FitRow()
            task.defer(FitRow)

            Rec._FavRow = Row
            RememberNode(Rec, Row)
        end

        Rec._FavMirrored = true
        Library:SyncFavoritesHint()
        RevealFavorites(Panel)
        pcall(function()
            Library:UpdateColorsUsingRegistry()
        end)

        -- Layout's AbsoluteContentSize is often still 0 on this frame.
        task.defer(function()
            RevealFavorites(Panel)
            pcall(function()
                Library:UpdateColorsUsingRegistry()
            end)
        end)
    end

    function Library:FavoriteIndex(Key)
        if type(Key) ~= "string" then
            return nil
        end

        for Index, Existing in ipairs(Library.FavoriteOrder or {}) do
            if Existing == Key then
                return Index
            end
        end

        return nil
    end

    function Library:RememberFavoriteOrder(Key)
        if type(Key) ~= "string" or Key == "" or Library:FavoriteIndex(Key) then
            return
        end

        Library.FavoriteOrder = Library.FavoriteOrder or {}
        Library.FavoriteOrder[#Library.FavoriteOrder + 1] = Key
    end

    function Library:ForgetFavoriteOrder(Key)
        local Order = Library.FavoriteOrder
        if type(Order) ~= "table" or type(Key) ~= "string" then
            return
        end

        for Index = #Order, 1, -1 do
            if Order[Index] == Key then
                table.remove(Order, Index)
            end
        end
    end

    function Library:ApplyFavoriteLayoutOrder(Rec)
        if typeof(Rec) ~= "table" then
            return
        end

        local Index = Library:FavoriteIndex(Rec._FavKey)
        local Row = Rec._FavRow
        if not Index or typeof(Row) ~= "Instance" then
            return
        end

        Row.LayoutOrder = Index
    end

    function Library:SyncFavoriteOrderFromPanel()
        local Panel = Library.FavoritesPanel
        local Container = Panel and (Panel.Container or Panel.Content)
        if typeof(Container) ~= "Instance" then
            return
        end

        local Wanted = 0
        for _, On in next, Library.FavoriteKeys or {} do
            if On == true then
                Wanted += 1
            end
        end
        if Wanted == 0 then
            return
        end

        local RowKey = {}
        for Key, Rec in next, Library.FavoriteRecords or {} do
            if Library.FavoriteKeys and Library.FavoriteKeys[Key] == true and typeof(Rec) == "table" and Rec._Favorited and typeof(Rec._FavRow) == "Instance" then
                RowKey[Rec._FavRow] = Key
            end
        end

        local Rows = {}
        for _, Child in next, Container:GetChildren() do
            if Child:IsA("GuiObject") and Child:GetAttribute("LinoriaFavRow") == true and RowKey[Child] then
                Rows[#Rows + 1] = Child
            end
        end

        -- A save during startup only has some rows built. Rewriting the
        -- order from those rows put the first created control at the top.
        if #Rows ~= Wanted then
            return
        end

        table.sort(Rows, function(A, B)
            if A.LayoutOrder ~= B.LayoutOrder then
                return A.LayoutOrder < B.LayoutOrder
            end
            return A.AbsolutePosition.Y < B.AbsolutePosition.Y
        end)

        if #Rows > 1 then
            local Same = true
            for _, Row in ipairs(Rows) do
                if Row.LayoutOrder ~= Rows[1].LayoutOrder then
                    Same = false
                    break
                end
            end
            if Same then
                return
            end
        end

        local Order = {}
        local Seen = {}
        for _, Row in ipairs(Rows) do
            local Key = RowKey[Row]
            if type(Key) == "string" and not Seen[Key] then
                Order[#Order + 1] = Key
                Seen[Key] = true
            end
        end

        if #Order ~= Wanted then
            return
        end

        Library.FavoriteOrder = Order
    end

    function Library:GetFavoriteList()
        Library:SyncFavoriteOrderFromPanel()

        local List = {}
        local Seen = {}

        for _, Key in ipairs(Library.FavoriteOrder or {}) do
            if Library.FavoriteKeys and Library.FavoriteKeys[Key] == true and not Seen[Key] then
                Seen[Key] = true
                List[#List + 1] = Key
            end
        end

        -- Starred before an order existed. Append in record order.
        -- Sorting the key would group them by type, because the key
        -- contains AddToggle / AddSlider / AddButton.
        for Key, On in next, Library.FavoriteKeys or {} do
            if On == true and type(Key) == "string" and not Seen[Key] then
                Seen[Key] = true
                List[#List + 1] = Key
            end
        end

        return List
    end

    function Library:ApplyFavoriteList(List)
        local Wanted = {}
        local Order = {}

        if type(List) == "table" then
            for _, Key in ipairs(List) do
                if type(Key) == "string" and string.find(Key, "/", 1, true) and not Wanted[Key] then
                    Wanted[Key] = true
                    Order[#Order + 1] = Key
                end
            end
        end

        Library.FavoriteKeys = Wanted
        Library.FavoriteOrder = Order

        for _, Key in ipairs(Order) do
            local Rec = Library.FavoriteRecords and Library.FavoriteRecords[Key]
            if typeof(Rec) == "table" then
                if Rec._Favorited ~= true then
                    Library:SetElementFavorite(Rec, true)
                else
                    Library:ApplyFavoriteLayoutOrder(Rec)
                end
            end
        end

        for Key, Rec in next, Library.FavoriteRecords or {} do
            if typeof(Rec) == "table" and Rec._Favorited and Wanted[Key] ~= true then
                Library:SetElementFavorite(Rec, false)
            end
        end

        for _, Key in ipairs(Library.FavoriteOrder or {}) do
            local Rec = Library.FavoriteRecords and Library.FavoriteRecords[Key]
            if typeof(Rec) == "table" then
                Library:ApplyFavoriteLayoutOrder(Rec)
            end
        end
    end

    function Library:SetElementFavorite(Rec, On)
        if typeof(Rec) ~= "table" then
            return
        end

        On = On and true or false
        Rec._Favorited = On

        if type(Rec._PaintFavorite) == "function" then
            pcall(Rec._PaintFavorite)
        end

        Library.FavoriteKeys = Library.FavoriteKeys or {}
        if type(Rec._FavKey) == "string" and Rec._FavKey ~= "" then
            Library.FavoriteKeys[Rec._FavKey] = On or nil
            if On then
                Library:RememberFavoriteOrder(Rec._FavKey)
            else
                Library:ForgetFavoriteOrder(Rec._FavKey)
            end
        end

        if On then
            Library:ShowFavorites()
            Library:MirrorFavoriteRecord(Rec)
            Library:ApplyFavoriteLayoutOrder(Rec)

            for _, Node in next, Rec._FavNodes or {} do
                if typeof(Node) == "Instance" then
                    Node.Visible = true
                end
            end

            if typeof(Library.FavoritesPanel) == "table" then
                RevealFavorites(Library.FavoritesPanel)
            end
        else
            -- Destroy the copy. Hiding it left button rows on screen: the
            -- frames were easy to miss, and a later layout pass showed them
            -- again with nothing left that knew how to remove them.
            Library:ReleaseFavoriteNodes(Rec)

            if typeof(Library.FavoritesPanel) == "table" then
                RevealFavorites(Library.FavoritesPanel)
            end
        end

        Library:SyncFavoritesHint()

        if type(Library.SaveKeybindFilters) == "function" then
            Library:SaveKeybindFilters()
        end
    end
end

----
--// Record how elements are created on groupboxes/popouts so Groupbox:Popout
--// can mirror them into a floating panel with full interactivity.
do
    local RecordedMethods = {
        "AddBlank", "AddDivider", "AddLabel", "AddButton",
        "AddToggle", "AddSlider", "AddDropdown", "AddInput",
        "AddDependencyBox", "AddDependencyGroupbox",
        "AddImage", "AddVideo", "AddViewport", "AddUIPassthrough",
    }

    local GBFuncs = Library.__BaseGroupboxFuncs

    for _, MethodName in next, RecordedMethods do
        local Original = GBFuncs and GBFuncs[MethodName]

        if type(Original) == "function" then
            GBFuncs[MethodName] = function(Self, ...)
                local Results = { Original(Self, ...) }

                if typeof(Self) == "table" then
                    local N = select("#", ...)
                    local Args = { ... }
                    Args.n = N

                    -- Skip recording the mirror elements themselves. Button
                    -- copies pass a fresh info table instead of a suffixed id.
                    local IsMirror = (type(Args[1]) == "string" and (string.sub(Args[1], -7) == "_popout" or string.sub(Args[1], -4) == "_fav"))
                        or (type(Args[1]) == "table" and Args[1]._LinoriaMirror == true)
                        or Self == Library.FavoritesPanel

                    if not IsMirror then
                        Self.RecordedElements = Self.RecordedElements or {}
                        local Rec = {
                            Method = MethodName;
                            Args = Args;
                            Returned = Results[1];
                        }

                        table.insert(Self.RecordedElements, Rec)

                        if type(Library.AttachFavoriteStar) == "function" then
                            Library:AttachFavoriteStar(Self, Rec, Results[1])
                        end

                        --// If this groupbox already has a live pop-out, drop the
                        --// new element into it too so nothing stays hidden.
                        if typeof(Self._PopoutPanel) == "table" and not Self._PopoutPanel.Destroyed then
                            local Panel = Self._PopoutPanel

                            task.defer(function()
                                if typeof(Panel) == "table" and not Panel.Destroyed then
                                    if Library:MirrorRecordIntoPanel(Panel, Rec) then
                                        Library:FitPopoutToContent(Panel)
                                    end
                                end
                            end)
                        end
                    end
                end

                return table.unpack(Results, 1, #Results)
            end
        end
    end
end

--// Same recorder for element ADDONS (keypickers / colorpickers). Those are
--// added on the element itself (Toggle:AddKeyPicker), so the groupbox
--// recorder above never sees them - pop-outs replay them from this list.
do
    local AddonFuncs = Library.__BaseAddonsFuncs
    local AddonMethods = { "AddKeyPicker", "AddColorPicker" }

    for _, MethodName in next, AddonMethods do
        local Original = AddonFuncs and AddonFuncs[MethodName]

        if type(Original) == "function" then
            AddonFuncs[MethodName] = function(Self, ...)
                local N = select("#", ...)
                local Args = { ... }
                Args.n = N

                local R0, R1, R2 = Original(Self, table.unpack(Args, 1, N))

                if typeof(Self) == "table" then
                    local Info = Args[2]
                    local Rec = {
                        Method = MethodName;
                        Args = Args;
                    }

                    -- NoUI keybinds are deliberately hidden everywhere
                    if not (type(Info) == "table" and Info.NoUI) then
                        Self.RecordedAddons = Self.RecordedAddons or {}
                        table.insert(Self.RecordedAddons, Rec)

                        --// If this element already has a pop-out copy, drop the
                        --// new addon into that copy too so nothing stays hidden. \\--
                        local Mirror = Library.MirrorMap and Library.MirrorMap[Self] or nil

                        if typeof(Mirror) == "table" then
                            local Panel = Mirror.Groupbox

                            if typeof(Panel) ~= "table" or not Panel.Destroyed then
                                task.defer(function()
                                    if typeof(Self) ~= "table" or typeof(Mirror) ~= "table" then
                                        return
                                    end

                                    local MirrorPanel = Mirror.Groupbox

                                    if typeof(MirrorPanel) == "table" and MirrorPanel.Destroyed then
                                        return
                                    end

                                    Library:MirrorRecordAddon(Self, Mirror, Rec)

                                    if type(Library.FitPopoutToContent) == "function" and typeof(MirrorPanel) == "table" then
                                        Library:FitPopoutToContent(MirrorPanel)
                                    end
                                end)
                            end
                        end
                    end
                end

                return R0, R1, R2
            end
        end
    end
end

    --// Keep an element and its pop-out mirror's ADDON (keypicker / colorpicker)
    --// in sync. Addons store values differently (keybinds use a
    --// {key, mode, modifiers} table), so they get their own binder that chains
    --// onto the existing Changed handler instead of replacing it. \\--
    function Library:BindAddonElements(Orig, Mirror)
        if typeof(Orig) ~= "table" or typeof(Mirror) ~= "table" or Orig == Mirror then
            return
        end

        local Syncing = false

        local function Push(From, To)
            if Syncing then
                return
            end

            Syncing = true
            pcall(function()
                if From.Type == "KeyPicker" then
                    To:SetValue({ From.Value, From.Mode, From.Modifiers }, true)
                elseif From.Type == "ColorPicker" then
                    Library:CopyColorPickerState(From, To)
                else
                    To:SetValue(From.Value)
                end
            end)
            Syncing = false
        end

        local function Chain(Element, Target)
            local Previous = Element.Changed

            Element.Changed = function(...)
                if type(Previous) == "function" then
                    pcall(Previous, ...)
                end

                Push(Element, Target)
            end
        end

        Chain(Orig, Mirror)
        Chain(Mirror, Orig)
        Push(Orig, Mirror)
    end

    function Library:CopyColorPickerState(From, To)
        if typeof(From) ~= "table" or typeof(To) ~= "table" or From == To then
            return
        end

        local function Pack(Slot)
            if type(Slot) ~= "table" then
                return { 0, 0, 1 }
            end
            return { Slot[1] or 0, Slot[2] or 0, Slot[3] or 1 }
        end

        To.Hue, To.Sat, To.Vib = From.Hue, From.Sat, From.Vib
        To.Slot1 = Pack(From.Slot1)
        To.Slot2 = Pack(From.Slot2)
        To.EditSlot = From.EditSlot == 2 and 2 or 1
        To.Transparency = From.Transparency or 0
        To.Animation = From.Animation or To.Animation
        To.AnimSpeed = From.AnimSpeed or To.AnimSpeed
        To.Animate = From.Animate == true
        To.Value = From.Value

        if type(To.Display) == "function" then
            To:Display()
        end
        if type(To.RefreshAnimUi) == "function" then
            To:RefreshAnimUi()
        end

        if To.DisplayFrame and typeof(From.Value) == "Color3" then
            To.DisplayFrame.BackgroundColor3 = From.Value
            To.DisplayFrame.BackgroundTransparency = To.Transparency
            To.DisplayFrame.BorderColor3 = Library:GetDarkerColor(From.Value)
        end
    end

--// Bind two elements together so they share state in both directions
--// (used by Groupbox:Popout to make the popped-out copy fully interactive).
function Library:BindElements(A, B)
    if typeof(A) ~= "table" or typeof(B) ~= "table" or A == B then
        return
    end

    local SetterName = nil
    if type(A.SetValue) == "function" and type(B.SetValue) == "function" then
        SetterName = "SetValue"
    elseif type(A.Set) == "function" and type(B.Set) == "function" then
        SetterName = "Set"
    end

    if SetterName == nil then
        return
    end

    local Group = A._BindGroup
    if Group == nil then
        Group = { Members = { A }, Syncing = false }
        A._BindGroup = Group

        local OrigSetter = A[SetterName]
        A[SetterName] = function(Self, Value, ...)
            OrigSetter(Self, Value, ...)

            if not Group.Syncing then
                Group.Syncing = true
                for _, Other in next, Group.Members do
                    if Other ~= A then
                        pcall(function() Other[SetterName](Other, Value) end)
                    end
                end
                Group.Syncing = false
            end
        end
    end

    if table.find(Group.Members, B) ~= nil then
        return
    end

    table.insert(Group.Members, B)

    local MirrorSetter = B[SetterName]
    B[SetterName] = function(Self, Value, ...)
        MirrorSetter(Self, Value, ...)

        if not Group.Syncing then
            Group.Syncing = true
            for _, Other in next, Group.Members do
                if Other ~= B then
                    pcall(function() Other[SetterName](Other, Value) end)
                end
            end
            Group.Syncing = false
        end
    end

    --// Some elements (dropdowns) assign .Value directly and then fire Changed
    --// without ever calling SetValue, so the setter wrappers above miss them.
    --// Chaining Changed catches those and keeps both copies in sync.
    local ElementType = (type(A.Type) == "string" and A.Type) or (type(B.Type) == "string" and B.Type)
    -- Sliders sync through SetValue. Hooking Changed as well fires the
    -- original callback twice, once from the drag and once from the copy.
    if ElementType and ElementType ~= "KeyPicker" and ElementType ~= "ColorPicker" and ElementType ~= "Slider" then
        if type(A.Changed) == "function" and A._BindChangedTo ~= B then
            local APrev = A.Changed
            A._BindChangedTo = B
            A.Changed = function(Value, ...)
                APrev(Value, ...)

                if not Group.Syncing then
                    Group.Syncing = true
                    pcall(function() B[SetterName](B, Value) end)
                    Group.Syncing = false
                end
            end
        end

        if type(B.Changed) == "function" and B._BindChangedTo ~= A then
            local BPrev = B.Changed
            B._BindChangedTo = A
            B.Changed = function(Value, ...)
                BPrev(Value, ...)

                if not Group.Syncing then
                    Group.Syncing = true
                    pcall(function() A[SetterName](A, Value) end)
                    Group.Syncing = false
                end
            end
        end
    end

    -- The mirror starts in sync with the original's live value
    if A.Value ~= nil then
        Group.Syncing = true
        pcall(function() MirrorSetter(B, A.Value) end)
        Group.Syncing = false
    end
end

--// Map of element (or addon) -> its pop-out copy. Keys are weak so entries
--// drop once an original element is collected (e.g. after a script reload).
--// Used to route newly created elements/addons into live pop-outs. \\--
Library.MirrorMap = {}
setmetatable(Library.MirrorMap, { __mode = "k" })

--// Mirrors ONE recorded addon (keypicker / colorpicker) onto an element's
--// pop-out copy. Used when a panel is first built and when addons are added
--// to an element that already lives in a pop-out. \\--
function Library:MirrorRecordAddon(Orig, Mirror, AddonRec, Suffix)
    if typeof(Orig) ~= "table" or typeof(Mirror) ~= "table" or typeof(AddonRec) ~= "table" then
        return nil
    end

    if type(Suffix) ~= "string" or Suffix == "" then
        Suffix = "_popout"
    end

    local AddonArgs = {}
    for i = 1, (AddonRec.Args.n or #AddonRec.Args) do
        AddonArgs[i] = AddonRec.Args[i]
    end

    local AddonOrigIdx = AddonArgs[1]

    -- hidden keybinds (NoUI) stay hidden
    if type(AddonArgs[2]) ~= "table" or AddonArgs[2].NoUI then
        return nil
    end

    if type(AddonOrigIdx) == "string" then
        local TargetIdx = AddonOrigIdx .. Suffix

        --// Already mirrored (e.g. drop-in raced with a replay): don't create
        --// a duplicate element, just make sure the sync binding exists. \\--
        if typeof(Options[TargetIdx]) == "table" then
            Library.MirrorMap[AddonOrigIdx and Options[AddonOrigIdx] or Orig] = Options[TargetIdx]

            return Options[TargetIdx]
        end
    end

    if type(AddonOrigIdx) == "string" then
        AddonArgs[1] = AddonOrigIdx .. Suffix
    end

    -- the original's callbacks fire through the sync below,
    -- so the mirror copy itself stays silent
    AddonArgs[2] = table.clone(AddonArgs[2])
    AddonArgs[2].Callback = nil
    AddonArgs[2].ChangedCallback = nil
    AddonArgs[2].Clicked = nil

    local AddonMethod = Library.__BaseAddonsFuncs and Library.__BaseAddonsFuncs[AddonRec.Method]
    if type(AddonMethod) ~= "function" then
        return nil
    end

    -- start the mirror at the addon's live value (and mode, for keypickers)
    local AddonOrig = (type(AddonOrigIdx) == "string" and typeof(Options[AddonOrigIdx]) == "table" and Options[AddonOrigIdx]) or Orig

    if typeof(AddonOrig) == "table" then
        if AddonRec.Method == "AddColorPicker" then
            if typeof(AddonOrig.Value) == "Color3" then
                AddonArgs[2].Default = AddonOrig.Value
            end
            AddonArgs[2].Transparency = AddonOrig.Transparency
        else
            if AddonOrig.Value ~= nil then
                AddonArgs[2].Default = AddonOrig.Value
            end

            if AddonOrig.Mode ~= nil then
                AddonArgs[2].Mode = AddonOrig.Mode
            end

            AddonArgs[2].DefaultModifiers = table.clone(AddonOrig.Modifiers or {})
        end
    end

    local ok, Addon = pcall(function()
        return AddonMethod(Mirror, table.unpack(AddonArgs, 1, #AddonArgs))
    end)

    if not ok or typeof(Addon) ~= "table" then
        return nil
    end

    local AddonMirror = (type(AddonArgs[1]) == "string" and typeof(Options[AddonArgs[1]]) == "table" and Options[AddonArgs[1]]) or Addon

    if typeof(AddonOrig) == "table" and typeof(AddonMirror) == "table" and AddonOrig ~= AddonMirror then
        pcall(function()
            Library:BindAddonElements(AddonOrig, AddonMirror)
        end)
    end

    Library.MirrorMap[AddonOrig] = AddonMirror

    return Addon
end

--// Mirror a single recorded element into a pop-out panel. Used both when the
--// panel is first created and when new elements are added to a groupbox that
--// already has a live pop-out, so nothing is ever left behind.
function Library:MirrorRecordIntoPanel(Panel, Rec, Suffix)
    if typeof(Panel) ~= "table" or typeof(Rec) ~= "table" or type(Rec.Method) ~= "string" then
        return false
    end

    if type(Suffix) ~= "string" or Suffix == "" then
        Suffix = "_popout"
    end

    local Args = {}
    for i = 1, (Rec.Args.n or #Rec.Args) do
        Args[i] = Rec.Args[i]
    end

    local OrigIdx = Rec.Args[1]

    -- Unique index so the mirror never overwrites Toggles/Options.
    -- ONLY for element types whose first arg is an ID (not visible text).
    local IdxMethods = {
        AddToggle = true; AddSlider = true; AddDropdown = true;
        AddInput = true; AddKeyPicker = true; AddColorPicker = true;
    }
    if IdxMethods[Rec.Method] and type(Args[1]) == "string" then
        Args[1] = Args[1] .. Suffix
    end

    -- A viewport mirror has to keep its own copy. Reusing the object pulls
    -- the picture out of the original window.
    if (Rec.Method == "AddViewport" or Rec.Method == "AddImage" or Rec.Method == "AddVideo") and type(Args[2]) == "table" then
        Args[2] = table.clone(Args[2])
    end

    if Rec.Method == "AddViewport" and type(Args[2]) == "table" then
        Args[2].Clone = true
    end

    if Rec.Method == "AddVideo" and type(Args[2]) == "table" and typeof(Rec.Returned) == "table" then
        if type(Rec.Returned.Video) == "string" then
            Args[2].Video = Rec.Returned.Video
        end
        if typeof(Rec.Returned.Playing) == "boolean" then
            Args[2].Playing = Rec.Returned.Playing
        end
    end

    -- Start the mirror at the element's live value
    if type(Args[2]) == "table" and type(OrigIdx) == "string" then
        local OrigElement = (Rec.Method == "AddToggle" and (Toggles[OrigIdx] or Options[OrigIdx])) or Options[OrigIdx]
        if typeof(OrigElement) == "table" then
            Args[2] = table.clone(Args[2])
            if OrigElement.Value ~= nil then
                Args[2].Default = OrigElement.Value
            end

            -- The original keeps the user's callbacks; the mirror must stay silent
            -- so using it pushes to the original (via BindElements) instead of
            -- firing the user's callback twice.
            local ValueType = Rec.Method == "AddToggle" or Rec.Method == "AddSlider" or Rec.Method == "AddDropdown" or Rec.Method == "AddInput"
            if ValueType then
                Args[2].Callback = nil
                Args[2].Changed = nil
            end
        end
    end

    -- AddButton's first argument is the live button table when the caller
    -- passed `{ Text, Func }`. Reusing it rewrites the original's frames.
    -- Hand the copy a fresh table so the source button stays put.
    if Rec.Method == "AddButton" then
        local Src = Args[1]
        local Text = nil
        local Func = nil

        if type(Src) == "table" then
            Text = Src.Text or Src.OriginalText
            Func = Src.Func or Src.Callback
        else
            Text = Src
            Func = Args[2]
        end

        local Visible = nil
        if Library._CollectMirrorFrames then
            Visible = true
        elseif type(Src) == "table" and typeof(Src.Visible) == "boolean" then
            Visible = Src.Visible
        end

        Args[1] = {
            Text = Text;
            Func = Func;
            Tooltip = type(Src) == "table" and Src.Tooltip or nil;
            DisabledTooltip = type(Src) == "table" and Src.DisabledTooltip or nil;
            DoubleClick = type(Src) == "table" and Src.DoubleClick or nil;
            Disabled = type(Src) == "table" and Src.Disabled or nil;
            Visible = Visible;
            _LinoriaMirror = true;
        }
        Args[2] = nil
        Args.n = 1
    end

    local MethodFn = (Panel and Panel[Rec.Method]) or (Library.__BaseGroupboxFuncs and Library.__BaseGroupboxFuncs[Rec.Method])

    if type(MethodFn) ~= "function" then
        return false
    end

    local ok, Mirror = pcall(function()
        return MethodFn(Panel, table.unpack(Args, 1, Args.n or #Args))
    end)

    if ok and typeof(Mirror) == "table" and Library._CollectMirrorFrames then
        Rec._FavMirror = Mirror
    end

    if not ok or typeof(Mirror) ~= "table" then
        return false
    end

    --// Dependency boxes/groupboxes are containers: mirror their recorded
    --// children too, so sliders/labels inside them survive the pop-out \\--
    if Rec.Method == "AddDependencyBox" or Rec.Method == "AddDependencyGroupbox" then
        local ChildRecorded = (typeof(Rec.Returned) == "table" and Rec.Returned.RecordedElements) or {}
        for _, ChildRec in next, ChildRecorded do
            pcall(function()
                Library:MirrorRecordIntoPanel(Mirror, ChildRec)
            end)
        end

        --// Re-apply the dependency conditions so the mirrored box's children
        --// show/hide in sync with the original's dropdown/toggle \\--
        if typeof(Rec.Returned) == "table" and type(Rec.Returned.Dependencies) == "table" and #Rec.Returned.Dependencies > 0 then
            pcall(function()
                Mirror:SetupDependencies(Rec.Returned.Dependencies)
            end)
        end

        pcall(function()
            if type(Mirror.Resize) == "function" then
                Mirror:Resize()
            end
        end)
    end

    local Orig = nil
    if type(OrigIdx) == "string" then
        if Rec.Method == "AddToggle" then
            Orig = Toggles[OrigIdx] or Options[OrigIdx]
        elseif Rec.Method == "AddSlider" or Rec.Method == "AddDropdown" or Rec.Method == "AddInput" then
            Orig = Options[OrigIdx]
        end
    end

    --// Elements without a value-slot but with addons (labels carrying
    --// keypickers / colorpickers, e.g. Press-mode keybinds) still need their
    --// addons mirrored - fall back to the recorded return value. \\--
    if Orig == nil and typeof(Rec.Returned) == "table" then
        Orig = Rec.Returned
    end

    if typeof(Orig) == "table" and Mirror ~= Orig then
        Library.MirrorMap[Orig] = Mirror

        if type(Orig.SetValue) == "function" and type(Mirror.SetValue) == "function" then
            pcall(function()
                Library:BindElements(Orig, Mirror)
            end)
        end
    end

    --// Keypickers / colorpickers are added ON the element (Toggle:AddKeyPicker,
    --// Label:AddColorPicker), not on the groupbox - replay them here so they
    --// show up in the pop-out too \\--
    if typeof(Orig) == "table" and type(Orig.RecordedAddons) == "table" then
        for _, AddonRec in next, Orig.RecordedAddons do
            pcall(function()
                Library:MirrorRecordAddon(Orig, Mirror, AddonRec, Suffix)
            end)
        end
    end

    return true
end

--// Grow a pop-out so all of its content is reachable (never hides elements
--// behind the bottom edge), then refresh the layout/canvas.
function Library:FitPopoutToContent(Panel)
    if typeof(Panel) ~= "table" or Panel.Destroyed then
        return
    end

    pcall(function()
        Library:RefreshPopoutLayout(Panel)
    end)

    pcall(function()
        if type(Panel.Resize) == "function" then
            Panel:Resize()
        end
    end)

    local Content = Panel.Container or Panel.Content
    local Outer = Panel.Outer

    if typeof(Content) == "Instance" and typeof(Outer) == "Instance" then
        local Layout = Content:FindFirstChildOfClass("UIListLayout")
        local Needed = if Layout then Layout.AbsoluteContentSize.Y else 0

        local Current = Outer.AbsoluteSize.Y
        local Wanted = math.clamp(Needed + 64, 120, 620)

        -- A restored or user-resized window keeps its size. The canvas still scrolls.
        if (not Panel.HasSavedSize) and Needed > 0 and Wanted > Current + 4 then
            Outer.Size = UDim2.fromOffset(Outer.AbsoluteSize.X, Wanted)

            pcall(function()
                Library:RefreshPopoutLayout(Panel)
            end)
        end
    end

    -- The list height is still 0 on the same frame the rows are created,
    -- so a tall image or video gets a canvas that cannot scroll to it.
    if not Panel._FitQueued then
        Panel._FitQueued = true
        task.defer(function()
            RunService.Heartbeat:Wait()
            Panel._FitQueued = nil

            if Panel.Destroyed then
                return
            end

            pcall(function()
                Library:RefreshPopoutLayout(Panel)
            end)

            local LaterContent = Panel.Container or Panel.Content
            local LaterOuter = Panel.Outer
            if typeof(LaterContent) ~= "Instance" or typeof(LaterOuter) ~= "Instance" then
                return
            end

            local LaterLayout = LaterContent:FindFirstChildOfClass("UIListLayout")
            local LaterNeeded = LaterLayout and LaterLayout.AbsoluteContentSize.Y or 0
            local LaterWanted = math.clamp(LaterNeeded + 64, 120, 620)

            if (not Panel.HasSavedSize) and LaterNeeded > 0 and LaterWanted > LaterOuter.AbsoluteSize.Y + 4 then
                LaterOuter.Size = UDim2.fromOffset(LaterOuter.AbsoluteSize.X, LaterWanted)
                pcall(function()
                    Library:RefreshPopoutLayout(Panel)
                end)
            end
        end)
    end
end

getgenv().Linoria = Library
if getgenv().skip_getgenv_linoria ~= true then getgenv().Library = Library end

--// Print the build marker so it's obvious which build was loaded (cached
--// HttpGet results in some executors otherwise go unnoticed). \\--
pcall(function()
    print(string.format("[LinoriaLib] build %s", tostring(Library.Version)))
    getgenv().LinoriaLibBuild = Library.Version
end)

return Library
