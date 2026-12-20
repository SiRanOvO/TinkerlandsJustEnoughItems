// Ordering is the final phase of a search. Keep both public and visible
// results intact until the replacement is complete.
function JEI_ApplyCatalogVisibility(_s, _interactive = false) {
    var _items = _s.externalFiltered, _publish = false;
    if (_interactive) _s.displayDirty = true;
    if (_interactive && is_struct(_s.searchJob)) {
        // A pending match will use the current settings when it finishes.
        if (!variable_struct_exists(_s.searchJob, "ordering")) return;
        _items = _s.searchJob.items;
        _publish = _s.searchJob.publish;
    }
    JEI_PrepareDisplay(_s, _items, _publish, _interactive ? get_timer() + 1700 : undefined);
}

function JEI_PrepareDisplay(_s, _items, _publish, _deadline) {
    var _order = _s.settings.catalogOrder;
    var _sort = _order != 0 && (_publish || !is_undefined(_s.filterQuery)) && array_length(_items) > 1;
    if (!_sort && (_s.editCatalog || _s.settings.hiddenCount == 0)) {
        if (!is_undefined(_deadline)) _s.searchJob = undefined;
        JEI_CommitDisplay(_s, _items, _items, _publish);
        return;
    }
    var _j = {query:_s.search, developer:_s.developer, ordering:true, publish:_publish,
        items:_items, order:_order, phase:0, view:undefined, full:false, result:_items,
        cursor:0, from:0, origin:undefined, prefix:""};
    if (_sort) {
        var _base = _s.developer ? _s.items : _s.normalItems;
        var _stable = !JEI_ExclusionIndexUpdating(_s);
        var _orders = JEI_OrderCache(_s);
        _j.slot = _order + (_s.developer ? 2 : 0);
        if (_stable) _j.view = _orders.views[_j.slot];
        if (is_struct(_j.view)) JEI_ProjectOrder(_j);
        else if (_stable && is_struct(_orders.pending) && _orders.pending.slot == _j.slot &&
            JEI_FewCatalogGaps(array_length(_base), array_length(_items))) {
            _j = _orders.pending;
            _orders.pending = undefined;
            _j.query = _s.search; _j.items = _items; _j.publish = _publish;
        } else {
            _j.full = _stable && JEI_FewCatalogGaps(array_length(_base), array_length(_items));
            JEI_StartOrder(_j, _j.full ? _base : _items);
        }
    }
    if (!is_undefined(_deadline)) {
        _s.searchJob = _j;
        if (get_timer() >= _deadline && (_j.phase != 0 || _s.settings.hiddenCount > 0)) return;
    }
    JEI_DisplayTick(_s, _j, _deadline);
}

function JEI_OrderCache(_s) {
    if (!variable_struct_exists(_s.queryCache, "orders"))
        _s.queryCache.orders = {source:_s.normalItems, views:array_create(5, undefined), pending:undefined, ready:false};
    return _s.queryCache.orders;
}

function JEI_StartOrder(_j, _source) {
    _j.source = _source;
    _j.keys = array_create(array_length(_source));
    _j.originOrder = undefined;
    if (_j.full) _j.rank = array_create(array_length(_source));
    // Reuse the normal name-order walk for the most frequent broad search fields.
    if (_j.full && _j.slot == 1) {
        var _size = array_length(_source);
        _j.columns = {name:array_create(_size), resourceKey:array_create(_size)};
    }
    _j.phase = 1;
}

// Idle work only populates the two regular permutations. It cannot publish a search.
function JEI_WarmOrder(_s, _order, _deadline) {
    var _orders = JEI_OrderCache(_s);
    if (is_struct(_orders.views[_order])) return true;
    if (_order == 2 && is_struct(_orders.views[1]) && array_length(_s.origins.runs) == 1) {
        _orders.views[@ 2] = _orders.views[1];
        return true;
    }
    var _j = _orders.pending;
    if (!is_struct(_j) || _j.order != _order) {
        _j = {developer:false, ordering:true, order:_order, slot:_order, view:undefined, full:true,
            cursor:0, from:0, origin:undefined, prefix:""};
        JEI_StartOrder(_j, _s.normalItems);
        _orders.pending = _j;
    }
    JEI_AdvanceOrder(_s, _j, _deadline);
    if (_j.phase != 0) return false;
    _orders.pending = undefined;
    return true;
}

function JEI_CommitDisplay(_s, _items, _visible, _publish) {
    _s.filtered = _visible;
    _s.catalogDrawRevision += 1;
    _s.displayDirty = false;
    if (_publish) JEI_CommitSearch(_s, _items);
}

function JEI_DisplayTick(_s, _j, _deadline) {
    var _timed = !is_undefined(_deadline);
    if (_j.phase != 0) {
        JEI_AdvanceOrder(_s, _j, _deadline);
        if (_j.phase != 0) return;
        if (is_struct(_j.view) && array_length(_j.items) >= 128 && _j.result != _j.view.sorted) {
            // Remember one large projection per order, before manual hides.
            _j.view.subset = _j.items;
            _j.view.projection = _j.result;
        }
        if (_timed && _s.settings.hiddenCount > 0 && get_timer() + 900 >= _deadline) return;
    }
    if (!_s.editCatalog && _s.settings.hiddenCount > 0) {
        if (!JEI_HiddenTick(_s, _j, _deadline)) return;
    }
    if (_timed) _s.searchJob = undefined;
    JEI_CommitDisplay(_s, _j.items, _j.result, _j.publish);
}

function JEI_AdvanceOrder(_s, _j, _deadline) {
    var _timed = !is_undefined(_deadline);
    var _initial = _j.phase;
    while (_j.phase != 0) {
        if (_j.phase == 1) JEI_OrderKeys(_s, _j, _deadline);
        else if (_j.phase == 2) {
            // Native sorting is indivisible. Never append it to a spent slice.
            if (_timed && _initial != 2 && get_timer() + (array_length(_j.keys) > 2000 ? 2100 : 900) >= _deadline) return;
            array_sort(_j.keys, true);
            _j.cursor = 0;
            _j.phase = 3;
        } else if (_j.phase == 3) JEI_OrderDecode(_j, _deadline);
        else if (_j.phase == 4) {
            _j.view = {source:_j.source, rank:_j.rank, sorted:_j.keys, subset:undefined};
            if (_j.slot == 1) _s.queryCache.orders.columns = _j.columns;
            _s.queryCache.orders.views[@ _j.slot] = _j.view;
            if (!variable_struct_exists(_j, "items")) { _j.phase = 0; return; }
            JEI_ProjectOrder(_j);
        } else if (_j.phase == 5) JEI_ProjectRanks(_j, _deadline);
        else if (_j.phase == 6) JEI_RemoveGaps(_j, _deadline);
        if (_timed && get_timer() >= _deadline) return;
    }
}

function JEI_HiddenTick(_s, _j, _deadline) {
    var _items = _j.result;
    var _blocks = _s.searchBlobs.resourceKey;
    // Probe one packed column per hidden key only when cheaper than walking the result.
    if (!variable_struct_exists(_j, "hiddenAt")) {
        _j.hiddenAt = 0;
        _j.scan = array_length(_blocks) * _s.settings.hiddenCount >= array_length(_items) || JEI_ExclusionIndexUpdating(_s);
        _j.visible = _j.scan ? [] : _items;
        if (!_j.scan) _j.hiddenKeys = variable_struct_get_names(_s.settings.hiddenItems);
    }
    var _visible = _j.visible;
    if (_j.scan) {
        var _i = _j.hiddenAt, _count = array_length(_items);
        while (_i < _count) {
            var _end = min(_count, _i + 16);
            for (; _i < _end; _i++)
                if (!JEI_UserHidden(_s, _items[_i])) array_push(_visible, _items[_i]);
            if (!is_undefined(_deadline) && get_timer() >= _deadline && _i < _count) {
                _j.visible = _visible; _j.hiddenAt = _i;
                return false;
            }
        }
        _j.result = _visible;
        return true;
    }
    var _keys = _j.hiddenKeys;
    var _rows = _s.searchRows;
    for (var _k = _j.hiddenAt; _k < array_length(_keys); _k++) {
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
        if (!is_undefined(_deadline) && get_timer() + 650 >= _deadline && _k + 1 < array_length(_keys)) {
            _j.visible = _visible; _j.hiddenAt = _k + 1;
            return false;
        }
    }
    _j.result = _visible;
    return true;
}

function JEI_FewCatalogGaps(_total, _count) {
    return (_total - _count) * 64 <= _count;
}

// Mod order uses the exact same name order inside each origin. With few
// contiguous origins, sort their prefixes once and reuse the existing ranks.
// Fragmented catalogs keep the ordinary, interruptible string-key path.
function JEI_OriginOrder(_orders, _runs) {
    var _names = _orders.views[1];
    if (!is_struct(_names)) return undefined;
    var _size = array_length(_runs);
    if (_size == 0 || _size > 32) return undefined;
    var _prefixes = array_create(_size);
    for (var _i = 0; _i < _size; _i++) _prefixes[@ _i] = string_lower(_runs[_i].origin) + chr(1);
    array_sort(_prefixes, true);
    return {runs:_runs, prefixes:_prefixes, rank:_names.rank, next:0, from:0, offset:0};
}

function JEI_OriginKeys(_j, _deadline) {
    var _g = _j.originOrder, _runs = _g.runs, _rank = _g.rank;
    var _keys = _j.keys, _count = array_length(_keys), _i = _j.cursor;
    while (_i < _count) {
        if (_i == _g.from) {
            var _origin = string_lower(_runs[_g.next].origin) + chr(1);
            _g.offset = array_get_index(_g.prefixes, _origin) * _count;
            _g.next++;
            _g.from = _g.next < array_length(_runs) ? _runs[_g.next].start : _count;
        }
        var _end = min(_g.from, _i + 32), _offset = _g.offset;
        // Lexicographic (origin, name rank, original index). The final
        // component lets the decoder recover the source row without a map.
        for (; _i < _end; _i++) _keys[@ _i] = (_offset + _rank[_i]) * _count + _i;
        if (!is_undefined(_deadline) && get_timer() >= _deadline) break;
    }
    _j.cursor = _i;
    if (_i == _count) _j.phase = 2;
}

function JEI_OrderKeys(_s, _j, _deadline) {
    if (_j.full && _j.slot == 2) {
        if (_j.cursor == 0) _j.originOrder = JEI_OriginOrder(JEI_OrderCache(_s),_s.origins.runs);
        if (is_struct(_j.originOrder)) { JEI_OriginKeys(_j, _deadline); return; }
    }
    var _items = _j.source, _keys = _j.keys, _count = array_length(_items);
    var _rows = _s.searchRows, _docs = _s.searchDocs, _at = _j.from;
    var _full = _j.full, _developer = _j.developer, _i = _j.cursor;
    var _collect = _full && _j.slot == 1;
    if (_collect) {
        var _names = _j.columns.name, _resources = _j.columns.resourceKey;
    }
    var _byOrigin = _j.order == 2, _separator = chr(1), _origin = _j.origin, _prefix = _j.prefix;
    while (_i < _count) {
        var _end = min(_count, _i + 12);
        for (; _i < _end; _i++) {
            var _doc;
            if (_full) {
                if (!_developer) while (_rows[_at].hidden) _at++;
                _doc = _rows[_at];
                _at++;
                if (_collect) {
                    _names[@ _i] = _doc.name;
                    _resources[@ _i] = _doc.resourceKey;
                }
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
        if (!is_undefined(_deadline) && get_timer() >= _deadline) break;
    }
    _j.origin = _origin; _j.prefix = _prefix; _j.cursor = _i; _j.from = _at;
    if (_i == _count) _j.phase = 2;
}

function JEI_OrderDecode(_j, _deadline) {
    var _keys = _j.keys, _count = array_length(_keys), _i = _j.cursor;
    var _numeric = is_struct(_j.view), _full = _j.full;
    var _fromRanks = _full && is_struct(_j.originOrder);
    var _items = _numeric ? _j.view.sorted : _j.source;
    var _rank = _full ? _j.rank : undefined;
    while (_i < _count) {
        var _end = min(_count, _i + 32);
        if (_numeric) {
            for (; _i < _end; _i++) _keys[@ _i] = _items[_keys[_i]];
        } else {
            for (; _i < _end; _i++) {
                var _key = _keys[_i];
                var _source = _fromRanks ? _key mod _count : string_ord_at(_key, string_length(_key)) - 57344;
                if (_full) _rank[@ _source] = _i;
                _keys[@ _i] = _items[_source];
            }
        }
        if (!is_undefined(_deadline) && get_timer() >= _deadline) break;
    }
    _j.cursor = _i;
    if (_i < _count) return;
    if (_full) _j.phase = 4;
    else { _j.result = _keys; _j.phase = 0; }
}

// Project a subsequence of the original IDs, retaining ties and virtual IDs.
function JEI_ProjectOrder(_j) {
    var _count = array_length(_j.items), _total = array_length(_j.view.source);
    _j.full = false;
    _j.from = 0; _j.cursor = 0;
    if (_j.view.subset == _j.items) {
        _j.result = _j.view.projection;
        _j.phase = 0;
    } else if (_count == _total) {
        _j.result = _j.view.sorted;
        _j.phase = 0;
    } else if (JEI_FewCatalogGaps(_total, _count)) {
        _j.keys = array_create(_total - _count);
        _j.phase = 6;
    } else {
        _j.keys = array_create(_count);
        _j.phase = 5;
    }
}

function JEI_ProjectRanks(_j, _deadline) {
    var _base = _j.view.source, _rank = _j.view.rank, _out = _j.keys;
    var _items = _j.items, _count = array_length(_items), _from = _j.from, _i = _j.cursor;
    while (_i < _count) {
        var _end = min(_count, _i + 32);
        for (; _i < _end; _i++) {
            var _pos = array_get_index(_base, _items[_i], _from);
            _out[@ _i] = _rank[_pos];
            _from = _pos + 1;
        }
        if (!is_undefined(_deadline) && get_timer() >= _deadline) break;
    }
    _j.cursor = _i; _j.from = _from;
    if (_i == _count) _j.phase = 2;
}

function JEI_RemoveGaps(_j, _deadline) {
    var _base = _j.view.source, _rank = _j.view.rank, _sorted = _j.view.sorted;
    var _items = _j.items, _count = array_length(_items), _from = _j.from;
    var _drop = _j.keys, _missing = array_length(_drop);
    // Unique IDs in source order agree until the next gap.
    for (var _i = _j.cursor; _i < _missing; _i++) {
        var _end = _count;
        while (_from < _end) {
            var _mid = (_from + _end) div 2;
            if (_base[_mid + _i] == _items[_mid]) _from = _mid + 1;
            else _end = _mid;
        }
        _drop[@ _i] = _rank[_from + _i];
        if (!is_undefined(_deadline) && get_timer() >= _deadline) {
            _j.cursor = _i + 1; _j.from = _from;
            return;
        }
    }
    array_sort(_drop, false);
    var _copy = [];
    array_copy(_copy, 0, _sorted, 0, array_length(_sorted));
    for (var _i = 0; _i < _missing; _i++) array_delete(_copy, _drop[_i], 1);
    _j.result = _copy;
    _j.phase = 0;
}
