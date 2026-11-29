function JEI_StationItem(_recipe) {
    if (_recipe.provider == "cube") return JEI_NativeItemIndex("transmute_cube");
    var _db = JEI_AcquisitionDB("INTERACTABLE");
    var _row = JEI_AcquisitionRecord(_db, _recipe.station);
    return JEI_NativeItemIndex(JEI_AcquisitionField(_db, _row, "item"));
}

function JEI_DrawSourceRows(_s, _l, _ink) {
    var _z = _l.z;
    for (var _i = 0; _i < array_length(_l.sourceGroups); _i++) {
        var _group = _l.sourceGroups[_i]; var _gr = _group.rect;
        var _arrow = asset_get_index(_group.expanded ? "sprGUIIngameArrowDown" : "sprGUIIngameArrowRight");
        JEI_Fill(_gr, make_color_rgb(117, 99, 139), JEI_Hit(_gr, _s.pointerX, _s.pointerY) ? 0.64 : 0.28);
        JEI_SpriteIcon(_arrow, _gr[0] + 16 * _z, _gr[1] + 24 * _z, 15 * _z);
        JEI_UILabel(_gr[0] + 33 * _z, _gr[1] + 24 * _z, JEI_Text(_group.kind), 2.05 * _z * _s.settings.font, 4, _ink);
    }
    for (var _i = 0; _i < array_length(_l.sourceSlots); _i++) {
        var _entry = _l.sourceSlots[_i]; var _source = _entry.source; var _sr = _entry.rect;
        JEI_Fill(JEI_Rect(_sr[0], _sr[3] - _z, _sr[2] - _sr[0], max(1, _z)), make_color_rgb(121, 105, 143));
        JEI_SpriteIcon(_source.sprite, _sr[0] + 22 * _z, _sr[1] + 25 * _z, 34 * _z);
        var _sourceScale = 2.1 * _z * _s.settings.font;
        var _sourceWidth = _sr[2] - _sr[0] - 64 * _z;
        var _nameFont = variable_struct_exists(_source, "uiLabel") ? JEI_UIFont(_source.name) : "";
        var _sourceY = JEI_TextWidth(_source.name, _sourceScale, _nameFont) > _sourceWidth ? 15 : 25;
        JEI_PanelText(_sr[0] + 52 * _z, _sr[1] + _sourceY * _z, _source.name, _sourceScale, _sourceWidth, 2, 4, _ink, _nameFont);
        if (JEI_Hit(_sr, _s.pointerX, _s.pointerY) &&
            (is_undefined(_l.recipeViewport) || JEI_Hit(_l.recipeViewport, _s.pointerX, _s.pointerY))) _l.hoverSource = _source;
    }
}

function JEI_DrawRecipe(_s, _l, _ink, _muted) {
    JEI_DrawPopupFrame(_s, _l, JEI_Name(_s.selected), _s.selected);
    var _clip = _l.recipeViewport;
    if (is_undefined(_clip)) {
        JEI_DrawRecipeContent(_s, _l, _ink, _muted);
        return;
    }
    var _previousClip = gpu_get_scissor();
    var _setClip = JEI_NativeFunction("gpu_set_scissor_corrected");
    _setClip(_clip[0], _clip[1], _clip[2] - _clip[0], _clip[3] - _clip[1]);
    JEI_DrawRecipeContent(_s, _l, _ink, _muted);
    gpu_set_scissor(_previousClip);
}

function JEI_DrawRecipeContent(_s, _l, _ink, _muted) {
    var _z = _l.z; var _x = _l.popup[0]; var _y = _l.popup[1];
    var _has = _l.variants > 0;
    var _uses = _s.viewMode == "uses";
    var _ry = _has ? _l.recipeY : _y;
    if (_has) {
        var _r = _l.recipe;
        var _station = JEI_StationItem(_r);
        var _label = JEI_StationName(_r);
        if (_uses) _label = JEI_InlineUI(JEI_Text("uses") + " · ") + _label;
        if (_station >= 0) JEI_Icon(_station, _x + 44 * _z, _ry + 103 * _z, 34 * _z);
        var _size = 2.12 * _z * _s.settings.font;
        var _stationX = _station >= 0 ? 68 : 27;
        var _fit = JEI_FitWidth(_label, _size, (490 - _stationX) * _z);
        JEI_PanelLabel(_x + _stationX * _z, _ry + 103 * _z, _fit, _size, 4, _ink);
    } else {
        if (!_uses && array_length(JEI_Acquisitions(_s, _s.selected)) > 0) {
            JEI_UILabel(_x + 25 * _z, _y + 103 * _z, JEI_Text("acquisition"), 2.25 * _z * _s.settings.font, 4, _ink);
        }
    }
    if (_l.variants > 1) {
        var _pageText = string(_s.variant + 1) + " / " + string(_l.variants);
        JEI_PanelLabel(_x + 564 * _z, _ry + 103 * _z, _pageText, 1.5 * _z, 5, _ink);
        JEI_Arrow(_l.recipePrevious, -1, true, _s, _z);
        JEI_Arrow(_l.recipeNext, 1, true, _s, _z);
    }
    JEI_DrawSourceRows(_s, _l, _ink);
    if (!_has) {
        if (!_uses && array_length(_l.sourceSlots) == 0 && array_length(_l.sourceGroups) == 0) {
            var _notice = JEI_Text(_s.acquisitionsReady ? "acquisition_unknown" : "loading");
            JEI_UILabel(_x + 325 * _z, _y + 144 * _z, _notice, 2.12 * _z * _s.settings.font, 5, _muted);
        }
        return;
    }
    var _cube = array_length(_l.cubeSlots) > 0;
    if (_cube) {
        var _housing = asset_get_index("sprGUIIngameCubeContainer");
        JEI_DrawTile(_housing, _l.cubeHousing);
        for (var _i = 0; _i < array_length(_l.cubeSlots); _i++) JEI_DrawSlot(_s, _l.cubeSlots[_i], _z, _ink, true, false);
        var _arrow = asset_get_index("sprGUIIngameArrowRight");
        JEI_SpriteIcon(_arrow, _l.arrowX, _l.flowY, 34 * _z);
    } else {
        for (var _i = 0; _i < array_length(_l.materialSlots); _i++) JEI_DrawSlot(_s, _l.materialSlots[_i], _z, _ink);
        var _arrow = asset_get_index("sprGUIIngameArrowRight");
        JEI_SpriteIcon(_arrow, _l.arrowX, _l.flowY, 26 * _z);
    }
    JEI_DrawSlot(_s, {rect: _l.outputSlot, id: _l.outputItem, amount: _l.outputAmount}, _z, _ink, false, !_cube);
    if (_cube && _l.outputAmount > 1) JEI_PanelLabel(_l.outputSlot[2] - 5 * _z, _l.outputSlot[3] - 11 * _z, string(_l.outputAmount), 1.85 * _z, 6, _ink);
    if (_l.detailPages > 1) {
        JEI_Arrow(_l.materialPrevious, -1, true, _s, _z);
        JEI_Arrow(_l.materialNext, 1, true, _s, _z);
        JEI_PanelLabel(_x + 190 * _z, (_l.materialPrevious[1] + _l.materialPrevious[3]) / 2,
            string(_s.detailPage + 1) + " / " + string(_l.detailPages), 1.4 * _z, 5, _ink);
    }
    if (_l.transfer[2] > 0) { JEI_Box(_s, _l.transfer, false, _z); JEI_PanelLabel((_l.transfer[0] + _l.transfer[2]) / 2, (_l.transfer[1] + _l.transfer[3]) / 2, "+", 1.8 * _z, 5); }
}

function JEI_ConfigRow(_s, _r, _z, _name, _value, _note = "") {
    var _ink = JEI_PanelInk();
    var _mid = (_r[1] + _r[3]) / 2;
    JEI_Fill(JEI_Rect(_r[0], _r[3] - _z, _r[2] - _r[0], max(1, _z)), make_color_rgb(121, 105, 143));
    var _button = JEI_Rect(_r[2] - 77 * _z, _mid - 15 * _z, 75 * _z, 30 * _z);
    JEI_Fill(_button, make_color_rgb(42, 34, 59));
    JEI_UILabel(_r[0] + 4 * _z, _mid - (_note == "" ? 0 : 9 * _z), _name, 2 * _z, 4, _ink);
    if (_note != "") {
        var _noteFont = JEI_UIFont(_note);
        var _noteScale = min(1.6 * _z, 504 * _z / max(1, JEI_TextWidth(_note, 1, _noteFont)));
        JEI_PanelLabel(_r[0] + 4 * _z, _mid + 14 * _z, _note, _noteScale, 4, make_color_rgb(211, 199, 226), _noteFont);
    }
    var _valueFont = JEI_UIFont(_value);
    var _scale = min(1.5 * _z, 69 * _z / max(1, JEI_TextWidth(_value, 1, _valueFont)));
    JEI_PanelLabel(_r[2] - 39 * _z, _mid, _value, _scale, 5, c_white, _valueFont);
}

function JEI_DrawConfig(_s, _l, _ink) {
    var _z = _l.z; var _x = _l.popup[0]; var _y = _l.popup[1];
    JEI_DrawPopupFrame(_s, _l, JEI_Text("config"));
    if (_s.configTab == 0) {
        JEI_ConfigRow(_s, _l.options[0], _z, JEI_Text("auto_pause_short"), JEI_Text(_s.settings.autoPause ? "setting_on" : "setting_off"), JEI_Text("singleplayer_only"));
        JEI_ConfigRow(_s, _l.tabs[1], _z, JEI_Text("shortcuts"), JEI_Text("expand"));
        JEI_ConfigRow(_s, _l.developer, _z, JEI_Text("developer_short"), JEI_Text(_s.developer ? "setting_on" : "setting_off"), JEI_Text("developer_note"));
        return;
    }
    JEI_ConfigRow(_s, _l.tabs[0], _z, JEI_Text("shortcuts"), JEI_Text("collapse"));
    var _names = JEI_BindingNames();
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _n = _names[_i]; var _b = variable_struct_get(_s.settings.bindings, _n);
        JEI_ConfigRow(_s, _l.bindings[_i], _z, JEI_Text("bind_" + _n), _s.binding == _n ? "..." : JEI_BindingText(_b));
    }
    var _tip = _s.bindingNotice != "" ? _s.bindingNotice : (_s.binding != "" ? "press_key" : "bind_tip");
    JEI_UILabel(_x + 325 * _z, _y + 418 * _z, JEI_Text(_tip), 1.5 * _z, 5, _ink);
}
