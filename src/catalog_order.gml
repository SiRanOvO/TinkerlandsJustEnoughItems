function JEI_ApplyCatalogVisibility(_s) {
    var _items = _s.externalFiltered;
    var _order = _s.settings.catalogOrder;
    var _sort = _order != 0 && !is_undefined(_s.filterQuery) && array_length(_items) > 1;
    // Keep only the current full order. Query invalidation also drops it on
    // catalog or name changes. Hiding rows preserves the relative tie order.
    var _view = undefined;
    if (_sort && !JEI_ExclusionIndexUpdating(_s)) {
        var _base = _s.developer ? _s.items : _s.normalItems;
        _view = variable_struct_get(_s.queryCache, "catalogOrder");
        if (is_struct(_view) && (_view.source != _base || _view.order != _order)) _view = undefined;
        // A sort chosen during a search may never see an unfiltered list.
        // Build the reusable order when just a few entries would be omitted.
        if (!is_struct(_view) && JEI_FewCatalogGaps(array_length(_base), array_length(_items))) {
            var _rank = array_create(array_length(_base));
            _view = {source:_base, order:_order, rank:_rank, sorted:JEI_SortCatalogItems(_s, _base, _order, _rank)};
            _s.queryCache.catalogOrder = _view;
        }
        if (_items == _base) {
            _items = _view.sorted;
            _sort = false;
        }
    }
    if (!_s.editCatalog && _s.settings.hiddenCount > 0) _items = JEI_FilterHiddenItems(_s, _items);
    if (_sort && array_length(_items) > 1) {
        _items = is_struct(_view) ? JEI_OrderSubset(_view, _items) : JEI_SortCatalogItems(_s, _items, _order);
    }
    _s.filtered = _items;
    _s.catalogDrawRevision += 1;
}

function JEI_FilterHiddenItems(_s, _items) {
    var _blocks = _s.searchBlobs.resourceKey;
    // Probe one packed column per hidden key only when cheaper than walking the result.
    if (array_length(_blocks) * _s.settings.hiddenCount >= array_length(_items) || JEI_ExclusionIndexUpdating(_s)) {
        var _visible = [];
        for (var _i = 0; _i < array_length(_items); _i++)
            if (!JEI_UserHidden(_s, _items[_i])) array_push(_visible, _items[_i]);
        return _visible;
    }
    var _keys = variable_struct_get_names(_s.settings.hiddenItems);
    var _rows = _s.searchRows;
    var _visible = _items;
    for (var _k = 0; _k < array_length(_keys); _k++) {
        var _key = _keys[_k];
        var _suffix = string_lower(_key) + chr(31);
        for (var _b = 0; _b < array_length(_blocks); _b++) {
            if (string_pos(_suffix, _blocks[_b]) == 0) continue;
            var _end = min((_b + 1) * 32, array_length(_rows));
            for (var _i = _b * 32; _i < _end; _i++) {
                var _doc = _rows[_i];
                if (_doc.internalKey != _key) continue;
                var _at = array_get_index(_visible, _doc.id);
                if (_at < 0) continue;
                // The original array also belongs to public search or the full-order cache.
                if (_visible == _items) {
                    _visible = [];
                    array_copy(_visible, 0, _items, 0, array_length(_items));
                }
                array_delete(_visible, _at, 1);
            }
        }
    }
    return _visible;
}

function JEI_FewCatalogGaps(_total, _count) {
    return (_total - _count) * 64 <= _count;
}

// Every published result is a subsequence of the original catalog. Advance
// through it once so even virtual IDs need no separate ID-to-rank dictionary.
function JEI_OrderSubset(_view, _items) {
    var _base = _view.source, _rank = _view.rank, _sorted = _view.sorted;
    var _count = array_length(_items), _from = 0;
    var _missing = array_length(_base) - _count;
    if (_missing == 0) return _sorted;
    // With unique IDs in source order, positions agree until the next gap.
    // A near-complete result can remove those few ranks from a copy instead.
    if (JEI_FewCatalogGaps(array_length(_base), _count)) {
        var _drop = array_create(_missing);
        for (var _i = 0; _i < _missing; _i++) {
            var _end = _count;
            while (_from < _end) {
                var _mid = (_from + _end) div 2;
                if (_base[_mid + _i] == _items[_mid]) _from = _mid + 1;
                else _end = _mid;
            }
            _drop[@ _i] = _rank[_from + _i];
        }
        array_sort(_drop, false);
        var _copy = [];
        array_copy(_copy, 0, _sorted, 0, array_length(_sorted));
        for (var _i = 0; _i < _missing; _i++) array_delete(_copy, _drop[_i], 1);
        return _copy;
    }
    var _out = array_create(_count);
    for (var _i = 0; _i < _count; _i++) {
        var _pos = array_get_index(_base, _items[_i], _from);
        _out[@ _i] = _rank[_pos];
        _from = _pos + 1;
    }
    array_sort(_out, true);
    for (var _i = 0; _i < _count; _i++) _out[@ _i] = _sorted[_out[_i]];
    return _out;
}

function JEI_SortCatalogItems(_s, _items, _order, _rank = undefined) {
    var _count = array_length(_items), _keys = array_create(_count);
    var _rows = _s.searchRows, _docs = _s.searchDocs, _at = 0;
    var _full = !is_undefined(_rank), _developer = _s.developer;
    var _byOrigin = _order == 2, _separator = chr(1), _origin = undefined, _prefix = "";
    for (var _i = 0; _i < _count; _i++) {
        var _doc;
        if (_full) {
            if (!_developer) while (_rows[_at].hidden) _at++;
            _doc = _rows[_at];
            _at++;
        } else _doc = variable_struct_get(_docs, string(_items[_i]));
        var _name = _doc.pinyin;
        if (_name == "") _name = string_lower(_doc.displayName);
        else {
            var _space = string_pos(" ", _name);
            if (_space > 0) _name = string_copy(_name, 1, _space - 1);
        }
        if (_byOrigin && _origin != _doc.origin) {
            _origin = _doc.origin;
            _prefix = string_lower(_origin) + _separator;
        }
        // Encode the source position as the final character to preserve existing tie order.
        _keys[@ _i] = string_concat(_prefix, _name, _separator, chr(57344 + _i));
    }
    array_sort(_keys, true);
    for (var _i = 0; _i < _count; _i++) {
        var _key = _keys[_i];
        var _source = string_ord_at(_key, string_length(_key)) - 57344;
        if (_full) _rank[@ _source] = _i;
        _keys[@ _i] = _items[_source];
    }
    return _keys;
}
