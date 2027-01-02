function JEI_TooltipLayout(_s, _l, _item = -1) {
    if (_item < 0) _item = _s.hover;
    var _z = _l.z; var _font = _s.settings.font;
    var _slot = JEI_HoverMaterialSlot(_l, _s.pointerX, _s.pointerY);
    var _groupIndex = is_undefined(_slot) ? -1 : _slot.group;
    var _recipe = _groupIndex < 0 ? undefined : _l.recipe;
    var _info = _groupIndex >= 0 && _l.storageSelect ? _slot.stockInfo : undefined;
    var _recipeId = "";
    if (_s.developer && _s.detailOpen && _l.variants > 0 && _s.hover == _l.outputItem &&
        JEI_Hit(_l.outputSlot, _s.pointerX, _s.pointerY) &&
        (is_undefined(_l.recipeViewport) || JEI_Hit(_l.recipeViewport, _s.pointerX, _s.pointerY))) {
        _recipeId = JEI_RecipeIdText(_l.recipe);
    }
    var _key = string(_item) + ":" + string(_z) + ":" + string(_font) + ":" + string(_groupIndex) +
        ":" + string(variable_global_get("__LANG_ENUM")) + ":" + _recipeId;
    if (!is_undefined(_info))
        _key += ":" + string(_info.assigned) + ":" + string(_info.needed) + ":" + string(_info.recursive) + ":" + _info.status;
    if (!is_undefined(_s.tooltipCache) && _s.tooltipCache.key == _key && _s.tooltipCache.recipe == _recipe)
        return _s.tooltipCache;
    var _doc = variable_struct_get(_s.searchDocs, string(_item));
    var _description = is_struct(_doc) ? _doc.description : "";
    var _origin = is_struct(_doc) ? _doc.origin : "Tinkerlands";

    var _lines = []; var _maxWidth = min(max(250, 400 * _z), _l.gw - 40 * _z); var _w = 92 * _z; var _y = 10 * _z;
    var _groups = [
        {text:JEI_Name(_item), scale:JEI_ReadingScale(1.8 * _z * _font), color:make_color_rgb(255,235,205), limit:3},
        {text:_description, scale:JEI_ReadingScale(1.6 * _z * _font), color:make_color_rgb(198,190,191), limit:12, ui:true},
        {text:_origin, scale:1.5 * _z * _font, color:make_color_rgb(144,143,230), limit:2}];
    if (_recipeId != "")
        array_push(_groups, {text:JEI_Text("tooltip_recipe_id") + _recipeId, scale:1.28 * _z * _font,
            color:make_color_rgb(211,199,226), limit:4, ui:true, caption:true});
    if (_groupIndex >= 0) {
        var _scale = JEI_ReadingScale(1.6 * _z * _font);
        var _note = make_color_rgb(198,190,191);
        if (!is_undefined(_info)) {
            var _line = JEI_Text("material_stock") + string(_info.assigned) + "/" + string(_info.needed);
            array_push(_groups, {text:_line, scale:_scale, color:_note, limit:2, ui:true});
            if (_info.recursive > 0)
                array_push(_groups, {text:JEI_Text("material_recursive") + string(_info.recursive), scale:_scale, color:make_color_rgb(236,187,113), limit:2, ui:true});
            else if (_info.assigned < _info.needed)
                array_push(_groups, {text:JEI_Text("material_short") + string(_info.needed - _info.assigned), scale:_scale, color:make_color_rgb(237,148,130), limit:2, ui:true});
            if (_info.status == "space" || _info.status == "") {
                var _why = JEI_Text(_info.status == "space" ? "material_no_space" : "material_blocked");
                array_push(_groups, {text:_why, scale:_scale, color:make_color_rgb(237,148,130), limit:2, ui:true});
            }
        }
        if (_slot.alternatives > 1) {
            var _names = JEI_Text("material_alternatives");
            for (var _i = 0; _i < _slot.alternatives; _i++) {
                if (_i > 0) _names += " / ";
                _names += JEI_Name(_slot.ids[_i]);
            }
            array_push(_groups, {text:_names, scale:_scale, color:_note, limit:7, ui:true});
            array_push(_groups, {text:JEI_Text("material_pick_hold"), scale:_scale, color:_note, limit:2, ui:true});
        }
    }
    for (var _g = 0; _g < array_length(_groups); _g++) {
        var _group = _groups[_g];
        if (_group.text == "") continue;
        var _caption = variable_struct_exists(_group, "caption");
        var _lineFont = variable_struct_exists(_group, "ui") ? JEI_UIFont(_group.text) : "";
        var _wrapped = JEI_WrapText(_group.text, _group.scale, _maxWidth, _lineFont);
        var _count = min(_group.limit, array_length(_wrapped));
        if (_g > 0 && _count > 0) _y += (_caption ? 2 : 4) * _z;
        for (var _i = 0; _i < _count; _i++) {
            var _line = _wrapped[_i];
            if (_i + 1 == _count && array_length(_wrapped) > _count) _line = JEI_FitWidth(_line + "..", _group.scale, _maxWidth, _lineFont);
            var _height = max(11 * _group.scale, (_g == 0 ? 26 : (_caption ? 18 : 23)) * _z * _font);
            array_push(_lines, {text:_line, scale:_group.scale, color:_group.color, font:_lineFont, y:_y + _height / 2});
            _w = max(_w, JEI_TextWidth(_line, _group.scale, _lineFont)); _y += _height;
        }
    }
    _s.tooltipCache = {key:_key, recipe:_recipe, lines:_lines, w:_w + 24 * _z, h:_y + 10 * _z};
    return _s.tooltipCache;
}

function JEI_TooltipFrame(_s, _l, _w, _h) {
    var _z = _l.z;
    var _x = _s.pointerX + 20 * _z;
    if (_x + _w > _l.gw - 4 * _z) _x = _s.pointerX - _w - 12 * _z;
    _x = max(4 * _z, _x);
    var _y = clamp(_s.pointerY + 16 * _z, 4 * _z, max(4 * _z, _l.gh - _h - 4 * _z));
    JEI_Fill(JEI_Rect(_x + 3 * _z, _y + 3 * _z, _w, _h), c_black, 0.35);
    JEI_Fill(JEI_Rect(_x, _y, _w, _h), make_color_rgb(18, 14, 23), 0.97);
    draw_set_color(make_color_rgb(103, 81, 139));
    draw_rectangle(_x, _y, _x + _w, _y + _h, true);
    draw_set_color(make_color_rgb(53, 39, 69));
    draw_rectangle(_x + _z, _y + _z, _x + _w - _z, _y + _h - _z, true);
    draw_set_color(c_white);
    return [_x, _y];
}

function JEI_DrawTooltip(_s, _l, _cream, _muted) {
    if ((_l.cookingTransfer || _l.storageModal && !_l.storageSelect) && JEI_Hit(_l.transfer, _s.pointerX, _s.pointerY)) {
        var _label = _l.cookingStatus;
        if (_label == "") _label = _s.cookingFillNotice == "" ? "transfer" : _s.cookingFillNotice;
        if (!_l.cookingTransfer) {
            var _reason = JEI_StorageRecipeReason(_l.recipe);
            _label = "storage_" + (_reason == "" ? "unavailable" : _reason);
        }
        var _text = JEI_Text(_label);
        var _z = _l.z;
        var _scale = 2.05 * _z * _s.settings.font;
        var _font = JEI_UIFont(_text);
        var _w = JEI_TextWidth(_text, _scale, _font) + 24 * _z;
        var _pos = JEI_TooltipFrame(_s, _l, _w, 40 * _z);
        JEI_UILabel(_pos[0] + 12 * _z, _pos[1] + 20 * _z, _text, _scale, 4, _cream);
        return;
    }
    var _item = _s.hover;
    if (_item < 0 && !is_undefined(_l.descriptionRect) && _l.descriptionLayout.overflow &&
        JEI_Hit(_l.descriptionRect, _s.pointerX, _s.pointerY)) _item = _s.selected;
    if (_item < 0) { _s.tooltipCache = undefined; return; }
    var _z = _l.z; var _tip = JEI_TooltipLayout(_s, _l, _item);
    var _pos = JEI_TooltipFrame(_s, _l, _tip.w, _tip.h);
    var _x = _pos[0]; var _y = _pos[1];
    for (var _i = 0; _i < array_length(_tip.lines); _i++) {
        var _line = _tip.lines[_i];
        if (_line.font == "") JEI_Label(_x + 12 * _z, _y + _line.y, _line.text, _line.scale, 4, _line.color);
        else JEI_PanelLabel(_x + 12 * _z, _y + _line.y, _line.text, _line.scale, 4, _line.color, _line.font);
    }
    draw_set_color(c_white);
}

function JEI_DrawIngredientPicker(_s, _l, _ink, _muted) {
    var _p = _s.ingredientPicker;
    var _z = _l.z;
    var _rect = _p.rect;
    JEI_Fill(_rect, make_color_rgb(78, 58, 104));
    JEI_Fill([_rect[0] + _z, _rect[1] + _z, _rect[2] - _z, _rect[3] - _z], make_color_rgb(25, 19, 34));
    var _title = JEI_Text("material_alternatives");
    var _sw = _rect[2] - _rect[0] - 16 * _z;
    var _textScale = 1.55 * _z * _s.settings.font;
    var _left = _rect[0] + 8 * _z;
    var _titleFont = JEI_UIFont(_title);
    var _fittedTitle = JEI_FitWidth(_title, _textScale, _sw, _titleFont);
    JEI_PanelLabel(_left, _rect[1] + 16 * _z, _fittedTitle, _textScale, 4, _ink, _titleFont);
    var _size = _p.cols * _p.rows;
    for (var _i = 0; _i < _size; _i++) {
        var _at = _p.page * _size + _i;
        if (_at >= array_length(_p.ids)) break;
        var _r = JEI_IngredientPickerCell(_p, _z, _i);
        var _over = JEI_Hit(_r, _s.pointerX, _s.pointerY);
        JEI_Box(_s, _r, _over, _z);
        JEI_Icon(_p.ids[_at], (_r[0] + _r[2]) / 2, (_r[1] + _r[3]) / 2, 34 * _z);
    }
    var _hover = JEI_IngredientPickerItem(_p, _z, _s.pointerX, _s.pointerY);
    var _pages = ceil(array_length(_p.ids) / _size);
    var _label = _hover >= 0 ? JEI_Name(_hover) : (_pages > 1 ? JEI_Text("material_pick_scroll") : "");
    if (_pages > 1) _label = string(_p.page + 1) + "/" + string(_pages) + "  " + _label;
    if (_label != "") {
        var _font = _hover >= 0 && _pages == 1 ? "" : JEI_UIFont(_label);
        var _fit = JEI_FitWidth(_label, _textScale, _sw, _font);
        JEI_PanelLabel(_left, _rect[3] - 17 * _z, _fit, _textScale, 4, _muted, _font);
    }
}

function JEI_Draw(_s, _gw = -1, _gh = -1) {
    if (!JEI_PanelVisible(_s)) return;
    if (_gw < 0) _gw = display_get_gui_width();
    if (_gh < 0) _gh = display_get_gui_height();
    var _l = _s.paintLayout;
    _s.paintLayout = undefined;
    if (!is_struct(_l) || _l.gw != _gw || _l.gh != _gh || _l.detailOpen != _s.detailOpen ||
        _l.configOpen != _s.configOpen || _l.revision != _s.catalogDrawRevision ||
        (_l.variants > 0 && _l.ingredientTick != floor(get_timer() / 1500000)) ||
        JEI_StoragePanelOpen() || !is_undefined(JEI_CookingController())) _l = JEI_Layout(_s, _gw, _gh);
    JEI_StorageMaterialPreview(_s, _l);
    if (_l.variants > 0) _s.ingredientPaint = {recipe: _l.recipe, tick: _l.ingredientTick};
    var _cream = make_color_rgb(255, 235, 205); var _muted = make_color_rgb(214, 184, 157);
    if (_s.open) JEI_DrawCatalog(_s, _l, _cream, _muted);
    var _ink = JEI_PanelInk();
    var _secondary = make_color_rgb(211, 199, 226);
    if (_s.configOpen) JEI_DrawConfig(_s, _l, _ink);
    else if (_s.detailOpen) JEI_DrawRecipe(_s, _l, _ink, _secondary);
    if (variable_struct_exists(_l, "hoverSource") && _s.hover < 0) {
        var _source = _l.hoverSource;
        var _nameFont = variable_struct_exists(_source, "uiLabel") ? JEI_UIFont(_source.name) : "";
        var _name = JEI_FitWidth(_source.name, 1.65 * _l.z, 380 * _l.z, _nameFont);
        var _tx = clamp(_s.pointerX + 18 * _l.z, 4 * _l.z, _gw - 412 * _l.z);
        var _ty = clamp(_s.pointerY + 14 * _l.z, 4 * _l.z, _gh - 64 * _l.z);
        JEI_Fill(JEI_Rect(_tx, _ty, 400 * _l.z, 54 * _l.z), make_color_rgb(30, 23, 32));
        JEI_PanelLabel(_tx + 9 * _l.z, _ty + 15 * _l.z, _name, 1.65 * _l.z, 4, _cream, _nameFont);
        JEI_UILabel(_tx + 9 * _l.z, _ty + 39 * _l.z, JEI_Text(_source.kind), 1.4 * _l.z, 4, _muted);
    }
    var _picker = _s.ingredientPicker;
    if (is_struct(_picker) && _l.variants > 0 && _picker.recipe == _l.recipe)
        JEI_DrawIngredientPicker(_s, _l, _cream, _muted);
    else if (!_s.configOpen) JEI_DrawTooltip(_s, _l, _cream, _muted);
    draw_set_alpha(1); draw_set_color(c_white);
}

function JEI_DrawPause(_s, _w = -1, _h = -1) {
    if (!_s.pauseOwned) return;
    if (_w < 0) _w = display_get_gui_width();
    if (_h < 0) _h = display_get_gui_height();
    var _z = min(_w / 1920, _h / 1080);
    var _type = JEI_PanelScale(_z);
    JEI_Fill(JEI_Rect(_w / 2 - 100 * _type, 12 * _z, 200 * _type, 42 * _z), make_color_rgb(21, 19, 27), 0.9);
    JEI_UILabel(_w / 2, 33 * _z, JEI_Text("paused"), 2.1 * _type, 5, make_color_rgb(255, 235, 205));
}
