// "open" tracks the sidebar. A native slot shortcut can open just the detail.
function JEI_PanelVisible(_s) { return _s.open || _s.detailOpen; }

function JEI_UICaptureArea(_s, _l, _x, _y) {
    if (!JEI_PanelVisible(_s)) return false;
    var _picker = _s.ingredientPicker;
    if (is_struct(_picker) && _l.variants > 0 && _picker.recipe == _l.recipe && JEI_Hit(_picker.rect, _x, _y)) return true;
    // Keep native HUD controls available outside the settings panel.
    if (_s.configOpen && JEI_Hit(_l.popup, _x, _y)) return true;
    if (!_s.configOpen && _s.detailOpen && JEI_Hit(_l.popup, _x, _y)) return true;
    return _s.open && JEI_Hit(_l.sidebar, _x, _y) && !JEI_CatalogExcludedPoint(_l, _x, _y);
}

function JEI_GridItem(_s, _l, _x, _y) {
    if (!_s.open || !JEI_Hit(_l.grid, _x, _y)) return -1;
    if (!is_undefined(_l.catalogSlots)) {
        var _map = _l.catalogExclusionMap;
        var _index = floor((_y - _map.top) / _l.slot) * _l.cols + floor((_x - _l.grid[0]) / _l.slot);
        if (_index < 0 || _index >= array_length(_map.ordinals) || _map.ordinals[_index] < 0) return -1;
        var _itemIndex = _s.page * _l.capacity + _map.ordinals[_index];
        return _itemIndex < array_length(_s.filtered) ? _s.filtered[_itemIndex] : -1;
    }
    var _col = min(_l.cols - 1, floor((_x - _l.grid[0]) / _l.slot));
    var _row = min(_l.rows - 1, floor((_y - _l.grid[1]) / _l.slot));
    var _at = _s.page * _l.capacity + _row * _l.cols + _col;
    return _at < array_length(_s.filtered) ? _s.filtered[_at] : -1;
}

function JEI_MaterialItem(_s, _l, _x, _y) {
    if (!_s.detailOpen) return -1;
    var _slots = array_length(_l.cubeSlots) > 0 ? _l.cubeSlots : _l.materialSlots;
    for (var _i = 0; _i < array_length(_slots); _i++) if (JEI_Hit(_slots[_i].rect, _x, _y)) return _slots[_i].id;
    if (JEI_Hit(_l.outputSlot, _x, _y)) return _l.outputItem;
    return -1;
}

function JEI_HoverMaterialSlot(_l, _x, _y) {
    if (!is_undefined(_l.recipeViewport) && !JEI_Hit(_l.recipeViewport, _x, _y)) return undefined;
    for (var _i = 0; _i < array_length(_l.materialSlots); _i++) {
        var _slot = _l.materialSlots[_i];
        if (JEI_Hit(_slot.rect, _x, _y)) return _slot;
    }
    return undefined;
}

function JEI_TrackIngredientHover(_s, _l, _x, _y) {
    var _slot = JEI_HoverMaterialSlot(_l, _x, _y);
    if (is_undefined(_slot) || _slot.alternatives < 2) {
        _s.ingredientHold = undefined;
        return;
    }
    var _hold = _s.ingredientHold;
    if (!is_struct(_hold) || _hold.recipe != _l.recipe || _hold.group != _slot.group) {
        // The last painted icon is the one the player moved onto, even at a cycle boundary.
        var _paint = _s.ingredientPaint;
        var _tick = is_struct(_paint) && _paint.recipe == _l.recipe ? _paint.tick : _l.ingredientTick;
        _hold = {recipe: _l.recipe, group: _slot.group, tick: _tick};
        _s.ingredientHold = _hold;
    }
    _slot.id = _slot.ids[_hold.tick mod _slot.alternatives];
}

function JEI_UpdateIngredientPicker(_s, _l, _input) {
    if (!_input.shift) _s.ingredientPickerAwaitRelease = false;
    if (!_input.focused || !_input.shift || !_s.detailOpen || _s.searchFocused || _s.configOpen ||
        _s.ingredientPickerAwaitRelease || _l.variants == 0) {
        _s.ingredientPicker = undefined;
        return;
    }
    var _old = _s.ingredientPicker;
    if (is_struct(_old) && _old.recipe == _l.recipe && _old.gw == _l.gw && _old.gh == _l.gh) return;
    _s.ingredientPicker = undefined;
    var _slot = JEI_HoverMaterialSlot(_l, _input.x, _input.y);
    if (is_undefined(_slot) || _slot.alternatives < 2) return;
    var _z = _l.z;
    var _cols = min(7, _slot.alternatives);
    var _rows = min(4, ceil(_slot.alternatives / _cols));
    var _cell = 46 * _z;
    var _w = _cols * _cell + 16 * _z;
    var _h = _rows * _cell + 70 * _z;
    var _x = clamp(_slot.rect[0], 4 * _z, _l.gw - _w - 4 * _z);
    var _y = _slot.rect[3] + 5 * _z;
    if (_y + _h > _l.gh - 4 * _z) _y = _slot.rect[1] - _h - 5 * _z;
    _y = max(4 * _z, _y);
    _s.ingredientPicker = {recipe:_l.recipe, ids:_slot.ids, gw:_l.gw, gh:_l.gh,
        rect:JEI_Rect(_x, _y, _w, _h), cell:_cell, cols:_cols, rows:_rows, page:0};
}

function JEI_IngredientPickerCell(_picker, _z, _index) {
    return JEI_Rect(_picker.rect[0] + 8 * _z + (_index mod _picker.cols) * _picker.cell,
        _picker.rect[1] + 32 * _z + (_index div _picker.cols) * _picker.cell,
        _picker.cell, _picker.cell);
}

function JEI_IngredientPickerItem(_picker, _z, _x, _y) {
    var _size = _picker.cols * _picker.rows;
    for (var _i = 0; _i < _size; _i++) {
        var _at = _picker.page * _size + _i;
        if (_at >= array_length(_picker.ids)) break;
        if (JEI_Hit(JEI_IngredientPickerCell(_picker, _z, _i), _x, _y)) return _picker.ids[_at];
    }
    return -1;
}

function JEI_KeyPressed(_input, _key) {
    if (!variable_struct_exists(_input, "pressed")) return false;
    for (var _i = 0; _i < array_length(_input.pressed); _i++) if (_input.pressed[_i] == _key) return true;
    return false;
}

function JEI_ReadInput(_s) {
    var _pressed = [];
    if (_s.binding != "") {
        for (var _key = 8; _key <= 222; _key++) if (keyboard_check_pressed(_key)) array_push(_pressed, _key);
    } else {
        var _keys = [vk_escape, vk_up, vk_down, vk_left, vk_right, vk_home, vk_end, vk_delete]; var _names = JEI_BindingNames();
        for (var _i = 0; _i < array_length(_names); _i++) array_push(_keys, variable_struct_get(_s.settings.bindings, _names[_i]).key);
        if (_s.searchFocused) {
            array_push(_keys, ord("A"));
            if (is_struct(_s.cookingEditor)) array_push(_keys, ord("V"));
            if (_s.searchAllSelected) array_push(_keys, vk_backspace, ord("C"), ord("X"));
        }
        for (var _i = 0; _i < array_length(_keys); _i++) if (keyboard_check_pressed(_keys[_i])) array_push(_pressed, _keys[_i]);
    }
    var _hasFocus = JEI_Runtime().windowFocused;
    return {x: device_mouse_x_to_gui(0), y: device_mouse_y_to_gui(0),
        leftPressed: mouse_check_button_pressed(mb_left), leftDown: mouse_check_button(mb_left),
        rightPressed: mouse_check_button_pressed(mb_right), rightDown: mouse_check_button(mb_right),
        wheel: mouse_wheel_down() - mouse_wheel_up(), ctrl: keyboard_check(vk_control),
        shift: keyboard_check(vk_shift), alt: keyboard_check(vk_alt), focused: _hasFocus(), pressed: _pressed};
}

function JEI_ClosePanel(_s) {
    if (_s.searchFocused) JEI_StopSearch(_s);
    _s.open = false;
    _s.pendingCatalogShortcut = undefined;
    _s.lookupOrigin = undefined;
    _s.detailOpen = false;
    _s.ingredientPicker = undefined;
    JEI_CloseConfig(_s);
    _s.dragTarget = "";
    _s.hover = -1;
}

function JEI_PageIndex(_page, _delta, _pages) {
    return (((_page + _delta) mod _pages) + _pages) mod _pages;
}

function JEI_ChangeDetailPage(_s, _l, _delta) {
    _s.paintLayout = undefined;
    _s.cookingFillNotice = "";
    if (_l.variants == 0) {
        JEI_ScrollSources(_s, _l, _delta * _l.sourceRowLimit);
    } else if (_l.variants > 1) {
        var _new = JEI_PageIndex(_s.variant, _delta, _l.variants);
        if (_new != _s.variant) { _s.variant = _new; _s.detailPage = 0; JEI_RecipeRows(_s); }
    } else if (_l.detailPages > 1) _s.detailPage = JEI_PageIndex(_s.detailPage, _delta, _l.detailPages);
    else if (!is_undefined(_l.recipeViewport)) JEI_ScrollSources(_s, _l, _delta);
}

function JEI_ScrollSources(_s, _l, _delta) {
    _s.paintLayout = undefined;
    _s.sourceOffset = clamp(_s.sourceOffset + _delta, 0, _l.sourceMaxOffset);
}

function JEI_Frame(_s, _input, _gw, _gh, _l = undefined) {
    _s.paintLayout = undefined;
    var _action = {capture: false, search: false, give: -1, amount: 0, transfer: false, ingredientPicked: false};
    if (!JEI_PanelVisible(_s)) return _action;
    if (is_undefined(_l)) _l = JEI_Layout(_s, _gw, _gh);
    _s.pointerX = _input.x; _s.pointerY = _input.y; _s.hover = -1;
    if (!_input.focused || !_s.configOpen || !_input.leftDown) _s.configScrollDrag = undefined;
    if (!_input.focused) { _s.dragTarget = ""; return _action; }
    var _picker = _s.ingredientPicker;
    if (is_struct(_picker) && _l.variants > 0 && _picker.recipe == _l.recipe && JEI_Hit(_picker.rect, _input.x, _input.y)) {
        _action.capture = true;
        var _pages = ceil(array_length(_picker.ids) / (_picker.cols * _picker.rows));
        if (_input.wheel != 0) _picker.page = clamp(_picker.page + _input.wheel, 0, _pages - 1);
        if (_input.leftPressed) {
            var _id = JEI_IngredientPickerItem(_picker, _l.z, _input.x, _input.y);
            if (_id >= 0) {
                _action.ingredientPicked = true;
                _s.ingredientPickerAwaitRelease = true;
                JEI_Select(_s, _id, "recipes");
            }
        }
        return _action;
    }
    JEI_TrackIngredientHover(_s, _l, _input.x, _input.y);
    _action.capture = JEI_UICaptureArea(_s, _l, _input.x, _input.y);
    if (_s.dragTarget == "panel") {
        _action.capture = true;
        if (!_input.leftDown) { _s.dragTarget = ""; return _action; }
        _s.positioned = true;
        _s.lookupOrigin = undefined;
        _s.x = clamp(_input.x - _s.offsetX, _l.minX, _l.maxX);
        _s.y = clamp(_input.y - _s.offsetY, _l.minY, _l.maxY);
        return _action;
    }
    if (_s.configOpen) {
        if ((!_input.leftPressed && !_input.rightPressed) || JEI_Hit(_l.popup, _input.x, _input.y) ||
            !is_undefined(_s.configScrollDrag)) {
            JEI_ConfigClick(_s, _l, _input);
            return _action;
        }
        if (_input.leftPressed && JEI_Hit(_l.toggle, _input.x, _input.y)) {
            JEI_ToolbarAction(_s, _input);
            return _action;
        }
        JEI_CloseConfig(_s);
        // The sidebar is already visible. Route the original press once, without
        // testing it against a detail panel just revealed underneath settings.
        if (!_action.capture) return _action;
    }
    var _insideDetail = _s.detailOpen && JEI_Hit(_l.popup, _input.x, _input.y);
    if (!_s.open && !_insideDetail) return _action;
    var _insideContent = _insideDetail && (is_undefined(_l.recipeViewport) || JEI_Hit(_l.recipeViewport, _input.x, _input.y));
    if (_input.leftPressed || _input.rightPressed) {
        if (_s.searchFocused && !JEI_Hit(_l.search, _input.x, _input.y)) JEI_StopSearch(_s);
    }
    if ((_insideDetail && (_l.storageModal || _l.cookingTransfer) || _insideContent) && _input.leftPressed && JEI_Hit(_l.transfer, _input.x, _input.y)) {
        _action.transfer = _l.storageModal ? _l.storageSelect : !_l.cookingTransfer || _l.cookingStatus == "";
        return _action;
    }
    if (_input.wheel != 0) {
        if (_insideDetail) {
            if (_l.variants == 0 || _l.sourceMaxOffset > 0) JEI_ScrollSources(_s, _l, _input.wheel);
            else JEI_ChangeDetailPage(_s, _l, _input.wheel);
        }
        else if (JEI_Hit(_l.sidebar, _input.x, _input.y) && !JEI_CatalogExcludedPoint(_l, _input.x, _input.y))
            _s.page = JEI_PageIndex(_s.page, _input.wheel, _l.pages);
    }
    var _gridItem = _insideDetail ? -1 : JEI_GridItem(_s, _l, _input.x, _input.y);
    if (_gridItem >= 0 && (_input.leftPressed || _input.rightPressed)) _s.lookupOrigin = undefined;
    var _material = _insideContent ? JEI_MaterialItem(_s, _l, _input.x, _input.y) : -1;
    _s.hover = max(_gridItem, _material);
    if (JEI_Hit(_l.search, _input.x, _input.y)) {
        if (_input.rightPressed) { JEI_SearchEdit(_s, ""); _s.searchHistoryAt = array_length(_s.searchHistory); }
        if (_input.leftPressed) _action.search = true;
        return _action;
    }
    if (_input.leftPressed) {
        var _headerPaging = _insideContent && _l.variants > 1;
        if (_insideContent) for (var _i = 0; _i < array_length(_l.sourceGroups); _i++) {
            var _group = _l.sourceGroups[_i];
            if (!JEI_Hit(_group.rect, _input.x, _input.y)) continue;
            if (_group.expanded) variable_struct_remove(_s.sourceExpanded, _group.kind);
            else variable_struct_set(_s.sourceExpanded, _group.kind, true);
            _s.sourceEntries = undefined;
            return _action;
        }
        if (JEI_Hit(_l.toggle, _input.x, _input.y)) JEI_ToolbarAction(_s, _input);
        else if (_insideContent && JEI_Hit(_l.category, _input.x, _input.y) && _l.variants > 0) {
            var _r = JEI_ViewRecipes(_s)[_s.variant];
            JEI_Select(_s, _s.selected, "category", JEI_CategoryKey(_r), JEI_StationItem(_r));
        } else if (_headerPaging && JEI_Hit(_l.recipePrevious, _input.x, _input.y)) JEI_ChangeDetailPage(_s, _l, -1);
        else if (_headerPaging && JEI_Hit(_l.recipeNext, _input.x, _input.y)) JEI_ChangeDetailPage(_s, _l, 1);
        else if (_insideContent && _l.detailPages > 1 && JEI_Hit(_l.materialPrevious, _input.x, _input.y)) _s.detailPage = JEI_PageIndex(_s.detailPage, -1, _l.detailPages);
        else if (_insideContent && _l.detailPages > 1 && JEI_Hit(_l.materialNext, _input.x, _input.y)) _s.detailPage = JEI_PageIndex(_s.detailPage, 1, _l.detailPages);
        else if (_insideDetail && JEI_Hit(_l.header, _input.x, _input.y)) {
            _s.dragTarget = "panel"; _s.offsetX = _input.x - _l.popup[0]; _s.offsetY = _input.y - _l.popup[1];
        } else if (JEI_Hit(_l.previous, _input.x, _input.y)) _s.page = JEI_PageIndex(_s.page, -1, _l.pages);
        else if (JEI_Hit(_l.next, _input.x, _input.y)) _s.page = JEI_PageIndex(_s.page, 1, _l.pages);
        else if (_material >= 0) JEI_Select(_s, _material);
        else if (_gridItem >= 0) {
            if (_s.editCatalog && _input.ctrl) JEI_ToggleUserHidden(_s, _gridItem);
            else if (JEI_CanGive(_s, _gridItem)) { _action.give = _gridItem; _action.amount = _input.shift ? max(1, JEI_ItemRow(_gridItem)[6]) : 1; }
            else { JEI_RememberSearch(_s); JEI_Select(_s, _gridItem); }
        }
    }
    if (_input.rightPressed && _s.hover >= 0) {
        if (_gridItem >= 0 && JEI_CanGive(_s, _gridItem)) { _action.give = _gridItem; _action.amount = _input.shift ? max(1, JEI_ItemRow(_gridItem)[6]) : 1; }
        else JEI_Select(_s, _s.hover, "uses");
    }
    return _action;
}
