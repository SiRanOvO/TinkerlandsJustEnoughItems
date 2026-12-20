// Query the packed columns with native substring search; yield between matches.
function JEI_SearchIndexStart(_s) {
    _s.searchMetadataContext = undefined;
    _s.displayDirty = false;
    _s.searchBlobs = {name:[], modName:[], tooltip:[], tags:[], category:[], nativeId:[], resourceKey:[]};
    _s.searchRows = []; _s.normalItems = [];
    _s.origins = {runs:[], count:0, name:undefined, origin:undefined};
    _s.queryCache = {}; _s.queryCacheKeys = []; _s.searchJob = undefined;
    _s.nameScan = -1; _s.namePack = -1; _s.nameDirty = false;
    _s.nextNameScan = 0;
}

// Ranges follow the public order. The same few records serve @ searches
// and the mod sort, including before the idle name sort has been prepared.
function JEI_IndexOrigin(_s, _doc) {
    if (_doc.hidden) return;
    var _r = _s.origins;
    if (_r.name != _doc.modName || _r.origin != _doc.origin) {
        _r.name = _doc.modName; _r.origin = _doc.origin;
        array_push(_r.runs, {start:_r.count, name:_r.name, origin:_r.origin});
    }
    _r.count++;
}

function JEI_SearchIndexAdd(_s, _doc, _nativeAt) {
    JEI_IndexOrigin(_s,_doc);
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
    JEI_PackSearchRows(_s, _context, _end, _nativeAt >= 0);
}

function JEI_PackSearchRows(_s, _context, _end, _preallocated) {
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
        if (_preallocated) _blocks[@ _block] = _packed;
        else { array_push(_blocks, _packed); variable_struct_set(_s.searchBlobs, _field, _blocks); }
    }
}

function JEI_PublishSearch(_s, _query, _items, _deadline = undefined) {
    if (_query != _s.search) return;
    _s.searchJob = undefined;
    JEI_PrepareDisplay(_s, _items, true, _deadline);
}

function JEI_CommitSearch(_s, _items) {
    var _query = _s.search;
    _s.externalFiltered = _items;
    _s.externalSearchRevision += 1;
    _s.filterQuery = _query;
    _s.filterDeveloper = _s.developer; _s.page = 0; _s.scroll = 0;
    var _key = string(_s.developer) + ":" + _query;
    if (!variable_struct_exists(_s.queryCache, _key)) array_push(_s.queryCacheKeys, _key);
    variable_struct_set(_s.queryCache, _key, _items);
    if (array_length(_s.queryCacheKeys) > 32) {
        variable_struct_remove(_s.queryCache, _s.queryCacheKeys[0]); array_delete(_s.queryCacheKeys, 0, 1);
    }
}

// Only a stricter substring on the same field is a subset. Numeric IDs,
// exclusion, union and input that changes search mode keep the full plan.
function JEI_RefineSearch(_s, _branches) {
    if (array_length(_branches) != 1 || array_length(_branches[0]) != 1 ||
        _s.filterDeveloper != _s.developer || is_undefined(_s.filterQuery) || _s.filterQuery == "" ||
        array_length(_s.externalFiltered) > array_length(_s.searchBlobs.name)) return false;
    var _term = _branches[0][0];
    if (_term.negative || _term.field == "nativeId") return false;
    var _prior = JEI_ParseSearch(_s.filterQuery, _s.developer);
    if (array_length(_prior) != 1 || array_length(_prior[0]) != 1) return false;
    var _old = _prior[0][0];
    if (_old.negative || _old.field != _term.field || !string_pos(_old.value, _term.value)) return false;
    _s.searchJob = {query:_s.search, developer:_s.developer, refine:_s.externalFiltered,
        term:_term, cursor:0, items:[], exclusions:false, dense:false};
    return true;
}

function JEI_RefineTick(_s, _job, _deadline) {
    var _from = _job.refine, _items = _job.items, _docs = _s.searchDocs;
    var _count = array_length(_from), _at = _job.cursor, _term = _job.term;
    while (_at < _count) {
        var _end = min(_count, _at + 12);
        for (; _at < _end; _at++) {
            var _id = _from[_at];
            if (JEI_SearchTermMatches(variable_struct_get(_docs,string(_id)), _term)) array_push(_items, _id);
        }
        if (get_timer() >= _deadline && _at < _count) { _job.cursor = _at; _job.items = _items; return; }
    }
    JEI_PublishSearch(_s,_job.query,_items,_deadline);
}

function JEI_RequestSearch(_s, _synchronous = false) {
    if (is_struct(_s.searchJob) && _s.searchJob.query == _s.search && _s.searchJob.developer == _s.developer) return;
    _s.searchJob = undefined;
    if (_s.filterQuery == _s.search && _s.filterDeveloper == _s.developer) {
        if (_s.displayDirty) JEI_ApplyCatalogVisibility(_s, true);
        return;
    }
    var _deadline = _synchronous ? undefined : get_timer() + 1800;
    var _key = string(_s.developer) + ":" + _s.search;
    if (variable_struct_exists(_s.queryCache, _key)) { JEI_PublishSearch(_s, _s.search, variable_struct_get(_s.queryCache, _key), _deadline); return; }
    var _branches = JEI_ParseSearch(_s.search, _s.developer);
    if (array_length(_branches) == 2 && array_length(_branches[0]) == 1 && array_length(_branches[1]) == 1) {
        var _first = _branches[0][0];
        var _second = _branches[1][0];
        if (_first.field == _second.field && _first.value == _second.value) {
            // A | A is one scan; A | -A is the whole visible catalog.
            _branches = _first.negative == _second.negative ? [_branches[0]] : [];
        }
    }
    if (array_length(_branches) == 0) { JEI_PublishSearch(_s, _s.search, _s.developer ? _s.items : _s.normalItems, _deadline); return; }
    var _union = array_length(_branches) > 1;
    if (!JEI_ExclusionIndexUpdating(_s)) {
        if (JEI_RefineSearch(_s, _branches)) return;
        var _dense = _branches[0][0].negative ? undefined : JEI_PlanDenseSearch(_s, _branches);
        if (is_struct(_dense)) { _s.searchJob = _dense; return; }
        for (var _i = 0; _i < array_length(_branches); _i++) {
            if (!_branches[_i][0].negative) continue;
            var _excluded = JEI_PlanExclusions(_s, _branches, _i);
            if (is_struct(_excluded)) { _s.searchJob = _excluded; return; }
        }
    }
    _s.searchJob = {query:_s.search, developer:_s.developer, branches:_branches, branch:0, block:0, offset:1, cursor:0,
        anchor:-2, union:_union, exclusions:false, dense:false, found:[], seen:_union ? array_create(array_length(_s.searchRows), false) : undefined,
        items:[], output:0, sorted:false};
}

// Columns follow normalItems, so a hit already has the right public position.
function JEI_ColumnSearchTick(_s, _job, _deadline) {
    var _values = _job.column, _ids = _s.normalItems, _count = array_length(_ids);
    var _needle = _job.needle, _other = _job.other, _third = _job.third;
    var _at = _job.cursor, _items = _job.items, _negative = _job.negative;
    if (_job.field == "modName") {
        // Adjacent rows often belong to the same mod. Copy whole matching
        // spans of the public order without examining the per-item text.
        var _runs = array_length(_values);
        while (_at < _runs) {
            var _run = _values[_at++], _value = _run.name;
            if ((string_pos(_needle,_value)>0 || (_other!="" && string_pos(_other,_value)>0) ||
                (_third!="" && string_pos(_third,_value)>0)) != _negative) {
                var _end = _at < _runs ? _values[_at].start : _count;
                array_copy(_items,array_length(_items),_ids,_run.start,_end-_run.start);
            }
            if (_at < _runs && get_timer() >= _deadline) { _job.cursor=_at; _job.items=_items; return; }
        }
        JEI_PublishSearch(_s,_job.query,_items,_deadline);
        return;
    }
    while (_at < _count) {
        var _end = min(_count, _at + 24);
        if (_other == "") {
            for (; _at < _end; _at++)
                if ((string_pos(_needle, _values[_at]) > 0) != _negative) array_push(_items, _ids[_at]);
        } else {
            for (; _at < _end; _at++) {
                var _value = _values[_at];
                if (string_pos(_needle, _value) || string_pos(_other, _value) ||
                    (_third != "" && string_pos(_third, _value))) array_push(_items, _ids[_at]);
            }
        }
        if (get_timer() >= _deadline && _at < _count) {
            _job.cursor = _at;
            _job.items = _items;
            return;
        }
    }
    JEI_PublishSearch(_s, _job.query, _items, _deadline);
}

function JEI_DenseSearchTick(_s, _job, _deadline) {
    if (is_array(_job.column)) { JEI_ColumnSearchTick(_s, _job, _deadline); return; }
    var _rows = _s.searchRows, _count = array_length(_rows);
    var _field = _job.field, _names = _field == "name", _developer = _job.developer;
    var _needle = _job.needle, _other = _job.other, _either = _other != "", _third = _job.third;
    var _at = _job.cursor, _items = _job.items, _negative = _job.negative;
    while (_at < _count) {
        // Negative searches keep the rows of an empty block. Check the budget every 16 rows.
        var _blob = _job.blocks[_at div 32];
        if (_negative || _at mod 32 != 0 || string_pos(_needle, _blob) ||
            (_either && (string_pos(_other, _blob) || (_third != "" && string_pos(_third, _blob))))) {
            var _end = min(_count, _at + 16);
            for (; _at < _end; _at++) {
                var _doc = _rows[_at];
                if (!_developer && _doc.hidden) continue;
                var _value = _names ? _doc.name : variable_struct_get(_doc, _field);
                if ((string_pos(_needle, _value) > 0 || (_either && (string_pos(_other, _value) > 0 ||
                    (_third != "" && string_pos(_third, _value) > 0)))) != _negative)
                    array_push(_items, _doc.id);
            }
        } else _at += 32;
        if (get_timer() >= _deadline && _at < _count) {
            _job.cursor = _at;
            _job.items = _items;
            return;
        }
    }
    JEI_PublishSearch(_s, _job.query, _items, _deadline);
}

function JEI_SearchTick(_s, _budget) {
    var _job = _s.searchJob; if (!is_struct(_job)) return;
    if (_job.query != _s.search || _job.developer != _s.developer) { JEI_RequestSearch(_s); _job = _s.searchJob; if (!is_struct(_job)) return; }
    // Reserve headroom for the last batch and the native sort.
    var _deadline = get_timer() + (_budget == 2200 ? 2000 : _budget);
    if (variable_struct_exists(_job, "ordering")) { JEI_DisplayTick(_s, _job, _deadline); return; }
    if (variable_struct_exists(_job,"refine")) { JEI_RefineTick(_s,_job,_deadline); return; }
    if ((_job.exclusions || _job.dense) && JEI_ExclusionIndexUpdating(_s)) {
        // A late translation can change a document before its packed block is ready.
        _s.searchJob = undefined;
        JEI_RequestSearch(_s); return;
    }
    if (_job.exclusions) { JEI_ExcludeTick(_s, _job, _deadline); return; }
    if (_job.dense) { JEI_DenseSearchTick(_s, _job, _deadline); return; }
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
            var _blob, _pos;
            if (_job.offset == 1) {
                // Skip up to eight empty blocks per budget check. Reuse the first match.
                var _block = _job.block; var _stop = min(_blockCount, _block + 8);
                _pos = 0;
                for (; _block < _stop; _block++) {
                    _blob = _blocks[_block];
                    _pos = string_pos(_needle, _blob);
                    if (_pos > 0) break;
                }
                _job.block = _block;
            } else {
                _blob = _blocks[_job.block];
                _pos = string_pos_ext(_needle, _blob, _job.offset);
                if (_pos == 0) _job.block += 1;
            }
            if (_pos > 0) {
                var _end = string_pos_ext(_rowEnd, _blob, _pos);
                var _sep = string_pos_ext(_rowSep, _blob, _pos);
                _job.offset = _end > 0 ? _end + 1 : string_length(_blob) + 1;
                if (_sep > 0 && _sep < _end && _pos + _needleLength <= _sep) _at = string_ord_at(_blob, _sep + 1) - 57344;
            } else _job.offset = _job.block < _blockCount ? 1 : -1;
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
        if (_budget >= 1800 && get_timer() + 400 >= _deadline) return;
        array_sort(_job.found, true);
        _job.sorted = true;
    }
    while (_job.output < array_length(_job.found)) {
        array_push(_job.items, _rows[_job.found[_job.output]].id); _job.output += 1;
        if (get_timer() >= _deadline) return;
    }
    JEI_PublishSearch(_s, _job.query, _job.items, _deadline);
}

function JEI_RepackSearchBlock(_docs, _blobs, _field, _block, _end) {
    var _start = _block * 32;
    var _parts = array_create(_end - _start);
    for (var _r = _start; _r < _end; _r++) {
        var _value = variable_struct_get(_docs[_r], _field);
        _parts[@ _r - _start] = string_concat(_value, chr(31), chr(57344 + _r), chr(30));
    }
    _blobs[@ _block] = string_concat_ext(_parts);
}

function JEI_SearchNamesTick(_s, _budget, _force) {
    // The cold writer serializes documents before their packed columns.
    // Publish late translations only after the core file has been closed.
    if (is_struct(_s.catalogJob) && _s.catalogJob.stage == 12) return;
    var _docs = _s.searchRows; var _count = array_length(_docs);
    if (_count == 0) return;
    var _now = get_timer();
    if (_s.nameScan < 0) {
        if (!_force && _now < _s.nextNameScan) return;
        _s.nameScan = 0; _s.nameDirty = false; _s.resourceKeysDirty = false;
    }
    var _deadline = _now + _budget; var _rows = variable_global_get("__DB_ITEM");
    var _at = _s.nameScan;
    while (_at < _count) {
        var _block = _at div 32; var _end = min((_block + 1) * 32, _count);
        var _names = false; var _keys = false;
        while (_at < _end) {
            var _doc = _docs[_at]; var _id = _doc.id;
            var _row = _id >= 0 && _id < array_length(_rows) ? _rows[_id] : JEI_ItemRow(_id);
            if (is_array(_row) && array_length(_row) > 2 && (_row[2] != _doc.rawName || _row[1] != _doc.internalKey || _doc.template)) {
                var _old = _doc.name; var _oldKey = _doc.resourceKey;
                JEI_UpdateSearchName(_row, _doc, _s.pinyinEnabled);
                if (_old != _doc.name) _names = true;
                if (_oldKey != _doc.resourceKey) _keys = true;
            }
            _at += 1;
            if (get_timer() >= _deadline) break;
        }
        // A world reset retains the documents and blocks, but discards the scan cursor.
        // Keep them in sync before yielding, even partway through a block.
        if (_names || _keys) {
            if (_names) JEI_RepackSearchBlock(_docs, _s.searchBlobs.name, "name", _block, _end);
            if (_keys) JEI_RepackSearchBlock(_docs, _s.searchBlobs.resourceKey, "resourceKey", _block, _end);
            _s.nameDirty = _s.nameDirty || _names;
            _s.resourceKeysDirty = _s.resourceKeysDirty || _keys;
            _s.searchJob = undefined; // Saved offsets into the old block are invalid.
        }
        if (get_timer() >= _deadline) { _s.nameScan = _at; return; }
    }
    _s.nameScan = -1; _s.nextNameScan = get_timer() + 1000000;
    if (_s.nameDirty || _s.resourceKeysDirty) {
        _s.queryCache = {}; _s.queryCacheKeys = []; _s.filterQuery = undefined; _s.searchJob = undefined;
        JEI_RequestSearch(_s);
    }
}

function JEI_SearchWork(_s) {
    // Search gets priority; live name checks use a separate small frame budget.
    JEI_SearchTick(_s, 2200);
    JEI_SearchNamesTick(_s, 1200, false);
}
