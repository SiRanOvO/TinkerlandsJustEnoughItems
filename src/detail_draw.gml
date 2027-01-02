function JEI_StationItem(_recipe) {
    if (_recipe.provider == "cube") return JEI_NativeItemIndex("transmute_cube");
    if (variable_struct_exists(_recipe, "nativeCookingStationItem")) return _recipe.nativeCookingStationItem;
    var _db = JEI_AcquisitionDB("INTERACTABLE");
    var _row = JEI_AcquisitionRecord(_db, _recipe.station);
    return JEI_NativeItemIndex(JEI_AcquisitionField(_db, _row, "item"));
}

function JEI_DrawSourceRows(_s, _l, _ink, _muted) {
    var _z = _l.z;
    var _v = _l.lineScale;
    var _primary = _l.variants == 0;
    var _groupScale = (_primary ? 2.05 : 1.85) * _v * _s.settings.font;
    for (var _i = 0; _i < array_length(_l.sourceGroups); _i++) {
        var _group = _l.sourceGroups[_i]; var _gr = _group.rect;
        var _arrow = asset_get_index(_group.expanded ? "sprGUIIngameArrowDown" : "sprGUIIngameArrowRight");
        var _hover = JEI_Hit(_gr, _s.pointerX, _s.pointerY);
        if (_hover) JEI_Fill(_gr, make_color_rgb(117, 99, 139), 0.36);
        JEI_SpriteIcon(_arrow, _gr[0] + 16 * _z, _gr[1] + 24 * _v, 15 * _v);
        JEI_UILabel(_gr[0] + 33 * _z, _gr[1] + 24 * _v, JEI_Text(_group.kind), _groupScale, 4, _primary || _hover ? _ink : _muted);
    }
    var _sourceScale = JEI_ReadingScale(2.1 * _v * _s.settings.font);
    var _chanceScale = JEI_ReadingScale(1.7 * _v * _s.settings.font);
    for (var _i = 0; _i < array_length(_l.sourceSlots); _i++) {
        var _entry = _l.sourceSlots[_i]; var _source = _entry.source; var _sr = _entry.rect;
        JEI_SpriteIcon(_source.sprite, _sr[0] + 43 * _z, _sr[1] + 25 * _v, 34 * _z);
        var _nameX = _sr[0] + 66 * _z;
        var _sourceWidth = _sr[2] - _nameX - 12 * _z;
        var _nameFont = variable_struct_exists(_source, "uiLabel") ? JEI_UIFont(_source.name) : "";
        var _nameWidth = JEI_TextWidth(_source.name, _sourceScale, _nameFont);
        if (variable_struct_exists(_source, "baseDropChance")) {
            var _percent = string_format(_source.baseDropChance * 100, 0, 4);
            while (string_char_at(_percent, string_length(_percent)) == "0")
                _percent = string_delete(_percent, string_length(_percent), 1);
            if (string_char_at(_percent, string_length(_percent)) == ".")
                _percent = string_delete(_percent, string_length(_percent), 1);
            var _chance = JEI_Text("source_base_drop_chance") + _percent + "%";
            var _chanceFont = JEI_UIFont(_chance);
            var _chanceWidth = JEI_TextWidth(_chance, _chanceScale, _chanceFont);
            var _gap = 18 * _z;
            _sourceWidth -= _chanceWidth + _gap;
            var _chanceX = _nameX + min(_nameWidth, _sourceWidth) + _gap;
            JEI_PanelLabel(_chanceX, _sr[1] + 25 * _v, _chance, _chanceScale, 4, _primary ? _ink : _muted, _chanceFont);
        }
        if (_nameWidth <= _sourceWidth)
            JEI_PanelLabel(_nameX, _sr[1] + 25 * _v, _source.name, _sourceScale, 4, _ink, _nameFont);
        else JEI_PanelText(_nameX, _sr[1] + 15 * _v, _source.name, _sourceScale, _sourceWidth, 2, 4, _ink, _nameFont);
        if (JEI_Hit(_sr, _s.pointerX, _s.pointerY) &&
            (is_undefined(_l.recipeViewport) || JEI_Hit(_l.recipeViewport, _s.pointerX, _s.pointerY))) _l.hoverSource = _source;
    }
}

function JEI_DrawRecipe(_s, _l, _ink, _muted) {
    JEI_DrawPopupFrame(_s, _l, JEI_Name(_s.selected), _s.selected);
    var _clip = _l.recipeViewport;
    if (is_undefined(_clip)) {
        JEI_DrawRecipeContent(_s, _l, _ink, _muted);
    } else {
        var _previousClip = gpu_get_scissor();
        var _setClip = JEI_NativeFunction("gpu_set_scissor_corrected");
        _setClip(_clip[0], _clip[1], _clip[2] - _clip[0], _clip[3] - _clip[1]);
        JEI_DrawRecipeContent(_s, _l, _ink, _muted);
        gpu_set_scissor(_previousClip);
    }
    if (!is_undefined(_l.notesY)) {
        var _z = _l.z;
        var _x = _l.popup[0] + 26 * _z;
        JEI_Fill(JEI_Rect(_x, _l.notesY, 596 * _z, max(1, _z)), make_color_rgb(99, 83, 122));
        var _tags = _l.tagLayout;
        for (var _i = 0; _i < array_length(_tags.lines); _i++) {
            var _line = _tags.lines[_i];
            JEI_UILabel(_x, _l.notesY + (16 + 24 * _i) * _l.lineScale, _line, _tags.scale, 4, _muted);
        }
        if (!is_undefined(_l.descriptionRect)) {
            var _desc = _l.descriptionLayout; var _dr = _l.descriptionRect;
            for (var _i = 0; _i < array_length(_desc.lines); _i++)
                JEI_PanelLabel(_dr[0], _dr[1] + (12 + 23 * _i) * _l.lineScale, _desc.lines[_i], _desc.scale, 4, _muted, _desc.font);
        }
    }
    if ((_l.storageModal || _l.cookingTransfer) && _l.transfer[2] > 0) JEI_DrawRecipeTransfer(_s, _l, _ink);
}

function JEI_DrawRecipeTransfer(_s, _l, _ink) {
    var _r = _l.transfer;
    var _z = _l.z;
    if (_l.storageModal || _l.cookingTransfer) {
        var _enabled = _l.storageSelect || _l.cookingTransfer && _l.cookingStatus == "";
        var _hover = _enabled && JEI_Hit(_r, _s.pointerX, _s.pointerY);
        var _edge = _enabled ? make_color_rgb(157, 125, 96) : make_color_rgb(84, 70, 99);
        var _face = _hover ? make_color_rgb(103, 77, 76) :
            (_enabled ? make_color_rgb(77, 59, 76) : make_color_rgb(45, 37, 55));
        JEI_Fill(_r, _edge);
        var _inset = max(1, round(2 * _z));
        JEI_Fill([_r[0] + _inset, _r[1] + _inset, _r[2] - _inset, _r[3] - _inset], _face);
        if (!_enabled) _ink = make_color_rgb(137, 120, 152);
    } else JEI_Box(_s, _r, false, _z);
    var _cx = round((_r[0] + _r[2]) / 2);
    var _cy = round((_r[1] + _r[3]) / 2);
    var _arm = max(3, round(8 * _z));
    var _stroke = max(1, round(3 * _z));
    JEI_Fill(JEI_Rect(_cx - _arm, _cy - floor(_stroke / 2), 2 * _arm, _stroke), _ink);
    JEI_Fill(JEI_Rect(_cx - floor(_stroke / 2), _cy - _arm, _stroke, 2 * _arm), _ink);
}

function JEI_DrawRecipeContent(_s, _l, _ink, _muted) {
    var _z = _l.z; var _x = _l.popup[0]; var _y = _l.popup[1];
    var _has = _l.variants > 0;
    var _v = _l.lineScale;
    var _uses = _s.viewMode == "uses";
    var _ry = _has ? _l.recipeY : _y;
    if (_has) {
        var _r = _l.category;
        if (JEI_Hit(_r, _s.pointerX, _s.pointerY)) JEI_Fill(_r, make_color_rgb(117, 99, 139), 0.36);
        var _stationX = _l.stationSlot[0];
        if (_l.stationItem >= 0) {
            JEI_Icon(_l.stationItem, _stationX + 17 * _z, _ry + 103 * _v, 34 * _z);
            _stationX += 41 * _z;
        }
        var _size = 2.12 * _v * _s.settings.font;
        JEI_PanelLabel(_stationX, _ry + 103 * _v, _l.stationName, _size, 4, _ink);
    } else {
        if (!_uses && array_length(JEI_Acquisitions(_s, _s.selected)) > 0) {
            JEI_UILabel(_x + 25 * _z, _y + 103 * _v, JEI_Text("acquisition"), 2.25 * _v * _s.settings.font, 4, _ink);
        }
    }
    if (_l.variants > 1) {
        var _pageText = string(_s.variant + 1) + " / " + string(_l.variants);
        JEI_PanelLabel(_x + 564 * _z, _ry + 103 * _v, _pageText, 1.5 * _z, 5, _ink);
        JEI_Arrow(_l.recipePrevious, -1, true, _s, _z);
        JEI_Arrow(_l.recipeNext, 1, true, _s, _z);
    }
    JEI_DrawSourceRows(_s, _l, _ink, _muted);
    if (!_has) {
        if (array_length(_l.sourceSlots) == 0 && array_length(_l.sourceGroups) == 0) {
            var _notice = JEI_Text(_uses ? "no_uses" : (_s.acquisitionsReady ? "acquisition_unknown" : "loading"));
            JEI_UILabel(_x + 325 * _z, _y + 144 * _v, _notice, 2.12 * _v * _s.settings.font, 5, _muted);
        }
        return;
    }
    var _cube = array_length(_l.cubeSlots) > 0;
    if (_cube) {
        var _housing = asset_get_index("sprGUIIngameCubeContainer");
        JEI_DrawTile(_housing, _l.cubeHousing);
        for (var _i = 0; _i < array_length(_l.cubeSlots); _i++) JEI_DrawSlot(_s, _l.cubeSlots[_i], _l, _ink, true, false);
        var _arrow = asset_get_index("sprGUIIngameArrowRight");
        JEI_SpriteIcon(_arrow, _l.arrowX, _l.flowY, 34 * _z);
    } else {
        for (var _i = 0; _i < array_length(_l.materialSlots); _i++) {
            var _slot = _l.materialSlots[_i];
            JEI_DrawSlot(_s, _slot, _l, _ink);
            if (!_l.storageSelect) continue;
            var _stock = _slot.stockInfo;
            if (is_undefined(_stock) || _stock.recursive > 0 || _stock.assigned >= _stock.needed) continue;
            var _r = _slot.rect;
            var _edge = max(1, round(4 * _z));
            var _rim = max(1, round(2 * _z));
            JEI_Fill([_r[0] + _edge - _rim, _r[3] - 2 * _edge - _rim,
                _r[2] - _edge + _rim, _r[3] - _edge + _rim], make_color_rgb(76,39,51));
            JEI_Fill([_r[0] + _edge, _r[3] - 2 * _edge, _r[2] - _edge, _r[3] - _edge],
                make_color_rgb(244,126,110));
        }
        var _arrow = asset_get_index("sprGUIIngameArrowRight");
        JEI_SpriteIcon(_arrow, _l.arrowX, _l.flowY, 26 * _z);
    }
    JEI_DrawSlot(_s, {rect: _l.outputSlot, id: _l.outputItem, amount: _l.outputAmount}, _l, _ink, false, !_cube);
    if (_cube && _l.outputAmount > 1) JEI_PanelLabel(_l.outputSlot[2] - 5 * _z, _l.outputSlot[3] - 11 * _z, string(_l.outputAmount), 1.85 * _z, 6, _ink);
    if (_l.detailPages > 1) {
        JEI_Arrow(_l.materialPrevious, -1, true, _s, _z);
        JEI_Arrow(_l.materialNext, 1, true, _s, _z);
        JEI_PanelLabel(_x + 190 * _z, (_l.materialPrevious[1] + _l.materialPrevious[3]) / 2,
            string(_s.detailPage + 1) + " / " + string(_l.detailPages), 1.4 * _z, 5, _ink);
    }
    if (!_l.storageModal && !_l.cookingTransfer && _l.transfer[2] > 0) JEI_DrawRecipeTransfer(_s, _l, _ink);
}

function JEI_ConfigRow(_s, _r, _z, _name, _value, _note = "", _valueWidth = 112) {
    var _ink = JEI_PanelInk();
    var _typeZ = max(_z, min(0.6, 1.2 * _z));
    var _mid = (_r[1] + _r[3]) / 2;
    var _hover = JEI_Hit(_r, _s.pointerX, _s.pointerY);
    if (_hover) JEI_Fill(_r, make_color_rgb(113, 93, 136), 0.25);
    // At 640 x 360 the full warning needs the space under the toggle.
    var _stack = _note != "" && _z < 0.65;
    var _nameY = _mid - (_note == "" ? 0 : (_stack ? 12 : 9) * _z);
    var _valueY = _stack ? _nameY : _mid;
    var _button = JEI_Rect(_r[2] - (_valueWidth + 3) * _z, _valueY - 14 * _z, _valueWidth * _z, 28 * _z);
    JEI_Fill(_button, _hover ? make_color_rgb(63, 49, 78) : make_color_rgb(42, 34, 59));
    var _left = _r[0] + 8 * _z;
    var _room = _button[0] - _left - 16 * _z;
    var _nameFont = JEI_UIFont(_name);
    var _nameScale = min(JEI_ReadingScale(1.92 * _typeZ), _room / max(1, JEI_TextWidth(_name, 1, _nameFont)));
    JEI_PanelLabel(_left, _nameY, _name, _nameScale, 4, _ink, _nameFont);
    if (_note != "") {
        var _noteFont = JEI_UIFont(_note);
        var _noteRoom = _stack ? _r[2] - _left - 8 * _z : _room;
        var _noteScale = min(JEI_ReadingScale(1.5 * _typeZ), _noteRoom / max(1, JEI_TextWidth(_note, 1, _noteFont)));
        JEI_PanelLabel(_left, _mid + (_stack ? 14 : 13) * _z, _note, _noteScale, 4, make_color_rgb(211, 199, 226), _noteFont);
    }
    var _valueFont = JEI_UIFont(_value);
    var _scale = min(JEI_ReadingScale(1.63 * _typeZ), (_valueWidth - 14) * _z / max(1, JEI_TextWidth(_value, 1, _valueFont)));
    JEI_PanelLabel((_button[0] + _button[2]) / 2, _valueY, _value, _scale, 5, _ink, _valueFont);
}

function JEI_DrawConfig(_s, _l, _ink) {
    var _z = _l.z; var _x = _l.popup[0]; var _y = _l.popup[1];
    var _typeZ = max(_z, min(0.6, 1.2 * _z));
    JEI_DrawPopupFrame(_s, _l, JEI_Text("config"));
    var _labels = ["general", "shortcuts"];
    var _muted = make_color_rgb(211, 199, 226);
    for (var _i = 0; _i < array_length(_l.tabs); _i++) {
        var _tab = _l.tabs[_i];
        var _active = _i == _s.configTab;
        var _hover = JEI_Hit(_tab, _s.pointerX, _s.pointerY);
        JEI_Fill(_tab, _active ? make_color_rgb(65, 50, 81) :
            (_hover ? make_color_rgb(57, 44, 72) : make_color_rgb(43, 35, 58)));
        if (_active) JEI_Fill(JEI_Rect(_tab[0], _tab[3] - 2 * _z, _tab[2] - _tab[0], 2 * _z),
            make_color_rgb(215, 184, 142));
        JEI_UILabel((_tab[0] + _tab[2]) / 2, (_tab[1] + _tab[3]) / 2, JEI_Text(_labels[_i]), JEI_ReadingScale(1.95 * _typeZ), 5, _active ? _ink : _muted);
    }
    var _clip = _l.configViewport;
    var _previousClip = gpu_get_scissor();
    var _setClip = JEI_NativeFunction("gpu_set_scissor_corrected");
    _setClip(_clip[0], _clip[1], _clip[2] - _clip[0], _clip[3] - _clip[1]);
    JEI_DrawConfigContents(_s, _l, _ink, _muted, _typeZ);
    gpu_set_scissor(_previousClip);
    if (!is_undefined(_l.configThumb)) {
        JEI_Fill(_l.configTrack, make_color_rgb(43, 35, 58));
        var _hot = !is_undefined(_s.configScrollDrag) || JEI_Hit(_l.configThumb, _s.pointerX, _s.pointerY);
        JEI_Fill(_l.configThumb, _hot ? make_color_rgb(181, 157, 193) : make_color_rgb(115, 94, 139));
    }
    if (_s.configTab != 0) {
        var _tip = _s.bindingNotice != "" ? _s.bindingNotice : (_s.binding != "" ? "press_key" : "bind_tip");
        var _tipY = (_clip[3] + _l.popup[3] - 22 * _z) / 2;
        JEI_UILabel(_x + 325 * _z, _tipY, JEI_Text(_tip), JEI_ReadingScale(1.5 * _typeZ), 5, _muted);
    }
}

function JEI_DrawConfigContents(_s, _l, _ink, _muted, _typeZ) {
    var _z = _l.z; var _x = _l.popup[0];
    var _clip = _l.configViewport;
    for (var _i = 0; _i < array_length(_l.configSections); _i++) {
        var _section = _l.configSections[_i];
        var _mid = _section.y;
        if (_mid + 10 * _z <= _clip[1] || _mid - 10 * _z >= _clip[3]) continue;
        var _label = JEI_Text(_section.label);
        var _font = JEI_UIFont(_label);
        var _left = _x + 35 * _z;
        var _scale = JEI_ReadingScale(1.52 * _typeZ);
        var _end = _left + JEI_TextWidth(_label, _scale, _font) + 13 * _z;
        JEI_PanelLabel(_left, _mid, _label, _scale, 4, _muted, _font);
        JEI_Fill(JEI_Rect(_end, _mid, _clip[2] - _end, max(1, _z)), make_color_rgb(105, 87, 127));
    }
    if (_s.configTab == 0) {
        JEI_ConfigRow(_s, _l.options[0], _z, JEI_Text("auto_pause_short"), JEI_Text(_s.settings.autoPause ? "setting_on" : "setting_off"), JEI_Text("singleplayer_only"));
        JEI_ConfigRow(_s, _l.developer, _z, JEI_Text("developer_short"), JEI_Text(_s.developer ? "setting_on" : "setting_off"), JEI_Text("developer_note"));
        JEI_ConfigRow(_s, _l.editCatalog, _z, JEI_Text("edit_catalog"), JEI_Text(_s.editCatalog ? "setting_on" : "setting_off"), JEI_Text("edit_catalog_note"));
        var _row = _l.columnsRow;
        var _middle = (_row[1] + _row[3]) / 2;
        JEI_UILabel(_row[0] + 8 * _z, _middle, JEI_Text("catalog_columns"), JEI_ReadingScale(1.92 * _typeZ), 4, _ink);
        JEI_Arrow(_l.columnControls[0], -1, _s.settings.columns > 4, _s, _z);
        JEI_Arrow(_l.columnControls[1], 1, _s.settings.columns < 12, _s, _z);
        JEI_PanelLabel(_x + 550 * _z, _middle, string(_s.settings.columns), JEI_ReadingScale(1.63 * _typeZ), 5, _ink);
        var _orderLabels = ["catalog_order_default", "catalog_order_name", "catalog_order_mod"];
        JEI_ConfigRow(_s, _l.catalogOrder, _z, JEI_Text("catalog_order"), JEI_Text(_orderLabels[_s.settings.catalogOrder]));
        return;
    }
    var _names = JEI_BindingNames();
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _r = _l.bindings[_i];
        if (_r[3] <= _clip[1] || _r[1] >= _clip[3]) continue;
        var _n = _names[_i]; var _b = variable_struct_get(_s.settings.bindings, _n);
        JEI_ConfigRow(_s, _r, _z, JEI_Text("bind_" + _n), _s.binding == _n ? "..." : JEI_BindingText(_b), "", 182);
    }
}
