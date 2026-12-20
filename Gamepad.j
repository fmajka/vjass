library Gamepad initializer Init requires Combat, Utils, Weapon, Math
    globals
        public boolean isEnabled = false
        public real debugTime = 0.0
        public real POINT_ORDER_OFFSET = 32.0
        public real NEAREST_TARGET_RANGE = 384.0
        private force NON_ENEMY_ATTACKABLE_FORCE = CreateForce()

        private string PATH_FX_INDICATOR_ATTACK = "war3mapImported\\GreyGooFade_Confirmattion.mdx"
        private string PATH_FX_INDICATOR_INTERACT = "war3mapImported\\Conformation_CutCircleFade.mdx"

        public integer ACTION_ID_UP = 0
        public integer ACTION_ID_RIGHT = 1
        public integer ACTION_ID_DOWN = 2
        public integer ACTION_ID_LEFT = 3
        public integer ACTION_ID_PRIMARY = 4
        public integer ACTION_ID_SECONDARY = 5
        public integer ACTION_ID_HOLD = 6
        public integer ACTION_COUNT = 7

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

        // public unit array arrPlayerAttackTarget
        // public effect array arrPlayerAttackFx
        // public unit array arrPlayerInteractTarget
        // public effect array arrPlayerInteractFx
        public integer array arrPlayerAttackFxIdx
        public integer array arrPlayerInteractFxIdx
        // TODO(FM): how to handle multiple fx on 1 target unit?

        private integer INDICATOR_TARGET_TYPE_UNIT = 0
        private integer INDICATOR_TARGET_TYPE_ITEM = 1
        public effect array arrIndicatorFx
        public integer array arrIndicatorTargetType
        // union
        public unit array arrIndicatorTargetUnit
        public item array arrIndicatorTargetItem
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
        // - [ ] Add inventory key (hold circle to drop item!)
        // - [ ] Floating menu system?
        // - [ ] What should be the attack / interact prio?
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

    public function InitPlayer takes oskeytype keyUp, oskeytype keyRight, oskeytype keyDown, oskeytype keyLeft, oskeytype keyPrimary, oskeytype keySecondary,oskeytype keyHold returns nothing
        local integer offset = PLAYER_COUNT * ACTION_COUNT
        set arrPlayerActionKey[offset + ACTION_ID_UP]        = keyUp
        set arrPlayerActionKey[offset + ACTION_ID_RIGHT]     = keyRight
        set arrPlayerActionKey[offset + ACTION_ID_DOWN]      = keyDown
        set arrPlayerActionKey[offset + ACTION_ID_LEFT]      = keyLeft
        set arrPlayerActionKey[offset + ACTION_ID_PRIMARY]   = keyPrimary
        set arrPlayerActionKey[offset + ACTION_ID_SECONDARY] = keySecondary
        set arrPlayerActionKey[offset + ACTION_ID_HOLD]     = keyHold
        set PLAYER_COUNT = PLAYER_COUNT + 1
    endfunction

    private function IsHoldingPosition takes integer playerId returns boolean
        return arrIsPlayerKeyPressed[playerId * ACTION_COUNT + ACTION_ID_HOLD]
    endfunction

    private function IssueCrookPointOrder takes integer playerId, string orderString returns nothing
        local unit crook = udg_Crook[playerId + 1]
        local real angle = arrPlayerAngle[playerId]
        local real x = GetUnitX(crook) + Cos(angle) * POINT_ORDER_OFFSET
        local real y = GetUnitY(crook) + Sin(angle) * POINT_ORDER_OFFSET
        call IssuePointOrder(crook, orderString, x, y)
        set crook = null
    endfunction

    private function IssueCrookSpellCast takes integer playerId, integer handIndex returns nothing
        local unit crook = udg_Crook[playerId + 1]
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
        local unit crook = udg_Crook[playerId + 1]
        call IssueTargetOrder(crook, order, target)
        call BJDebugMsg("IssueCrookTargetOrder: " + order + " -> " + GetObjectName(GetHandleId(target)))
        set crook = null
    endfunction

    // Updates crook move order is applicable
    public function Update takes real dt returns nothing
        local integer playerIdx = 0
        if not isEnabled then
            return
        endif
        set debugTime = debugTime + dt
        loop
            exitwhen playerIdx == PLAYER_COUNT
            if playerIdx == 0 and debugTime > 1.0 then
                call BJDebugMsg("State: " + I2S(arrPlayerState[playerIdx]) + ", Angle: " + R2SW(arrPlayerAngle[playerIdx], 2, 2))
            endif
            if not IsHoldingPosition(playerIdx) then
                if arrPlayerState[playerIdx] == PLAYER_STATE_MOVING then
                    call IssueCrookPointOrder(playerIdx, "move")
                // elseif arrPlayerState[playerIdx] == PLAYER_STATE_IDLE then
                //     call IssueImmediateOrder(udg_Crook[playerIdx + 1], "holdposition")
                endif
            endif
            set playerIdx = playerIdx + 1
        endloop
        if debugTime > 1.0 then
            set debugTime = debugTime - 1.0
        endif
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
                call SetUnitFacing(udg_Crook[playerId + 1], angle * bj_RADTODEG)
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
        return BlzIsUnitSelectable(f) and f != udg_Crook[GetNearestFunc_playerId + 1] and GetUnitTypeId(f) != 'H00D'
    endfunction

    private function GetNearestFunc takes integer playerId, real range, boolexpr cond returns unit
        // TODO(FM): get all nearby units, get all nearby items, loop, find nearest, return
        local unit crook = udg_Crook[playerId + 1]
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
        if dist < NEAREST_TARGET_RANGE and  dist < ProcessInteractOrder_actionFuncDist then
            set ProcessInteractOrder_actionFuncDist = dist
            set ProcessInteractOrder_actionFuncItem = enumItem
        endif
        set enumItem = null
    endfunction

    private function ProcessInteractOrder takes integer playerId returns nothing
        local unit crook = udg_Crook[playerId + 1]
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
            // TODO(FM): interact item!
        elseif targetUnit != null then
            call IssueCrookTargetOrder(playerId, "innerfire", targetUnit)
        endif
        set targetUnit = null
        set crook = null
    endfunction

    private function UpdatePlayerAction takes integer playerId, integer actionId, boolean isDown returns nothing
        local boolean isHolding = IsHoldingPosition(playerId)
        // call BJDebugMsg("UpdatePlayerAction: " + I2S(playerId) + ", " + I2S(actionId) + ", " + B2S(isDown))
        // Move
        if actionId >= ACTION_ID_UP and actionId <= ACTION_ID_LEFT then
            call UpdatePlayerDirection(playerId)
        endif
        if not isDown then
            return
        endif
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
        elseif actionId == ACTION_ID_HOLD then
            // TODO(FM): make it cleaner?
            call IssueImmediateOrder(udg_Crook[playerId + 1], "holdposition")
        endif
    endfunction

    // TODO(FM): but there is only 1 player!! Make trigger for each "virtual" player (gamepad), hash[trigger]['player'] = playerId
    private function OnKeyEventDispatch takes nothing returns nothing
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
                call UpdatePlayerAction(playerId, actionIdx, isDown)
                return
            endif
            set actionIdx = actionIdx + 1
        endloop
        call BJDebugMsg("OnKeyEventDispatch: what the hell, no such key found?!")
    endfunction

    private function InitPlayerKeys takes nothing returns nothing
        // TODO(FM): should be initialized in HotS.j?
        // Init keys for every player
        call InitPlayer(OSKEY_UP, OSKEY_RIGHT, OSKEY_DOWN, OSKEY_LEFT, OSKEY_Z, OSKEY_X, OSKEY_C)
        call InitPlayer(OSKEY_W, OSKEY_D, OSKEY_S, OSKEY_A, OSKEY_H, OSKEY_J, OSKEY_K)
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
        local player p = Player(0)
        local integer playerIdx = 0
        local integer actionIdx = 0
        local integer colorId
        local integer keyIdx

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

        call TriggerAddAction(keyTrigger, function OnKeyEventDispatch)
        loop
            exitwhen playerIdx == PLAYER_COUNT
            set colorId = udg_Player_ColorId[playerIdx]

            // set arrIndicatorFx[playerIdx] = AddSpecialEffect(PATH_FX_INDICATOR_ATTACK, 0, 0)
            // call BlzSetSpecialEffectColor(arrIndicatorFx[playerIdx], PLAYER_RED[colorId], PLAYER_GREEN[colorId], PLAYER_BLUE[colorId])
            // set arrIndicatorFx[playerIdx] = AddSpecialEffect(PATH_FX_INDICATOR_ATTACK, 0, 0)
            // call BlzSetSpecialEffectColor(arrIndicatorFx[playerIdx], PLAYER_RED[colorId], PLAYER_GREEN[colorId], PLAYER_BLUE[colorId])

            loop
                exitwhen actionIdx == ACTION_COUNT
                set keyIdx = playerIdx * ACTION_COUNT + actionIdx
                call BlzTriggerRegisterPlayerKeyEvent(keyTrigger, p, arrPlayerActionKey[keyIdx], 0, true)
                call BlzTriggerRegisterPlayerKeyEvent(keyTrigger, p, arrPlayerActionKey[keyIdx], 0, false)
                set actionIdx = actionIdx + 1
            endloop
            set playerIdx = playerIdx + 1
        endloop
        // Init fx
    endfunction
endlibrary
