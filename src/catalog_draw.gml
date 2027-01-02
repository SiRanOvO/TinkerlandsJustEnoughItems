function JEI_FreeCatalogSurface(_s) {
    var _cache = _s.catalogSurface;
    if (is_struct(_cache) && surface_exists(_cache.surface)) surface_free(_cache.surface);
    _s.catalogSurface = undefined;
}

function JEI_DrawCatalogIcons(_s, _l, _first, _count, _x, _y) {
    var _z = _l.catalogScale; var _slot = _l.slot;
    for (var _i = 0; _i < _count; _i++) {
        var _id = _s.filtered[_first + _i];
        var _pos = JEI_CatalogSlotPosition(_l, _i);
        var _ix = _x + _pos[0];
        var _iy = _y + _pos[1];
        var _blueprint = JEI_IsBlueprint(_id);
        JEI_Icon(_id, _ix + _slot / 2, _iy + _slot / 2, 40 * _z, _blueprint);
        if (_s.editCatalog && JEI_UserHidden(_s, _id)) {
            JEI_Fill(JEI_Rect(_ix + 2 * _z, _iy + 2 * _z, _slot - 4 * _z, _slot - 4 * _z), c_black, 0.55);
            JEI_Fill(JEI_Rect(_ix + 9 * _z, _iy + _slot - 7 * _z, _slot - 18 * _z, 3 * _z), make_color_rgb(244,126,110));
        }
    }
}

function JEI_DrawCatalogGrid(_s, _l, _cream) {
    var _first = _s.page * _l.capacity;
    var _count = min(_l.capacity, array_length(_s.filtered) - _first);
    if (_count <= 0) return;
    var _z = _l.catalogScale; var _x = _l.grid[0]; var _y = _l.grid[1]; var _slot = _l.slot;
    if (_s.hover >= 0 || _s.detailOpen) {
        // Only the selected and hovered IDs can need a mark on this page.
        for (var _mark = 0; _mark < 2; _mark++) {
            var _selected = _mark == 0;
            var _id = _selected ? _s.selected : _s.hover;
            if (_id < 0 || (_selected ? !_s.detailOpen : _s.detailOpen && _id == _s.selected)) continue;
            var _i = array_get_index(_s.filtered, _id, _first) - _first;
            if (_i < 0 || _i >= _count) continue;
            var _pos = JEI_CatalogSlotPosition(_l, _i);
            var _left = _x + _pos[0]; var _top = _y + _pos[1];
            if (_selected)
                JEI_Fill(JEI_Rect(_left + 6 * _z, _top + _slot - 3 * _z, _slot - 12 * _z, max(1, 2 * _z)), _cream, 0.85);
            else JEI_Fill(JEI_Rect(_left + _z, _top + _z, _slot - 2 * _z, _slot - 2 * _z), _cream, 0.24);
        }
    }
    var _cache = _s.catalogSurface;
    var _originX = floor(_x); var _originY = floor(_y);
    var _blend = gpu_get_blendmode_ext_sepalpha();
    if (!is_struct(_cache) || _cache.revision != _s.catalogDrawRevision || _cache.first != _first ||
        _cache.count != _count || _cache.cols != _l.cols || _cache.slot != _slot || _cache.y != _y ||
        _cache.slots != _l.catalogSlots || !surface_exists(_cache.surface)) {
        JEI_FreeCatalogSurface(_s);
        var _w = ceil(_l.grid[2]) - _originX;
        var _last = JEI_CatalogSlotPosition(_l, _count - 1);
        var _h = ceil(_y + _last[1] + _slot) - _originY;
        var _surface = surface_create(_w, _h);
        if (!surface_exists(_surface)) {
            JEI_DrawCatalogIcons(_s, _l, _first, _count, _x, _y);
            return;
        }
        surface_set_target(_surface);
        draw_clear_alpha(c_black, 0);
        // Composite premultiplied icons so translucent pixels and badges keep their edges.
        gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
        JEI_DrawCatalogIcons(_s, _l, _first, _count, _x - _originX, _y - _originY);
        surface_reset_target();
        _cache = {surface:_surface, revision:_s.catalogDrawRevision, first:_first, count:_count, cols:_l.cols,
            slot:_slot, y:_y, slots:_l.catalogSlots};
        _s.catalogSurface = _cache;
    }
    gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha);
    draw_surface(_cache.surface, _originX, _originY);
    gpu_set_blendmode_ext_sepalpha(_blend[0], _blend[1], _blend[2], _blend[3]);
}
