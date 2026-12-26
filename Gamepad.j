library Gamepad initializer Init requires Combat, Utils, Weapon, Math
    globals
        public boolean isEnabled = false
        public real debugTime = 0.0
        public real POINT_ORDER_OFFSET = 32.0
        public real NEAREST_TARGET_RANGE = 384.0
        private force NON_ENEMY_ATTACKABLE_FORCE = CreateForce()

        // private string PATH_FX_INDICATOR_ATTACK = "war3mapImported\\GreyGooFade_Confirmattion.mdx"
        // private string PATH_FX_INDICATOR_INTERACT = "war3mapImported\\Conformation_CutCircleFade.mdx"

        public integer MULTIBOARD_COL_ID_HUNGER = 0
        public integer MULTIBOARD_COL_ID_THIRST = 1
        public integer MULTIBOARD_COL_ID_ENERGY = 2
        public integer MULTIBOARD_COL_ID_XP = 3
        public integer MULTIBOARD_COL_ID_GOLD = 4
        public integer MULTIBOARD_COL_ID_FAITH = 5
        public integer MULTIBOARD_COL_COUNT = 6
        public multiboard board

        public integer ACTION_ID_UP = 0
        public integer ACTION_ID_RIGHT = 1
        public integer ACTION_ID_DOWN = 2
        public integer ACTION_ID_LEFT = 3
        public integer ACTION_ID_PRIMARY = 4
        public integer ACTION_ID_SECONDARY = 5
        public integer ACTION_ID_HOLD = 6
        public integer ACTION_ID_MENU = 7
        public integer ACTION_COUNT = 8

        public integer MENU_ID_CROOK = 0
        public integer MENU_ID_CHEST = 1
        public integer MENU_ID_INTERACT = 2
        public integer MENU_COUNT = 3

        // TODO(FM): what about craft for stand and upgrade for anvil?
        public integer MENU_TYPE_ID_INV = 0
        public integer MENU_TYPE_ID_TOWN_TRADER = 1
        public integer MENU_TYPE_ID_BLACKSMITH = 2
        public integer MENU_TYPE_ID_MERCHANT = 3
        public integer MENU_TYPE_ID_MARCIN = 4
        public integer MENU_TYPE_ID_MANTA = 5
        public integer MENU_TYPE_COUNT = 6

        public integer PLAYER_STATE_IDLE = 0
        public integer PLAYER_STATE_MOVING = 1
        public integer PLAYER_STATE_BUSY = 2

        public integer PLAYER_COUNT = 0
        // "2D array", [playerId][actionId] = osKey
        public oskeytype array arrPlayerActionKey
        public boolean array arrIsPlayerKeyPressed

        // public boolean array arrIsPlayerMoving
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

        // === Attack and interact target stuff ===
        private integer INTERACT_TARGET_TYPE_ID_UNIT = 0
        private integer INTERACT_TARGET_TYPE_ID_ITEM = 1
        public widget array arrTargetWidget
        public integer array arrTargetRefCount
        public integer array arrTargetCount
        public unit array arrPlayerAttackTarget
        public integer array arrIndicatorTargetType
        // union
        public unit array arrPlayerInteractTargetUnit
        public item array arrPlayerInteractTargetItem
        // endunion

        private integer GetNearestFunc_playerId
        private group GetNearestFunc_group = CreateGroup()
        private boolexpr GetNearestInteractable_condition
        private boolexpr GetNearestAttackable_condition

        private unit ProcessInteractOrder_actionFuncCrook
        private item ProcessInteractOrder_actionFuncItem
        private real ProcessInteractOrder_actionFuncDist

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

    public function InitPlayer takes oskeytype keyUp, oskeytype keyRight, oskeytype keyDown, oskeytype keyLeft, oskeytype keyPrimary, oskeytype keySecondary, oskeytype keyHold, oskeytype keyMenu returns nothing
        local integer offset = PLAYER_COUNT * ACTION_COUNT
        set arrPlayerActionKey[offset + ACTION_ID_UP]        = keyUp
        set arrPlayerActionKey[offset + ACTION_ID_RIGHT]     = keyRight
        set arrPlayerActionKey[offset + ACTION_ID_DOWN]      = keyDown
        set arrPlayerActionKey[offset + ACTION_ID_LEFT]      = keyLeft
        set arrPlayerActionKey[offset + ACTION_ID_PRIMARY]   = keyPrimary
        set arrPlayerActionKey[offset + ACTION_ID_SECONDARY] = keySecondary
        set arrPlayerActionKey[offset + ACTION_ID_HOLD]      = keyHold
        set arrPlayerActionKey[offset + ACTION_ID_MENU]      = keyMenu
        set PLAYER_COUNT = PLAYER_COUNT + 1
    endfunction

    private function InitMultiboard takes nothing returns nothing
        local integer row = 0
        local integer col = 0
        local multiboarditem mbItem
        local string iconStr = ""
        local real itemWidth
        set board = CreateMultiboard()
        call MultiboardSetTitleText(board, "Crook")
        call MultiboardSetRowCount(board, PLAYER_COUNT)
        call MultiboardSetColumnCount(board, MULTIBOARD_COL_COUNT)
        loop
            exitwhen row == PLAYER_COUNT
            set col = 0
            loop
                exitwhen col == MULTIBOARD_COL_COUNT
                set mbItem = MultiboardGetItem(board, row, col)
                if col == MULTIBOARD_COL_ID_HUNGER then
                    set iconStr = "ReplaceableTextures\\CommandButtons\\BTNMonsterLure.blp"
                    set itemWidth = 0.04
                elseif col == MULTIBOARD_COL_ID_THIRST then
                    set iconStr = "ReplaceableTextures\\CommandButtons\\BTNVialFull.blp"
                    set itemWidth = 0.04
                elseif col == MULTIBOARD_COL_ID_ENERGY then
                    set iconStr = "ReplaceableTextures\\CommandButtons\\BTNHeal.blp"
                    set itemWidth = 0.04
                elseif col == MULTIBOARD_COL_ID_XP then
                    set iconStr = "ReplaceableTextures\\CommandButtons\\BTNTomeBrown.blp"
                    set itemWidth = 0.05
                elseif col == MULTIBOARD_COL_ID_GOLD then
                    set iconStr = "ReplaceableTextures\\CommandButtons\\BTNChestOfGold.blp"
                    set itemWidth = 0.04
                elseif col == MULTIBOARD_COL_ID_FAITH then
                    set iconStr = "ReplaceableTextures\\PassiveButtons\\PASBTNVorpalBlades.blp"
                    set itemWidth = 0.05
                endif
                call MultiboardSetItemWidth(mbItem, itemWidth)
                call MultiboardSetItemIcon(mbItem, iconStr)
                call MultiboardReleaseItem(mbItem)
                set col = col + 1 
            endloop
            set row = row + 1
        endloop
        call MultiboardDisplay(board, true)
        call MultiboardMinimize(board, true)
        call MultiboardMinimize(board, false)
    endfunction

    // TODO(FM): also GetPlayerCrook?
    private function GetPlayerChar takes integer playerId returns unit
        return udg_Crook[playerId + 1]
    endfunction

    private function GetItemMenuStr takes integer playerId, item invItem returns string
        local string invItemName
        local integer invItemVal
        if invItem == null then
            return "---"
        endif
        set invItemName = GetItemName(invItem)
        if not IsItemPawnable(invItem) then
            set invItemName = "*" + invItemName
        endif
        set invItemVal = GetItemCharges(invItem)
        if invItemVal > 0 then
            set invItemName = invItemName + " (" + I2S(invItemVal) + ")"
        endif
        if invItem == arrPlayerSelectedInvItem[playerId] then
            set invItemName = "[ " + invItemName + " ]"
        endif
        return invItemName
    endfunction

    private function DrawPlayerInventoryMenu takes integer playerId, unit menuTarget returns nothing
        local integer invSize = UnitInventorySize(menuTarget)
        local integer i = 0
        local item invItem
        local string menuText = "<< " + GetUnitName(menuTarget) + " >>\n"
        // Draw items in inventory slots
        loop
            exitwhen i == invSize
            if i == arrPlayerMenuOptionIdx[playerId] then
                // TODO(FM): cursor color (GetPlayerColoredStr?)
                set menuText = menuText + "> "
            endif
            set invItem = UnitItemInSlot(menuTarget, i)
            set menuText = menuText + I2S(i + 1) + ". " + GetItemMenuStr(playerId, invItem) + "\n"
            set i = i + 1
        endloop
        // Draw selected item if in another unit's inventory
        set invItem = arrPlayerSelectedInvItem[playerId]
        if invItem != null and not UnitHasItem(menuTarget, invItem) then
            set menuText = menuText + "?: " + GetItemMenuStr(playerId, invItem) + "\n"
        endif
        call SetTextTagTextBJ(arrPlayerMenuTextTag[playerId], menuText, 8.0)
    endfunction

    private function UpdatePlayerMenuText takes integer playerId returns nothing
        // TODO(FM): get menu type id from menu id? InitMenuTarget(integer unitTypeId, integer menuTypeId)
        // if todo == MENU_TYPE_ID_INV then
        if true then
            call DrawPlayerInventoryMenu(playerId, arrPlayerMenuTarget[playerId])
        endif
    endfunction

    private function IsHoldingPosition takes integer playerId returns boolean
        return arrIsPlayerKeyPressed[playerId * ACTION_COUNT + ACTION_ID_HOLD]
    endfunction

    private function IssueCrookPointOrder takes integer playerId, string orderString returns nothing
        local unit crook = GetPlayerChar(playerId)
        local real angle = arrPlayerAngle[playerId]
        local real x = GetUnitX(crook) + Cos(angle) * POINT_ORDER_OFFSET
        local real y = GetUnitY(crook) + Sin(angle) * POINT_ORDER_OFFSET
        call IssuePointOrder(crook, orderString, x, y)
        set crook = null
    endfunction

    private function IssueCrookSpellCast takes integer playerId, integer handIndex returns nothing
        local unit crook = GetPlayerChar(playerId)
        local integer spellId = Weapon_GetUnitSpellId(crook, handIndex)
        local integer targetType = Weapon_GetSpellTargetType(spellId)
        local string orderString = Weapon_GetSpellOrderString(spellId)
        call BJDebugMsg("IssueCrookSpellCast: " + I2S(handIndex) + ", " + I2S(spellId) + ", " + I2S(targetType) + ", " + orderString)
        // Dispatch!
        if targetType == Weapon_TARGET_TYPE_INSTANT then
            call IssueImmediateOrder(crook, orderString)
        elseif targetType == Weapon_TARGET_TYPE_UNIT then
            // Do nothing...
        elseif targetType == Weapon_TARGET_TYPE_POINT then
            call IssueCrookPointOrder(playerId, orderString)
        endif
        set crook = null
    endfunction

    private function IssueCrookTargetOrder takes integer playerId, string order, widget target returns nothing
        call IssueTargetOrder(GetPlayerChar(playerId), order, target)
        // call BJDebugMsg("IssueCrookTargetOrder: " + order + " -> " + GetObjectName(GetHandleId(target)))
    endfunction

    private function GetLevelRequiredXP takes integer level returns integer
        local integer minXp = 200
        local integer maxXp = 100 + (100 * (level - 1))
        if level <= 1 then
            return 0
        endif
        return (minXp + maxXp) / 2 * (level - 1)
    endfunction

    // TODO(FM): expose this function with args like hungerStr, thirstStr, etc.
    private function UpdatePlayerMultiboard takes integer playerId returns nothing
        local string array vals
        local integer col = 0
        local multiboarditem mbItem
        local unit crook = GetPlayerChar(playerId)
        local player p = Player(playerId)
        local integer heroLevel = GetHeroLevel(crook)
        local real xpRatio = I2R(GetHeroXP(crook) - GetLevelRequiredXP(heroLevel)) / (100.0 * (heroLevel + 1)) 
        // TODO(FM): set vals one by one
        set vals[MULTIBOARD_COL_ID_HUNGER] = I2S(GetHeroStr(crook, false))
        set vals[MULTIBOARD_COL_ID_THIRST] = I2S(GetHeroAgi(crook, false))
        set vals[MULTIBOARD_COL_ID_ENERGY] = I2S(GetHeroInt(crook, false))
        set vals[MULTIBOARD_COL_ID_XP] = R2SW(heroLevel + xpRatio, 2, 2)
        set vals[MULTIBOARD_COL_ID_GOLD] = I2S(GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD))
        set vals[MULTIBOARD_COL_ID_FAITH] = "10.67"
        loop
            exitwhen col == MULTIBOARD_COL_COUNT
            set mbItem = MultiboardGetItem(board, playerId, col)
            call MultiboardSetItemValue(mbItem, vals[col])
            call MultiboardReleaseItem(mbItem)
            set col = col + 1
        endloop
        set crook = null
    endfunction

    // Updates crook move order is applicable
    public function Update takes real dt returns nothing
        local integer playerIdx = 0
        local unit crook
        if not isEnabled then
            return
        endif
        set debugTime = debugTime + dt
        loop
            exitwhen playerIdx == PLAYER_COUNT
            if playerIdx == 0 and debugTime > 1.0 then
                // call BJDebugMsg("State: " + I2S(arrPlayerState[playerIdx]) + ", Angle: " + R2SW(arrPlayerAngle[playerIdx], 2, 2))
            endif
            call UpdatePlayerMultiboard(playerIdx)
            set crook = GetPlayerChar(playerIdx)
            if arrIsPlayerMenuActive[playerIdx] then
                call SetTextTagPos(arrPlayerMenuTextTag[playerIdx], GetUnitX(crook) - 96.0, GetUnitY(crook), 128.0)
            endif
            if not IsHoldingPosition(playerIdx) then
                if arrPlayerState[playerIdx] == PLAYER_STATE_MOVING then
                    call IssueCrookPointOrder(playerIdx, "move")
                // elseif arrPlayerState[playerIdx] == PLAYER_STATE_IDLE then
                //     call IssueImmediateOrder(GetPlayerChar(playerIdx), "holdposition")
                endif
            endif
            set playerIdx = playerIdx + 1
        endloop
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
            elseif angle != arrPlayerAngle[playerId] or arrPlayerState[playerId] == PLAYER_STATE_IDLE then
                // If changed direction or was idle, update state and angle
                set arrPlayerState[playerId] = PLAYER_STATE_MOVING
                set arrPlayerAngle[playerId] = angle
            endif
            return
        endif
        if arrPlayerState[playerId] != PLAYER_STATE_BUSY then
            set arrPlayerState[playerId] = PLAYER_STATE_IDLE
        endif
        // TODO(FM): hardcoded value indicating "no angle" - this doesn't work correctly...
        set arrPlayerAngle[playerId] = 999.0
    endfunction

    private function GetNearestAttackable_function takes nothing returns boolean
        local unit f = GetFilterUnit()
        return BlzIsUnitSelectable(f) and not BlzIsUnitInvulnerable(f) and (IsUnitEnemy(f, Player(GetNearestFunc_playerId)) or IsPlayerInForce(GetOwningPlayer(f), NON_ENEMY_ATTACKABLE_FORCE))
    endfunction

    private function GetNearestInteractable_function takes nothing returns boolean
        local unit f = GetFilterUnit()
        return BlzIsUnitSelectable(f) and f != GetPlayerChar(GetNearestFunc_playerId) and GetUnitTypeId(f) != 'H00D'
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
        if IsItemVisible(enumItem) and dist < NEAREST_TARGET_RANGE and dist < ProcessInteractOrder_actionFuncDist then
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

    private function SetPlayerMenuOptionIdx takes integer playerId, integer newIdx returns nothing
        local integer invSize = UnitInventorySize(arrPlayerMenuTarget[playerId])
        if newIdx < 0 then 
            set newIdx = IMaxBJ(newIdx + invSize, 0)
        elseif newIdx >= invSize then
            set newIdx = IMinBJ(newIdx - invSize, invSize - 1)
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
            // TODO(FM): dispatch to stand if interactTarget == null
            return arrPlayerMenuInteractedTarget[playerId]
        endif
        return null
    endfunction

    private function SetPlayerMenuTarget takes integer playerId, integer menuId returns nothing
        // TODO(FM): Clamp(0, idx, ...)
        set menuId = IMinBJ(IMaxBJ(0, menuId), MENU_COUNT - 1)
        if menuId != arrPlayerMenuId[playerId] then
            set arrPlayerMenuId[playerId] = menuId
            set arrPlayerMenuTarget[playerId] = ConvertMenuIdToUnit(playerId, menuId)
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

    private function ProcessPlayerMenuAction takes integer playerId, integer actionId returns nothing
        local integer slot = arrPlayerMenuOptionIdx[playerId]
        local item hoveredItem = GetPlayerHoveredItem(playerId)
        local item selectedItem = arrPlayerSelectedInvItem[playerId]
        local unit target = arrPlayerMenuTarget[playerId]
        if actionId == ACTION_ID_MENU then
            set arrIsPlayerMenuActive[playerId] = false
            call SetTextTagVisibility(arrPlayerMenuTextTag[playerId], false)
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
        elseif actionId == ACTION_ID_PRIMARY then
            if selectedItem != null and IsItemPawnable(selectedItem) then
                call PlayerPutSelectedItem(playerId)
                set arrPlayerSelectedInvItem[playerId] = null
            else
                call UnitUseItem(target, hoveredItem)
            endif
        elseif actionId == ACTION_ID_SECONDARY then
            if selectedItem != null then
                if UnitItemInSlot(target, slot) == selectedItem then
                    // TODO(FM): it's map-specific
                    call BJDebugMsg("Double right click check!")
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
        endif
        call UpdatePlayerMenuText(playerId)
        set target = null
        set selectedItem = null
        set hoveredItem = null
    endfunction

    private function ProcessPlayerNonMenuAction takes integer playerId, integer actionId returns nothing
        local boolean isHolding = IsHoldingPosition(playerId)
        if actionId == ACTION_ID_PRIMARY then
            set arrPlayerState[playerId] = PLAYER_STATE_BUSY
            if isHolding then
                call IssueCrookSpellCast(playerId, 1)
            else
                // TODO(FM): processAttackOrder?
                call IssueCrookTargetOrder(playerId, "attack", GetNearestFunc(playerId, NEAREST_TARGET_RANGE, GetNearestAttackable_condition))
            endif
        elseif actionId == ACTION_ID_SECONDARY then
            set arrPlayerState[playerId] = PLAYER_STATE_BUSY
            if isHolding then
                call IssueCrookSpellCast(playerId, 2)
            else
                call ProcessInteractOrder(playerId)
            endif
        elseif actionId == ACTION_ID_MENU then
            // TODO(FM): also reset movement and hold?
            set arrIsPlayerMenuActive[playerId] = true
            call UpdatePlayerMenuText(playerId)
            call SetTextTagVisibility(arrPlayerMenuTextTag[playerId], true)
        elseif actionId == ACTION_ID_HOLD then
            // TODO(FM): make it cleaner?
            call IssueImmediateOrder(GetPlayerChar(playerId), "holdposition")
        endif
    endfunction

    private function DispatchPlayerAction takes integer playerId, integer actionId, boolean isDown returns nothing
        // call BJDebugMsg("DispatchPlayerAction: " + I2S(playerId) + ", " + I2S(actionId) + ", " + B2S(isDown))
        if arrIsPlayerMenuActive[playerId]then
            if isDown then
                call ProcessPlayerMenuAction(playerId, actionId)
            endif
        elseif IsActionDirection(actionId) then
            call UpdatePlayerDirection(playerId)
        elseif isDown then
            call ProcessPlayerNonMenuAction(playerId, actionId)          
        endif
    endfunction

    private function OnKeyEventActions takes nothing returns nothing
        // TODO(FM): but there is only 1 player!! 
        // Make trigger for each "virtual" player (gamepad), hash[trigger]['player'] = playerId
        local integer playerId = GetPlayerId(GetTriggerPlayer())
		local oskeytype playerKey = BlzGetTriggerPlayerKey()
        local boolean isDown = BlzGetTriggerPlayerIsKeyDown()
        local integer offset = ACTION_COUNT * playerId
        local integer actionIdx = 0
        if not isEnabled then
            return
        endif
        loop
            exitwhen actionIdx == ACTION_COUNT
            if playerKey == arrPlayerActionKey[offset + actionIdx] then
                set arrIsPlayerKeyPressed[offset + actionIdx] = isDown
                call DispatchPlayerAction(playerId, actionIdx, isDown)
                return
            endif
            set actionIdx = actionIdx + 1
        endloop
        call BJDebugMsg("OnKeyEventActions: what the hell, no such key found?!")
    endfunction

    private function InitPlayerKeys takes nothing returns nothing
        // TODO(FM): should be initialized in HotS.j?
        // Init keys for every player
        call InitPlayer(OSKEY_UP, OSKEY_RIGHT, OSKEY_DOWN, OSKEY_LEFT, OSKEY_Z, OSKEY_X, OSKEY_C, OSKEY_V)
        call InitPlayer(OSKEY_W, OSKEY_D, OSKEY_S, OSKEY_A, OSKEY_H, OSKEY_J, OSKEY_K, OSKEY_L)
    endfunction

    private function CameraTriggerActions takes nothing returns nothing
        local integer playerId = GetConvertedPlayerId(GetTriggerPlayer())
        if isEnabled then
            call ResetToGameCamera(0.0)
        else
            call SetCameraTargetControllerNoZForPlayer(GetTriggerPlayer(), udg_Crook[playerId], 0, 0, false)
        endif
        set isEnabled = not isEnabled
    endfunction

    private function Init takes nothing returns nothing
        local trigger keyTrigger = CreateTrigger()
        local trigger cameraTrigger = CreateTrigger()
        local trigger boardTrigger = CreateTrigger()
        local player p = Player(0)
        local integer playerIdx = 0
        local integer actionIdx = 0
        local integer keyIdx

        call TriggerRegisterTimerEventSingle(boardTrigger, 0.00)
        call TriggerAddAction(boardTrigger, function InitMultiboard)

        // TODO: this is temporary UI hiding test
        // call BlzHideOriginFrames(true)
        // call BlzFrameSetAllPoints(BlzGetOriginFrame(ORIGIN_FRAME_WORLD_FRAME, 0), BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0))

        set GetNearestInteractable_condition = Condition(function GetNearestInteractable_function)
        set GetNearestAttackable_condition = Condition(function GetNearestAttackable_function)

        call ForceAddPlayer(NON_ENEMY_ATTACKABLE_FORCE, Player(PLAYER_NEUTRAL_PASSIVE))
        call ForceAddPlayer(NON_ENEMY_ATTACKABLE_FORCE, PLAYER_FLORA)

        call TriggerRegisterPlayerChatEvent(cameraTrigger, Player(0), "/camera", true)
        call TriggerAddAction(cameraTrigger, function CameraTriggerActions)

        call InitPlayerKeys()

        call BJDebugMsg("KeyCount: " + I2S(PLAYER_COUNT * ACTION_COUNT))

        call TriggerAddAction(keyTrigger, function OnKeyEventActions)
        loop
            exitwhen playerIdx == PLAYER_COUNT
            // set colorId = udg_Player_ColorId[playerIdx]
            set arrPlayerMenuTextTag[playerIdx] = CreateTextTag()
            call SetPlayerMenuTarget(playerIdx, MENU_ID_CROOK)
            call SetUnitAcquireRange(GetPlayerChar(playerIdx), 192.0)
            loop
                exitwhen actionIdx == ACTION_COUNT
                set keyIdx = playerIdx * ACTION_COUNT + actionIdx
                call BlzTriggerRegisterPlayerKeyEvent(keyTrigger, p, arrPlayerActionKey[keyIdx], 0, true)
                call BlzTriggerRegisterPlayerKeyEvent(keyTrigger, p, arrPlayerActionKey[keyIdx], 0, false)
                set actionIdx = actionIdx + 1
            endloop
            set playerIdx = playerIdx + 1
        endloop
    endfunction
endlibrary
