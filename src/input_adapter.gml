// The native player checks container_get_mouse_depth during Step before world interactions.
// A temporary hit container under the captured pointer supplies that check with a depth.
function JEI_NativeInputAdapter() {
    if (!variable_global_exists("__JEI_InputAdapter")) {
        var _adapter = {position: method(undefined, asset_get_index("container_set_pos")),
            border: method(undefined, asset_get_index("container_set_border")),
            scale: method(undefined, asset_get_index("container_set_scale")),
            depth: method(undefined, asset_get_index("container_set_depth")),
            interactable: method(undefined, asset_get_index("container_set_interactable")),
            opened: method(undefined, asset_get_index("container_set_open")),
            destroy: method(undefined, asset_get_index("container_destroy"))};
        variable_global_set("__JEI_InputAdapter", _adapter);
    }
    return variable_global_get("__JEI_InputAdapter");
}

function JEI_GuardExists(_s) {
    var _c = _s.guardContainer;
    return !is_undefined(_c) && ds_exists(_c, ds_type_map) && ds_map_exists(_c, "__jei_input_guard");
}

function JEI_DestroyGuard(_s) {
    if (JEI_GuardExists(_s)) {
        JEI_OpenGuard(_s.guardContainer, false);
        var _adapter = JEI_NativeInputAdapter();
        _adapter.destroy(_s.guardContainer);
    }
    _s.guardContainer = undefined;
}

function JEI_OpenGuard(_container, _open) {
    var _list = variable_global_get("__CONTAINER__OPEN");
    var _at = ds_list_find_index(_list, _container);
    if (_open == (_at >= 0)) return;
    // Register only for hit testing. container_open would change focus and sounds.
    var _a = JEI_NativeInputAdapter();
    _a.opened(_open, _container);
    if (_open) ds_list_add(_list, _container);
    else ds_list_delete(_list, _at);
}

function JEI_SyncGuard(_s, _captured) {
    // Since 0.4.2 container_open_any reads the same list as mouse depth.
    // A release after the inventory closes still consumes pointer signals,
    // but the hit cell must never be the only open container.
    if (_captured) {
        var _open = variable_global_get("__CONTAINER__OPEN");
        var _count = ds_list_size(_open);
        _captured = _count > 1 || (_count == 1 && ds_list_find_value(_open, 0) != _s.guardContainer);
    }
    if (!_captured) {
        if (JEI_GuardExists(_s)) JEI_OpenGuard(_s.guardContainer, false);
        return;
    }
    var _a = JEI_NativeInputAdapter();
    if (!JEI_GuardExists(_s)) {
        _s.guardContainer = Container.Create(1, 1);
        ds_map_add(_s.guardContainer, "__jei_input_guard", true);
        _a.border(0, _s.guardContainer);
        _a.scale(1, _s.guardContainer);
        _a.depth(-1000000, _s.guardContainer);
        _a.interactable(false, _s.guardContainer);
        // Keep the transient cell out of the persistent container registry.
        var _list = variable_global_get("__CONTAINER__LIST");
        var _at = ds_list_find_index(_list, _s.guardContainer);
        if (_at >= 0) ds_list_delete(_list, _at);
    }
    // Center the stock 20px cell under the pointer. The getter subtracts a 12px title offset.
    var _x = variable_global_get("__MOUSE_WINDOW_X__");
    var _y = variable_global_get("__MOUSE_WINDOW_Y__");
    _a.position(_x - 10, _y - 22, _s.guardContainer);
    JEI_OpenGuard(_s.guardContainer, true);
}

function JEI_PointerGameplayKeys() {
    return ["__K_USE_ITEM", "__K_USE_ITEM_PRESSED", "__K_USE_ITEM_RELEASED", "__K_USE_ITEM_ALT", "__K_USE_ITEM_ALT_PRESSED", "__K_USE_ITEM_ALT_RELEASED",
        "__K_INTERACT_PRESSED", "__K_DROP_ITEM_PRESSED", "__K_SELECT_ITEM_LEFT_PRESSED", "__K_SELECT_ITEM_RIGHT_PRESSED",
        "__K_INVENTORY_PICKUP_ITEM_PRESSED", "__K_INVENTORY_PICKUP_ITEM_RELEASED", "__K_INVENTORY_DROP_ITEM_PRESSED"];
}

function JEI_GameplayKeys() {
    return array_concat(JEI_PointerGameplayKeys(), [
        "__K_LEFT", "__K_RIGHT", "__K_UP", "__K_DOWN", "__K_DASH_PRESSED", "__K_HOOK_PRESSED", "__K_MOUNT_PRESSED",
        "__K_QUICK_HEAL_HP_PRESSED", "__K_QUICK_HEAL_MP_PRESSED", "__K_QUICK_BUFF", "__K_QUICK_TORCH_PRESSED"]);
}

function JEI_ResetCapture(_s) {
    _s.dragTarget = "";
    _s.captureLeft = false;
    _s.captureRight = false;
    _s.frameCapture = false;
}

function JEI_ConsumeStorageClickTail(_s) {
    if (!_s.storageClick) return false;
    // Mouse clear suppresses held state, but the physical release is still reported.
    if (mouse_check_button_pressed(mb_left)) { _s.storageClick = false; return false; }
    if (mouse_check_button_released(mb_left)) {
        io_clear();
        _s.storageClick = false;
        JEI_BlockPointerGameplay();
        return true;
    }
    return false;
}

function JEI_BlockPointerGameplay() {
    JEI_ClearActions(JEI_PointerGameplayKeys());
}

function JEI_CaptureGameplay(_s, _input, _l) {
    if (!_input.focused) { JEI_ResetCapture(_s); return false; }
    var _inside = JEI_UICaptureArea(_s, _l, _input.x, _input.y);
    var _captured = _inside || _s.searchFocused || _s.binding != "" || _s.dragTarget != "" || _s.captureLeft || _s.captureRight;
    if (_inside && _input.leftPressed) _s.captureLeft = true;
    if (_inside && _input.rightPressed) _s.captureRight = true;
    if (!_input.leftDown) _s.captureLeft = false;
    if (!_input.rightDown) _s.captureRight = false;
    if (_captured) JEI_BlockPointerGameplay();
    _s.frameCapture = _captured;
    return _captured;
}

function JEI_BlockEditingKeys() {
    var _keys = array_concat(JEI_GameplayKeys(), ["__K_INVENTORY_PRESSED", "__K_PAUSE_PRESSED", "__K_CANCEL_PRESSED", "__K_MAP_PRESSED", "__K_CODEX_PRESSED"]);
    JEI_ClearActions(_keys);
}

function JEI_ConsumeKey(_key) { keyboard_clear(_key); JEI_BlockEditingKeys(); }

function JEI_OpenShortcut(_s, _item, _mode, _origin = undefined) {
    _s.lookupOrigin = _origin;
    if (!_s.catalogReady && is_struct(_s.catalogJob)) _s.pendingCatalogShortcut = {item:_item, mode:_mode};
    else JEI_Select(_s, _item, _mode);
    JEI_ConsumeKey(_mode == "uses" ? _s.settings.bindings.uses.key : _s.settings.bindings.recipes.key);
}

function JEI_SearchCursorInput(_s, _input) {
    var _keys = [vk_left, vk_right, vk_home, vk_end, vk_delete];
    var _key = -1; var _now = get_timer();
    for (var _i = 0; _i < array_length(_keys); _i++) if (JEI_KeyPressed(_input, _keys[_i])) { _key = _keys[_i]; break; }
    if (_key >= 0) { _s.searchRepeatKey = _key; _s.searchRepeatAt = _now + 350000; }
    else if (_s.searchRepeatKey >= 0 && keyboard_check(_s.searchRepeatKey)) {
        if (_now < _s.searchRepeatAt) return;
        _key = _s.searchRepeatKey; _s.searchRepeatAt = _now + 50000;
    } else { _s.searchRepeatKey = -1; return; }
    var _cursor = _s.searchCursor; var _length = string_length(_s.search);
    if (_key == vk_left) _cursor = max(0, _cursor - 1);
    if (_key == vk_right) _cursor = min(_length, _cursor + 1);
    if (_key == vk_home) _cursor = 0;
    if (_key == vk_end) _cursor = _length;
    if (_key == vk_delete && _cursor < _length) {
        _s.search = string_delete(_s.search, _cursor + 1, 1);
        JEI_RequestSearch(_s); JEI_SetSearchCaret(_s, _cursor);
    } else if (_cursor != _s.searchCursor) JEI_SetSearchCaret(_s, _cursor);
    JEI_BlockEditingKeys();
}

function JEI_InventoryPressed() {
    return variable_global_exists("__K_INVENTORY_PRESSED") && variable_global_get("__K_INVENTORY_PRESSED");
}

function JEI_SearchSelectionInput(_s, _input) {
    if (_input.ctrl && !_input.alt && JEI_KeyPressed(_input, ord("A"))) {
        JEI_SetSearchCaret(_s, string_length(_s.search), true);
        _s.searchRepeatKey = -1;
        JEI_ConsumeKey(ord("A"));
        return true;
    }
    if (!_s.searchAllSelected) return false;
    var _key = -1;
    if (_input.ctrl && !_input.alt) {
        if (JEI_KeyPressed(_input, ord("C"))) _key = ord("C");
        else if (JEI_KeyPressed(_input, ord("X"))) _key = ord("X");
        if (_key >= 0) {
            var _copy = JEI_Runtime().copyText;
            _copy(_s.search);
            if (_key == ord("X")) JEI_SearchEdit(_s, "");
        }
    }
    if (_key < 0 && (JEI_KeyPressed(_input, vk_backspace) || JEI_KeyPressed(_input, vk_delete))) {
        _key = JEI_KeyPressed(_input, vk_backspace) ? vk_backspace : vk_delete;
        JEI_SearchEdit(_s, "");
    }
    if (_key < 0 && (JEI_KeyPressed(_input, vk_left) || JEI_KeyPressed(_input, vk_home))) {
        _key = JEI_KeyPressed(_input, vk_left) ? vk_left : vk_home;
        JEI_SetSearchCaret(_s, 0);
    }
    if (_key < 0 && (JEI_KeyPressed(_input, vk_right) || JEI_KeyPressed(_input, vk_end))) {
        _key = JEI_KeyPressed(_input, vk_right) ? vk_right : vk_end;
        JEI_SetSearchCaret(_s, string_length(_s.search));
    }
    if (_key < 0) return false;
    _s.searchRepeatKey = -1;
    JEI_ConsumeKey(_key);
    return true;
}

function JEI_CloseInventory(_s) {
    var _close = JEI_Runtime().closeInventory;
    _close();
    JEI_SyncInventory(_s, false);
    JEI_UpdatePause(_s, false, true, false);
    JEI_BlockEditingKeys();
}

function JEI_Keyboard(_s, _input, _l) {
    if (!_input.focused) { if (_s.searchFocused) JEI_StopSearch(_s); _s.binding = ""; return; }
    if (_s.binding != "") {
        JEI_BlockEditingKeys();
        if (JEI_KeyPressed(_input, vk_escape)) { _s.binding = ""; _s.bindingNotice = ""; JEI_ConsumeKey(vk_escape); return; }
        for (var _key = 8; _key <= 222; _key++) {
            if (_key == 16 || _key == 17 || _key == 18 || _key >= 160 && _key <= 165) continue;
            if (!JEI_KeyPressed(_input, _key)) continue;
            var _b = {key: _key, ctrl: _input.ctrl, shift: _input.shift, alt: _input.alt};
            if (JEI_AssignBinding(_s, _s.binding, _b)) JEI_SaveSettings(_s);
            JEI_ConsumeKey(_key); break;
        }
        return;
    }
    if (_s.searchFocused) {
        JEI_BlockEditingKeys();
        var _cooking = JEI_CookingEditorActive(_s);
        if (JEI_SearchInputExists(_s) || _cooking) {
            JEI_SyncSearch(_s);
        } else { JEI_StopSearch(_s); return; }
        // Candidate selection and cancellation belong to the IME while composing.
        // The inline widget sets the same native flag to request IME while focused.
        if (!_cooking && JEI_IMEComposing()) { _s.searchRepeatKey = -1; return; }
        if (JEI_KeyPressed(_input, vk_escape)) { JEI_StopSearch(_s); _s.detailOpen = false; JEI_ConsumeKey(vk_escape); return; }
        if (_cooking && _input.ctrl && !_input.alt && JEI_KeyPressed(_input, ord("V"))) {
            if (clipboard_has_text()) {
                var _prefix = _s.searchAllSelected ? "" : string_copy(_s.search, 1, _s.searchCursor);
                var _newText = string_copy(_prefix + clipboard_get_text(), 1, 256 - string_length(_s.searchTail));
                JEI_CookingEditorUpdate(_s.cookingEditor.widget, _newText);
                JEI_SyncSearch(_s);
            }
            JEI_ConsumeKey(ord("V"));
            return;
        }
        if (JEI_SearchSelectionInput(_s, _input)) return;
        if (JEI_KeyPressed(_input, vk_up) || JEI_KeyPressed(_input, vk_down)) {
            var _delta = JEI_KeyPressed(_input, vk_up) ? -1 : 1;
            var _count = array_length(_s.searchHistory);
            if (_count > 0) {
                _s.searchHistoryAt = clamp(_s.searchHistoryAt + _delta, 0, _count);
                JEI_SearchEdit(_s, _s.searchHistoryAt < _count ? _s.searchHistory[_s.searchHistoryAt] : "");
            }
            JEI_ConsumeKey(_delta < 0 ? vk_up : vk_down);
        }
        JEI_SearchCursorInput(_s, _input);
        return;
    }
    if (_s.configOpen) {
        if (JEI_KeyPressed(_input, vk_escape) || variable_global_get("__K_CANCEL_PRESSED")) {
            JEI_CloseConfig(_s);
            JEI_ConsumeKey(vk_escape);
        } else if (JEI_InventoryPressed()) {
            JEI_CloseInventory(_s);
        } else if (JEI_KeyAction(_s, "search", _input)) {
            JEI_CloseConfig(_s);
            JEI_ConsumeKey(_s.settings.bindings.search.key);
            JEI_StartSearch(_s);
        } else JEI_BlockEditingKeys();
        return;
    }
    if (_s.detailOpen && JEI_KeyPressed(_input, vk_escape)) {
        _s.detailOpen = false;
        _s.dragTarget = "";
        _s.ingredientPicker = undefined;
        JEI_ConsumeKey(vk_escape);
        return;
    }
    if (_l.storageModal || (_l.cookingModal && _s.detailOpen)) {
        JEI_BlockEditingKeys();
        keyboard_clear(vk_tab);
        keyboard_clear(vk_enter);
    }
    if (!_l.storageModal && JEI_KeyAction(_s, "overlay", _input)) {
        _s.settings.overlayEnabled = !_s.settings.overlayEnabled;
        _s.open = _s.settings.overlayEnabled;
        if (!_s.open) JEI_ClosePanel(_s);
        JEI_SaveSettings(_s);
        JEI_ConsumeKey(_s.settings.bindings.overlay.key); return;
    }
    if (!_l.storageModal && !_l.cookingModal && _s.pauseOwned && (JEI_KeyPressed(_input, vk_escape) || JEI_InventoryPressed())) {
        if (JEI_KeyPressed(_input, vk_escape)) keyboard_clear(vk_escape);
        JEI_CloseInventory(_s);
        return;
    }
    if (_s.open && JEI_KeyAction(_s, "search", _input)) {
        JEI_ConsumeKey(_s.settings.bindings.search.key); JEI_StartSearch(_s); return;
    }
    if (variable_global_exists("__TinkerlandsStorageAPI")) {
        var _storage = variable_global_get("__TinkerlandsStorageAPI");
        if (!_l.storageModal && variable_struct_exists(_storage, "searchActive") && _storage.searchActive()) return;
    }
    var _recipeKey = JEI_KeyAction(_s, "recipes", _input);
    var _uses = JEI_KeyAction(_s, "uses", _input);
    var _hover = JEI_GridItem(_s, _l, _input.x, _input.y);
    var _origin = undefined;
    if (_s.detailOpen && JEI_Hit(_l.popup, _input.x, _input.y)) {
        _hover = -1;
        if (is_undefined(_l.recipeViewport) || JEI_Hit(_l.recipeViewport, _input.x, _input.y)) {
            JEI_TrackIngredientHover(_s, _l, _input.x, _input.y);
            _hover = JEI_MaterialItem(_s, _l, _input.x, _input.y);
            if ((_recipeKey || _uses) && _l.variants > 0 && JEI_Hit(_l.stationSlot, _input.x, _input.y))
                _hover = _l.stationItem;
        }
        _origin = _s.lookupOrigin;
    }
    if ((_recipeKey || _uses) && _hover < 0 && !JEI_UICaptureArea(_s, _l, _input.x, _input.y)) {
        _origin = [_input.x / _l.gw, _input.y / _l.gh];
        _hover = JEI_StorageHoveredItem(_input.x, _input.y);
        if (_hover < 0) {
            var _fn = JEI_Runtime().hoveredItem; _hover = _fn();
            if (_hover < 0) _s.nativeSlotShortcut = {mode:_uses ? "uses" : "recipes", origin:_origin};
        }
    }
    if (_hover >= 0 && (_recipeKey || _uses)) {
        JEI_OpenShortcut(_s, _hover, _uses ? "uses" : "recipes", _origin);
    } else if (JEI_KeyAction(_s, "previous", _input) || JEI_KeyAction(_s, "next", _input)) {
        var _prev = JEI_KeyAction(_s, "previous", _input); var _delta = _prev ? -1 : 1;
        if (_s.detailOpen && JEI_Hit(_l.popup, _input.x, _input.y)) JEI_ChangeDetailPage(_s, _l, _delta);
        else if (_s.open) _s.page = JEI_PageIndex(_s.page, _delta, _l.pages);
        else return;
        JEI_ConsumeKey(_prev ? _s.settings.bindings.previous.key : _s.settings.bindings.next.key);
    } else if (_s.developer && _s.detailOpen && _l.variants > 0 && JEI_Hit(_l.popup, _input.x, _input.y) &&
        JEI_KeyAction(_s, "copy_recipe", _input)) {
        var _text = JEI_RecipeIdText(_l.recipe);
        if (_text == "") return;
        var _copy = JEI_Runtime().copyText;
        _copy(_text);
        _s.recipeCopyNotice = {id:_text, recipe:_l.recipe, expiresAt:get_timer() + 2000000};
        JEI_ConsumeKey(_s.settings.bindings.copy_recipe.key);
    }
}
