library MapConstants 
    globals
		integer ITEM_STICK = 'I006'
		integer ITEM_TORCH = 'I007'
		integer ITEM_WOODEN_DAGGER = 'I00A'
		integer ITEM_WOODEN_KATANA = 'I00B'
		integer ITEM_WOODEN_AXE = 'I00E'
		integer ITEM_BEPOWER = 'I008'
		integer ITEM_SONIK = 'I009'

		integer ITEM_BEWORM = 'I00H'

        // public unit ENTITY_SHOPKEEPER = gg_unit_n006_0028
        // public unit ENTITY_BLACKSMITH = gg_unit_n008_0072
    endglobals

	// Multiplier that converges on 2.0
	function GetPlayerCountMultiplier takes nothing returns real
		local real factor = I2R(udg_PlayerCount - 1) 
		return 1.0 + (factor / (2.0 + factor))
	endfunction
endlibrary