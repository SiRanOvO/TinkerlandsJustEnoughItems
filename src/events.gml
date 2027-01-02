// Input capture and drawing callbacks.
function JEI_WorldReady() {
    return instance_exists(objGUIIngameController) && instance_exists(MY_PLAYER);
}

function JEI_OtherModalOpen(_allowCooking = false) {
    if (!variable_global_exists("__JEI_ModalObjects")) {
        var _names = ["objGUIMenuController", "objGUICubeRecipe", "objGUICube", "objGUINPCController",
        "objGUINPCGiftController", "objGUINPCStorageController", "objGUIShopController", "objGUICraftingController",
        "objGUICommunityController", "objGUIGuideController", "objGUIBank", "objGUIEnchant",
        "objGUIReforgeController", "objGUIRecyclerController", "objGUIShipNavigationController",
        "objCookingMinigameController", "objFishingMinigameController", "objReportHelper", "objTicketReportTool", "objGUIMapChartController"];
        var _ids = [];
        for (var _i = 0; _i < array_length(_names); _i++) {
            var _obj = asset_get_index(_names[_i]);
            if (_obj != -1) array_push(_ids, _obj);
        }
        variable_global_set("__JEI_ModalObjects", _ids);
    }
    var _ids = variable_global_get("__JEI_ModalObjects");
    for (var _i = 0; _i < array_length(_ids); _i++) {
        if (_allowCooking && _ids[_i] == objCookingMinigameController) continue;
        if (instance_exists(_ids[_i])) return true;
    }
    return false;
}

function JEI_Update() {
    var _s = JEI_State();
    _s.paintLayout = undefined;
    _s.nativeSlotShortcut = undefined;
    if (!variable_global_exists("__JEI_StorageDrawRegistered")) {
        variable_global_set("__JEI_StorageDrawRegistered", true);
        JEI_PrioritizeStorageInput();
        // Draw the floating JEI panels above Storage after mods have loaded.
        OnModDrawGUIEnd(function() {
            var _state = JEI_State();
            if (JEI_StoragePopupOnTop(_state) || JEI_CookingPopupOnTop(_state)) {
                JEI_Draw(_state);
                JEI_DrawPause(_state);
            }
        });
    }
    JEI_ReleaseFrame(_s);
    var _storageRelease = JEI_ConsumeStorageClickTail(_s);
    JEI_IMEWindow(_s);
    var _world = JEI_WorldReady();
    var _inventoryFn = JEI_Runtime().inventoryOpen;
    var _inventory = _world && _inventoryFn();
    if (_world && !_inventory && !_s.pauseOwned && !_s.captureLeft && !_s.captureRight) {
        // No pause or gesture to hand back. Modal state cannot affect a closed panel.
        JEI_BackgroundCatalog(_s, 2500);
        if (_s.inventoryWasOpen) JEI_SyncInventory(_s, false);
        _s.frameCapture = false;
        JEI_SyncGuard(_s, false);
        return;
    }
    var _cooking = _world && !is_undefined(JEI_CookingController());
    var _modal = _world && JEI_OtherModalOpen(_cooking);
    var _codex = _world && instance_exists(objGUICodexController);
    JEI_UpdatePause(_s, _inventory, _world, _modal || _cooking, _codex);
    if (!_world) {
        if (_s.inventoryWasOpen) JEI_SyncInventory(_s, false);
        _s.cheat = false;
        JEI_ResetCapture(_s); JEI_SyncGuard(_s, false);
        if (JEI_CubeFingerprint() > 0) {
            // The title fade is interactive too. World generation has its own controller.
            var _titleWarmup = instance_exists(objMenuMain) && !instance_exists(objWorldController);
            // Leave room for the menu's own callbacks and late registrations.
            JEI_BackgroundCatalog(_s, _titleWarmup ? 4500 : (!_s.catalogReady ? 28000 : 8000), _titleWarmup);
        }
        if (_s.catalogReady) JEI_SearchNamesTick(_s, 1200, false);
        return;
    }
    // Prioritize the requested directory while it is still unavailable.
    // Keep normal exploration and post-publication cache writing on the old budget.
    var _catalogBudget = !_s.catalogReady && _inventory ? 28000 : (_s.pauseOwned ? 8000 : 2500);
    JEI_BackgroundCatalog(_s, _catalogBudget);
    if (_inventory) JEI_SearchWork(_s);
    JEI_SyncInventory(_s, _inventory);
    if (_modal || _codex || instance_exists(objGUITextInput) && !JEI_SearchInputExists(_s)) {
        JEI_ClosePanel(_s); JEI_ResetCapture(_s); JEI_SyncGuard(_s, false); return;
    }
    if (_s.catalogReady && _inventory && is_struct(_s.pendingCatalogShortcut)) {
        var _pending = _s.pendingCatalogShortcut;
        _s.pendingCatalogShortcut = undefined;
        JEI_Select(_s, _pending.item, _pending.mode);
    }
    if (!_inventory && !_s.captureLeft && !_s.captureRight) { _s.frameCapture = false; JEI_SyncGuard(_s, false); return; }
    if (_s.open && !_s.pauseOwned && !ModInstance.Exists(_s.backdrop)) JEI_CreateBackdrop(_s);
    if (_inventory && !ModInstance.Exists(_s.nativeSlotObserver)) {
        var _hud = instance_find(objGUIIngameController, 0);
        var _observer = ModInstance.Create("jei_native_slot_observer", undefined, undefined, undefined, "JEI_ResolveNativeSlotShortcut", "");
        // Run just after the native HUD populates the hover queue, before Draw GUI End drains it.
        _observer.depth = _hud.depth - 1;
        _s.nativeSlotObserver = _observer;
    }
    var _input = JEI_ReadInput(_s);
    if (!JEI_PanelVisible(_s) && array_length(_input.pressed) == 0 && !_s.captureLeft && !_s.captureRight &&
        !(_s.pauseOwned && JEI_InventoryPressed())) {
        _s.frameCapture = false;
        JEI_SyncGuard(_s, false);
        return;
    }
    var _gw = display_get_gui_width(); var _gh = display_get_gui_height();
    var _l = JEI_Layout(_s, _gw, _gh);
    JEI_UpdateIngredientPicker(_s, _l, _input);
    var _storagePopup = JEI_StoragePopupOnTop(_s) || JEI_CookingPopupOnTop(_s);
    var _inventoryClose = (_s.pauseOwned || _s.configOpen) && JEI_InventoryPressed();
    var _capturedOnClose = false;
    var _layoutMayChange = _storagePopup || array_length(_input.pressed) > 0 || _s.searchFocused || _s.binding != "" || _inventoryClose;
    if (_inventory && (_layoutMayChange || _s.configOpen)) {
        // Capture any pointer gesture started in settings before a key closes it.
        if (_s.configOpen && _s.binding == "" && _inventoryClose) _capturedOnClose = JEI_CaptureGameplay(_s, _input, _l);
        JEI_Keyboard(_s, _input, _l);
        if (JEI_PanelVisible(_s) && _layoutMayChange) _l = JEI_Layout(_s, _gw, _gh);
    }
    if (!JEI_PanelVisible(_s) && !_capturedOnClose && !_s.captureLeft && !_s.captureRight) { _s.frameCapture = false; JEI_SyncGuard(_s, false); return; }
    if (!_capturedOnClose) JEI_CaptureGameplay(_s, _input, _l);
    if ((_storagePopup || JEI_StoragePopupOnTop(_s) || JEI_CookingPopupOnTop(_s)) && _input.focused) {
        JEI_BlockPointerGameplay();
        _s.frameCapture = true;
    }
    if (_storageRelease) _s.frameCapture = true;
    var _held = _s.ingredientHold;
    JEI_UpdatePointer(_s, _input, _gw, _gh, _l);
    // Share geometry only with this frame's draw. Controller changes, drag,
    // wheel and selection gestures may all change the frame after hit-testing.
    if (JEI_PanelVisible(_s) && !_cooking && !JEI_StoragePanelOpen() &&
        !_input.leftPressed && !_input.rightPressed && !_input.leftDown && _input.wheel == 0 &&
        _s.ingredientHold == _held && !_layoutMayChange) {
        _s.paintLayout = _l;
    }
    if (_storagePopup || JEI_StoragePopupOnTop(_s) || JEI_CookingPopupOnTop(_s)) {
        // Keep raw mouse presses/releases inside the modal as well as native menu input.
        if (_input.leftPressed) _s.storageClick = _input.leftDown;
        if (_input.wheel != 0 || mouse_check_button_released(mb_left) || mouse_check_button_released(mb_right)) io_clear();
        else {
            if (_input.leftPressed || _input.leftDown) mouse_clear(mb_left);
            if (_input.rightPressed || _input.rightDown) mouse_clear(mb_right);
        }
    }
}
OnModUpdate(function() { JEI_Update(); });

// OnModUpdate stores the just-registered native callback at the end of its stack.
var _jeiHost = instance_find(objMod, 0);
if (instance_exists(_jeiHost) && variable_instance_exists(_jeiHost, "OnModUpdate")) {
    var _jeiHandlers = variable_instance_get(_jeiHost, "OnModUpdate");
    if (is_array(_jeiHandlers) && array_length(_jeiHandlers) > 0)
        variable_global_set("__JEI_UpdateHandler", _jeiHandlers[array_length(_jeiHandlers) - 1]);
}

function JEI_PrioritizeStorageInput() {
    if (!variable_global_exists("__TinkerlandsStorageAPI") || !variable_global_exists("__JEI_UpdateHandler")) return;
    // Storage consumes raw pointer input in the same native Mod update stack.
    // Move only our own handler ahead of it, preserving every other handler's order.
    var _host = instance_find(objMod, 0);
    if (!instance_exists(_host) || !variable_instance_exists(_host, "OnModUpdate")) return;
    var _handlers = variable_instance_get(_host, "OnModUpdate");
    if (!is_array(_handlers)) return;
    var _update = variable_global_get("__JEI_UpdateHandler");
    if (_handlers[0] == _update) return;
    for (var _i = 1; _i < array_length(_handlers); _i++) {
        if (_handlers[_i] != _update) continue;
        array_delete(_handlers, _i, 1);
        array_insert(_handlers, 0, _update);
        variable_instance_set(_host, "OnModUpdate", _handlers);
        return;
    }
}

function JEI_UpdatePointer(_s, _input, _gw, _gh, _l) {
    var _action = JEI_Frame(_s, _input, _gw, _gh, _l);
    if (_action.ingredientPicked) {
        mouse_clear(mb_left);
        _s.storageClick = _input.leftDown;
    }
    _s.frameCapture = _input.focused && (_s.frameCapture || _action.capture);
    JEI_SyncGuard(_s, _s.frameCapture);
    if (_action.search) JEI_StartSearch(_s);
    if (_s.searchFocused || _s.configOpen) JEI_BlockEditingKeys();
    if (_action.give >= 0 && JEI_CanGive(_s, _action.give)) {
        if (JEI_IsBlueprint(_action.give)) {
            var _recipe = JEI_BlueprintRecipe(_action.give);
            Item.CreateRecipe(MY_PLAYER.x, MY_PLAYER.y, _recipe[0], _action.amount);
        } else {
            var _row = JEI_ItemRow(_action.give);
            Item.Create(MY_PLAYER.x, MY_PLAYER.y, _row[0], _action.amount);
        }
    }
    if (_action.transfer) {
        if (_l.storageSelect) {
            var _recipe = _l.recipe;
            // Storage reads the raw mouse state, not the native menu globals.
            mouse_clear(mb_left);
            _s.storageClick = _input.leftDown;
            if (JEI_SelectStorageRecipe(_recipe)) _s.detailOpen = false;
        } else if (_l.cookingTransfer) {
            mouse_clear(mb_left);
            _s.storageClick = _input.leftDown;
            _s.cookingFillNotice = JEI_FillCookingPot(_l.recipe);
            _s.cookingFillPreview = undefined;
            if (_s.cookingFillNotice == "") _s.detailOpen = false;
        } else {
            var _transfer = JEI_API().transferRecipe;
            if (!is_undefined(_transfer)) _transfer(_s, _l.recipe, _input.shift);
        }
    }
}

OnModDrawEnd(function() {
    var _s = JEI_State();
    JEI_SyncGuard(_s, false);
    if (_s.frameCapture) JEI_BlockNative(_s);
});

OnModDrawGUIEnd(function() {
    var _s = JEI_State();
    if (JEI_PanelVisible(_s) && JEI_WorldReady()) {
        var _fn = JEI_Runtime().inventoryOpen;
        if (!_fn()) {
            JEI_SyncInventory(_s, false);
            JEI_UpdatePause(_s, false, true, JEI_OtherModalOpen(), instance_exists(objGUICodexController));
        }
    }
    if (!JEI_StoragePopupOnTop(_s) && !JEI_CookingPopupOnTop(_s)) {
        JEI_Draw(_s);
        JEI_DrawPause(_s);
    }
});
