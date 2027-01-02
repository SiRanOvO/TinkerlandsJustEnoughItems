function JEI_Rect(_x, _y, _w, _h) { return [_x, _y, _x + _w, _y + _h]; }
function JEI_SurfaceColor() { return make_color_rgb(25, 22, 30); }
function JEI_PanelInk() { return make_color_rgb(252, 240, 224); }
function JEI_ClampColumns(_count) { return clamp(floor(_count), 4, 12); }
function JEI_SidebarWidth(_z, _cols) { return (44 + 48 * _cols) * _z; }

// Keep text and its controls together as the GUI shrinks. At most 1.6x
// leaves room for all 12 columns and the tallest recipe under the pause bar.
function JEI_PanelScale(_z) { return max(_z, min(0.9, 1.6 * _z)); }

// At 1.25 the game's 48-unit Fusion advance maps to its native 12-pixel
// Chinese glyph grid. Use that grid for small body text before measuring it.
function JEI_ReadingScale(_size) {
    if (_size >= 1.5) return _size;
    return JEI_Locale() == 1 ? 1.25 : max(_size, 1.15);
}

function JEI_CatalogOverlaps(_rect, _areas) {
    for (var _i = 0; _i < array_length(_areas); _i++) {
        var _a = _areas[_i];
        if (_rect[0] < _a[2] && _rect[2] > _a[0] && _rect[1] < _a[3] && _rect[3] > _a[1]) return true;
    }
    return false;
}

function JEI_CatalogExcludedPoint(_l, _x, _y) {
    for (var _i = 0; _i < array_length(_l.exclusions); _i++)
        if (JEI_Hit(_l.exclusions[_i], _x, _y)) return true;
    return false;
}

function JEI_CatalogPagerSpan(_left, _right, _top, _height, _minimum, _areas) {
    var _free = [[_left, _right]];
    for (var _i = 0; _i < array_length(_areas); _i++) {
        var _a = _areas[_i];
        if (_a[1] >= _top + _height || _a[3] <= _top) continue;
        var _next = [];
        for (var _j = 0; _j < array_length(_free); _j++) {
            var _part = _free[_j];
            if (_a[0] >= _part[1] || _a[2] <= _part[0]) array_push(_next, _part);
            else {
                if (_a[0] - _part[0] >= _minimum) array_push(_next, [_part[0], _a[0]]);
                if (_part[1] - _a[2] >= _minimum) array_push(_next, [_a[2], _part[1]]);
            }
        }
        _free = _next;
    }
    var _best = undefined;
    var _width = _minimum;
    for (var _i = 0; _i < array_length(_free); _i++) {
        var _part = _free[_i];
        var _span = _part[1] - _part[0];
        if (_span >= _width) { _best = _part; _width = _span; }
    }
    return _best;
}

function JEI_CatalogSlotPosition(_l, _index) {
    if (is_undefined(_l.catalogSlots))
        return [(_index mod _l.cols) * _l.slot, (_index div _l.cols) * _l.slot];
    return _l.catalogSlots[_index];
}

function JEI_ApplyCatalogExclusions(_s, _l) {
    _l.exclusions = [];
    _l.catalogSlots = undefined;
    _l.showCatalogPager = true;
    _l.showCatalogFooter = true;
    _l.catalogPageX = _l.w / 2;
    if (!_s.open) return;
    var _areas = JEI_ExternalGuiExclusionAreas();
    for (var _i = 0; _i < array_length(_areas); _i++) {
        if (JEI_CatalogOverlaps(_l.sidebar, [_areas[_i]])) array_push(_l.exclusions, _areas[_i]);
    }
    if (array_length(_l.exclusions) == 0) return;

    // Use a single cached slot map for drawing, paging and input. Keep the
    // advertised sidebar width unchanged so Storage layout never feeds back.
    var _key = string([_l.gw, _l.gh, _l.cols, _l.grid, _l.exclusions]);
    var _cache = _s.catalogExclusionLayout;
    if (!is_struct(_cache) || _cache.key != _key) {
        var _z = _l.catalogScale;
        var _pagerY = _l.previous[1];
        var _footerY = _l.search[1];
        var _top = _l.grid[1];
        var _end = _l.search[1] - 10 * _z;
        while (_footerY >= _l.previous[1] && JEI_CatalogOverlaps(
            JEI_Rect(_l.search[0], _footerY, _l.toggle[2] - _l.search[0], 46 * _z), _l.exclusions))
            _footerY -= 48 * _z;
        if (_footerY >= _l.previous[1]) _end = _footerY - 10 * _z;
        var _pagerSpan = undefined;
        while (_pagerY + 30 * _z <= _end) {
            _pagerSpan = JEI_CatalogPagerSpan(_l.previous[0], _l.next[2], _pagerY, 30 * _z, 164 * _z, _l.exclusions);
            if (!is_undefined(_pagerSpan)) break;
            _pagerY += 48 * _z;
        }
        if (!is_undefined(_pagerSpan)) _top = max(_top, _pagerY + 36 * _z);
        var _slots = []; var _ordinals = [];
        var _topOffset = _top - _l.grid[1];
        var _rows = max(0, floor((_end - _top) / _l.slot));
        for (var _row = 0; _row < _rows; _row++) for (var _col = 0; _col < _l.cols; _col++) {
            var _dx = _col * _l.slot;
            var _dy = _topOffset + _row * _l.slot;
            if (!JEI_CatalogOverlaps(JEI_Rect(_l.grid[0] + _dx, _l.grid[1] + _dy, _l.slot, _l.slot), _l.exclusions)) {
                array_push(_ordinals, array_length(_slots));
                array_push(_slots, [_dx, _dy]);
            } else array_push(_ordinals, -1);
        }
        _cache = {key:_key, slots:_slots, ordinals:_ordinals, top:_top, pagerSpan:_pagerSpan,
            footer:_footerY >= _l.previous[1], pagerY:_pagerY, footerY:_footerY};
        _s.catalogExclusionLayout = _cache;
    }
    _l.catalogSlots = _cache.slots;
    _l.catalogExclusionMap = _cache;
    _l.capacity = array_length(_cache.slots);
    _l.grid[3] = _l.gh;
    _l.showCatalogPager = !is_undefined(_cache.pagerSpan);
    _l.showCatalogFooter = _cache.footer;
    if (_l.showCatalogPager) {
        var _span = _cache.pagerSpan;
        _l.catalogPageX = (_span[0] + _span[1]) / 2;
        _l.previous = JEI_Rect(_span[0], _cache.pagerY, 34 * _l.catalogScale, 30 * _l.catalogScale);
        _l.next = JEI_Rect(_span[1] - 34 * _l.catalogScale, _cache.pagerY, 34 * _l.catalogScale, 30 * _l.catalogScale);
    } else {
        _l.previous = [0,0,0,0];
        _l.next = [0,0,0,0];
    }
    _l.search = _cache.footer ? JEI_Rect(_l.search[0], _cache.footerY, _l.search[2] - _l.search[0], 46 * _l.catalogScale) : [0,0,0,0];
    _l.toggle = _cache.footer ? JEI_Rect(_l.toggle[0], _cache.footerY, 40 * _l.catalogScale, 46 * _l.catalogScale) : [0,0,0,0];
}

function JEI_LayoutSourceRows(_l, _entries, _px, _y, _offset, _limit) {
    var _z = _l.z, _pitch = 55 * _l.lineScale;
    var _start = 0, _end = min(_limit, array_length(_entries) - _offset);
    // Mixed recipe/source panels scroll the content behind a scissor.
    // Keep one neighbouring row for partially visible text and icons.
    var _clip = _l.recipeViewport;
    if (is_array(_clip)) {
        _start = max(0, floor((_clip[1] - _y) / _pitch) - 1);
        _end = min(_end, ceil((_clip[3] - _y) / _pitch) + 1);
    }
    var _width = _l.storageModal && _l.variants > 0 ? 550 : 600;
    for (var _i = _start; _i < _end; _i++) {
        var _entry = _entries[_offset + _i];
        var _rect = JEI_Rect(_px + 25 * _z, _y + _i * _pitch, _width * _z, 51 * _l.lineScale);
        if (variable_struct_exists(_entry, "source")) array_push(_l.sourceSlots, {rect:_rect, source:_entry.source});
        else array_push(_l.sourceGroups, {rect:_rect, kind:_entry.kind, expanded:_entry.expanded});
    }
}

function JEI_SettingsSections(_tab) {
    if (_tab == 0) return [
        ["settings_item_list", [["columns",40], ["catalogOrder",40], ["editCatalog",54]]],
        ["settings_gameplay", [["autoPause",52]]],
        ["settings_advanced", [["developer",54]]]];
    return [
        ["settings_lookup", [["recipes",36], ["uses",36]]],
        ["settings_list_search", [["overlay",36], ["search",36], ["previous",36], ["next",36]]],
        ["settings_advanced", [["copy_recipe",36]]]];
}

function JEI_LayoutSettings(_s, _l, _x, _y) {
    var _tab = _s.configTab; var _scroll = _s.configScroll[_tab];
    var _layout = _s.configGeometry;
    if (!is_struct(_layout) || _layout.tab != _tab || _layout.x != _x || _layout.y != _y ||
        _layout.z != _l.z || _layout.scroll != _scroll) {
        _layout = JEI_ConfigGeometry(_tab, _x, _y, _l.z, _scroll);
        _s.configScroll[@ _tab] = _layout.scroll;
        _s.configGeometry = _layout;
    }
    // Only immutable geometry is reused. Values, hover and input state stay live.
    _l.panel = _l.popup;
    _l.tabs = _layout.tabs;
    _l.configViewport = _layout.configViewport;
    _l.configScrollMax = _layout.configScrollMax;
    _l.configTrack = _layout.configTrack;
    _l.configThumb = _layout.configThumb;
    _l.configSections = _layout.configSections;
    if (_tab == 0) {
        _l.columnsRow = _layout.columnsRow;
        _l.catalogOrder = _layout.catalogOrder;
        _l.editCatalog = _layout.editCatalog;
        _l.options = _layout.options;
        _l.developer = _layout.developer;
        _l.columnControls = _layout.columnControls;
    } else _l.bindings = _layout.bindings;
}

function JEI_ConfigGeometry(_tab, _x, _y, _z, _scroll) {
    var _l = {tab:_tab, x:_x, y:_y, z:_z};
    _l.tabs = [JEI_Rect(_x + 28 * _z, _y + 89 * _z, 294 * _z, 38 * _z),
        JEI_Rect(_x + 328 * _z, _y + 89 * _z, 294 * _z, 38 * _z)];
    // Only the shortcuts tab needs space below the list for binding feedback.
    var _bodyTop = 142; var _bodyBottom = _tab == 0 ? 486 : 462;
    _l.configViewport = [_x + 28 * _z, _y + _bodyTop * _z, _x + 609 * _z, _y + _bodyBottom * _z];
    var _sections = JEI_SettingsSections(_tab);
    var _content = 4;
    for (var _i = 0; _i < array_length(_sections); _i++) {
        _content += 24 + (_i > 0 ? 13 : 0);
        var _entries = _sections[_i][1];
        for (var _j = 0; _j < array_length(_entries); _j++) _content += _entries[_j][1];
    }
    var _visible = _bodyBottom - _bodyTop;
    var _max = max(0, _content - _visible);
    _l.configScrollMax = _max;
    var _offset = clamp(_scroll, 0, _max);
    _l.scroll = _offset;
    _l.configTrack = JEI_Rect(_x + 615 * _z, _l.configViewport[1], 10 * _z, _visible * _z);
    _l.configThumb = undefined;
    if (_max > 0) {
        var _thumb = max(18, _visible * _visible / _content);
        _l.configThumb = JEI_Rect(_l.configTrack[0], _l.configTrack[1] + (_visible - _thumb) * _z * _offset / _max, 10 * _z, _thumb * _z);
    }
    var _top = _l.configViewport[1] + 4 * _z - round(_offset * _z);
    _l.configSections = [];
    var _rows = {};
    for (var _i = 0; _i < array_length(_sections); _i++) {
        if (_i > 0) _top += 13 * _z;
        array_push(_l.configSections, {label:_sections[_i][0], y:_top + 9 * _z});
        _top += 24 * _z;
        var _entries = _sections[_i][1];
        for (var _j = 0; _j < array_length(_entries); _j++) {
            var _entry = _entries[_j];
            variable_struct_set(_rows, _entry[0], JEI_Rect(_l.configViewport[0], _top, 581 * _z, _entry[1] * _z));
            _top += _entry[1] * _z;
        }
    }
    if (_tab == 0) {
        _l.columnsRow = _rows.columns;
        _l.catalogOrder = _rows.catalogOrder;
        _l.editCatalog = _rows.editCatalog;
        _l.options = [_rows.autoPause];
        _l.developer = _rows.developer;
        var _arrowsY = (_l.columnsRow[1] + _l.columnsRow[3]) / 2 - 15 * _z;
        _l.columnControls = [JEI_Rect(_x + 495 * _z, _arrowsY, 26 * _z, 30 * _z),
            JEI_Rect(_x + 580 * _z, _arrowsY, 26 * _z, 30 * _z)];
    } else {
        _l.bindings = [];
        var _names = JEI_BindingNames();
        for (var _i = 0; _i < array_length(_names); _i++)
            array_push(_l.bindings, variable_struct_get(_rows, _names[_i]));
    }
    return _l;
}

function JEI_DetailTagLayout(_s, _z) {
    var _doc = variable_struct_get(_s.searchDocs, string(_s.selected));
    var _scale = JEI_ReadingScale(1.85 * _z * _s.settings.font);
    var _language = JEI_Locale();
    if (!is_struct(_doc) || _doc.hidden && !_s.developer ||
        !_s.editCatalog && _s.settings.hiddenCount > 0 && JEI_UserHidden(_s, _s.selected)) return {lines:[]};
    var _cached = _s.detailTagLayout;
    if (is_struct(_cached) && _cached.doc == _doc && _cached.scale == _scale && _cached.z == _z && _cached.language == _language) return _cached;
    var _layout = {doc:_doc, scale:_scale, z:_z, language:_language, lines:[]};
    _s.detailTagLayout = _layout;
    var _tags = {queries:[], seen:{}};
    JEI_AddTagQueries(_doc, _doc.tagLabels, _tags);
    var _width = 596 * _z;
    var _line = "";
    for (var _i = 0; _i < array_length(_tags.queries); _i++) {
        var _tag = _tags.queries[_i];
        if (JEI_TextWidth(_tag, _scale, JEI_UIFont(_tag)) > _width) continue;
        var _next = _line == "" ? _tag : _line + "   " + _tag;
        if (JEI_TextWidth(_next, _scale, JEI_UIFont(_next)) > _width) {
            array_push(_layout.lines, _line);
            if (array_length(_layout.lines) == 3) return _layout;
            _line = _tag;
        } else _line = _next;
    }
    if (_line != "") array_push(_layout.lines, _line);
    return _layout;
}

function JEI_DetailDescriptionLayout(_s, _z) {
    var _doc = variable_struct_get(_s.searchDocs, string(_s.selected));
    if (_s.viewMode != "recipes" || !is_struct(_doc) || _doc.description == "") return {lines:[]};
    var _scale = JEI_ReadingScale(1.67 * _z * _s.settings.font);
    var _layout = _s.detailDescriptionLayout;
    if (is_struct(_layout) && _layout.doc == _doc && _layout.scale == _scale && _layout.z == _z) return _layout;
    var _width = 596 * _z;
    var _font = JEI_UIFont(_doc.description);
    var _lines = JEI_WrapText(_doc.description, _scale, _width, _font);
    var _overflow = array_length(_lines) > 2;
    if (_overflow) {
        _lines = [_lines[0], JEI_FitWidth(_lines[1] + "…", _scale, _width, _font)];
    }
    _layout = {doc:_doc, scale:_scale, z:_z, font:_font, lines:_lines, overflow:_overflow};
    _s.detailDescriptionLayout = _layout;
    return _layout;
}

function JEI_DetailStationLabel(_s, _recipe, _scale, _limit) {
    var _name = JEI_StationName(_recipe);
    if (_s.viewMode == "uses") _name = JEI_InlineUI(JEI_Text("uses") + " · ") + _name;
    var _font = variable_global_get("__FONTS").normalString;
    var _label = _s.detailStationLabel;
    if (is_struct(_label) && _label.source == _name && _label.font == _font &&
        _label.scale == _scale && _label.limit == _limit) return _label;
    // Both input and drawing lay out the detail; share the text measurement, not the hit box.
    var _width = JEI_TextWidth(_name, _scale, _font);
    var _shown = _width <= _limit ? _name : JEI_FitWidth(_name, _scale, _limit, _font);
    _label = {source:_name, font:_font, scale:_scale, limit:_limit, text:_shown, width:min(_width, _limit)};
    _s.detailStationLabel = _label;
    return _label;
}
