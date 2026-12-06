library Gamepad initializer Init requires Combat, Utils, Weapon
    globals
        public real POINT_ORDER_OFFSET = 128.0

        public integer ACTION_ID_UP = 0
        public integer ACTION_ID_RIGHT = 1
        public integer ACTION_ID_DOWN = 2
        public integer ACTION_ID_LEFT = 3
        public integer ACTION_ID_PRIMARY = 4
        public integer ACTION_ID_SECONDARY = 5
        public integer ACTION_ID_FOCUS = 6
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

        private integer GetNearestInteractable_playerId
        private group GetNearestInteractable_group = CreateGroup()
        private boolexpr GetNearestInteractable_condition
    endglobals

    public function InitPlayer takes oskeytype keyUp, oskeytype keyRight, oskeytype keyDown, oskeytype keyLeft, oskeytype keyPrimary, oskeytype keySecondary,oskeytype keyFocus returns nothing
        local integer offset = PLAYER_COUNT * ACTION_COUNT
        set arrPlayerActionKey[offset + ACTION_ID_UP]        = keyUp
        set arrPlayerActionKey[offset + ACTION_ID_RIGHT]     = keyRight
        set arrPlayerActionKey[offset + ACTION_ID_DOWN]      = keyDown
        set arrPlayerActionKey[offset + ACTION_ID_LEFT]      = keyLeft
        set arrPlayerActionKey[offset + ACTION_ID_PRIMARY]   = keyPrimary
        set arrPlayerActionKey[offset + ACTION_ID_SECONDARY] = keySecondary
        set arrPlayerActionKey[offset + ACTION_ID_FOCUS]     = keyFocus
        set PLAYER_COUNT = PLAYER_COUNT + 1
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
        // Dispatch!
        if targetType == Weapon_TARGET_TYPE_INSTANT then
            call IssueCrookPointOrder(playerId, orderString)
        elseif targetType == Weapon_TARGET_TYPE_UNIT then
            // Do nothing...
        elseif targetType == Weapon_TARGET_TYPE_POINT then
            call IssueImmediateOrder(crook, orderString)
        endif
        set crook = null
    endfunction

    private function IssueCrookInteractOrder takes integer playerId, unit target returns nothing
        local unit crook = udg_Crook[playerId + 1]
        call IssueTargetOrder(crook, "innerfire", target)
        call BJDebugMsg("IssueCrookInteractOrder: " + GetUnitName(target))
        set crook = null
    endfunction

    // Updates crook move order is applicable
    public function Update takes real dt returns nothing
        local integer playerIdx = 0
        loop
            exitwhen playerIdx == PLAYER_COUNT
            if arrPlayerState[playerIdx] == PLAYER_STATE_MOVING then
                call IssueCrookPointOrder(playerIdx, "move")
            elseif arrPlayerState[playerIdx] == PLAYER_STATE_IDLE then
                call IssueImmediateOrder(udg_Crook[playerIdx + 1], "holdposition")
            endif
            set playerIdx = playerIdx + 1
        endloop
    endfunction

    private function UpdatePlayerDirection takes integer playerId returns nothing
        local real dirX = 0.0
        local real dirY = 0.0
        local integer offset = playerId * ACTION_COUNT
        local boolean isMoving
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
        set isMoving = dirX != 0.0 or dirY != 0.0
        call BJDebugMsg("dirX: " + R2S(dirX) + ", dirY: " + R2S(dirY))
        if isMoving then
            set angle = Atan2(dirY, dirX)
            if angle != arrPlayerAngle[playerId] then
                set arrPlayerState[playerId] = PLAYER_STATE_MOVING
                set arrPlayerAngle[playerId] = angle
            endif
        elseif arrPlayerState[playerId] != PLAYER_STATE_BUSY then
            set arrPlayerState[playerId] = PLAYER_STATE_IDLE
        endif
    endfunction

    private function GetNearestInteractable_function takes nothing returns boolean
        local unit f = GetFilterUnit()
        return BlzIsUnitSelectable(f) and f != udg_Crook[GetNearestInteractable_playerId + 1] and GetUnitTypeId(f) != 'H00D'
    endfunction

    private function GetNearestInteractable takes integer playerId returns unit
        // TODO(FM): get all nearby units, get all nearby items, loop, find nearest, return
        local unit crook = udg_Crook[playerId + 1]
        local real x = GetUnitX(crook)
        local real y = GetUnitY(crook)
        set crook = null
        set GetNearestInteractable_playerId = playerId
        call GroupEnumUnitsInRange(GetNearestInteractable_group, x, y, 384.0, GetNearestInteractable_condition)
        return GroupGetNearestXY(GetNearestInteractable_group, x, y)
    endfunction

    private function UpdatePlayerAction takes integer playerId, integer actionId, boolean isDown returns nothing
        local boolean isFocused = arrIsPlayerKeyPressed[playerId * ACTION_COUNT + ACTION_ID_FOCUS]
        call BJDebugMsg("UpdatePlayerAction: " + I2S(playerId) + ", " + I2S(actionId) + ", " + B2S(isDown))
        // Move
        if actionId >= ACTION_ID_UP and actionId <= ACTION_ID_LEFT then
            call UpdatePlayerDirection(playerId)
        endif
        if not isDown then
            return
        endif
        if actionId == ACTION_ID_PRIMARY then
            set arrPlayerState[playerId] = PLAYER_STATE_BUSY
            if isFocused then
                call IssueCrookSpellCast(playerId, 1)
            else
                call IssueCrookPointOrder(playerId, "attackmove")
            endif
        elseif actionId == ACTION_ID_SECONDARY then
            set arrPlayerState[playerId] = PLAYER_STATE_BUSY
            if isFocused then
                call IssueCrookSpellCast(playerId, 2)
            else
                call IssueCrookInteractOrder(playerId, GetNearestInteractable(playerId))
            endif
        endif
    endfunction

    // TODO(FM): but there is only 1 player!! Make trigger for each "virtual" player (gamepad), hash[trigger]['player'] = playerId
    private function OnKeyEventDispatch takes nothing returns nothing
        local integer playerId = GetPlayerId(GetTriggerPlayer())
		local oskeytype playerKey = BlzGetTriggerPlayerKey()
        local boolean isDown = BlzGetTriggerPlayerIsKeyDown()
        local integer offset = ACTION_COUNT * playerId
        local integer actionIdx = 0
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

    private function Init takes nothing returns nothing
        local trigger t = CreateTrigger()
        local player p = Player(0)
        local integer keyCount
        local integer keyIdx = 0

        set GetNearestInteractable_condition = Condition(function GetNearestInteractable_function)

        call InitPlayerKeys()
        set keyCount = PLAYER_COUNT * ACTION_COUNT

        call BJDebugMsg("KeyCount: " + I2S(keyCount))

        call TriggerAddAction(t, function OnKeyEventDispatch)
        loop
            exitwhen keyIdx == keyCount
            call BlzTriggerRegisterPlayerKeyEvent(t, p, arrPlayerActionKey[keyIdx], 0, true)
            call BlzTriggerRegisterPlayerKeyEvent(t, p, arrPlayerActionKey[keyIdx], 0, false)
            set keyIdx = keyIdx + 1
        endloop
    endfunction
endlibrary
