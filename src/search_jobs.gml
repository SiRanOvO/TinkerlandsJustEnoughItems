// Query the packed columns with native substring search; yield between matches.
function JEI_SearchIndexStart(_s) {
    _s.searchMetadataContext = undefined;
    _s.searchBlobs = {name:[], modName:[], tooltip:[], tags:[], category:[], nativeId:[], resourceKey:[]};
    _s.searchRows = []; _s.normalItems = [];
    _s.queryCache = {}; _s.queryCacheKeys = []; _s.searchJob = undefined;
    _s.nameScan = -1; _s.namePack = -1; _s.nameDirty = false;
    _s.nextNameScan = 0;
}

function JEI_SearchIndexAdd(_s, _doc, _nativeAt) {
    var _context = _s.searchMetadataContext;
    var _end;
    if (_nativeAt >= 0) {
        _s.searchRows[@ _nativeAt] = _doc;
        if (!_doc.hidden) {
            _s.normalItems[@ _context.visibleAt] = _doc.id;
            _context.visibleAt += 1;
        }
        _end = _nativeAt + 1;
    } else {
        array_push(_s.searchRows, _doc);
        if (!_doc.hidden) array_push(_s.normalItems, _doc.id);
        _end = array_length(_s.searchRows);
    }
    if (_end mod 32 != 0 && _end != array_length(_s.items)) return;
    var _block = (_end - 1) div 32;
    var _start = _block * 32;
    var _parts = _context.packParts;
    for (var _r = _start; _r < _end; _r++) {
        _parts[@ 2 * (_r - _start) + 1] = string_concat(chr(31), chr(57344 + _r), chr(30));
    }
    // Join each completed block once instead of copying all its prefixes.
    var _fields = _context.packFields;
    for (var _i = 0; _i < array_length(_fields); _i++) {
        var _field = _fields[_i];
        for (var _r = _start; _r < _end; _r++) {
            _parts[@ 2 * (_r - _start)] = variable_struct_get(_s.searchRows[_r], _field);
        }
        var _blocks = variable_struct_get(_s.searchBlobs, _field);
        var _packed = string_concat_ext(_parts, 0, 2 * (_end - _start));
        if (_nativeAt >= 0) _blocks[@ _block] = _packed;
        else { array_push(_blocks, _packed); variable_struct_set(_s.searchBlobs, _field, _blocks); }
    }
}

function JEI_PublishSearch(_s, _query, _items) {
    if (_query != _s.search) return;
    _s.externalFiltered = _items;
    _s.externalSearchRevision += 1;
    _s.filterQuery = _query;
    JEI_ApplyCatalogVisibility(_s);
    _s.filterDeveloper = _s.developer; _s.page = 0; _s.scroll = 0;
    var _key = string(_s.developer) + ":" + _query;
    if (!variable_struct_exists(_s.queryCache, _key)) array_push(_s.queryCacheKeys, _key);
    variable_struct_set(_s.queryCache, _key, _items);
    if (array_length(_s.queryCacheKeys) > 32) {
        variable_struct_remove(_s.queryCache, _s.queryCacheKeys[0]); array_delete(_s.queryCacheKeys, 0, 1);
    }
}

function JEI_ApplyCatalogVisibility(_s) {
    var _items = _s.externalFiltered;
    if (_s.editCatalog || _s.settings.hiddenCount == 0) _s.filtered = _items;
    else {
        var _visible = [];
        for (var _i = 0; _i < array_length(_items); _i++)
            if (!JEI_UserHidden(_s, _items[_i])) array_push(_visible, _items[_i]);
        _s.filtered = _visible;
    }
    if (_s.settings.catalogOrder != 0 && !is_undefined(_s.filterQuery) && array_length(_s.filtered) > 1)
        _s.filtered = JEI_SortCatalogItems(_s, _s.filtered, _s.settings.catalogOrder);
    _s.catalogDrawRevision += 1;
}

function JEI_SortCatalogItems(_s, _items, _order) {
    var _keys = [];
    var _docs = _s.searchDocs;
    var _byOrigin = _order == 2; var _separator = chr(1);
    for (var _i = 0; _i < array_length(_items); _i++) {
        var _doc = variable_struct_get(_docs, string(_items[_i]));
        var _memo = variable_struct_get(_doc, "catalogOrderKey");
        if (is_undefined(_memo)) {
            var _name = _doc.pinyin;
            if (_name == "") _name = string_lower(_doc.displayName);
            else {
                var _space = string_pos(" ", _name);
                if (_space > 0) _name = string_copy(_name, 1, _space - 1);
            }
            _memo = [_name, undefined, ""];
            _doc.catalogOrderKey = _memo;
        }
        if (_byOrigin && _memo[1] != _doc.origin) {
            _memo[1] = _doc.origin;
            _memo[2] = string_lower(_memo[1]) + _separator + _memo[0];
            _doc.catalogOrderKey = _memo;
        }
        // Encode the source position as the final character to preserve existing tie order.
        array_push(_keys, (_byOrigin ? _memo[2] : _memo[0]) + _separator + chr(57344 + _i));
    }
    array_sort(_keys, true);
    var _sorted = [];
    for (var _i = 0; _i < array_length(_keys); _i++) {
        var _key = _keys[_i];
        var _source = string_ord_at(_key, string_length(_key)) - 57344;
        array_push(_sorted, _items[_source]);
    }
    return _sorted;
}

function JEI_RequestSearch(_s) {
    if (_s.filterQuery == _s.search && _s.filterDeveloper == _s.developer) { _s.searchJob = undefined; return; }
    if (is_struct(_s.searchJob) && _s.searchJob.query == _s.search && _s.searchJob.developer == _s.developer) return;
    _s.searchJob = undefined;
    var _key = string(_s.developer) + ":" + _s.search;
    if (variable_struct_exists(_s.queryCache, _key)) { JEI_PublishSearch(_s, _s.search, variable_struct_get(_s.queryCache, _key)); return; }
    var _branches = JEI_ParseSearch(_s.search, _s.developer);
    if (array_length(_branches) == 2 && array_length(_branches[0]) == 1 && array_length(_branches[1]) == 1) {
        var _first = _branches[0][0];
        var _second = _branches[1][0];
        if (_first.field == _second.field && _first.value == _second.value) {
            // A | A is one scan; A | -A is the whole visible catalog.
            _branches = _first.negative == _second.negative ? [_branches[0]] : [];
        }
    }
    if (array_length(_branches) == 0) { JEI_PublishSearch(_s, _s.search, _s.developer ? _s.items : _s.normalItems); return; }
    var _union = array_length(_branches) > 1;
    for (var _i = 0; _i < array_length(_branches) && !JEI_ExclusionIndexUpdating(_s); _i++) {
        if (!_branches[_i][0].negative) continue;
        var _excluded = JEI_PlanExclusions(_s, _branches, _i);
        if (is_struct(_excluded)) { _s.searchJob = _excluded; return; }
    }
    _s.searchJob = {query:_s.search, developer:_s.developer, branches:_branches, branch:0, block:0, offset:1, cursor:0,
        anchor:-2, union:_union, exclusions:false, found:[], seen:_union ? array_create(array_length(_s.searchRows), false) : undefined,
        items:[], output:0, sorted:false};
}

function JEI_SearchTick(_s, _budget) {
    var _job = _s.searchJob; if (!is_struct(_job)) return;
    if (_job.query != _s.search || _job.developer != _s.developer) { JEI_RequestSearch(_s); _job = _s.searchJob; if (!is_struct(_job)) return; }
    if (_job.exclusions && JEI_ExclusionIndexUpdating(_s)) {
        // A late translation can change a document before its packed block is ready.
        _s.searchJob = undefined;
        JEI_RequestSearch(_s); _job = _s.searchJob; if (!is_struct(_job)) return;
    }
    var _deadline = get_timer() + _budget;
    if (_job.exclusions) { JEI_ExcludeTick(_s, _job, _deadline); return; }
    var _rows = _s.searchRows; var _rowCount = array_length(_rows);
    var _branch = -1; var _terms = []; var _termCount = 0; var _anchor = -1;
    var _blocks = []; var _blockCount = 0; var _needle = ""; var _needleLength = 0;
    var _skip = -1; var _limit = array_length(_job.branches);
    var _rowSep = chr(31); var _rowEnd = chr(30);
    while (_job.branch < _limit) {
        if (_branch != _job.branch) {
            _branch = _job.branch;
            _terms = _job.branches[_branch]; _termCount = array_length(_terms);
            _anchor = _job.anchor;
            if (_anchor == -2) {
                _anchor = -1; var _best = 0;
                for (var _i = 0; _i < _termCount; _i++) {
                    var _term = _terms[_i]; if (_term.negative) continue;
                    var _score = string_length(_term.value) + (_term.field == "name" ? 100 : 0);
                    if (_score > _best) { _best = _score; _anchor = _i; }
                }
                _job.anchor = _anchor;
            }
            if (_anchor >= 0) {
                var _term = _terms[_anchor];
                _blocks = variable_struct_get(_s.searchBlobs, _term.field); _blockCount = array_length(_blocks);
                _needle = _term.value; _needleLength = string_length(_needle);
                _skip = _term.field != "nativeId" ? _anchor : -1;
            } else {
                _skip = -1;
            }
        }
        var _at = -1;
        if (_anchor >= 0) {
            var _blob = _job.block < _blockCount ? _blocks[_job.block] : "";
            var _pos = _job.block < _blockCount ? string_pos_ext(_needle, _blob, _job.offset) : 0;
            if (_pos > 0) {
                var _end = string_pos_ext(_rowEnd, _blob, _pos);
                var _sep = string_pos_ext(_rowSep, _blob, _pos);
                _job.offset = _end > 0 ? _end + 1 : string_length(_blob) + 1;
                if (_sep > 0 && _sep < _end && _pos + _needleLength <= _sep) _at = string_ord_at(_blob, _sep + 1) - 57344;
            } else { _job.block += 1; _job.offset = _job.block < _blockCount ? 1 : -1; }
        } else if (_job.cursor < _rowCount) { _at = _job.cursor; _job.cursor += 1; }
        else _job.offset = -1;
        if (_at >= 0) {
            var _doc = _rows[_at]; var _ok = _job.developer || !_doc.hidden;
            for (var _t = 0; _ok && _t < _termCount; _t++) {
                if (_t == _skip) continue;
                var _term = _terms[_t];
                if (JEI_SearchTermMatches(_doc, _term) == _term.negative) _ok = false;
            }
            if (_ok) {
                // A single branch walks each matching row once, in catalog order.
                if (!_job.union) array_push(_job.items, _doc.id);
                else if (!_job.seen[_at]) { _job.seen[_at] = true; array_push(_job.found, _at); }
            }
        }
        if (_job.offset < 0) { _job.branch += 1; _job.block = 0; _job.offset = 1; _job.cursor = 0; _job.anchor = -2; }
        if (get_timer() >= _deadline) return;
    }
    if (_job.union && !_job.sorted) {
        // OR branches can visit the same row in any order.
        array_sort(_job.found, true);
        _job.sorted = true;
    }
    while (_job.output < array_length(_job.found)) {
        array_push(_job.items, _rows[_job.found[_job.output]].id); _job.output += 1;
        if (get_timer() >= _deadline) return;
    }
    JEI_PublishSearch(_s, _job.query, _job.items); _s.searchJob = undefined;
}

function JEI_SearchNamesTick(_s, _budget, _force) {
    if (array_length(_s.searchRows) == 0) return;
    var _now = get_timer();
    if (_s.nameScan < 0 && _s.namePack < 0) {
        if (!_force && _now < _s.nextNameScan) return;
        _s.nameScan = 0; _s.nameDirty = false; _s.resourceKeysDirty = false;
    }
    var _deadline = _now + _budget; var _rows = variable_global_get("__DB_ITEM");
    while (_s.nameScan >= 0 && _s.nameScan < array_length(_s.searchRows)) {
        var _doc = _s.searchRows[_s.nameScan]; var _id = _doc.id;
        var _row = _id >= 0 && _id < array_length(_rows) ? _rows[_id] : JEI_ItemRow(_id);
        if (is_array(_row) && array_length(_row) > 2 && (_row[2] != _doc.rawName || _row[1] != _doc.internalKey || _doc.template)) {
            var _old = _doc.name; var _oldKey = _doc.resourceKey;
            JEI_UpdateSearchName(_row, _doc, _s.pinyinEnabled);
            if (_old != _doc.name) _s.nameDirty = true;
            if (_oldKey != _doc.resourceKey) _s.resourceKeysDirty = true;
        }
        _s.nameScan += 1;
        if (get_timer() >= _deadline) return;
    }
    if (_s.nameScan >= 0) {
        _s.nameScan = -1; _s.nextNameScan = get_timer() + 1000000;
        if (_s.nameDirty || _s.resourceKeysDirty) {
            _s.namePack = 0; _s.nameBlob = [];
            if (_s.resourceKeysDirty) _s.resourceKeyBlob = [];
        }
    }
    while (_s.namePack >= 0 && _s.namePack < array_length(_s.searchRows)) {
        var _block = _s.namePack div 32;
        if (_block >= array_length(_s.nameBlob)) array_push(_s.nameBlob, "");
        var _doc = _s.searchRows[_s.namePack];
        var _suffix = chr(31) + chr(57344 + _s.namePack) + chr(30);
        _s.nameBlob[_block] += _doc.name + _suffix;
        if (_s.resourceKeysDirty) {
            if (_block >= array_length(_s.resourceKeyBlob)) array_push(_s.resourceKeyBlob, "");
            _s.resourceKeyBlob[_block] += _doc.resourceKey + _suffix;
        }
        _s.namePack += 1;
        if (get_timer() >= _deadline) return;
    }
    if (_s.namePack >= 0) {
        _s.namePack = -1; _s.searchBlobs.name = _s.nameBlob;
        if (_s.resourceKeysDirty) _s.searchBlobs.resourceKey = _s.resourceKeyBlob;
        _s.queryCache = {}; _s.queryCacheKeys = []; _s.filterQuery = undefined; _s.searchJob = undefined;
        JEI_RequestSearch(_s);
    }
}

function JEI_SearchWork(_s) {
    // Search gets priority; live name checks use a separate small frame budget.
    JEI_SearchTick(_s, 2200);
    JEI_SearchNamesTick(_s, 1200, false);
}
