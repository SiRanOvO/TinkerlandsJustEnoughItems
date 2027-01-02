function JEI_Fill(_r, _color, _alpha = 1) {
    draw_set_color(_color); draw_set_alpha(_alpha);
    draw_rectangle(_r[0], _r[1], _r[2], _r[3], false);
    draw_set_alpha(1); draw_set_color(c_white);
}

function JEI_Label(_x, _y, _text, _z, _align = 4, _color = c_white) {
    GUI.DrawText(_x, _y, _text, _align, _color, 1, _z);
}

function JEI_Arrow(_r, _direction, _active, _s, _z) {
    var _hover = _active && JEI_Hit(_r, _s.pointerX, _s.pointerY);
    JEI_Fill(_r, _hover ? make_color_rgb(123, 91, 76) : make_color_rgb(37, 30, 34), _active ? 0.96 : 0.55);
    var _color = _active ? make_color_rgb(242, 216, 177) : make_color_rgb(112, 98, 91);
    var _cx = (_r[0] + _r[2]) / 2 - 2 * _direction * _z;
    var _cy = (_r[1] + _r[3]) / 2;
    for (var _i = 0; _i < 4; _i++) {
        var _ax = _cx + _direction * _i * 2 * _z;
        JEI_Fill(JEI_Rect(_ax, _cy - (7 - _i * 2) * _z, 2 * _z, (14 - _i * 4) * _z), _color);
    }
}

function JEI_DrawToolbar(_s, _l) {
    var _r = _l.toggle;
    if (JEI_Hit(_r, _s.pointerX, _s.pointerY)) JEI_Fill(_r, make_color_rgb(106, 79, 68), 0.85);
    var _sprite = _s.skin.wrench;
    if (!sprite_exists(_sprite)) return;
    var _scale = 30 * _l.catalogScale / max(sprite_get_width(_sprite), sprite_get_height(_sprite));
    var _cx = (_r[0] + _r[2]) / 2 + (sprite_get_xoffset(_sprite) - sprite_get_width(_sprite) / 2) * _scale;
    var _cy = (_r[1] + _r[3]) / 2 + (sprite_get_yoffset(_sprite) - sprite_get_height(_sprite) / 2) * _scale;
    draw_sprite_ext(_sprite, 0, _cx, _cy, _scale, _scale, 0, _s.cheat ? make_color_rgb(255, 65, 65) : c_white, 1);
}

function JEI_CreateBackdrop(_s) {
    var _hud = instance_find(objGUIIngameController, 0);
    var _backdrop = ModInstance.Create("jei_backdrop", undefined, undefined, undefined, "JEI_BackdropDraw", "");
    // Draw after the world has been composited and immediately before the native HUD.
    _backdrop.depth = _hud.depth + 1;
    _s.backdrop = _backdrop;
}

function JEI_BackdropDraw() {
    var _s = JEI_State();
    if (!_s.open || _s.pauseOwned || !JEI_WorldReady()) return;
    var _inventoryOpen = JEI_Runtime().inventoryOpen;
    if (_inventoryOpen()) JEI_DrawBackdrop(_s, display_get_gui_width(), display_get_gui_height());
}

function JEI_DrawBackdrop(_s, _w, _h) {
    // The game already shades the entire world during a single-player pause.
    if (_s.pauseOwned || _w <= 0 || _h <= 0) return;
    var _z = min(_w / 1920, _h / 1080);
    var _side = round(JEI_SidebarWidth(_z, _s.settings.columns));
    var _rect = [0, 0, _side, _h];
    JEI_Fill(_rect, make_color_rgb(34, 29, 47), _s.settings.opacity);
}

function JEI_DrawCatalog(_s, _l, _cream, _muted) {
    var _textScale = JEI_PanelScale(_l.catalogScale);
    var _z = _l.catalogScale;
    if (_l.showCatalogPager) {
        var _text = string(_s.page + 1) + " / " + string(_l.pages);
        JEI_Label(_l.catalogPageX, _l.previous[1] + 15 * _z, _text, 2 * _textScale * _s.settings.font, 5, _cream);
        JEI_Arrow(_l.previous, -1, _l.pages > 1, _s, _z);
        JEI_Arrow(_l.next, 1, _l.pages > 1, _s, _z);
    }
    JEI_DrawCatalogGrid(_s, _l, _cream);
    if (array_length(_s.filtered) == 0 && _l.capacity > 0) {
        var _empty = JEI_Rect(12 * _z, _l.grid[1] + 45 * _z, _l.w - 24 * _z, 30 * _z);
        if (!JEI_CatalogOverlaps(_empty, _l.exclusions)) {
            var _label = JEI_Text(_s.catalogReady ? "empty" : "loading");
            var _scale = min(1.8 * _textScale, (_empty[2] - _empty[0]) / JEI_TextWidth(_label, 1, JEI_UIFont(_label)));
            JEI_UILabel(_l.w / 2, _l.grid[1] + 60 * _z, _label, _scale, 5, _muted);
        }
    }
    if (!_l.showCatalogFooter) return;
    var _footer = [_l.search[0], _l.search[1], _l.toggle[2], _l.toggle[3]];
    JEI_Fill(_footer, JEI_SurfaceColor());
    draw_set_color(_s.searchFocused ? _cream : _muted);
    draw_rectangle(_footer[0], _footer[1], _footer[2], _footer[3], true);
    draw_line(_l.toggle[0], _footer[1] + 4 * _z, _l.toggle[0], _footer[3] - 4 * _z);
    draw_set_color(c_white);
    var _field = JEI_SearchField(_s, _l);
    var _fieldX = _l.search[0] + 12 * _textScale; var _fieldY = (_l.search[1] + _l.search[3]) / 2;
    var _height = 12 * _field.scale;
    var _selected = _s.searchFocused && _s.searchAllSelected;
    if (_selected) JEI_Fill(JEI_Rect(_fieldX, _fieldY - _height / 2, _field.caretX, _height), make_color_rgb(86, 69, 112));
    JEI_PanelLabel(_fieldX, _fieldY, _field.text, _field.scale, 4, _cream, _field.font);
    if (_s.searchFocused && !_selected && (floor((get_timer() - _s.searchCaretAt) / 500000) mod 2) == 0) {
        JEI_Fill(JEI_Rect(_fieldX + _field.caretX, _fieldY - _height / 2, max(1, _z), _height), _cream);
    }
    JEI_DrawToolbar(_s, _l);
}

function JEI_SearchField(_s, _l) {
    var _placeholder = _s.search == "" && !_s.searchFocused;
    var _text = _placeholder ? JEI_Text("search") : _s.search;
    var _font = _placeholder ? JEI_UIFont(_text) : "";
    var _caret = _s.searchFocused ? clamp(_s.searchCursor, 0, string_length(_text)) : 0;
    var _textScale = JEI_PanelScale(_l.catalogScale);
    var _scale = 2 * _textScale * _s.settings.font;
    var _width = _l.search[2] - _l.search[0] - 26 * _textScale;
    var _cache = _s.searchRenderCache;
    if (is_struct(_cache) && _cache.source == _text && _cache.cursor == _caret && _cache.requested == _scale && _cache.width == _width && _cache.focused == _s.searchFocused && _cache.font == _font) return _cache;
    if (_placeholder) {
        var _fit = min(_scale, _width / JEI_TextWidth(_text, 1, _font));
        _s.searchRenderCache = {source:_text, cursor:0, requested:_scale, scale:_fit, width:_width, focused:false, font:_font, text:_text, caretX:0};
        return _s.searchRenderCache;
    }
    var _start = _s.searchFocused ? clamp(_s.searchViewStart, 0, _caret) : 0;
    while (_start < _caret && JEI_TextWidth(string_copy(_text, _start + 1, _caret - _start), _scale) > _width) _start += 1;
    var _end = _start;
    while (_end < string_length(_text) && JEI_TextWidth(string_copy(_text, _start + 1, _end - _start + 1), _scale, _font) <= _width) _end += 1;
    _s.searchViewStart = _start;
    _cache = {source:_text, cursor:_caret, requested:_scale, scale:_scale, width:_width, focused:_s.searchFocused, font:_font,
        text:string_copy(_text, _start + 1, _end - _start), caretX:_caret > _start ? JEI_TextWidth(string_copy(_text, _start + 1, _caret - _start), _scale) : 0};
    _s.searchRenderCache = _cache;
    return _cache;
}

function JEI_UILabel(_x, _y, _text, _scale, _align = 4, _color = c_white) {
    var _font = JEI_UIFont(_text);
    JEI_PanelLabel(_x, _y, _text, _scale, _align, _color, _font);
}

function JEI_PanelLabel(_x, _y, _text, _scale, _align = 4, _color = c_white, _font = "") {
    var _a = JEI_Runtime(); var _draw = _a.panelText; var _alignText = _a.textAlign;
    var _shadow = {offset:0, alpha:0, color:c_black};
    if (is_undefined(_draw) || is_undefined(_alignText)) {
        JEI_Label(_x, _y, _text, _scale, _align, _color);
        return;
    }
    _alignText(_align);
    var _fonts = variable_global_get("__FONTS");
    if (_font == "") _font = _fonts.normalString;
    // Keep fine strokes in the native Fusion pixel fonts at small sizes.
    // Scribble applies this light same-colour edge in the original text pass.
    var _edge = _scale < 1.67 && (_font == "fontFusionHans" || _font == "fontFusionHant");
    var _border = {width:_edge ? 0.5 : 0, alpha:_edge ? 1 : 0, color:_color};
    _draw(round(_x), round(_y), _text, _color, 1, _scale, _border, _shadow, _font);
}

function JEI_PanelText(_x, _y, _text, _scale, _width, _limit, _align, _color, _font = "") {
    var _lines = JEI_WrapText(_text, _scale, _width, _font);
    var _count = min(array_length(_lines), _limit);
    var _step = 10 * _scale;
    for (var _i = 0; _i < _count; _i++) {
        var _line = _lines[_i];
        if (_i + 1 == _count && _count < array_length(_lines)) _line = JEI_FitWidth(_line + "..", _scale, _width, _font);
        JEI_PanelLabel(_x, _y + _i * _step, _line, _scale, _align, _color, _font);
    }
}

function JEI_DrawRecipeAmount(_cx, _y, _name, _amount, _scale, _z, _ink) {
    var _amountWidth = JEI_TextWidth(_amount, _scale);
    var _markSize = 5 * _scale;
    var _gap = 3 * _z;
    var _suffixWidth = _amountWidth + _markSize + 2 * _gap;
    var _width = 120 * _z;
    var _nameWidth = JEI_TextWidth(_name, _scale);
    var _lines = JEI_WrapText(_name, _scale, _width, "", _nameWidth);
    var _last = min(2, array_length(_lines) - 1);
    if (_last < 0) return;
    var _line = _lines[_last];
    if (_last < array_length(_lines) - 1) _line = JEI_FitWidth(_line + "..", _scale, _width - _suffixWidth);
    if (_line != _name) _nameWidth = JEI_TextWidth(_line, _scale);
    if (_nameWidth + _suffixWidth > _width) {
        if (_last < 2) { _last += 1; _line = ""; }
        else _line = JEI_FitWidth(_line, _scale, _width - _suffixWidth);
        _nameWidth = _line == "" ? 0 : JEI_TextWidth(_line, _scale);
    }
    var _step = 10 * _scale;
    for (var _i = 0; _i < _last; _i++) JEI_PanelLabel(_cx, _y + _i * _step, _lines[_i], _scale, 5, _ink);
    var _left = _cx - (_nameWidth + _suffixWidth) / 2;
    var _mid = _y + _last * _step;
    if (_line != "") JEI_PanelLabel(_left, _mid, _line, _scale, 4, _ink);
    var _markX = _left + _nameWidth + _gap;
    // The exported game fonts omit the multiplication glyph. Center a drawn mark beside the digits.
    var _half = _markSize * 0.30;
    // Full-width CJK glyphs descend below the game's Latin figures.
    var _amountY = _mid + (JEI_Locale() == 1 ? 2 * _z : 0);
    var _markY = _amountY - 2 * _z;
    var _markMid = _markX + _markSize / 2;
    draw_set_color(_ink);
    draw_line_width(_markMid - _half, _markY - _half, _markMid + _half, _markY + _half, max(1, _z));
    draw_line_width(_markMid - _half, _markY + _half, _markMid + _half, _markY - _half, max(1, _z));
    draw_set_color(c_white);
    JEI_PanelLabel(_markX + _markSize + _gap, _amountY, _amount, _scale, 4, _ink);
}

function JEI_DrawSlot(_s, _entry, _l, _ink, _cube = false, _label = true) {
    var _z = _l.z;
    var _r = _entry.rect;
    var _sprite = asset_get_index(_cube ? "sprGUIIngameEquipmentSlotCube" : "sprGUIIngameInventorySlot");
    JEI_DrawTile(_sprite, _r);
    if (_entry.id < 0) return;
    var _cx = (_r[0] + _r[2]) / 2;
    var _cy = (_r[1] + _r[3]) / 2;
    if (_s.hover == _entry.id) JEI_Fill(_r, c_white, 0.16);
    var _iconSize = _label ? (_r[2] - _r[0]) * 54 / 68 : (_cube ? 42 : 62) * _z;
    JEI_Icon(_entry.id, _cx, _cy - (_cube ? 7 * _z : 0), _iconSize);
    var _count = _entry.amount > 1 ? string(_entry.amount) : "";
    if (_count != "" && _cube) {
        JEI_PanelLabel(_r[2] - 5 * _z, _r[3] - 11 * _z, _count, 1.85 * _z, 6, _ink);
    }
    if (_label) {
        var _scale = _l.materialScale;
        var _name = JEI_Name(_entry.id);
        if (_count == "") JEI_PanelText(_cx, _r[3] + 12 * _z, _name, _scale, 120 * _z, 3, 5, _ink);
        else JEI_DrawRecipeAmount(_cx, _r[3] + 12 * _z, _name, _count, _scale, _z, _ink);
    }
}

function JEI_DrawTile(_sprite, _rect) {
    if (!sprite_exists(_sprite)) return;
    var _w = sprite_get_width(_sprite); var _h = sprite_get_height(_sprite);
    draw_sprite_part_ext(_sprite, 0, 0, 0, _w, _h, _rect[0], _rect[1],
        (_rect[2] - _rect[0]) / _w, (_rect[3] - _rect[1]) / _h, c_white, 1);
}

function JEI_DrawPopupFrame(_s, _l, _title, _item = -1) {
    var _r = _l.popup; var _z = _l.z, _v = _l.lineScale;
    var _left = round(_r[0]); var _top = round(_r[1]);
    var _right = round(_r[2]) - 1; var _bottom = round(_r[3]) - 1;
    var _black = make_color_rgb(27, 9, 25);
    // Recess the frame rails slightly so the corner caps sit over both edges.
    var _colors = [_black, make_color_rgb(77, 67, 105), make_color_rgb(50, 33, 63),
        make_color_rgb(32, 18, 38), make_color_rgb(50, 33, 63), make_color_rgb(63, 49, 82)];
    var _steps = [3, 6, 9, 12, 15, 22];
    for (var _i = 0; _i < array_length(_steps); _i++) {
        var _inset = round(_steps[_i] * _z);
        JEI_Fill([_left + _inset, _top + _inset, _right - _inset, _bottom - _inset], _colors[_i]);
    }
    // Each native cap spans 12 pixels along both edges. Its inner 4x4 area
    // belongs to the equipment panel's tan backing, so cut the cap in two strips.
    var _sprite = asset_get_index("sprGUIIngameEquipmentContainer");
    if (sprite_exists(_sprite)) {
        var _size = 12; var _band = 8; var _wing = _size - _band;
        var _corner = max(6, round(36 * _z));
        var _bandSize = round(_corner * _band / _size);
        var _sourceWidth = sprite_get_width(_sprite);
        var _sourceHeight = min(145, sprite_get_height(_sprite));
        for (var _column = 0; _column < 2; _column++) for (var _row = 0; _row < 2; _row++) {
            var _srcX = _column == 0 ? 0 : _sourceWidth - _size;
            var _dstX = _column == 0 ? _left : _right + 1 - _corner;
            var _srcY = _row == 0 ? 0 : _sourceHeight - _band;
            var _dstY = _row == 0 ? _top : _bottom + 1 - _bandSize;
            draw_sprite_part_ext(_sprite, 0, _srcX, _srcY, _size, _band, _dstX, _dstY,
                _corner / _size, _bandSize / _band, c_white, 1);
            _srcX = _column == 0 ? 0 : _sourceWidth - _band;
            _dstX = _column == 0 ? _left : _right + 1 - _bandSize;
            _srcY = _row == 0 ? _band : _sourceHeight - _size;
            _dstY = _row == 0 ? _top + _bandSize : _bottom + 1 - _corner;
            draw_sprite_part_ext(_sprite, 0, _srcX, _srcY, _band, _wing, _dstX, _dstY,
                _bandSize / _band, (_corner - _bandSize) / _wing, c_white, 1);
        }
    }
    var _ink = JEI_PanelInk();
    var _titleX = _left + 26 * _z;
    if (_item >= 0) {
        JEI_Icon(_item, _left + 44 * _z, _top + 46 * _v, 38 * _z);
        _titleX += 46 * _z;
    }
    var _scale = 2.25 * _v * _s.settings.font;
    var _titleWidth = _r[2] - _titleX - 38 * _z;
    var _twoLines = _item >= 0 && JEI_TextWidth(_title, _scale) > _titleWidth;
    if (_item < 0) JEI_UILabel(_titleX, _top + 45 * _v, _title, _scale, 4, _ink);
    else JEI_PanelText(_titleX, _top + (_twoLines ? 28 : 36) * _v, _title, _scale, _titleWidth, 2, 4, _ink);
    if (_item >= 0) {
        var _doc = variable_struct_get(_s.searchDocs, string(_item));
        var _origin = is_struct(_doc) ? _doc.origin : "Tinkerlands";
        var _notice = _s.recipeCopyNotice;
        var _subtitleY = _top + (_twoLines ? 70 : 61) * _v;
        var _subtitleInk = make_color_rgb(211, 199, 226);
        if (_l.variants > 0 && !is_undefined(_notice) && _l.recipe == _notice.recipe && get_timer() < _notice.expiresAt) {
            var _message = JEI_Text("recipe_id_copied") + _notice.id;
            var _font = JEI_UIFont(_message);
            var _fit = JEI_FitWidth(_message, 1.5 * _v, _titleWidth, _font);
            JEI_PanelLabel(_titleX, _subtitleY, _fit, 1.5 * _v, 4, _subtitleInk, _font);
        } else JEI_PanelLabel(_titleX, _subtitleY, _origin, 1.5 * _v, 4, _subtitleInk);
    }
    JEI_Fill(JEI_Rect(_left + 24 * _z, _top + 79 * _v, _right + 1 - _left - 48 * _z, max(1, _z)), make_color_rgb(121, 105, 143));
}
