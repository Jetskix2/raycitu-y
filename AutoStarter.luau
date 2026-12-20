local _ENV = (getgenv or getrenv or getfenv)()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local Folder = gethui and gethui()
if Folder then
    for Index, Value in Folder:GetChildren() do
        if Value.Name:find("Next.js") then
            Value:Destroy()
        end
    end
end

local Module, Settings = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/vita8it/Opengame/main/utils/package.luau"
))()

local Queue = Module.GoodQueue:Create()
local Plugins = Module.Plugins

Module:CreateModule("AutoStarter", function(Module)
    local AutoStarter = {}

    AutoStarter.LastActionClock = 0
    AutoStarter.RandomWaitUntil = 0
    AutoStarter.IsRandomized = false
    AutoStarter.IsNameConflict = false

    AutoStarter.CarKeyMap = {
        Thousand = "GeFirstCarItem_5000",
        iSpa = "GeFirstCarItem_ispa",
        QQi = "GeFirstCarItem_altoqqi",
        BNV3i = "GeFirstCarItem_bnv3i",
    }

    local CachedPlayerGui = nil
    local CachedEscGate = nil
    local CachedTutorialClient = nil

    function AutoStarter:GetPlayerGui()
        if CachedPlayerGui and CachedPlayerGui.Parent then
            return CachedPlayerGui
        end

        CachedPlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        return CachedPlayerGui
    end

    function AutoStarter:GetEscGate()
        if CachedEscGate then
            return CachedEscGate
        end

        local RaycityUi = ReplicatedStorage:FindFirstChild("RaycityUi")
        local EscGateModule = RaycityUi and RaycityUi:FindFirstChild("RaycityEscGate")

        if not EscGateModule then
            return nil
        end

        local IsSuccess, Result = pcall(require, EscGateModule)

        if IsSuccess and type(Result) == "table" then
            CachedEscGate = Result
        end

        return CachedEscGate
    end

    function AutoStarter:GetTutorialClient()
        if CachedTutorialClient then
            return CachedTutorialClient
        end

        local RaycityStarter = ReplicatedStorage:FindFirstChild("RaycityStarter")
        local TutorialModule = RaycityStarter and RaycityStarter:FindFirstChild("TutorialClient")

        if not TutorialModule then
            return nil
        end

        local IsSuccess, Result = pcall(require, TutorialModule)

        if IsSuccess and type(Result) == "table" then
            CachedTutorialClient = Result
        end

        return CachedTutorialClient
    end

    function AutoStarter:IsTutorialActive(PlayerGui)
        if LocalPlayer:GetAttribute("RaycityTutorialActive") == true then
            return true
        end

        local TutorialClient = self:GetTutorialClient()

        if TutorialClient and type(TutorialClient.isRunning) == "function" then
            local IsOk, IsRunning = pcall(TutorialClient.isRunning)

            if IsOk and IsRunning == true then
                return true
            end
        end

        local TutorialGui = PlayerGui and PlayerGui:FindFirstChild("RaycityTutorial")

        if TutorialGui and TutorialGui.Enabled then
            return true
        end

        local TutorialHud = PlayerGui and PlayerGui:FindFirstChild("RaycityTutorialHud")

        if TutorialHud and TutorialHud.Enabled then
            return true
        end

        return false
    end

    function AutoStarter:IsCooldownReady(DelaySeconds)
        return os.clock() - self.LastActionClock >= DelaySeconds
    end

    function AutoStarter:MarkAction()
        self.LastActionClock = os.clock()
    end

    function AutoStarter:FireButton(Button)
        if not Button then
            return false
        end

        if firesignal then
            pcall(firesignal, Button.Activated)
            return true
        end

        if getconnections then
            for Index, Connection in getconnections(Button.Activated) do
                pcall(Connection.Fire, Connection)
            end

            return true
        end

        return false
    end

    function AutoStarter:SanitizeName(RawName, FallbackPrefix)
        local Cleaned = string.gsub(tostring(RawName or ""), "[^%w]", "")

        if #Cleaned > 16 then
            Cleaned = string.sub(Cleaned, 1, 16)
        end

        if #Cleaned < 4 then
            Cleaned = FallbackPrefix .. tostring(math.random(1000, 9999))
        end

        return Cleaned
    end

    function AutoStarter:BuildDriverName()
        if Settings.RandomDriverName or self.IsNameConflict then
            return "Racer" .. tostring(math.random(10000, 99999))
        end

        local RawName = tostring(Settings.DriverName or "")

        if RawName == "" then
            return "Racer" .. tostring(math.random(10000, 99999))
        end

        return self:SanitizeName(RawName, "Racer")
    end

    function AutoStarter:IsNoticeBusy(ProfileStage)
        local Notice = ProfileStage:FindFirstChild("ScNotice")

        if not Notice or not Notice.Visible then
            return false
        end

        for Index, Child in Notice:GetDescendants() do
            if Child:IsA("TextLabel") and Child.Text ~= "" then
                local TextValue = Child.Text

                if TextValue:find("มีชื่อ") or TextValue:find("ชื่อสั้น") or TextValue:find("ชื่อยาว") or TextValue:find("สัญลักษณ์") then
                    self.IsNameConflict = true
                    return false
                end

                if TextValue:find("กำลัง") then
                    return true
                end
            end
        end

        return false
    end

    function AutoStarter:SetGender(CreateDialog)
        local GenderCombo = CreateDialog:FindFirstChild("cb_gender")

        if not GenderCombo then
            return
        end

        local CurrentText = ""
        local ToggleButton = nil

        for Index, Child in GenderCombo:GetDescendants() do
            if Child:IsA("TextLabel") and (Child.Text:find("ผู้ชาย") or Child.Text:find("ผู้หญิง")) then
                CurrentText = Child.Text
            elseif Child:IsA("TextButton") then
                ToggleButton = Child
            end
        end

        if not ToggleButton then
            return
        end

        local TargetGender = Settings.Gender or "Male"

        if TargetGender == "Female" and not CurrentText:find("ผู้หญิง") then
            self:FireButton(ToggleButton)
            return
        end

        if TargetGender == "Male" and not CurrentText:find("ผู้ชาย") then
            self:FireButton(ToggleButton)
        end
    end

    function AutoStarter:ParseChannelButton(Button)
        local CountLabel = Button:FindFirstChild("Count")

        if not CountLabel or not CountLabel:IsA("TextLabel") then
            return nil
        end

        local CurStr, MaxStr = string.match(CountLabel.Text, "^(%d+)%s*/%s*(%d+)$")
        local CurrentPlayers = tonumber(CurStr)
        local MaxPlayers = tonumber(MaxStr)

        if not CurrentPlayers or not MaxPlayers or MaxPlayers <= 0 or CurrentPlayers >= MaxPlayers then
            return nil
        end

        local IsRegular = false

        for Index, Child in Button:GetDescendants() do
            if Child:IsA("TextLabel") and Child ~= CountLabel and Child.Text:find("^Ch%.") then
                IsRegular = true
                break
            end
        end

        local ChannelNum = tonumber(string.match(Button.Name, "^Channel(%d+)$")) or math.huge

        return {
            Button = Button,
            Players = CurrentPlayers,
            Ratio = CurrentPlayers / MaxPlayers,
            ChannelNum = ChannelNum,
            IsRegular = IsRegular,
        }
    end

    function AutoStarter:IsBetterChannel(Candidate, CurrentBest)
        if not CurrentBest then
            return true
        end

        if Candidate.Players ~= CurrentBest.Players then
            return Candidate.Players < CurrentBest.Players
        end

        if Candidate.Ratio ~= CurrentBest.Ratio then
            return Candidate.Ratio < CurrentBest.Ratio
        end

        return Candidate.ChannelNum < CurrentBest.ChannelNum
    end

    function AutoStarter:FindLowestChannelButton(ChannelsList)
        local BestRegular = nil
        local BestAny = nil

        for Index, Child in ChannelsList:GetChildren() do
            if Child:IsA("GuiButton") then
                local Info = self:ParseChannelButton(Child)

                if Info then
                    if Info.IsRegular and self:IsBetterChannel(Info, BestRegular) then
                        BestRegular = Info
                    end

                    if self:IsBetterChannel(Info, BestAny) then
                        BestAny = Info
                    end
                end
            end
        end

        if BestRegular then
            return BestRegular.Button
        end

        if BestAny then
            return BestAny.Button
        end

        return nil
    end

    function AutoStarter:ProcessCutscene()
        if not Settings.AutoSkipCutscene then
            return false
        end

        local PlayerGui = self:GetPlayerGui()

        if not PlayerGui then
            return false
        end

        local CutsceneSkipGui = PlayerGui:FindFirstChild("RaycityCutsceneSkip")

        if CutsceneSkipGui and CutsceneSkipGui.Enabled then
            local SkipButton = CutsceneSkipGui:FindFirstChild("Skip")

            if SkipButton and SkipButton:IsA("GuiButton") and SkipButton.Visible then
                if self:IsCooldownReady(0.4) then
                    self:FireButton(SkipButton)
                    self:MarkAction()
                end

                return true
            end
        end

        local CutsceneGui = PlayerGui:FindFirstChild("RaycityCutscene")

        if CutsceneGui and CutsceneGui.Enabled then
            return true
        end

        return false
    end

    function AutoStarter:ProcessChannel()
        if not Settings.AutoChannel then
            return false
        end

        local PlayerGui = self:GetPlayerGui()

        if not PlayerGui then
            return false
        end

        local ChannelGui = PlayerGui:FindFirstChild("RaycityEntryChannel")

        if not ChannelGui or not ChannelGui.Enabled then
            return false
        end

        local ChannelPanel = ChannelGui:FindFirstChild("ChannelPanel")

        if not ChannelPanel or not ChannelPanel.Visible then
            return false
        end

        local ChannelStatus = ChannelPanel:FindFirstChild("ChannelStatus")

        if ChannelStatus and ChannelStatus.Visible then
            return true
        end

        local ChannelsList = ChannelPanel:FindFirstChild("Channels")

        if not ChannelsList or #ChannelsList:GetChildren() == 0 then
            return true
        end

        local ConnectButton = ChannelPanel:FindFirstChild("Connect")

        if not ConnectButton or not ConnectButton.Visible then
            return true
        end

        if not self:IsCooldownReady(1.0) then
            return true
        end

        local BestChannelButton = self:FindLowestChannelButton(ChannelsList)

        if BestChannelButton then
            self:FireButton(BestChannelButton)
            task.wait(0.15)
        end

        self:FireButton(ConnectButton)
        self:MarkAction()

        return true
    end

    function AutoStarter:HandleCreateProfile(CreateDialog)
        if not self:IsCooldownReady(0.8) then
            return true
        end

        local NameFrame = CreateDialog:FindFirstChild("Name")
        local NameBox = NameFrame and NameFrame:FindFirstChild("Box")
        local CreateButton = CreateDialog:FindFirstChild("btCreate")

        if not NameBox or not CreateButton then
            return true
        end

        NameBox.Text = self:BuildDriverName()
        self:SetGender(CreateDialog)
        task.wait(0.1)
        self:FireButton(CreateButton)
        self.IsNameConflict = false
        self:MarkAction()

        return true
    end

    function AutoStarter:HandleSelectCar(CarDialog)
        if not self:IsCooldownReady(0.8) then
            return true
        end

        local CarList = CarDialog:FindFirstChild("List")
        local ChooseButton = CarDialog:FindFirstChild("btChoose")

        if not CarList or not ChooseButton then
            return true
        end

        local ItemName = self.CarKeyMap[ Settings.StarterCar or "Thousand" ] or "GeFirstCarItem_5000"
        local CarItem = CarList:FindFirstChild(ItemName) or CarList:FindFirstChild("GeFirstCarItem_5000")
        local ClickButton = CarItem and CarItem:FindFirstChild("Click")

        if ClickButton then
            self:FireButton(ClickButton)
            task.wait(0.15)
        end

        self:FireButton(ChooseButton)
        self:MarkAction()

        return true
    end

    function AutoStarter:HandleCarName(CarNameDialog)
        if not self:IsCooldownReady(0.8) then
            return true
        end

        local CarNameFrame = CarNameDialog:FindFirstChild("CarName")
        local CarNameBox = CarNameFrame and CarNameFrame:FindFirstChild("Box")
        local OkButton = CarNameDialog:FindFirstChild("btOk")

        if not CarNameBox or not OkButton then
            return true
        end

        local RawCarName = tostring(Settings.CarName or "")

        if RawCarName ~= "" then
            CarNameBox.Text = self:SanitizeName(RawCarName, "MyCar")
        else
            CarNameBox.Text = self:SanitizeName(CarNameBox.Text, "MyCar")
        end

        task.wait(0.1)
        self:FireButton(OkButton)
        self:MarkAction()

        return true
    end

    function AutoStarter:HandleDecorate(DecorateDialog)
        local DecorateMode = Settings.DecorateMode or "Random"

        if DecorateMode == "Random" and not self.IsRandomized then
            if not self:IsCooldownReady(0.5) then
                return true
            end

            local RandomButton = DecorateDialog:FindFirstChild("btRandom")

            if RandomButton then
                self:FireButton(RandomButton)
                self.IsRandomized = true
                self.RandomWaitUntil = os.clock() + 1.4
                self:MarkAction()
                return true
            end
        end

        if os.clock() < self.RandomWaitUntil then
            return true
        end

        if not self:IsCooldownReady(0.8) then
            return true
        end

        local DoneButton = DecorateDialog:FindFirstChild("btDone")

        if DoneButton then
            self:FireButton(DoneButton)
            self:MarkAction()
        end

        return true
    end

    function AutoStarter:HandleSelectProfile(ProfileStage)
        if not self:IsCooldownReady(1.0) then
            return true
        end

        local GameStartButton = ProfileStage:FindFirstChild("btGameStart")

        if GameStartButton and GameStartButton.Visible then
            self.IsRandomized = false
            self.IsNameConflict = false
            self:FireButton(GameStartButton)
            self:MarkAction()
            return true
        end

        local CreateProfileButton = ProfileStage:FindFirstChild("btCreateProfile")

        if CreateProfileButton and CreateProfileButton.Visible then
            self.IsRandomized = false
            self:FireButton(CreateProfileButton)
            self:MarkAction()
            return true
        end

        return false
    end

    function AutoStarter:ProcessStarter()
        if not Settings.AutoStarter then
            return false
        end

        local PlayerGui = self:GetPlayerGui()

        if not PlayerGui then
            return false
        end

        local StarterGui = PlayerGui:FindFirstChild("RaycityStarterGui")

        if not StarterGui or not StarterGui.Enabled then
            return false
        end

        if StarterGui:GetAttribute("RaycityReady") ~= true then
            return true
        end

        local ProfileStage = StarterGui:FindFirstChild("ProfileStage")

        if not ProfileStage then
            return false
        end

        if self:IsNoticeBusy(ProfileStage) then
            return true
        end

        local CreateDialog = ProfileStage:FindFirstChild("GeCreateProfileDialog")

        if CreateDialog and CreateDialog.Visible then
            return self:HandleCreateProfile(CreateDialog)
        end

        local Column = ProfileStage:FindFirstChild("Column")

        if not Column then
            return false
        end

        local CarDialog = Column:FindFirstChild("GeSelectFirstCarDialog")

        if CarDialog and CarDialog.Visible then
            return self:HandleSelectCar(CarDialog)
        end

        local CarNameDialog = Column:FindFirstChild("GeDecideCarNameDialog")

        if CarNameDialog and CarNameDialog.Visible then
            return self:HandleCarName(CarNameDialog)
        end

        local DecorateDialog = Column:FindFirstChild("GeDecorateFirstCarDialog")

        if DecorateDialog and DecorateDialog.Visible then
            return self:HandleDecorate(DecorateDialog)
        end

        local ProfileDialog = Column:FindFirstChild("GeSelectProfileDialog")

        if ProfileDialog and ProfileDialog.Visible then
            return self:HandleSelectProfile(ProfileStage)
        end

        return false
    end

    function AutoStarter:ProcessTutorial()
        if not Settings.AutoSkipTutorial then
            return false
        end

        local PlayerGui = self:GetPlayerGui()

        if not PlayerGui or not self:IsTutorialActive(PlayerGui) then
            return false
        end

        local TutorialGui = PlayerGui:FindFirstChild("RaycityTutorial")
        local SkipConfirm = TutorialGui and TutorialGui:FindFirstChild("SkipConfirm")

        if SkipConfirm and SkipConfirm.Visible then
            if not self:IsCooldownReady(0.6) then
                return true
            end

            local YesButton = SkipConfirm:FindFirstChild("Yes")

            if YesButton then
                self:FireButton(YesButton)
                self:MarkAction()
            end

            return true
        end

        if not self:IsCooldownReady(0.6) then
            return true
        end

        local EscGate = self:GetEscGate()

        if EscGate and type(EscGate.virtualEsc) == "function" then
            pcall(EscGate.virtualEsc)
            self:MarkAction()
        end

        return true
    end

    return AutoStarter
end)

Module:CreateModule("AutoLevel", function(Module)
    local AutoLevel = {}

    AutoLevel.LastActionClock = 0
    AutoLevel.NextTalkClock = {}
    AutoLevel.LastBoardingQuest = nil
    AutoLevel.BoardingStartedClock = 0
    AutoLevel.LastStateClock = 0
    AutoLevel.CachedServerLevel = nil
    AutoLevel.CachedRoadFightState = nil
    AutoLevel.StatusLabel = nil
    AutoLevel.LastStatusText = nil
    AutoLevel.RoutePoints = nil
    AutoLevel.RouteIndex = 1
    AutoLevel.RouteTarget = nil
    AutoLevel.RouteBuiltClock = 0
    AutoLevel.HasRoadRoute = false
    AutoLevel.LastMovePos = nil
    AutoLevel.LastMoveClock = 0
    AutoLevel.ReverseUntil = 0
    AutoLevel.ReverseSteer = 1
    AutoLevel.NextUturnClock = 0
    AutoLevel.SavedPartCollide = setmetatable({}, { __mode = "k" })
    AutoLevel.OriginalKrDataHit = nil
    AutoLevel.OriginalWallDataHit = nil
    AutoLevel.IsKrHooked = false
    AutoLevel.IsWallHooked = false
    AutoLevel.IsNoClipActive = false

    AutoLevel.FallbackRoadFights = {
        Delix = {
            NpcId = 1676,
            Position = Vector3.new(-1225.35, 40.34, -5316),
        },
        Doyoung = {
            NpcId = 1681,
            Position = Vector3.new(-3096.2, 29.6, -6655.42),
        },
    }

    AutoLevel.QuestTargets = {
        Singuk = {
            Ids = { "mission24:9", "th:10001" },
            NamePatterns = { "ซิงกุก" },
            FallbackPos = Vector3.new(-4938, 30, 1970),
        },
        Hongdu = {
            Ids = { "mission24:13", "th:10003" },
            NamePatterns = { "ฮองดู" },
            FallbackPos = Vector3.new(6906, 78, 6442),
        },
        MinR = {
            Ids = { "mission24:105" },
            NamePatterns = { "Min R" },
            FallbackPos = Vector3.new(2585.6, 56.6, -2067.6),
        },
    }

    local CachedQuestFolder = nil
    local CachedQuestData = nil
    local CachedRoadFightData = nil
    local CachedQuestRequest = nil
    local CachedRoadFightRequest = nil
    local CachedNavigation = nil

    function AutoLevel:GetQuestFolder()
        if CachedQuestFolder and CachedQuestFolder.Parent then
            return CachedQuestFolder
        end

        CachedQuestFolder = ReplicatedStorage:FindFirstChild("RBRCQuest")
        return CachedQuestFolder
    end

    function AutoLevel:GetQuestData()
        if CachedQuestData then
            return CachedQuestData
        end

        local QuestFolder = self:GetQuestFolder()
        local ModuleScript = QuestFolder and QuestFolder:FindFirstChild("QuestData")

        if not ModuleScript then
            return nil
        end

        local IsSuccess, Result = pcall(require, ModuleScript)

        if IsSuccess and type(Result) == "table" then
            CachedQuestData = Result
        end

        return CachedQuestData
    end

    function AutoLevel:GetRoadFightData()
        if CachedRoadFightData then
            return CachedRoadFightData
        end

        local QuestFolder = self:GetQuestFolder()
        local ModuleScript = QuestFolder and QuestFolder:FindFirstChild("RoadFightData")

        if not ModuleScript then
            return nil
        end

        local IsSuccess, Result = pcall(require, ModuleScript)

        if IsSuccess and type(Result) == "table" then
            CachedRoadFightData = Result
        end

        return CachedRoadFightData
    end

    function AutoLevel:GetQuestRequest()
        if CachedQuestRequest and CachedQuestRequest.Parent then
            return CachedQuestRequest
        end

        local QuestFolder = self:GetQuestFolder()
        local Remotes = QuestFolder and QuestFolder:FindFirstChild("Remotes")

        CachedQuestRequest = Remotes and Remotes:FindFirstChild("QuestRequest")
        return CachedQuestRequest
    end

    function AutoLevel:GetRoadFightRequest()
        if CachedRoadFightRequest and CachedRoadFightRequest.Parent then
            return CachedRoadFightRequest
        end

        local QuestFolder = self:GetQuestFolder()
        local Remotes = QuestFolder and QuestFolder:FindFirstChild("Remotes")

        CachedRoadFightRequest = Remotes and Remotes:FindFirstChild("RoadFightRequest")
        return CachedRoadFightRequest
    end

    function AutoLevel:GetNavigation()
        if shared.RaycityNavigation then
            return shared.RaycityNavigation
        end

        if CachedNavigation then
            return CachedNavigation
        end

        local RaycityUi = ReplicatedStorage:FindFirstChild("RaycityUi")
        local NavigationModule = RaycityUi and RaycityUi:FindFirstChild("Navigation")

        if not NavigationModule then
            return nil
        end

        local IsSuccess, Result = pcall(require, NavigationModule)

        if IsSuccess and type(Result) == "table" then
            CachedNavigation = Result
        end

        return CachedNavigation
    end

    function AutoLevel:GetCarAndRoot()
        local RCDrive = shared.RCDrive
        local Car = RCDrive and RCDrive.car

        if typeof(Car) ~= "Instance" or not Car.Parent then
            Car = workspace:FindFirstChild("MyCar")
        end

        if not Car or not Car:IsA("Model") then
            return nil, nil
        end

        local Root = Car:FindFirstChild("Root") or Car.PrimaryPart

        if not Root or not Root:IsA("BasePart") then
            return nil, nil
        end

        return Car, Root
    end

    function AutoLevel:RefreshRoadFightState(Force)
        local Now = os.clock()

        if not Force and self.CachedRoadFightState and Now - self.LastStateClock < 15 then
            return
        end

        if not Force and Now - self.LastStateClock < 5 then
            return
        end

        local RoadFightRequest = self:GetRoadFightRequest()

        if not RoadFightRequest then
            return
        end

        self.LastStateClock = Now

        local IsOk, Res = pcall(RoadFightRequest.InvokeServer, RoadFightRequest, {
            op = "state",
        })

        if IsOk and type(Res) == "table" and Res.ok then
            if type(Res.state) == "table" then
                self.CachedRoadFightState = Res.state
            end

            if type(Res.level) == "number" and Res.level > 0 then
                self.CachedServerLevel = Res.level
            end
        end
    end

    function AutoLevel:GetPlayerLevel()
        local LevelAttr = LocalPlayer:GetAttribute("RaycityPlayerLv")

        if type(LevelAttr) == "number" and LevelAttr > 0 then
            return LevelAttr
        end

        local WorldLevelAttr = workspace:GetAttribute("RaycityPlayerLevel")

        if type(WorldLevelAttr) == "number" and WorldLevelAttr > 0 and WorldLevelAttr < 255 then
            return WorldLevelAttr
        end

        local FallbackAttr = LocalPlayer:GetAttribute("Level") or LocalPlayer:GetAttribute("RaycityLevel")

        if type(FallbackAttr) == "number" and FallbackAttr > 0 then
            return FallbackAttr
        end

        self:RefreshRoadFightState(false)

        if type(self.CachedServerLevel) == "number" and self.CachedServerLevel > 0 then
            return self.CachedServerLevel
        end

        return 1
    end

    function AutoLevel:GetStageLabel(PlayerLevel, MaxLevel)
        if PlayerLevel >= MaxLevel then
            return "Reached Max Lv"
        end

        if PlayerLevel < 13 then
            local Mode = Settings.Lv1_13_Npc or "Auto (Delix / Doyoung)"

            if Mode == "Delix Only" then
                return "Delix Lv.4 (1-13)"
            end

            if Mode == "Doyoung Only" then
                return "Doyoung Lv.7 (1-13)"
            end

            if PlayerLevel >= 7 then
                return "Doyoung Lv.7 (1-13)"
            end

            return "Delix Lv.4 (1-13)"
        end

        if PlayerLevel <= 17 then
            return "Singuk (13-17)"
        end

        local Mode = Settings.Lv18_25_Npc or "Auto (18->20)"

        if Mode == "Min R" or (Mode == "Auto (18->20)" and PlayerLevel >= 20) then
            return "Min R Lv.20 (20-25)"
        end

        return "Hongdu Lv.18 (18-25)"
    end

    function AutoLevel:UpdateStatus(PlayerLevel, StageText)
        if not self.StatusLabel then
            return
        end

        local Summary = string.format("Lv.%d | %s", PlayerLevel, StageText)

        if self.LastStatusText ~= Summary then
            self.LastStatusText = Summary
            self.StatusLabel.Text = Summary
        end
    end

    function AutoLevel:IsDelixUnlocked()
        local RoadFightData = self:GetRoadFightData()

        if not RoadFightData or not RoadFightData.byNpc or not RoadFightData.unlocked then
            return true
        end

        self:RefreshRoadFightState(false)

        if not self.CachedRoadFightState then
            return true
        end

        local FightInfo = RoadFightData.byNpc(self.FallbackRoadFights.Delix.NpcId)

        if not FightInfo then
            return true
        end

        local IsUnlocked = RoadFightData.unlocked(self.CachedRoadFightState, FightInfo)
        return IsUnlocked == true
    end

    function AutoLevel:IsCooldownReady(DelaySeconds)
        return os.clock() - self.LastActionClock >= DelaySeconds
    end

    function AutoLevel:MarkAction()
        self.LastActionClock = os.clock()
    end

    function AutoLevel:IsBlockingScreenOpen()
        if LocalPlayer:GetAttribute("RaycityLoadingBusy") == true then
            return true
        end

        if LocalPlayer:GetAttribute("RaycityTutorialActive") == true then
            return true
        end

        local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")

        if not PlayerGui then
            return true
        end

        if Module.AutoStarter and Module.AutoStarter:IsTutorialActive(PlayerGui) then
            return true
        end

        local CutsceneGui = PlayerGui:FindFirstChild("RaycityCutscene")

        if CutsceneGui and CutsceneGui:IsA("ScreenGui") and CutsceneGui.Enabled then
            return true
        end

        local ChannelGui = PlayerGui:FindFirstChild("RaycityEntryChannel")

        if ChannelGui and ChannelGui:IsA("ScreenGui") and ChannelGui.Enabled then
            local ChannelPanel = ChannelGui:FindFirstChild("ChannelPanel")

            if ChannelPanel and ChannelPanel.Visible then
                return true
            end
        end

        local StarterGui = PlayerGui:FindFirstChild("RaycityStarterGui")

        if StarterGui and StarterGui:IsA("ScreenGui") and StarterGui.Enabled then
            return true
        end

        local TutorialGui = PlayerGui:FindFirstChild("RaycityTutorial")

        if TutorialGui and TutorialGui:IsA("ScreenGui") and TutorialGui.Enabled then
            return true
        end

        return false
    end

    function AutoLevel:DismissPopups()
        local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")

        if not PlayerGui then
            return
        end

        local QuestUi = PlayerGui:FindFirstChild("RaycityQuestUi")

        if QuestUi then
            local Offer = QuestUi:FindFirstChild("MissionOffer")

            if Offer and Offer.Visible then
                local AcceptBtn = Offer:FindFirstChild("Accept", true)

                if AcceptBtn and AcceptBtn:IsA("GuiButton") then
                    if firesignal then
                        pcall(firesignal, AcceptBtn.Activated)
                    elseif getconnections then
                        for Index, Connection in getconnections(AcceptBtn.Activated) do
                            pcall(Connection.Fire, Connection)
                        end
                    end
                end
            end
        end
    end

    function AutoLevel:ClearDriveInputs(Car)
        if not Car then
            return
        end

        if Car:GetAttribute("AutoThrottle") ~= nil then
            Car:SetAttribute("AutoThrottle", nil)
        end

        if Car:GetAttribute("AutoBrake") ~= nil then
            Car:SetAttribute("AutoBrake", nil)
        end

        if Car:GetAttribute("AutoSteer") ~= nil then
            Car:SetAttribute("AutoSteer", nil)
        end
    end

    function AutoLevel:ApplyStopBrakes(Car)
        if not Car then
            return false
        end

        local RCDrive = shared.RCDrive
        local SpeedKmh = (RCDrive and RCDrive.phys and RCDrive.phys.v and RCDrive.phys.v.Magnitude or 0) * 3.6

        if SpeedKmh > 18 then
            Car:SetAttribute("AutoThrottle", 0)
            Car:SetAttribute("AutoBrake", 1)
            Car:SetAttribute("AutoSteer", 0)
            return true
        end

        self:ClearDriveInputs(Car)
        return false
    end

    function AutoLevel:EnsureDataHitHooks()
        if not self.IsKrHooked then
            local KrModuleScript = ReplicatedStorage:FindFirstChild("KrCollisionBuilder")

            if KrModuleScript and KrModuleScript:IsA("ModuleScript") then
                local IsOk, KrModule = pcall(require, KrModuleScript)

                if IsOk and type(KrModule) == "table" and type(KrModule.dataHit) == "function" then
                    local Original = KrModule.dataHit
                    self.OriginalKrDataHit = Original
                    self.IsKrHooked = true

                    KrModule.dataHit = function(...)
                        if self.IsNoClipActive then
                            return false
                        end

                        return Original(...)
                    end
                end
            end
        end

        if not self.IsWallHooked then
            local WallGuard = shared.RaycityWallGuard

            if not WallGuard then
                local WallScript = ReplicatedStorage:FindFirstChild("RaycityWallGuard")

                if WallScript and WallScript:IsA("ModuleScript") then
                    local IsOk, Result = pcall(require, WallScript)

                    if IsOk and type(Result) == "table" then
                        WallGuard = Result
                    end
                end
            end

            if type(WallGuard) == "table" and type(WallGuard.dataHit) == "function" then
                local Original = WallGuard.dataHit
                self.OriginalWallDataHit = Original
                self.IsWallHooked = true

                WallGuard.dataHit = function(...)
                    if self.IsNoClipActive then
                        return false
                    end

                    return Original(...)
                end
            end
        end
    end

    function AutoLevel:SyncNoClip()
        local Car, Root = self:GetCarAndRoot()

        if not Car then
            return
        end

        local ShouldEnable = Settings.NoClip == true and not self:IsBlockingScreenOpen()
        self.IsNoClipActive = ShouldEnable

        if ShouldEnable then
            self:EnsureDataHitHooks()

            for Index, Descendant in Car:GetDescendants() do
                if Descendant:IsA("BasePart") then
                    if self.SavedPartCollide[ Descendant ] == nil then
                        self.SavedPartCollide[ Descendant ] = Descendant.CanCollide
                    end

                    if Descendant.CanCollide then
                        Descendant.CanCollide = false
                    end
                end
            end

            return
        end

        for Part, WasCollidable in self.SavedPartCollide do
            if typeof(Part) == "Instance" and Part:IsA("BasePart") and Part.Parent then
                Part.CanCollide = WasCollidable
            end
        end

        table.clear(self.SavedPartCollide)
    end

    function AutoLevel:TryBuildLanes(Navigation, StartPos, TargetPos, ForwardLanes)
        if not Navigation or not Navigation.routeLanes then
            return nil
        end

        local IsOk, Result = pcall(Navigation.routeLanes, StartPos, TargetPos, {
            startFallback = true,
            forwardLanes = ForwardLanes,
            level = 65535,
        })

        if IsOk and type(Result) == "table" and #Result >= 2 then
            return table.clone(Result)
        end

        return nil
    end

    function AutoLevel:BuildRoute(StartPos, TargetPos, HeadingVec)
        local Navigation = self:GetNavigation()
        local Points = nil

        if Navigation then
            if Navigation.startGuide then
                pcall(Navigation.startGuide, TargetPos, { source = "automove" })
            end

            Points = self:TryBuildLanes(Navigation, StartPos, TargetPos, true)

            if not Points then
                Points = self:TryBuildLanes(Navigation, StartPos, TargetPos, false)
            end

            if not Points and Navigation.snapToRoad then
                local IsSnapOk, SnappedPos = pcall(Navigation.snapToRoad, StartPos, {
                    level = 65535,
                })

                if IsSnapOk and typeof(SnappedPos) == "Vector3" then
                    Points = self:TryBuildLanes(Navigation, SnappedPos, TargetPos, false)
                end
            end

            if (not Points or #Points < 2) and Navigation.route then
                local IsRouteOk, RouteResult = pcall(Navigation.route, StartPos, TargetPos, {
                    heading = HeadingVec or Vector3.zero,
                    level = 65535,
                })

                if IsRouteOk and type(RouteResult) == "table" and #RouteResult >= 2 then
                    Points = table.clone(RouteResult)
                end
            end
        end

        if Points and #Points >= 2 then
            self.HasRoadRoute = true

            if (Points[ #Points ] - TargetPos).Magnitude > 4 then
                table.insert(Points, TargetPos)
            end
        else
            self.HasRoadRoute = false
            Points = { TargetPos }
        end

        self.RoutePoints = Points
        self.RouteIndex = 1
        self.RouteTarget = TargetPos
        self.RouteBuiltClock = os.clock()
    end

    function AutoLevel:FindNearestAndLookAhead(RootPos, LookAheadDist)
        local Points = self.RoutePoints

        if not Points or #Points == 0 then
            return nil, false
        end

        local Count = #Points
        local SearchStart = math.max(1, self.RouteIndex - 2)
        local SearchEnd = math.min(Count, self.RouteIndex + 40)
        local NearestIdx = SearchStart
        local MinDist = math.huge

        for Index = SearchStart, SearchEnd do
            local Point = Points[ Index ]
            local Dist = Vector2.new(Point.X - RootPos.X, Point.Z - RootPos.Z).Magnitude

            if Dist < MinDist then
                MinDist = Dist
                NearestIdx = Index
            end
        end

        self.RouteIndex = NearestIdx

        if self.HasRoadRoute and MinDist > 55 then
            return nil, true
        end

        local AccumDist = 0
        local PrevPoint = Points[ NearestIdx ]

        for Index = NearestIdx + 1, Count do
            local NextPoint = Points[ Index ]
            local SegLen = Vector2.new(NextPoint.X - PrevPoint.X, NextPoint.Z - PrevPoint.Z).Magnitude

            if AccumDist + SegLen >= LookAheadDist then
                local Alpha = SegLen > 0.05 and (LookAheadDist - AccumDist) / SegLen or 1
                return PrevPoint:Lerp(NextPoint, math.clamp(Alpha, 0, 1)), false
            end

            AccumDist += SegLen
            PrevPoint = NextPoint
        end

        return Points[ Count ], false
    end

    function AutoLevel:DriveToward(Car, Root, TargetPos, ShouldStop)
        local Now = os.clock()

        if Now < self.ReverseUntil then
            Car:SetAttribute("AutoThrottle", 0)
            Car:SetAttribute("AutoBrake", 1)
            Car:SetAttribute("AutoSteer", self.ReverseSteer)
            return
        end

        local NeedRebuild = not self.RoutePoints
            or not self.RouteTarget
            or (self.RouteTarget - TargetPos).Magnitude > 12
            or self.RouteIndex > #self.RoutePoints
            or (not self.HasRoadRoute and Now - self.RouteBuiltClock > 1.5)
            or (Now - self.RouteBuiltClock > 20)

        if NeedRebuild then
            self:BuildRoute(Root.Position, TargetPos, Root.CFrame.LookVector)
        end

        local RCDrive = shared.RCDrive
        local SpeedMps = RCDrive and RCDrive.phys and RCDrive.phys.v and RCDrive.phys.v.Magnitude or 0
        local SpeedKmh = SpeedMps * 3.6
        local LookAheadDist = math.clamp(SpeedMps * 0.85, 24, 52)
        local Waypoint, IsOffRoute = self:FindNearestAndLookAhead(Root.Position, LookAheadDist)

        if IsOffRoute then
            self:BuildRoute(Root.Position, TargetPos, Root.CFrame.LookVector)
            Waypoint = self:FindNearestAndLookAhead(Root.Position, LookAheadDist)
        end

        Waypoint = Waypoint or TargetPos
        local Delta = Vector3.new(Waypoint.X - Root.Position.X, 0, Waypoint.Z - Root.Position.Z)
        local Dir = Delta.Magnitude > 0.05 and Delta.Unit or Root.CFrame.LookVector
        local LocalDir = Root.CFrame:VectorToObjectSpace(Dir)
        local DotForward = -LocalDir.Z
        local SteerSign = LocalDir.X >= 0 and -1 or 1
        local Steer = 0

        if DotForward <= 0.45 then
            Steer = SteerSign
        elseif DotForward < 0.997 then
            Steer = SteerSign * math.clamp(math.abs(LocalDir.X) * 1.8, 0.25, 1)
        end

        if not self.LastMovePos or (Root.Position - self.LastMovePos).Magnitude > 2.5 then
            self.LastMovePos = Root.Position
            self.LastMoveClock = Now
        elseif Now - self.LastMoveClock > 2.2 then
            self.ReverseUntil = Now + 1.2
            self.ReverseSteer = -SteerSign
            self.RouteTarget = nil
            self.LastMoveClock = Now
            Car:SetAttribute("AutoThrottle", 0)
            Car:SetAttribute("AutoBrake", 1)
            Car:SetAttribute("AutoSteer", self.ReverseSteer)
            return
        end

        local DistanceToTarget = Vector2.new(TargetPos.X - Root.Position.X, TargetPos.Z - Root.Position.Z).Magnitude

        if DotForward < -0.25 and DistanceToTarget > 35 then
            if SpeedKmh > 15 then
                Car:SetAttribute("AutoThrottle", 0)
                Car:SetAttribute("AutoBrake", 1)
                Car:SetAttribute("AutoSteer", SteerSign)
                return
            elseif Now >= self.NextUturnClock then
                self.ReverseUntil = Now + 0.95
                self.ReverseSteer = -SteerSign
                self.NextUturnClock = Now + 2.5
                Car:SetAttribute("AutoThrottle", 0)
                Car:SetAttribute("AutoBrake", 1)
                Car:SetAttribute("AutoSteer", self.ReverseSteer)
                return
            end
        end

        local Throttle = 1
        local Brake = 0

        if DotForward < 0.55 then
            if SpeedKmh > 42 then
                Throttle = 0
                Brake = 0.65
            elseif SpeedKmh > 35 then
                Throttle = 0
                Brake = 0
            else
                Throttle = 0.55
            end
        elseif DotForward < 0.85 and SpeedKmh > 75 then
            Throttle = 0.25
        end

        if ShouldStop then
            if DistanceToTarget < 24 and SpeedKmh > 18 then
                Throttle = 0
                Brake = 0.8
            elseif DistanceToTarget < 40 and SpeedKmh > 35 then
                Throttle = 0
                Brake = 0.65
            elseif DistanceToTarget < 24 then
                Throttle = 0.35
                Brake = 0
            end
        end

        Car:SetAttribute("AutoThrottle", Throttle)
        Car:SetAttribute("AutoBrake", Brake)
        Car:SetAttribute("AutoSteer", Steer)
    end

    function AutoLevel:MoveToPosition(TargetPos, ShouldStop, MinSpeedKmh)
        local Car, Root = self:GetCarAndRoot()

        if not Car or not Root then
            return false
        end

        local Distance = Vector2.new(TargetPos.X - Root.Position.X, TargetPos.Z - Root.Position.Z).Magnitude

        if Distance <= 10 then
            if ShouldStop then
                self:ApplyStopBrakes(Car)
            end

            return true
        end

        self:DriveToward(Car, Root, TargetPos, ShouldStop)
        return false
    end

    function AutoLevel:FindActiveDestination(QuestState)
        if not QuestState or QuestState.state ~= "running" then
            return nil, false, 0
        end

        if type(QuestState.serverMarks) == "table" then
            for Index, Mark in QuestState.serverMarks do
                if type(Mark) == "table" and typeof(Mark.pos) == "Vector3" and Mark.state ~= 2 then
                    return Mark.pos, false, 50
                end
            end
        end

        local QuestDef = QuestState.q

        if not QuestDef or type(QuestDef.objectives) ~= "table" then
            return nil, false, 0
        end

        local ObjectivesState = QuestState.objectives or {}

        for Index, Objective in QuestDef.objectives do
            local ObjState = ObjectivesState[ Objective.idx ]
            local IsStepMatch = Objective.step == QuestState.step or Objective.step == 0

            if IsStepMatch and not Objective.passive and ObjState and not ObjState.done and not ObjState.mine then
                if (Objective.cls == "Dest" or Objective.cls == "PhotoDest") and Objective.dest then
                    local TargetPos = ObjState.target or Objective.dest.target

                    if typeof(TargetPos) == "Vector3" then
                        return TargetPos, Objective.dest.stop == true, Objective.dest.minSpeedKmh or 0
                    end
                elseif Objective.cls == "Return" and QuestState.retPoly and QuestState.retPoly[ Objective.idx ] then
                    local Poly = QuestState.retPoly[ Objective.idx ]
                    local Sum = Vector3.zero

                    for PolyIndex, Point in Poly do
                        Sum = Sum + Point
                    end

                    if #Poly > 0 then
                        return Sum / #Poly, true, 0
                    end
                end
            end
        end

        return nil, false, 0
    end

    function AutoLevel:ProcessActiveQuest()
        local QuestBridge = shared.RBRCQuest

        if not QuestBridge or type(QuestBridge.state) ~= "function" then
            return false
        end

        local QuestState = QuestBridge.state()

        if not QuestState then
            self.LastBoardingQuest = nil
            return false
        end

        if QuestState.state == "boarding" then
            if self.LastBoardingQuest ~= QuestState.questId then
                self.LastBoardingQuest = QuestState.questId
                self.BoardingStartedClock = os.clock()
                return true
            end

            if os.clock() - self.BoardingStartedClock > 2.2 and self:IsCooldownReady(1.0) then
                local QuestRequest = self:GetQuestRequest()

                if QuestRequest then
                    pcall(QuestRequest.InvokeServer, QuestRequest, { op = "boarded", questId = QuestState.questId })
                    self:MarkAction()
                end
            end

            return true
        end

        if QuestState.state ~= "running" then
            return true
        end

        self.LastBoardingQuest = nil
        local TargetPos, ShouldStop, MinSpeedKmh = self:FindActiveDestination(QuestState)

        if not TargetPos then
            return true
        end

        self:MoveToPosition(TargetPos, ShouldStop, MinSpeedKmh)
        return true
    end

    function AutoLevel:TryRoadFightNpc(NumericNpcId, FallbackPos)
        local NextAllowed = self.NextTalkClock[ NumericNpcId ] or 0

        if os.clock() < NextAllowed then
            return false
        end

        local RoadFightRequest = self:GetRoadFightRequest()

        if not RoadFightRequest then
            return false
        end

        local RoadFightData = self:GetRoadFightData()
        local FightInfo = RoadFightData and RoadFightData.byNpc and RoadFightData.byNpc(NumericNpcId)
        local NpcPos = FightInfo and type(FightInfo.pos) == "table"
            and Vector3.new(FightInfo.pos[ 1 ], FightInfo.pos[ 2 ], FightInfo.pos[ 3 ])
            or FallbackPos

        local Car, Root = self:GetCarAndRoot()

        if not Car or not Root then
            return false
        end

        local Distance = Vector2.new(NpcPos.X - Root.Position.X, NpcPos.Z - Root.Position.Z).Magnitude

        if Distance > 18 then
            self:MoveToPosition(NpcPos, true, 0)
            return true
        end

        if self:ApplyStopBrakes(Car) then
            return true
        end

        if not self:IsCooldownReady(0.8) then
            return true
        end

        local IsOk, TalkRes = pcall(RoadFightRequest.InvokeServer, RoadFightRequest, {
            op = "talk",
            npcId = NumericNpcId,
            carPos = Root.Position,
        })

        if not IsOk or type(TalkRes) ~= "table" or not TalkRes.ok or type(TalkRes.missions) ~= "table" then
            self.NextTalkClock[ NumericNpcId ] = os.clock() + 10
            return false
        end

        local SelectedQuestId = nil

        for Index, Mission in TalkRes.missions do
            if Mission.canAccept and Mission.playable and not Mission.cleared then
                SelectedQuestId = Mission.questId
                break
            end
        end

        if not SelectedQuestId then
            for Index, Mission in TalkRes.missions do
                if Mission.canAccept and Mission.playable then
                    SelectedQuestId = Mission.questId
                    break
                end
            end
        end

        if not SelectedQuestId then
            self.NextTalkClock[ NumericNpcId ] = os.clock() + 10
            return false
        end

        local IsAcceptOk, AcceptRes = pcall(RoadFightRequest.InvokeServer, RoadFightRequest, {
            op = "accept",
            questId = SelectedQuestId,
            carPos = Root.Position,
        })

        self:MarkAction()

        if IsAcceptOk and type(AcceptRes) == "table" and AcceptRes.ok then
            self.NextTalkClock[ self.FallbackRoadFights.Delix.NpcId ] = nil
            self.NextTalkClock[ self.FallbackRoadFights.Doyoung.NpcId ] = nil
            return true
        end

        self.NextTalkClock[ NumericNpcId ] = os.clock() + 5
        return false
    end

    function AutoLevel:ResolveQuestNpcCandidates(TargetInfo)
        local QuestData = self:GetQuestData()
        local Candidates = {}
        local Seen = {}

        if QuestData then
            for Index, CandidateId in TargetInfo.Ids do
                local NpcInfo = QuestData.npc(CandidateId)
                local Quests = QuestData.questsForNpc(CandidateId)

                if NpcInfo and NpcInfo.position and #Quests > 0 then
                    local FirstQuest = QuestData.get(Quests[ 1 ])

                    if FirstQuest and FirstQuest.playable ~= false then
                        Seen[ CandidateId ] = true
                        table.insert(Candidates, {
                            NpcId = CandidateId,
                            Position = NpcInfo.position,
                        })
                    end
                end
            end

            for Index, Row in QuestData.npcRows or {} do
                local NpcId = Row[ 1 ]

                if not Seen[ NpcId ] then
                    local DisplayName = tostring(QuestData.npcName(NpcId) or "")

                    for PatternIndex, Pattern in TargetInfo.NamePatterns do
                        if DisplayName:find(Pattern, 1, true) then
                            local NpcInfo = QuestData.npc(NpcId)
                            local Quests = QuestData.questsForNpc(NpcId)

                            if NpcInfo and NpcInfo.position and #Quests > 0 then
                                local FirstQuest = QuestData.get(Quests[ 1 ])

                                if FirstQuest and FirstQuest.playable ~= false then
                                    Seen[ NpcId ] = true
                                    table.insert(Candidates, {
                                        NpcId = NpcId,
                                        Position = NpcInfo.position,
                                    })
                                end
                            end

                            break
                        end
                    end
                end
            end
        end

        if #Candidates == 0 then
            table.insert(Candidates, {
                NpcId = TargetInfo.Ids[ 1 ],
                Position = TargetInfo.FallbackPos,
            })
        end

        return Candidates
    end

    function AutoLevel:TryQuestTarget(TargetInfo)
        local QuestRequest = self:GetQuestRequest()

        if not QuestRequest then
            return false
        end

        local Car, Root = self:GetCarAndRoot()

        if not Car or not Root then
            return false
        end

        local Candidates = self:ResolveQuestNpcCandidates(TargetInfo)

        for Index, Candidate in Candidates do
            local NextAllowed = self.NextTalkClock[ Candidate.NpcId ] or 0

            if os.clock() >= NextAllowed then
                local Distance = Vector2.new(Candidate.Position.X - Root.Position.X, Candidate.Position.Z - Root.Position.Z).Magnitude

                if Distance > 18 then
                    self:MoveToPosition(Candidate.Position, true, 0)
                    return true
                end

                if self:ApplyStopBrakes(Car) then
                    return true
                end

                if not self:IsCooldownReady(0.8) then
                    return true
                end

                local IsTalkOk, TalkRes = pcall(QuestRequest.InvokeServer, QuestRequest, {
                    op = "talk",
                    npcId = Candidate.NpcId,
                    carPos = Root.Position,
                })

                if IsTalkOk and type(TalkRes) == "table" and TalkRes.ok and type(TalkRes.offers) == "table" and TalkRes.offers[ 1 ] then
                    local Offer = TalkRes.offers[ 1 ]
                    local IsAcceptOk, AcceptRes = pcall(QuestRequest.InvokeServer, QuestRequest, {
                        op = "accept",
                        questId = Offer.questId,
                        carPos = Root.Position,
                        carLook = Root.CFrame.LookVector,
                    })

                    self:MarkAction()

                    if IsAcceptOk and type(AcceptRes) == "table" and AcceptRes.ok then
                        return true
                    end

                    pcall(QuestRequest.InvokeServer, QuestRequest, {
                        op = "talkEnd",
                        npcId = Candidate.NpcId,
                    })
                else
                    self.NextTalkClock[ Candidate.NpcId ] = os.clock() + 3
                end
            end
        end

        return false
    end

    function AutoLevel:ProcessLv1To13(PlayerLevel)
        local Mode = Settings.Lv1_13_Npc or "Auto (Delix / Doyoung)"

        if Mode == "Delix Only" then
            return self:TryRoadFightNpc(self.FallbackRoadFights.Delix.NpcId, self.FallbackRoadFights.Delix.Position)
        end

        if Mode == "Doyoung Only" then
            return self:TryRoadFightNpc(self.FallbackRoadFights.Doyoung.NpcId, self.FallbackRoadFights.Doyoung.Position)
        end

        local IsDelixOpen = self:IsDelixUnlocked()

        if PlayerLevel >= 7 then
            if self:TryRoadFightNpc(self.FallbackRoadFights.Doyoung.NpcId, self.FallbackRoadFights.Doyoung.Position) then
                return true
            end

            if IsDelixOpen then
                return self:TryRoadFightNpc(self.FallbackRoadFights.Delix.NpcId, self.FallbackRoadFights.Delix.Position)
            end

            return false
        end

        if IsDelixOpen and self:TryRoadFightNpc(self.FallbackRoadFights.Delix.NpcId, self.FallbackRoadFights.Delix.Position) then
            return true
        end

        return self:TryRoadFightNpc(self.FallbackRoadFights.Doyoung.NpcId, self.FallbackRoadFights.Doyoung.Position)
    end

    function AutoLevel:ProcessLv18To25(PlayerLevel)
        local Mode = Settings.Lv18_25_Npc or "Auto (18->20)"

        if Mode == "ฮองดูหลงตัวเอง" then
            return self:TryQuestTarget(self.QuestTargets.Hongdu)
        end

        if Mode == "Min R" then
            return self:TryQuestTarget(self.QuestTargets.MinR)
        end

        if PlayerLevel >= 20 then
            if self:TryQuestTarget(self.QuestTargets.MinR) then
                return true
            end
        end

        if self:TryQuestTarget(self.QuestTargets.Hongdu) then
            return true
        end

        return self:TryQuestTarget(self.QuestTargets.Singuk)
    end

    function AutoLevel:ProcessLeveling()
        local Car, Root = self:GetCarAndRoot()
        local PlayerLevel = self:GetPlayerLevel()
        local MaxLevel = tonumber(Settings.TargetMaxLevel) or 25

        self:UpdateStatus(PlayerLevel, self:GetStageLabel(PlayerLevel, MaxLevel))

        if not Settings.AutoLevel or self:IsBlockingScreenOpen() then
            self:ClearDriveInputs(Car)
            return false
        end

        if not Car or not Root then
            return false
        end

        self:DismissPopups()

        if self:ProcessActiveQuest() then
            return true
        end

        if PlayerLevel >= MaxLevel then
            self:ClearDriveInputs(Car)
            return false
        end

        if PlayerLevel < 13 then
            return self:ProcessLv1To13(PlayerLevel)
        end

        if PlayerLevel <= 17 then
            if self:TryQuestTarget(self.QuestTargets.Singuk) then
                return true
            end

            return self:ProcessLv1To13(PlayerLevel)
        end

        return self:ProcessLv18To25(PlayerLevel)
    end

    return AutoLevel
end)

local AutoStarter = Module.AutoStarter
local AutoLevel = Module.AutoLevel

local Window = Plugins:Window(Queue, {
    "Raycity RB",
    "Auto Starter & Level",
})

Plugins:Community()

local MainTab = Plugins:CreateTab({ "Main", "Auto Starter Setup", 101184880550364 }) do
    MainTab:Section("Automation", function(Section)
        Plugins:SetDefault("AutoSkipCutscene", true)
        Plugins:SetDefault("AutoChannel", true)
        Plugins:SetDefault("AutoStarter", true)
        Plugins:SetDefault("AutoSkipTutorial", true)

        Queue:CreateOption("AutoSkipCutscene", function()
            if AutoStarter:ProcessCutscene() then
                return true
            end
        end)

        Queue:CreateOption("AutoSkipTutorial", function()
            if AutoStarter:ProcessTutorial() then
                return true
            end
        end)

        Queue:CreateOption("AutoChannel", function()
            if AutoStarter:ProcessChannel() then
                return true
            end
        end)

        Queue:CreateOption("AutoStarter", function()
            if AutoStarter:ProcessStarter() then
                return true
            end
        end)

        Plugins:Toggle(Section, {
            "Auto Skip Cutscene",
            "Automatically press Skip on the entry cutscene",
        }, "AutoSkipCutscene", function(Value)
            Settings[ "AutoSkipCutscene" ] = Value
        end)

        Plugins:Toggle(Section, {
            "Auto Select Channel",
            "Select the channel with the lowest players and connect",
        }, "AutoChannel", function(Value)
            Settings[ "AutoChannel" ] = Value
        end)

        Plugins:Toggle(Section, {
            "Auto Starter Setup",
            "Automatically create driver, pick car, customize, and enter game",
        }, "AutoStarter", function(Value)
            Settings[ "AutoStarter" ] = Value
        end)

        Plugins:Toggle(Section, {
            "Auto Skip Tutorial",
            "Automatically skip the tutorial after entering the game",
        }, "AutoSkipTutorial", function(Value)
            Settings[ "AutoSkipTutorial" ] = Value
        end)
    end)

    MainTab:Section("Character & Car", function(Section)
        Plugins:SetDefault("RandomDriverName", true)
        Plugins:SetDefault("DriverName", "RayDriver")
        Plugins:SetDefault("Gender", "Male")
        Plugins:SetDefault("StarterCar", "Thousand")
        Plugins:SetDefault("CarName", "")
        Plugins:SetDefault("DecorateMode", "Random")

        Plugins:Toggle(Section, {
            "Random Driver Name",
            "Generate a random alphanumeric driver name automatically",
        }, "RandomDriverName", function(Value)
            Settings[ "RandomDriverName" ] = Value
        end)

        Plugins:Textbox(Section, {
            "Driver Name",
            "Custom driver name (A-Z, a-z, 0-9, 4-16 chars)",
        }, "DriverName", function(Value)
            Settings[ "DriverName" ] = Value
        end)

        Plugins:Dropdown(Section, "Gender", {
            "Male",
            "Female",
        }, "Gender", function(Value)
            Settings[ "Gender" ] = Value
        end)

        Plugins:Dropdown(Section, "Starter Car", {
            "Thousand",
            "iSpa",
            "QQi",
            "BNV3i",
        }, "StarterCar", function(Value)
            Settings[ "StarterCar" ] = Value
        end)

        Plugins:Textbox(Section, {
            "Car Name",
            "Leave empty to use default car name",
        }, "CarName", function(Value)
            Settings[ "CarName" ] = Value
        end)

        Plugins:Dropdown(Section, "Decorate Mode", {
            "Random",
            "Default",
        }, "DecorateMode", function(Value)
            Settings[ "DecorateMode" ] = Value
        end)
    end)
end

local LevelTab = Plugins:CreateTab({ "Auto Level", "Leveling Lv 1-25", 113055182645565 }) do
    LevelTab:Section("Leveling Settings", function(Section)
        Plugins:SetDefault("AutoLevel", true)
        Plugins:SetDefault("NoClip", true)
        Plugins:SetDefault("MoveMode", "AutoDrive")
        Plugins:SetDefault("TargetMaxLevel", 25)
        Plugins:SetDefault("Lv1_13_Npc", "Auto (Delix / Doyoung)")
        Plugins:SetDefault("Lv18_25_Npc", "Auto (18->20)")

        Queue:CreateOption("NoClip", function()
            AutoLevel:SyncNoClip()
        end, 0.2)

        Queue:CreateOption("AutoLevel", function()
            if AutoLevel:ProcessLeveling() then
                return true
            end
        end)

        AutoLevel.StatusLabel = Plugins:Paragraph(Section, {
            "ID Level Status",
            "Detected level and current target NPC",
        }, { "Text", "Lv.-- | Waiting" })

        Plugins:Toggle(Section, {
            "Auto Level (Lv 1-25)",
            "Automatically farm Road Fight and Quests after skipping tutorial",
        }, "AutoLevel", function(Value)
            Settings[ "AutoLevel" ] = Value
        end)

        Plugins:Toggle(Section, {
            "Drive Through Cars & Walls",
            "Disable car, traffic, and building collisions while keeping road ground",
        }, "NoClip", function(Value)
            Settings[ "NoClip" ] = Value
            AutoLevel:SyncNoClip()
        end)

        Plugins:Dropdown(Section, "Move Mode", {
            "AutoDrive",
        }, "MoveMode", function(Value)
            Settings[ "MoveMode" ] = Value
        end)

        Plugins:Slider(Section, {
            "Target Max Level",
            "Stop auto leveling once reaching this level",
        }, { 2, 50, 1 }, "TargetMaxLevel", function(Value)
            Settings[ "TargetMaxLevel" ] = Value
        end)

        Plugins:Dropdown(Section, "Lv 1-13 NPC", {
            "Auto (Delix / Doyoung)",
            "Delix Only",
            "Doyoung Only",
        }, "Lv1_13_Npc", function(Value)
            Settings[ "Lv1_13_Npc" ] = Value
        end)

        Plugins:Dropdown(Section, "Lv 18-25 NPC", {
            "Auto (18->20)",
            "ฮองดูหลงตัวเอง",
            "Min R",
        }, "Lv18_25_Npc", function(Value)
            Settings[ "Lv18_25_Npc" ] = Value
        end)
    end)
end

Plugins:Managers()

Queue:StartQueue()
