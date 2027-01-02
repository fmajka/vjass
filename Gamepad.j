library Gamepad initializer Init requires MapConstants, Announcer, Audio, Combat, Loot, Utils, Weapon, Math, Task
    globals
        public boolean isLibraryEnabled = false
        public integer updateTick = 0
        public real debugTime = 0.0
        public real POINT_ORDER_OFFSET = 64.0
        public real NEAREST_TARGET_RANGE = 384.0
        public real MENU_OFFSET_X = -96.0
        public real MENU_OFFSET_Y = 128.0
        private force NON_ENEMY_ATTACKABLE_FORCE = CreateForce()

        private real MIN_CAMERA_BOUNDS_OFFSET = 600.0
        private integer CAMERA_DUMMY_ID = 'h006'
        private unit cameraDummy

        // private string PATH_FX_INDICATOR_ATTACK = "war3mapImported\\GreyGooFade_Confirmattion.mdx"
        // private string PATH_FX_INDICATOR_INTERACT = "war3mapImported\\Conformation_CutCircleFade.mdx"

        // TODO(FM): temp, should be declared in hots.j
        public integer HERO_ATTR_OFFSET = 'A006'
        public integer HERO_ATTR_COUNT = 4
        public string array ARR_HERO_ATTR_COLOR_STRING
        // TODO(FM): make it cleaner?
        public integer ATTR_MENU_OPTION_BEWORM = 4
        public integer ATTR_MENU_OPTION_UTIL = 5
        public integer ATTR_MENU_OPTION_COUNT = 6

        public integer MULTIBOARD_COL_ID_NAME = 0
        public integer MULTIBOARD_COL_ID_HUNGER = 1
        public integer MULTIBOARD_COL_ID_THIRST = 2
        public integer MULTIBOARD_COL_ID_ENERGY = 3
        public integer MULTIBOARD_COL_ID_XP = 4
        public integer MULTIBOARD_COL_ID_GOLD = 5
        public integer MULTIBOARD_COL_ID_FAITH = 6
        public integer MULTIBOARD_COL_COUNT = 3
        public multiboard board
    
        private integer KEY_COUNT = StringHash("count")
        public hashtable hashShop = InitHashtable()

        public integer array ShopLoadItemList_arrItemTypeId
        public integer array ShopLoadItemList_arrItemCost
        public integer ShopLoadItemList_count

        private integer KEY_IS_CASTING = StringHash("iscasting")
        public hashtable hashCaster = InitHashtable()

        public integer ACTION_ID_UP = 0
        public integer ACTION_ID_RIGHT = 1
        public integer ACTION_ID_DOWN = 2
        public integer ACTION_ID_LEFT = 3
        public integer ACTION_ID_PRIMARY = 4
        public integer ACTION_ID_SECONDARY = 5
        public integer ACTION_ID_HOLD = 6
        public integer ACTION_ID_MENU = 7
        public integer ACTION_COUNT = 8

        public integer MENU_ID_ATTR = 0
        public integer MENU_ID_CROOK = 1
        public integer MENU_ID_CHEST = 2
        public integer MENU_ID_INTERACT = 3
        public integer MENU_COUNT = 4

        // Title + bonus info text + 6 item slots...
        public integer MENU_LINE_COUNT = 8

        // TODO(FM): what about craft for stand and upgrade for anvil?
        // public integer MENU_TYPE_ID_INV = 0
        // public integer MENU_TYPE_ID_TOWN_TRADER = 1
        // public integer MENU_TYPE_ID_BLACKSMITH = 2
        // public integer MENU_TYPE_ID_MERCHANT = 3
        // public integer MENU_TYPE_ID_MARCIN = 4
        // public integer MENU_TYPE_ID_MANTA = 5
        // public integer MENU_TYPE_COUNT = 6

        public integer PLAYER_STATE_IDLE = 0
        public integer PLAYER_STATE_MOVING = 1
        public integer PLAYER_STATE_BUSY = 2

        public integer PLAYER_COUNT = 0
        public string array arrPlayerName
        public boolean array arrIsPlayerEnabled
        // TODO(FM): when crook dies spawn a grave, menu displays respawn time, interacting quickens respawn
        public real array arrPlayerRespawnTime
        // When pressing a combo (MENU + PRIMARY/SECONDARY) skip menu action on menu release
        public boolean array arrPlayerSkipMenuAction
        // public unit array arrPlayerGrave
        public real array arrPlayerLastX
        public real array arrPlayerLastY

        public trigger array arrPlayerKeyTrigger
        // "2D array", [playerId][actionId] = osKey
        public oskeytype array arrPlayerActionKey
        public boolean array arrIsPlayerKeyPressed

        public boolean array arrIsPlayerMoving
        public integer array arrPlayerState
        public real array arrPlayerAngle

        // === Menu stuff ====
        public boolean array arrIsPlayerMenuActive
        public texttag array arrPlayerMenuTextTag
        public unit array arrPlayerMenuTarget // Cached unit extracted from menuIdx
        public unit array arrPlayerMenuInteractedTarget
        public integer array arrPlayerMenuId
        public integer array arrPlayerMenuOptionIdx
        public item array arrPlayerSelectedInvItem
        public unit array arrPlayerSelectedInvItemOwner
        public string array arrPlayerMenuInfoText

        // === Attack and interact target stuff ===
        // private integer INTERACT_TARGET_TYPE_ID_UNIT = 0
        // private integer INTERACT_TARGET_TYPE_ID_ITEM = 1
        // public widget array arrTargetWidget
        // public integer array arrTargetRefCount
        // public integer array arrTargetCount
        // public unit array arrPlayerAttackTarget
        // public integer array arrIndicatorTargetType
        // union
        // public unit array arrPlayerInteractTargetUnit
        // public item array arrPlayerInteractTargetItem
        // endunion

        private integer GetNearestFunc_playerId
        private group GetNearestFunc_group = CreateGroup()
        private boolexpr GetNearestInteractable_condition
        private boolexpr GetNearestAttackable_condition

        private unit ProcessInteractOrder_actionFuncCrook
        private item ProcessInteractOrder_actionFuncItem
        private real ProcessInteractOrder_actionFuncDist

        private integer ItemManipTriggerActions_playerId
        private timer ItemManipTriggerActions_timer = CreateTimer()

        // TODO(FM):
        // - [x] Can't move when pressing same direction twice
        // - [x] Attack move doesn't really work?
        // - [x] Can't attack trees and stuff
        // - [x] Spell casting doesn't work
        // - [x] Hold mode not implemented yet
        // - [ ] This doesn't actually work for multiple gamepads yet
        // - [x] Add inventory key (press hold button to drop item!)
        // - [~] Floating menu system?
        // - [?] What should be the attack / interact prio?
        // - [ ] BUG: gdy złamiesz broń podczas używania skilla twój base dmg permamentnie się zmniejszy
        // - [ ] BUG: możesz podnieść przedmiot klawiszem zanim spadnie na ziemię...
        // TIP: remember no meta keys

        // KRYMIANLNE ZAGADKI WARCRAFTAMI:
        // W 1.31 blizzard zmienił większość nowego API z 1-indexed na 0-indexed, stąd te wszystkie bugi...
        // Bierzesz level of ability being cast (1) i sprawdzasz w nowym API a ono traktuje to jako level 2 (0-index!! xD)

        // ZMIENIONE
        // SpellFXStart -> condition: lvl -> lvl - 1
        // SpellFXEnd -> condition: lvl -> lvl - 1
        // call BlzSetSpecialEffectOrientation(arrFx[i], rad + bj_PI, 0, 0)
        // Weapon.j -> indeksy w dwóch miejscach zmniejszone o 1
    endglobals

    private function ShopGetItemCount takes unit shop returns integer
        return LoadInteger(hashShop, GetHandleId(shop), KEY_COUNT)
    endfunction

    private function ShopGetItemInSlot takes unit shop, integer slot returns integer
        return LoadInteger(hashShop, GetHandleId(shop), slot)
    endfunction

    private function ShopGetItemCost takes unit shop, integer itemTypeId returns integer
        return LoadInteger(hashShop, GetHandleId(shop), itemTypeId)
    endfunction

    private function ShopLoadItemList takes unit shop returns nothing
        local integer itemCount = ShopGetItemCount(shop)
        local integer h = GetHandleId(shop)
        local integer itemTypeId
        local integer i = 0
        loop
            exitwhen i == itemCount
            set itemTypeId = LoadInteger(hashShop, h, i)
            set ShopLoadItemList_arrItemTypeId[i] = itemTypeId
            set ShopLoadItemList_arrItemCost[i] = LoadInteger(hashShop, h, itemTypeId)
            // call BJDebugMsg("itemTypeId: " + I2S(ShopLoadItemList_arrItemTypeId[i]) + "; itemCost: " + I2S(ShopLoadItemList_arrItemCost[i]))
            set i = i + 1
        endloop
        set ShopLoadItemList_count = itemCount
    endfunction

    private function ShopAddItem takes unit shop, integer itemTypeId, integer cost returns nothing
        local integer h = GetHandleId(shop)
        local integer itemCount = ShopGetItemCount(shop)
        call SaveInteger(hashShop, h, itemCount, itemTypeId)
        call SaveInteger(hashShop, h, itemTypeId, cost)
        call SaveInteger(hashShop, h, KEY_COUNT, itemCount + 1)
    endfunction

    // TODO(FM): also GetPlayerCrook?
    private function GetPlayerChar takes integer playerId returns unit
        return udg_Crook[playerId + 1]
    endfunction

    private function IsPlayerCharDead takes integer playerId returns boolean
        // TODO(FM): actually check if the guy is dead?
        return arrPlayerRespawnTime[playerId] > 0.0
    endfunction

    private function SetPlayerEnabled takes integer playerId, boolean isEnabled returns nothing
        local unit crook = GetPlayerChar(playerId)
        if isEnabled == arrIsPlayerEnabled[playerId] then
            return
        endif
        set arrIsPlayerEnabled[playerId] = isEnabled
        // Toggle pause and invul
        call PauseUnit(crook, not isEnabled)
        call SetUnitInvulnerable(crook, not isEnabled)
        if isEnabled then
            call SetUnitTimeScale(crook, 1.0)
            call SetUnitVertexColor(crook, 255, 255, 255, 255)
        else
            call SetUnitTimeScale(crook, 0.0)
            call SetUnitVertexColor(crook, 64, 64, 255, 192)
        endif
    endfunction

    private function GetHeroLevelStr takes unit u returns string
        local integer heroLevel = GetHeroLevel(u)
        local integer currentLevelXP = GetLevelRequiredXP(heroLevel)
        local integer nextLevelXP = GetLevelRequiredXP(heroLevel + 1)
        local real xpRatio = I2R(GetHeroXP(u) - currentLevelXP) / I2R(nextLevelXP - currentLevelXP)
        return R2SW(heroLevel + xpRatio, 2, 2)
    endfunction

    private function GetItemMenuStr takes integer playerId, item invItem returns string
        local string invItemName
        local integer invItemVal
        local unit crook = GetPlayerChar(playerId)
        if invItem == null then
            return "---"
        endif
        set invItemName = GetItemName(invItem)
        // TODO(FM): pawnable is something else... need to manually save and check if droppable (native override?)
        if invItem == GetUnitWeapon(crook, 1) then
            set invItemName = "*" + invItemName
        elseif invItem == GetUnitWeapon(crook, 2) then
            set invItemName = "**" + invItemName
        endif
        set invItemVal = GetItemCharges(invItem)
        if invItemVal > 0 then
            set invItemName = invItemName + " (" + I2S(invItemVal) + ")"
        endif
        if invItem == arrPlayerSelectedInvItem[playerId] then
            set invItemName = "[ " + invItemName + " ]"
        endif
        set crook = null
        return invItemName
    endfunction

    private function FillMenuLines takes string menuText, integer currentLines returns string
        local integer i = 0
        local integer toFill = MENU_LINE_COUNT - currentLines
        loop
            set i = i + 1
            set menuText = menuText + ".\n"
            exitwhen i == toFill
        endloop
        return menuText
    endfunction

    private function DrawPlayerInventoryMenu takes integer playerId, unit menuTarget returns nothing
        local integer i = 0
        local integer invSize = UnitInventorySize(menuTarget)
        local item invItem = arrPlayerSelectedInvItem[playerId]
        local string menuText = "<< " + GetPlayerColoredStr(playerId, GetUnitName(menuTarget)) + " >>\n"
        local unit crook = GetPlayerChar(playerId)
        // Handle crook heading differently
        if menuTarget == crook then
            set menuText = "<< " + GetPlayerColoredStr(playerId, "Crook") + " |cFF8000FF(lvl. " + GetHeroLevelStr(crook) + ")|r >>\n"
        endif
        // Draw selected item if in another unit's inventory - or default str
        if invItem != null and not UnitHasItem(menuTarget, invItem) then
            set menuText = menuText + GetUnitName(menuTarget) + ": " + GetItemMenuStr(playerId, invItem) + "\n"
        else
            set menuText = menuText + "|cFFFFCC00ZŁ: " + I2S(GetPlayerState(GetOwningPlayer(crook), PLAYER_STATE_RESOURCE_GOLD)) + "|r   "
            set menuText = menuText + "|cFF7EBFF1Wiara: " + "0.67" + "|r" + "\n"
        endif
        // Draw items in inventory slots
        loop
            exitwhen i == invSize
            if i == arrPlayerMenuOptionIdx[playerId] then
                set menuText = menuText + GetPlayerColoredStr(playerId, "> ")
            endif
            set invItem = UnitItemInSlot(menuTarget, i)
            set menuText = menuText + I2S(i + 1) + ". " + GetItemMenuStr(playerId, invItem) + "\n"
            set i = i + 1
        endloop
        call SetTextTagTextBJ(arrPlayerMenuTextTag[playerId], menuText, 8.0)
    endfunction

    private function DrawPlayerShopMenu takes integer playerId, unit menuTarget returns nothing
        local integer i = 0
        local integer itemTypeId
        local integer itemCost
        local string menuText = "<< " + GetPlayerColoredStr(playerId, "(Nie wybrano sklepu)") + " >>\n"
        if menuTarget != null then
            set menuText = "<< " + GetPlayerColoredStr(playerId, GetUnitName(menuTarget)) + " >>\n"
        endif
        set menuText = menuText + arrPlayerMenuInfoText[playerId] + "\n"
        call ShopLoadItemList(menuTarget)
        // Draw items in inventory slots
        loop
            exitwhen i == ShopLoadItemList_count
            if i < ShopLoadItemList_count then
                if i == arrPlayerMenuOptionIdx[playerId] then
                    set menuText = menuText + GetPlayerColoredStr(playerId, "> ")
                endif
                set itemTypeId = ShopLoadItemList_arrItemTypeId[i]
                set itemCost = ShopLoadItemList_arrItemCost[i]
                set menuText = menuText + "(|cffffcc00" + I2S(itemCost) + "zł|r) " + GetObjectName(itemTypeId) + "\n"
            else
                set menuText = menuText + ".\n"
            endif
            set i = i + 1
        endloop
        set menuText = FillMenuLines(menuText, 2 + ShopLoadItemList_count)
        call SetTextTagTextBJ(arrPlayerMenuTextTag[playerId], menuText, 8.0)
    endfunction

    private function DrawPlayerAttributeMenu takes integer playerId returns nothing
        local integer i = 0
        local integer attrId
        local unit crook = GetPlayerChar(playerId)
        local integer skillPoints = GetHeroSkillPoints(crook)
        local string menuText = GetPlayerColoredStr(playerId, "Atrybuty")
        if skillPoints > 0 then
            set menuText = menuText + " [ " + I2S(skillPoints) + " ]"
        endif
        set menuText = "<< " + menuText + " >>\n"
        set menuText = menuText + arrPlayerMenuInfoText[playerId] + "\n"
        // Draw items in inventory slots
        loop
            exitwhen i == ATTR_MENU_OPTION_COUNT
            if i == arrPlayerMenuOptionIdx[playerId] then
                set menuText = menuText + GetPlayerColoredStr(playerId, "> ")
            endif
            if i < HERO_ATTR_COUNT then
                set attrId = HERO_ATTR_OFFSET + i
                set menuText = menuText + "(" + I2S(GetUnitAbilityLevel(crook, attrId)) + ") " + ARR_HERO_ATTR_COLOR_STRING[i] + GetAbilityName(attrId) + "|r\n"
            elseif i == ATTR_MENU_OPTION_BEWORM then
                set menuText = menuText + "|cff44ffccQuest|r / |cFF8800FFZrób BeWorm|r / |cFFFFCC00Grosz|r \n"
            elseif i == ATTR_MENU_OPTION_UTIL then
                set menuText = menuText + "|cFFFF0000Announcer|r / |cFF0044FFMetin2|r / |Cffff8400Random TP|r\n"
            endif
            set i = i + 1
        endloop
        call SetTextTagTextBJ(arrPlayerMenuTextTag[playerId], menuText, 8.0)
    endfunction

    private function UpdatePlayerMenuText takes integer playerId returns nothing
        local integer menuId = arrPlayerMenuId[playerId]
        local unit menuTarget = arrPlayerMenuTarget[playerId]
        if arrIsPlayerMenuActive[playerId] then
            // call BJDebugMsg("UpdatePlayerMenuText: " + GetUnitName(menuTarget) + " -> " + I2S(menuId))
            if menuId == MENU_ID_ATTR then
                call DrawPlayerAttributeMenu(playerId)
            elseif menuId == MENU_ID_INTERACT then
                call DrawPlayerShopMenu(playerId, menuTarget)
            else
                call DrawPlayerInventoryMenu(playerId, menuTarget)
            endif
        endif
        set menuTarget = null
    endfunction

    private function IsPlayerActionHeld takes integer playerId, integer actionId returns boolean
        return arrIsPlayerKeyPressed[playerId * ACTION_COUNT + actionId]
    endfunction

    private function IsHoldingPosition takes integer playerId returns boolean
        return IsPlayerActionHeld(playerId, ACTION_ID_HOLD)
    endfunction

    private function IsUnitCasting takes unit u returns boolean
        return LoadBoolean(hashCaster, GetHandleId(u), KEY_IS_CASTING)
    endfunction

    private function IssueCrookPointOrder takes integer playerId, string orderString, real angle returns nothing
        local unit crook = GetPlayerChar(playerId)
        local real x = GetUnitX(crook) + Cos(angle) * POINT_ORDER_OFFSET
        local real y = GetUnitY(crook) + Sin(angle) * POINT_ORDER_OFFSET
        // if playerId == 0 then
        //     call BJDebugMsg(I2S(playerId) + ": " + orderString + " -> " + R2SW(angle, 2, 2))
        //     call FlashEffect("Objects\\InventoryItems\\PotofGold\\PotofGold.mdl", x, y)
        // endif
        if not IsUnitCasting(crook) then
            call IssuePointOrder(crook, orderString, x, y)
        endif
        set crook = null
    endfunction

    private function IssueCrookSpellCast takes integer playerId, integer handIndex returns nothing
        local unit crook = GetPlayerChar(playerId)
        local integer spellId = Weapon_GetUnitSpellId(crook, handIndex)
        local integer targetType = Weapon_GetSpellTargetType(spellId)
        local string orderString = Weapon_GetSpellOrderString(spellId)
        local real angle = arrPlayerAngle[playerId]
        // call BJDebugMsg("IssueCrookSpellCast: " + I2S(handIndex) + ", " + I2S(spellId) + ", " + I2S(targetType) + ", " + orderString)
        // Dispatch!
        if not IsUnitCasting(crook) then
            if targetType == Weapon_TARGET_TYPE_INSTANT then
                call IssueImmediateOrder(crook, orderString)
            elseif targetType == Weapon_TARGET_TYPE_UNIT then
                // Do nothing...
            elseif targetType == Weapon_TARGET_TYPE_POINT then
                if not arrIsPlayerMoving[playerId] then
                    set angle = GetUnitFacing(crook) * bj_DEGTORAD
                endif
                call IssueCrookPointOrder(playerId, orderString, angle)
            endif
        endif
        set crook = null
    endfunction

    private function IssueCrookTargetOrder takes integer playerId, string order, widget target returns nothing
        call IssueTargetOrder(GetPlayerChar(playerId), order, target)
        // call BJDebugMsg("IssueCrookTargetOrder: " + order + " -> " + GetObjectName(GetHandleId(target)))
    endfunction

    // TODO(FM): updating every 0.5s should be enough / new multiboard with data like time, day, quest, total gold...
    private function UpdateMultiboardTitle takes nothing returns nothing

    endfunction

    // TODO(FM): expose this function with args like hungerStr, thirstStr, etc.
    private function UpdatePlayerMultiboard takes integer playerId returns nothing
        local string array vals
        local integer col = 0
        local multiboarditem mbItem
        local unit crook = GetPlayerChar(playerId)
        // local player p = Player(playerId)
        local string nameString = arrPlayerName[playerId]
        // set vals[MULTIBOARD_COL_ID_HUNGER] = I2S(GetHeroStr(crook, false))
        // set vals[MULTIBOARD_COL_ID_THIRST] = I2S(GetHeroAgi(crook, false))
        // set vals[MULTIBOARD_COL_ID_ENERGY] = I2S(GetHeroInt(crook, false))
        // set vals[MULTIBOARD_COL_ID_XP] = R2SW(heroLevel + xpRatio, 2, 2)
        // set vals[MULTIBOARD_COL_ID_GOLD] = I2S(GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD))
        // set vals[MULTIBOARD_COL_ID_FAITH] = "10.67"
        if IsPlayerCharDead(playerId) then
            set nameString = "Resp: " + I2S(R2IR(arrPlayerRespawnTime[playerId]))
        endif 
        set vals[MULTIBOARD_COL_ID_NAME] = nameString
        set vals[MULTIBOARD_COL_ID_HUNGER] = "|cFF804040G: " + I2S(GetHeroStr(crook, false)) + "|r"
        set vals[MULTIBOARD_COL_ID_THIRST] = "|cFF0080FFP: " + I2S(GetHeroAgi(crook, false)) + "|r"
        set vals[MULTIBOARD_COL_ID_ENERGY] = "|cFFFEBA0EE: " + I2S(GetHeroInt(crook, false)) + "|r"
        // set vals[MULTIBOARD_COL_ID_XP] = "|cFF8000FFXP: " + R2SW(heroLevel + xpRatio, 2, 2) + "|r"
        // set vals[MULTIBOARD_COL_ID_GOLD] = "|cFFFFCC00ZŁ: " + I2S(GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD)) + "|r"
        // set vals[MULTIBOARD_COL_ID_FAITH] = "|cFF7EBFF1W: " + "10.67" + "|r"
        loop
            exitwhen col == MULTIBOARD_COL_COUNT
            set mbItem = MultiboardGetItem(board, playerId, col)
            call MultiboardSetItemValue(mbItem, vals[col])
            call MultiboardReleaseItem(mbItem)
            set col = col + 1
        endloop
        set crook = null
    endfunction

    private function AbilityStartTriggerActions takes nothing returns nothing
        local unit u = GetTriggerUnit()
        call SaveBoolean(hashCaster, GetHandleId(u), KEY_IS_CASTING, true)
        set u = null
    endfunction

    private function AbilityCastTriggerActions takes nothing returns nothing
        local unit u = GetTriggerUnit()
        call RemoveSavedBoolean(hashCaster, GetHandleId(u), KEY_IS_CASTING)
        set u = null
    endfunction

    private function AbilityEndTriggerActions takes nothing returns nothing
        local unit u = GetTriggerUnit()
        local integer playerId = GetPlayerId(GetTriggerPlayer())
        call RemoveSavedBoolean(hashCaster, GetHandleId(u), KEY_IS_CASTING)
        if arrIsPlayerMoving[playerId] then
            set arrPlayerState[playerId] = PLAYER_STATE_MOVING
        else
            set arrPlayerState[playerId] = PLAYER_STATE_IDLE
        endif
        set u = null
    endfunction

    public function UpdatePlayerTextTagPos takes integer playerId, unit target returns nothing
        call SetTextTagPos(arrPlayerMenuTextTag[playerId], GetUnitX(target) + MENU_OFFSET_X, GetUnitY(target), MENU_OFFSET_Y)
    endfunction

    private function UpdateCameraPos takes real dt returns nothing
        local unit crook = GetPlayerChar(0)
        local real fov = GetCameraField(CAMERA_FIELD_FIELD_OF_VIEW)
        // local real aspectRatio = I2R(BlzGetLocalClientWidth()) / I2R(BlzGetLocalClientHeight())
        local real aspectRatio = 1.5
        local real minX = GetUnitX(crook)
        local real minY = GetUnitY(crook)
        local real maxX = minX
        local real maxY = minY
        local integer playerId = 1
        local real dx
        local real dy
        local location targetLoc
        // D = S / (2 * tan(FOV/2))
        loop
            exitwhen playerId == PLAYER_COUNT
            if arrIsPlayerEnabled[playerId] then
                set crook = GetPlayerChar(playerId)
                set minX = RMinBJ(minX, GetUnitX(crook))
                set minY = RMinBJ(minY, GetUnitY(crook))
                set maxX = RMaxBJ(maxX, GetUnitX(crook))
                set maxY = RMaxBJ(maxY, GetUnitY(crook))
            endif
            set playerId = playerId + 1
        endloop
        set minX = minX - MIN_CAMERA_BOUNDS_OFFSET
        set minY = minY - MIN_CAMERA_BOUNDS_OFFSET
        set maxX = maxX + MIN_CAMERA_BOUNDS_OFFSET
        set maxY = maxY + MIN_CAMERA_BOUNDS_OFFSET
        set dx = (maxX - minX + 2.0 * MIN_CAMERA_BOUNDS_OFFSET) / (2.0 * Tan(fov / 2.0) * aspectRatio)
        set dy = (maxY - minY + 2.0 * MIN_CAMERA_BOUNDS_OFFSET) / (2.0 * Tan(fov / 2.0))
        set targetLoc = Location((minX + maxX) / 2.0, (minY + maxY) / 2.0)
        // call PanCameraToTimedWithZ(GetLocationX(targetLoc), GetLocationY(targetLoc), GetLocationZ(targetLoc), dt)
        call SetUnitX(cameraDummy, GetLocationX(targetLoc))
        call SetUnitY(cameraDummy, GetLocationY(targetLoc))
        // call PanCameraToTimed((minX + maxX) / 2, (minY + maxY) / 2, dt)
        call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, RMaxBJ(dx, dy), dt)
        // call SetCameraBounds(minX, minY, minX, maxY, maxX, maxY, maxX, minY)
        call RemoveLocation(targetLoc)
        set targetLoc = null
        set crook = null
    endfunction

    private function UpdatePlayerRespawnTimer takes integer playerId, real dt returns nothing
        set arrPlayerRespawnTime[playerId] = arrPlayerRespawnTime[playerId] - dt
        if arrPlayerRespawnTime[playerId] <= 0.0 then
            // Revive!!
            call ReviveHero(GetPlayerChar(playerId), GetUnitX(cameraDummy), GetUnitY(cameraDummy), true)
        endif
    endfunction

    // Updates crook move order is applicable
    public function Update takes real dt returns nothing
        local integer playerId = 0
        local unit crook
        local real x
        local real y
        local real dist
        if not isLibraryEnabled then
            return
        endif
        set debugTime = debugTime + dt
        set updateTick = updateTick + 1
        call UpdateMultiboardTitle()
        loop
            exitwhen playerId == PLAYER_COUNT
            if playerId == 0 and debugTime > 1.0 then
                // call BJDebugMsg("State: " + I2S(arrPlayerState[playerId]) + ", Angle: " + R2SW(arrPlayerAngle[playerId], 2, 2))
                // call BJDebugMsg("Camera: " + R2SW(GetUnitX(cameraDummy), 1, 1) + ", " + R2SW(GetUnitY(cameraDummy), 1, 1))
            endif
            if arrIsPlayerEnabled[playerId] then
                call UpdatePlayerMultiboard(playerId)
                set crook = GetPlayerChar(playerId)
                set x = GetUnitX(crook)
                set y = GetUnitY(crook)
                if arrIsPlayerMenuActive[playerId] then
                    call UpdatePlayerTextTagPos(playerId, crook)
                endif
                if IsPlayerCharDead(playerId) then
                    call UpdatePlayerRespawnTimer(playerId, dt)
                elseif not IsHoldingPosition(playerId) then
                    if arrPlayerState[playerId] == PLAYER_STATE_MOVING then
                        // Fix getting stuck near buildings and terrain
                        set dist = DistanceBetweenXY(arrPlayerLastX[playerId], arrPlayerLastY[playerId], x, y)
                        if dist > 1.0 or ModuloInteger(updateTick, 2) == 0 then
                            call IssueCrookPointOrder(playerId, "move", arrPlayerAngle[playerId])
                        endif
                    // elseif arrPlayerState[playerId] == PLAYER_STATE_IDLE then
                    //     call IssueImmediateOrder(GetPlayerChar(playerId), "holdposition")
                    endif
                endif
                set arrPlayerLastX[playerId] = x
                set arrPlayerLastY[playerId] = y
            endif
            set playerId = playerId + 1
        endloop
        call UpdateCameraPos(dt)
        if debugTime > 1.0 then
            set debugTime = debugTime - 1.0
        endif
        set crook = null
    endfunction

    private function UpdatePlayerDirection takes integer playerId returns nothing
        local real dirX = 0.0
        local real dirY = 0.0
        local integer offset = playerId * ACTION_COUNT
        local boolean isDirectionHeld
        local real angle
        if arrIsPlayerKeyPressed[offset + ACTION_ID_UP] and not arrIsPlayerKeyPressed[offset + ACTION_ID_DOWN] then
            set dirY = 1.0
        elseif arrIsPlayerKeyPressed[offset + ACTION_ID_DOWN] and not arrIsPlayerKeyPressed[offset + ACTION_ID_UP] then
            set dirY = -1.0
        endif
        if arrIsPlayerKeyPressed[offset + ACTION_ID_RIGHT] and not arrIsPlayerKeyPressed[offset + ACTION_ID_LEFT] then
            set dirX = 1.0
        elseif arrIsPlayerKeyPressed[offset + ACTION_ID_LEFT] and not arrIsPlayerKeyPressed[offset + ACTION_ID_RIGHT] then
            set dirX = -1.0
        endif
        set isDirectionHeld = dirX != 0.0 or dirY != 0.0
        // call BJDebugMsg("dirX: " + R2S(dirX) + ", dirY: " + R2S(dirY))
        if isDirectionHeld then
            set angle = Atan2(dirY, dirX)
            if IsHoldingPosition(playerId) then
                call SetUnitFacing(GetPlayerChar(playerId), angle * bj_RADTODEG)
            elseif not IsUnitCasting(GetPlayerChar(playerId)) and (not arrIsPlayerMoving[playerId] or angle != arrPlayerAngle[playerId] or arrPlayerState[playerId] == PLAYER_STATE_IDLE) then
                // If changed direction or was idle, update state and angle
                set arrPlayerState[playerId] = PLAYER_STATE_MOVING
            endif
            set arrPlayerAngle[playerId] = angle
        endif
        // TODO(FM): is all this correct?
        set arrIsPlayerMoving[playerId] = isDirectionHeld
        if not isDirectionHeld and arrPlayerState[playerId] != PLAYER_STATE_BUSY then
            set arrPlayerState[playerId] = PLAYER_STATE_IDLE
        endif
        // TODO(FM): hardcoded value indicating "no angle" - this doesn't work correctly...
        // set arrPlayerAngle[playerId] = 999.0
    endfunction

    private function GetNearestAttackable_function takes nothing returns boolean
        local unit f = GetFilterUnit()
        return BlzIsUnitSelectable(f) and not BlzIsUnitInvulnerable(f) and (IsUnitEnemy(f, Player(GetNearestFunc_playerId)) or IsPlayerInForce(GetOwningPlayer(f), NON_ENEMY_ATTACKABLE_FORCE))
    endfunction

    private function GetNearestInteractable_function takes nothing returns boolean
        local unit f = GetFilterUnit()
        return not IsUnitInGroup(f, udg_Interact_Group) and BlzIsUnitSelectable(f) and f != GetPlayerChar(GetNearestFunc_playerId) and GetUnitTypeId(f) != 'H00D' and GetUnitTypeId(f) != 'H002'
    endfunction

    private function GetNearestFunc takes integer playerId, real range, boolexpr cond returns unit
        local unit crook = GetPlayerChar(playerId)
        local real x = GetUnitX(crook)
        local real y = GetUnitY(crook)
        set crook = null
        set GetNearestFunc_playerId = playerId
        call GroupEnumUnitsInRange(GetNearestFunc_group, x, y, range, cond)
        return GroupGetNearestXY(GetNearestFunc_group, x, y)
    endfunction

    private function ProcessInteractOrder_actionFunc takes nothing returns nothing
        local item enumItem = GetEnumItem()
        local real crookX = GetUnitX(ProcessInteractOrder_actionFuncCrook)
        local real crookY = GetUnitY(ProcessInteractOrder_actionFuncCrook)
        local real dist = DistanceBetweenXY(crookX, crookY, GetItemX(enumItem), GetItemY(enumItem))
        if GetItemLifeBJ(enumItem) >= 0.405 and IsItemVisible(enumItem) and dist < NEAREST_TARGET_RANGE and dist < ProcessInteractOrder_actionFuncDist then
            set ProcessInteractOrder_actionFuncDist = dist
            set ProcessInteractOrder_actionFuncItem = enumItem
        endif
        set enumItem = null
    endfunction

    private function ProcessInteractOrder takes integer playerId returns nothing
        local unit crook = GetPlayerChar(playerId)
        local unit targetUnit = GetNearestFunc(playerId, NEAREST_TARGET_RANGE, GetNearestInteractable_condition)
        local real minDist = 999999.0
        if targetUnit != null then
            set minDist = DistanceBetweenUnits(crook, targetUnit)
        endif
        // Search for items
        set ProcessInteractOrder_actionFuncCrook = crook
        set ProcessInteractOrder_actionFuncDist = 999999.0
        set ProcessInteractOrder_actionFuncItem = null
        call EnumItemsInRect(bj_mapInitialPlayableArea, null, function ProcessInteractOrder_actionFunc)
        if ProcessInteractOrder_actionFuncItem != null and ProcessInteractOrder_actionFuncDist < minDist then
            call IssueCrookTargetOrder(playerId, "smart", ProcessInteractOrder_actionFuncItem)
        elseif targetUnit != null then
            call IssueCrookTargetOrder(playerId, "innerfire", targetUnit)
        endif
        set targetUnit = null
        set crook = null
    endfunction

    private function GetMaxMenuIdx takes integer playerId returns integer
        local integer menuId = arrPlayerMenuId[playerId]
        local unit target = arrPlayerMenuTarget[playerId]
        if menuId == MENU_ID_ATTR then
            return ATTR_MENU_OPTION_COUNT
        elseif menuId == MENU_ID_INTERACT then
            return ShopGetItemCount(target)
        else
            return UnitInventorySize(target)
        endif
    endfunction

    private function SetPlayerMenuOptionIdx takes integer playerId, integer newIdx returns nothing
        local integer maxIdx = GetMaxMenuIdx(playerId)
        if newIdx < 0 then 
            set newIdx = IMaxBJ(newIdx + maxIdx, 0)
        elseif newIdx >= maxIdx then
            set newIdx = IMinBJ(newIdx - maxIdx, maxIdx - 1)
        endif
        set arrPlayerMenuOptionIdx[playerId] = newIdx
    endfunction

    private function ConvertMenuIdToUnit takes integer playerId, integer menuId returns unit
        // TODO(FM): return armor dummy (taking clothes on/off)
        if menuId == MENU_ID_CROOK then
            return GetPlayerChar(playerId)
        elseif menuId == MENU_ID_CHEST then
            return udg_Chest[playerId + 1]
        elseif menuId == MENU_ID_INTERACT then
            // TODO(FM): set to stand if interactTarget == null
            return arrPlayerMenuInteractedTarget[playerId]
        endif
        return null
    endfunction

    private function SetPlayerMenuTarget takes integer playerId, integer menuId returns nothing
        // TODO(FM): Clamp(0, idx, ...)
        set menuId = IMinBJ(IMaxBJ(0, menuId), MENU_COUNT - 1)
        set arrPlayerMenuId[playerId] = menuId
        set arrPlayerMenuTarget[playerId] = ConvertMenuIdToUnit(playerId, menuId)
        set arrPlayerMenuInfoText[playerId] = "."
        call SetPlayerMenuOptionIdx(playerId, 0)
    endfunction

    private function TogglePlayerMenu takes integer playerId, integer menuId returns nothing
        local boolean state = true
        if menuId < 0 then
            set state = false
        endif
        set arrIsPlayerMenuActive[playerId] = state
        if state then
            set arrPlayerMenuTextTag[playerId] = CreateTextTag()
            set arrPlayerMenuId[playerId] = menuId
            call SetPlayerMenuTarget(playerId, menuId)
            call UpdatePlayerTextTagPos(playerId, arrPlayerMenuTarget[playerId])
            call UpdatePlayerMenuText(playerId)
        else
            set arrPlayerMenuInteractedTarget[playerId] = null
            call DestroyTextTag(arrPlayerMenuTextTag[playerId])
        endif
        // Doesn't work properly (shows up under UI when hidden)
        // call SetTextTagVisibility(arrPlayerMenuTextTag[playerId], state)
    endfunction

    // TODO(FM): What even to do here?
    public function OnPlayerInteract takes integer playerId, unit target returns nothing
        if not isLibraryEnabled then
            return
        endif
        if ShopGetItemCount(target) > 0 then
            set arrPlayerMenuInteractedTarget[playerId] = target
            call TogglePlayerMenu(playerId, MENU_ID_INTERACT)
        endif
    endfunction
    
    private function IsActionDirection takes integer actionId returns boolean
        return actionId >= ACTION_ID_UP and actionId <= ACTION_ID_LEFT 
    endfunction

    private function GetPlayerHoveredItem takes integer playerId returns item
        return UnitItemInSlot(arrPlayerMenuTarget[playerId], arrPlayerMenuOptionIdx[playerId])
    endfunction

    private function PlayerPutSelectedItem takes integer playerId returns nothing
        local item selectedItem = arrPlayerSelectedInvItem[playerId]
        local unit source = arrPlayerSelectedInvItemOwner[playerId]
        local unit target = arrPlayerMenuTarget[playerId]
        local integer slot = arrPlayerMenuOptionIdx[playerId]
        if source == target then
            call UnitDropItemSlot(source, selectedItem, slot)
        else
            call UnitDropItemTarget(source, selectedItem, target)
        endif
    endfunction

        private function PlayClickSoundOnUnit takes unit u returns nothing
        call UnitMakeSound(u, "Sound\\Interface\\MouseClick1.flac")
    endfunction

    private function PlayerRandomTp takes integer playerId returns nothing
        local real TP_OFFSET = 96.0
        local integer array targetIds
        local integer targetCount = 0
        local integer i = 0
        local integer randomIdx = GetRandomInt(0, PLAYER_COUNT - 2)
        local integer targetId
        local unit crook = GetPlayerChar(playerId)
        local unit targetCrook
        local real offsetAngle
        // List all target player IDs
        loop
            exitwhen i == PLAYER_COUNT
            if i != playerId then
                set targetIds[targetCount] = i
                set targetCount = targetCount + 1
            endif 
            set i = i + 1
        endloop
        // Select target
        set targetId = targetIds[randomIdx]
        set targetCrook = GetPlayerChar(targetId)
        set offsetAngle = GetUnitFacing(targetCrook) * bj_DEGTORAD + bj_PI
        // Stand & TP
        if RectContainsUnit(GetPlayableMapRect(), targetCrook) then
            call IssueImmediateOrder(crook, "holdposition")
            call SetUnitX(crook, GetUnitX(targetCrook) + TP_OFFSET * Cos(offsetAngle))
            call SetUnitY(crook, GetUnitY(targetCrook) + TP_OFFSET * Sin(offsetAngle))
            call SetUnitFacingToFaceUnitTimed(crook, targetCrook, 0.0)
            call UnitMakeSound(crook, "war3mapImported\\teleportsBehindYou1.mp3")
        endif
        set targetCrook = null
        set crook = null
    endfunction

    private function PlayerDropCoin takes integer playerId returns nothing
        local real DROP_OFFSET = 32.0
        local player p = Player(playerId)
        local unit crook = GetPlayerChar(playerId)
        local integer gold = GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD)
        local real randomAngle = GetRandomReal(0.0, 2.0 * bj_PI)
        local real x = GetUnitX(crook) + DROP_OFFSET * Cos(randomAngle)
        local real y = GetUnitY(crook) + DROP_OFFSET * Sin(randomAngle)
        local item coin
        if gold > 0 then
            call SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, gold - 1)
            set coin = CreateItem('I002', x, y)
            call Loot_ArcItem(coin)
        else
            set arrPlayerMenuInfoText[playerId] = "|cFFFF0000Jestem bez grosza...|r"
        endif
        set p = null
    endfunction

    private function GetQuestString takes nothing returns string
        local integer questLevel = LoadInteger(Task_hash, GetHandleId(Task_lastTask), StringHash("level"))
        local string lvlStr
        // Reveal quest if not revealed
        // TODO(FM): this is garbage!
        if not IsQuestDiscovered(Task_lastTask) then
            call CrookInteractTaskGiver(GetPlayerChar(0), udg_Biolog)
        endif
        // Get string
        if questLevel > 0 and not IsQuestCompleted(Task_lastTask) and not IsQuestFailed(Task_lastTask) then
            set lvlStr = I2S(questLevel - 1) + " - " + I2S(questLevel + 1)
            return "|cFFFFCC00Quest:|r Worm |cFF8800FF(lvl. " + lvlStr + ")|r"
        else
            return "|cFFFF0000Brak questa!|r"
        endif
    endfunction

    private function ProcessPlayerMenuAttributeAction takes integer playerId, integer actionId, integer slot returns nothing
        local unit crook = GetPlayerChar(playerId)
        if slot >= ATTR_MENU_OPTION_COUNT then
            return
        endif
        if slot < HERO_ATTR_COUNT then
            if actionId == ACTION_ID_PRIMARY then
                call PlayClickSoundOnUnit(crook)
                call SelectHeroSkill(crook, HERO_ATTR_OFFSET + slot)
            elseif actionId == ACTION_ID_HOLD then
                call PlayClickSoundOnUnit(crook)
                call UnitSpeak(crook, "war3mapImported\\emoteLaugh" + I2S(slot + 1) + ".mp3", 1)
            endif
        elseif slot == ATTR_MENU_OPTION_BEWORM then
            call PlayClickSoundOnUnit(crook)
            if actionId == ACTION_ID_PRIMARY then
                set arrPlayerMenuInfoText[playerId] = GetQuestString()
            elseif actionId == ACTION_ID_SECONDARY then
                call IssueImmediateOrder(udg_Chest[playerId + 1], "cannibalize")
                set arrPlayerMenuInfoText[playerId] = "|cFF8800FFTrying to craft beworm...|r"
            elseif actionId == ACTION_ID_HOLD then
                call PlayerDropCoin(playerId)
            endif
        elseif slot == ATTR_MENU_OPTION_UTIL then
            call PlayClickSoundOnUnit(crook)
            if actionId == ACTION_ID_PRIMARY then
                call Announcer_SetPlayerAnnouncer(GetOwningPlayer(crook), Announcer_GACHI)
                set arrPlayerMenuInfoText[playerId] = "|cFF00FF00Potężne teksty włączone!|r"
            elseif actionId == ACTION_ID_SECONDARY then
                set udg_Player_Metin[playerId + 1] = not udg_Player_Metin[playerId + 1]
                if udg_Player_Metin[playerId + 1] then
                    set arrPlayerMenuInfoText[playerId] = "|cFF00FF00Dźwięki z Metina włączone!|r"
                    call UnitSpeak(crook, "war3mapImported\\metin_select.mp3", 1)
                    call SetUnitAnimation(crook, "spell chain")
                else
                    set arrPlayerMenuInfoText[playerId] = "|cFFFF0000Dźwięki z Metina wyłączone!|r"
                endif
            elseif actionId == ACTION_ID_HOLD then
                call PlayerRandomTp(playerId)
            endif
        endif
        set crook = null
    endfunction

    private function ShopSellItemToUnit takes unit shop, integer slot, unit buyer returns nothing
        local integer itemTypeId = ShopGetItemInSlot(shop, slot)
        local integer itemCost = ShopGetItemCost(shop, itemTypeId)
        local player buyingPlayer = GetOwningPlayer(buyer)
        local integer playerId = GetPlayerId(buyingPlayer)
        local integer playerGold = GetPlayerState(buyingPlayer, PLAYER_STATE_RESOURCE_GOLD)
        // call BJDebugMsg("itemTypeId: " + I2S(itemTypeId))
        if itemTypeId == 0 then
            return
        endif
        if playerGold < itemCost then
            // TODO(FM): floatingtext?
            set arrPlayerMenuInfoText[playerId] = "|cFFFF0000Za mało złota (" + I2S(playerGold) + "zł/" + I2S(itemCost) + "zł)|r"
            call UnitMakeSound(buyer, "Sound\\Interface\\Error.flac")
            return
        endif
        call UnitAddItemById(buyer, itemTypeId)
        call SetPlayerState(buyingPlayer, PLAYER_STATE_RESOURCE_GOLD, playerGold - itemCost)
        call FlashEffectTarget("UI\\Feedback\\GoldCredit\\GoldCredit.mdl", shop, "origin")
        call UnitMakeSound(shop, "Abilities\\Spells\\Items\\ResourceItems\\ReceiveGold.flac")
        // TODO(FM): hardcoded kowal, fire sell event instead?
        if shop == udg_Kowal then
            set udg_Kowadlo_EventSell = 1.0
            set udg_Kowadlo_EventSell = 0.0
        endif
    endfunction

    private function ProcessPlayerMenuShopAction takes integer playerId, integer actionId, integer slot returns nothing
        local unit shop = arrPlayerMenuTarget[playerId]
        local unit crook = GetPlayerChar(playerId)
        if slot >= ShopGetItemCount(shop) then
            return
        endif
        if actionId == ACTION_ID_PRIMARY then
            call PlayClickSoundOnUnit(crook)
            call ShopSellItemToUnit(shop, slot, crook)
        endif
        // TODO(FM): sell selected item?
        set crook = null
        set shop = null
    endfunction

    private function ProcessPlayerMenuInventoryAction takes integer playerId, integer actionId, integer slot returns nothing
        local item hoveredItem = GetPlayerHoveredItem(playerId)
        local item selectedItem = arrPlayerSelectedInvItem[playerId]
        local unit target = arrPlayerMenuTarget[playerId]
        local boolean doPlayClickSound = true
        if actionId == ACTION_ID_PRIMARY then
            if selectedItem != null and IsItemPawnable(selectedItem) then
                call PlayerPutSelectedItem(playerId)
                set arrPlayerSelectedInvItem[playerId] = null
            else
                // TODO(FM): beworm exception!
                if GetItemTypeId(hoveredItem) == ITEM_BEWORM then
                    call UnitUseItemTarget(target, hoveredItem, GetNearestFunc(playerId, NEAREST_TARGET_RANGE, GetNearestAttackable_condition))
                else
                    call UnitUseItem(target, hoveredItem)
                endif
            endif
        elseif actionId == ACTION_ID_SECONDARY then
            if selectedItem != null then
                if UnitItemInSlot(target, slot) == selectedItem then
                    // TODO(FM): make it map-agnostic
                    // call BJDebugMsg("Double right click check!")
                    set udg_DoubleRMB_Item = selectedItem
                    set udg_DoubleRMB_Unit = target
                    set udg_DoubleRMB_Event = 1.0
                    set udg_DoubleRMB_Event = 0.0
                else
                    call PlayerPutSelectedItem(playerId)
                endif
                set arrPlayerSelectedInvItem[playerId] = null
            elseif IsItemPawnable(hoveredItem) then
                set arrPlayerSelectedInvItem[playerId] = hoveredItem
                set arrPlayerSelectedInvItemOwner[playerId] = arrPlayerMenuTarget[playerId]
            endif
        elseif actionId == ACTION_ID_HOLD and hoveredItem != null and selectedItem != hoveredItem then
            call UnitDropItemPoint(target, hoveredItem, GetUnitX(target), GetUnitY(target))
            call UnitMakeSound(target, "Sound\\Interface\\HeroDropItem1.flac")
            set doPlayClickSound = false
        else
            set doPlayClickSound = false
        endif
        if doPlayClickSound then
            call PlayClickSoundOnUnit(target)
        endif
        set target = null
        set selectedItem = null
        set hoveredItem = null
    endfunction

    private function ProcessPlayerMenuAction takes integer playerId, integer actionId returns nothing
        local integer slot = arrPlayerMenuOptionIdx[playerId]
        local integer menuId = arrPlayerMenuId[playerId]
        if actionId == ACTION_ID_MENU then
            call TogglePlayerMenu(playerId, -1)
            set arrPlayerSkipMenuAction[playerId] = true
        elseif IsActionDirection(actionId) then
            if actionId == ACTION_ID_UP then
                call SetPlayerMenuOptionIdx(playerId, slot - 1)
            elseif actionId == ACTION_ID_DOWN then
                call SetPlayerMenuOptionIdx(playerId, slot + 1)
            elseif actionId == ACTION_ID_LEFT then
                call SetPlayerMenuTarget(playerId, arrPlayerMenuId[playerId] - 1)
            elseif actionId == ACTION_ID_RIGHT then
                call SetPlayerMenuTarget(playerId, arrPlayerMenuId[playerId] + 1)
            endif
        elseif menuId == MENU_ID_ATTR then
            call ProcessPlayerMenuAttributeAction(playerId, actionId, slot)
        elseif menuId == MENU_ID_INTERACT then
            call ProcessPlayerMenuShopAction(playerId, actionId, slot)
        else
            call ProcessPlayerMenuInventoryAction(playerId, actionId, slot)
        endif
        call UpdatePlayerMenuText(playerId)
    endfunction

    private function GetUnitFirstFreeWeapon takes unit u returns item
        local integer itemIdx = 0
        local integer invCount = UnitInventorySize(u)
        local item invItem
        loop
            exitwhen itemIdx == invCount
            set invItem = UnitItemInSlot(u, itemIdx)
            if invItem != null and GetItemType(invItem) == ITEM_TYPE_PERMANENT and invItem != GetUnitWeapon(u, 1) and invItem != GetUnitWeapon(u, 2) then
                return invItem
            endif
            set itemIdx = itemIdx + 1  
        endloop
        return null
    endfunction

    private function PlayerSmartEquip takes integer playerId, integer handIndex returns nothing
        local unit crook = GetPlayerChar(playerId)
        local item weapon = GetUnitWeapon(crook, handIndex)
        if weapon == null then
            set weapon = GetUnitFirstFreeWeapon(crook)
        endif
        if weapon != null then
            call UnitEquipWeaponIndex(crook, weapon, handIndex)
        endif
        set weapon = null
        set crook = null
    endfunction

    private function ProcessPlayerNonMenuAction takes integer playerId, integer actionId, boolean isDown returns nothing
        local boolean isHolding = IsHoldingPosition(playerId)
        local unit crook = GetPlayerChar(playerId)
        if not isDown then
            if actionId == ACTION_ID_MENU then
                if arrPlayerSkipMenuAction[playerId] then
                    set arrPlayerSkipMenuAction[playerId] = false
                else
                    call TogglePlayerMenu(playerId, MENU_ID_CROOK)
                    call IssueImmediateOrder(GetPlayerChar(playerId), "holdposition")
                endif
            endif
            return
        endif
        if actionId == ACTION_ID_PRIMARY then
            if IsPlayerActionHeld(playerId, ACTION_ID_MENU) then
                call PlayerSmartEquip(playerId, 1)
                set arrPlayerSkipMenuAction[playerId] = true
            else
                set arrPlayerState[playerId] = PLAYER_STATE_BUSY
                if isHolding then
                    call IssueCrookSpellCast(playerId, 1)
                else
                    // TODO(FM): processAttackOrder?
                    call IssueCrookTargetOrder(playerId, "attack", GetNearestFunc(playerId, NEAREST_TARGET_RANGE, GetNearestAttackable_condition))
                endif
            endif
        elseif actionId == ACTION_ID_SECONDARY then
            if IsPlayerActionHeld(playerId, ACTION_ID_MENU) then
                call PlayerSmartEquip(playerId, 2)
                set arrPlayerSkipMenuAction[playerId] = true
            else
                set arrPlayerState[playerId] = PLAYER_STATE_BUSY
                if isHolding then
                    call IssueCrookSpellCast(playerId, 2)
                else
                    call ProcessInteractOrder(playerId)
                endif
            endif
        elseif actionId == ACTION_ID_HOLD then
            if IsPlayerActionHeld(playerId, ACTION_ID_MENU) then
                call UnitSpeak(crook, "war3mapImported\\emoteLaugh" + I2S(GetRandomInt(1, 4)) + ".mp3", 1)
                set arrPlayerSkipMenuAction[playerId] = true
            elseif not IsUnitCasting(crook) then
             call IssueImmediateOrder(crook, "holdposition")
            endif
        endif
        set crook = null
    endfunction

    private function DispatchPlayerAction takes integer playerId, integer actionId, boolean isDown returns nothing
        // call BJDebugMsg("DispatchPlayerAction: " + I2S(playerId) + ", " + I2S(actionId) + ", " + B2S(isDown))
        if arrIsPlayerMenuActive[playerId] then
            if isDown then
                call ProcessPlayerMenuAction(playerId, actionId)
            endif
        elseif IsActionDirection(actionId) or (not isDown and actionId == ACTION_ID_HOLD) then
            call UpdatePlayerDirection(playerId)
        // elseif isDown then
        else
            call ProcessPlayerNonMenuAction(playerId, actionId, isDown)          
        endif
    endfunction

    private function OnKeyEventFindTriggeringPlayerId takes trigger t returns integer
        local integer i = 0
        loop
            exitwhen i == PLAYER_COUNT
            if t == arrPlayerKeyTrigger[i] then
                return i
            endif
            set i = i + 1
        endloop
        // call BJDebugMsg("[WARN] OnKeyEventFindTriggeringPlayerId: returning -1")
        return -1
    endfunction

    private function OnKeyEventActions takes nothing returns nothing
        local integer playerId = OnKeyEventFindTriggeringPlayerId(GetTriggeringTrigger())
		local oskeytype playerKey = BlzGetTriggerPlayerKey()
        local boolean isDown = BlzGetTriggerPlayerIsKeyDown()
        local integer offset = ACTION_COUNT * playerId
        local integer actionIdx = 0
        if not isLibraryEnabled then
            return
        endif
        // call BJDebugMsg("OnKeyEventActions: " + I2S(playerId))
        loop
            exitwhen actionIdx == ACTION_COUNT
            if playerKey == arrPlayerActionKey[offset + actionIdx] then
                set arrIsPlayerKeyPressed[offset + actionIdx] = isDown
                call DispatchPlayerAction(playerId, actionIdx, isDown)
                return
            endif
            set actionIdx = actionIdx + 1
        endloop
        // call BJDebugMsg("[WARN] OnKeyEventActions: what the hell, no such key found?!")
    endfunction

    private function CameraTriggerActions takes nothing returns nothing
        // local integer playerId = GetConvertedPlayerId(GetTriggerPlayer())
        set isLibraryEnabled = not isLibraryEnabled
        if isLibraryEnabled then
            call SetCameraTargetControllerNoZForPlayer(GetTriggerPlayer(), cameraDummy, 0, 0, false)
        else
            call ResetToGameCamera(1.0)
        endif
        // call BlzSetCameraAllowsHotkeyTargetLock(isLibraryEnabled)
        call BlzHideOriginFrames(isLibraryEnabled)
        call BlzFrameSetVisible(BlzGetFrameByName("ConsoleUIBackdrop", 0), not isLibraryEnabled)
    endfunction

    public function InitPlayer takes string playerName, oskeytype keyUp, oskeytype keyRight, oskeytype keyDown, oskeytype keyLeft, oskeytype keyPrimary, oskeytype keySecondary, oskeytype keyHold, oskeytype keyMenu returns nothing
        local integer offset = PLAYER_COUNT * ACTION_COUNT
        set arrPlayerName[PLAYER_COUNT] = playerName
        set arrPlayerActionKey[offset + ACTION_ID_UP]        = keyUp
        set arrPlayerActionKey[offset + ACTION_ID_RIGHT]     = keyRight
        set arrPlayerActionKey[offset + ACTION_ID_DOWN]      = keyDown
        set arrPlayerActionKey[offset + ACTION_ID_LEFT]      = keyLeft
        set arrPlayerActionKey[offset + ACTION_ID_PRIMARY]   = keyPrimary
        set arrPlayerActionKey[offset + ACTION_ID_SECONDARY] = keySecondary
        set arrPlayerActionKey[offset + ACTION_ID_HOLD]      = keyHold
        set arrPlayerActionKey[offset + ACTION_ID_MENU]      = keyMenu
        set PLAYER_COUNT = PLAYER_COUNT + 1
        // call BJDebugMsg("InitPlayer: " + I2S(offset) + ", " + I2S(PLAYER_COUNT))
    endfunction

    private function InitPlayerKeys takes nothing returns nothing
        // TODO(FM): should be initialized in HotS.j?
        // Init keys for every player
        call InitPlayer("Czerwony", OSKEY_UP, OSKEY_RIGHT, OSKEY_DOWN, OSKEY_LEFT, OSKEY_Z, OSKEY_X, OSKEY_C, OSKEY_V)
        call InitPlayer("Niebieski", OSKEY_W, OSKEY_D, OSKEY_S, OSKEY_A, OSKEY_H, OSKEY_J, OSKEY_K, OSKEY_L)
        call InitPlayer("Turkusowy", OSKEY_E, OSKEY_R, OSKEY_T, OSKEY_Y, OSKEY_U, OSKEY_I, OSKEY_O, OSKEY_P)
        call InitPlayer("Fioletowy", OSKEY_1, OSKEY_2, OSKEY_3, OSKEY_4, OSKEY_5, OSKEY_6, OSKEY_7, OSKEY_8)
        call InitPlayer("Żółty", OSKEY_NUMPAD8, OSKEY_NUMPAD6, OSKEY_NUMPAD5, OSKEY_NUMPAD4, OSKEY_NUMPAD1, OSKEY_NUMPAD2, OSKEY_NUMPAD3, OSKEY_NUMPAD0)
        call InitPlayer("Pomarańcz.", OSKEY_Q, OSKEY_F, OSKEY_G, OSKEY_B, OSKEY_N, OSKEY_M, OSKEY_9, OSKEY_0)
    endfunction

    private function InitMultiboard takes nothing returns nothing
        local integer row = 0
        local integer col = 0
        local multiboarditem mbItem
        local player p
        local string iconStr = ""
        local real itemWidth
        set board = CreateMultiboard()
        call MultiboardSetTitleText(board, "Crook")
        call MultiboardSetRowCount(board, PLAYER_COUNT)
        call MultiboardSetColumnCount(board, MULTIBOARD_COL_COUNT)
        loop
            exitwhen row == PLAYER_COUNT
            set p = Player(row)
            set col = 0
            loop
                exitwhen col == MULTIBOARD_COL_COUNT
                set mbItem = MultiboardGetItem(board, row, col)
                if col == MULTIBOARD_COL_ID_NAME then
                    call MultiboardSetItemValue(mbItem, arrPlayerName[row])
                    call MultiboardSetItemValueColor(mbItem, PLAYER_RED[row], PLAYER_GREEN[row], PLAYER_BLUE[row], 255)
                    call MultiboardSetItemStyle(mbItem, true, false)
                    set iconStr = ""
                    set itemWidth = 0.067
                elseif col == MULTIBOARD_COL_ID_HUNGER then
                //     set iconStr = "ReplaceableTextures\\CommandButtons\\BTNMonsterLure.blp"
                //     set itemWidth = 0.04
                    set itemWidth = 0.035
                elseif col == MULTIBOARD_COL_ID_THIRST then
                //     set iconStr = "ReplaceableTextures\\CommandButtons\\BTNVialFull.blp"
                //     set itemWidth = 0.04
                    set itemWidth = 0.035
                elseif col == MULTIBOARD_COL_ID_ENERGY then
                //     set iconStr = "ReplaceableTextures\\CommandButtons\\BTNHeal.blp"
                //     set itemWidth = 0.04
                    set itemWidth = 0.035
                elseif col == MULTIBOARD_COL_ID_XP then
                //     set iconStr = "ReplaceableTextures\\CommandButtons\\BTNTomeBrown.blp"
                //     set itemWidth = 0.05
                    set itemWidth = 0.055
                elseif col == MULTIBOARD_COL_ID_GOLD then
                //     set iconStr = "ReplaceableTextures\\CommandButtons\\BTNChestOfGold.blp"
                //     set itemWidth = 0.04
                    set itemWidth = 0.05
                elseif col == MULTIBOARD_COL_ID_FAITH then
                //     set iconStr = "ReplaceableTextures\\PassiveButtons\\PASBTNVorpalBlades.blp"
                //     set itemWidth = 0.05
                    set itemWidth = 0.05
                endif
                call MultiboardSetItemStyle(mbItem, true, false)
                call MultiboardSetItemWidth(mbItem, itemWidth)
                // call MultiboardSetItemIcon(mbItem, iconStr)
                call MultiboardReleaseItem(mbItem)
                set col = col + 1 
            endloop
            set row = row + 1
        endloop
        call MultiboardDisplay(board, true)
        call MultiboardMinimize(board, true)
        call MultiboardMinimize(board, false)
    endfunction

    private function InitShops takes nothing returns nothing
        // TODO(FM): define entities like ENTITY_SHOPKEEPER, ENTITY_BLACKSMITH
        // TODO(FM): also define those item ids... (_Constants.j?)
        call ShopAddItem(udg_Handlarka, ITEM_BEPOWER, 5)
        call ShopAddItem(udg_Handlarka, ITEM_SONIK, 7)
        call ShopAddItem(udg_Kowal, ITEM_WOODEN_DAGGER, 15)
        call ShopAddItem(udg_Kowal, ITEM_WOODEN_AXE, 20)
        call ShopAddItem(udg_Kowal, ITEM_WOODEN_KATANA, 25)
        // call BJDebugMsg("Shops initialized!")
    endfunction

    private function InitDelayed takes nothing returns nothing
        local integer playerId = 0
        loop
            set playerId = playerId + 1
            call SetPlayerMenuTarget(playerId, MENU_ID_CROOK)
            exitwhen playerId == PLAYER_COUNT
        endloop
    endfunction

    private function ItemManipTriggerActionsTimer takes nothing returns nothing
        call UpdatePlayerMenuText(ItemManipTriggerActions_playerId)
    endfunction

    private function ItemManipTriggerActions takes nothing returns nothing
        set ItemManipTriggerActions_playerId = GetPlayerId(GetTriggerPlayer())
        // Fix not being able to pick up multiple items one by one
        if arrPlayerState[ItemManipTriggerActions_playerId] == PLAYER_STATE_BUSY then
            if arrIsPlayerMoving[ItemManipTriggerActions_playerId] then
                set arrPlayerState[ItemManipTriggerActions_playerId] = PLAYER_STATE_MOVING
            else
                set arrPlayerState[ItemManipTriggerActions_playerId] = PLAYER_STATE_IDLE
            endif
        endif
        call TimerStart(ItemManipTriggerActions_timer, 0.00, false, function ItemManipTriggerActionsTimer)
    endfunction

    private function CrookDeathTriggerActions takes nothing returns nothing
        local integer playerId = GetPlayerId(GetTriggerPlayer())
        if GetTriggerUnit() == GetPlayerChar(playerId) then
            // TODO(FM): lol, to wszystko?
            set arrPlayerRespawnTime[playerId] = 20.0
        endif
    endfunction

    private function EnablePlayerTriggerActions takes nothing returns nothing
        local string chatStr = GetEventPlayerChatString()
        local integer len = StringLength(chatStr)
        // "/pad <char5>"
        local string argStr = SubString(chatStr, 5, len)
        local integer playerId = S2I(argStr) - 1
        if playerId >= 0 and playerId < PLAYER_COUNT then
            call SetPlayerEnabled(playerId, not arrIsPlayerEnabled[playerId])
        endif
    endfunction

    private function Init takes nothing returns nothing
        local trigger cameraTrigger = CreateTrigger()
        local trigger delayedTrigger = CreateTrigger()
        local trigger abilityStartTrigger = CreateTrigger()
        local trigger abilityCastTrigger = CreateTrigger()
        local trigger abilityEndTrigger = CreateTrigger()
        local trigger itemManipTrigger = CreateTrigger()
        local trigger crookDeathTrigger = CreateTrigger()
        local trigger enablePlayerTrigger = CreateTrigger()
        local trigger t
        local player p = Player(0)
        local integer playerId = 0
        local integer actionIdx = 0
        local integer keyIdx

        // Crook death trigger
        call TriggerRegisterAnyUnitEventBJ(crookDeathTrigger, EVENT_PLAYER_UNIT_DEATH)
        call TriggerAddAction(crookDeathTrigger, function CrookDeathTriggerActions)

        // Camera dummy init
        set cameraDummy = CreateUnit(Player(10), CAMERA_DUMMY_ID, 0.0, 0.0, 0.0)
        call PauseUnit(cameraDummy, true)
        call ShowUnit(cameraDummy, false)

        // TODO(FM): should be defined in MapConstants.j
        set ARR_HERO_ATTR_COLOR_STRING[0] = "|cFFFF0000"
        set ARR_HERO_ATTR_COLOR_STRING[1] = "|cFFFFCC00"
        set ARR_HERO_ATTR_COLOR_STRING[2] = "|cFF20C000"
        set ARR_HERO_ATTR_COLOR_STRING[3] = "|cFF7EBFF1"

        // Update menu when gains / loses item
        call TriggerRegisterAnyUnitEventBJ(itemManipTrigger, EVENT_PLAYER_UNIT_PICKUP_ITEM)
        call TriggerRegisterAnyUnitEventBJ(itemManipTrigger, EVENT_PLAYER_UNIT_DROP_ITEM)
        call TriggerAddAction(itemManipTrigger, function ItemManipTriggerActions)

        // Ability canceling fix
        call TriggerRegisterAnyUnitEventBJ(abilityStartTrigger, EVENT_PLAYER_UNIT_SPELL_CAST)
        call TriggerAddAction(abilityStartTrigger, function AbilityStartTriggerActions)
        call TriggerRegisterAnyUnitEventBJ(abilityCastTrigger, EVENT_PLAYER_UNIT_SPELL_EFFECT)
        call TriggerAddAction(abilityCastTrigger, function AbilityCastTriggerActions)
        call TriggerRegisterAnyUnitEventBJ(abilityEndTrigger, EVENT_PLAYER_UNIT_SPELL_ENDCAST)
        call TriggerAddAction(abilityEndTrigger, function AbilityEndTriggerActions)

        // Delay initialization
        call TriggerRegisterTimerEventSingle(delayedTrigger, 0.00)
        call TriggerAddAction(delayedTrigger, function InitMultiboard)
        call TriggerAddAction(delayedTrigger, function InitShops)
        call TriggerAddAction(delayedTrigger, function InitDelayed)

        // TODO(FM): this is temporary UI hiding test
        // call BlzHideOriginFrames(true)
        // call BlzFrameSetAllPoints(BlzGetOriginFrame(ORIGIN_FRAME_WORLD_FRAME, 0), BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0))

        set GetNearestInteractable_condition = Condition(function GetNearestInteractable_function)
        set GetNearestAttackable_condition = Condition(function GetNearestAttackable_function)

        call ForceAddPlayer(NON_ENEMY_ATTACKABLE_FORCE, Player(PLAYER_NEUTRAL_PASSIVE))
        call ForceAddPlayer(NON_ENEMY_ATTACKABLE_FORCE, PLAYER_FLORA)

        // Camera trigger
        call TriggerRegisterPlayerChatEvent(cameraTrigger, p, "/camera", true)
        call TriggerAddAction(cameraTrigger, function CameraTriggerActions)

        // Enable / disable player trigger
        call TriggerRegisterPlayerChatEvent(enablePlayerTrigger, p, "/pad ", false)
        call TriggerAddAction(enablePlayerTrigger, function EnablePlayerTriggerActions)

        call InitPlayerKeys()

        // call BJDebugMsg("KeyCount: " + I2S(PLAYER_COUNT * ACTION_COUNT))

        loop
            exitwhen playerId == PLAYER_COUNT
            call SetPlayerName(Player(playerId), arrPlayerName[playerId])
            set actionIdx = 0
            set t = CreateTrigger()
            set arrPlayerKeyTrigger[playerId] = t
            call TriggerAddAction(t, function OnKeyEventActions)
            // set colorId = udg_Player_ColorId[playerId]
            set arrPlayerMenuTextTag[playerId] = CreateTextTag()
            set arrIsPlayerEnabled[playerId] = true
            // call SetUnitAcquireRange(GetPlayerChar(playerId), 192.0)
            loop
                exitwhen actionIdx == ACTION_COUNT
                set keyIdx = playerId * ACTION_COUNT + actionIdx
                call BlzTriggerRegisterPlayerKeyEvent(t, p, arrPlayerActionKey[keyIdx], 0, false)
                call BlzTriggerRegisterPlayerKeyEvent(t, p, arrPlayerActionKey[keyIdx], 0, true)
                // call BJDebugMsg("BlzTriggerRegisterPlayerKeyEvent: " + I2S(playerId) + " -> " + I2S(keyIdx))
                set actionIdx = actionIdx + 1
            endloop
            set playerId = playerId + 1
        endloop
    endfunction
endlibrary
