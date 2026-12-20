// If an OR branch contains only exclusions, every row outside that branch's
// excluded set already matches. Only rows in that set need the other branches.
function JEI_ExclusionIndexUpdating(_s) {
    return (_s.nameScan >= 0 || _s.namePack >= 0) && (_s.nameDirty || _s.resourceKeysDirty);
}

function JEI_PlanExclusions(_s, _branches, _branch) {
    var _terms = _branches[_branch]; var _columns = [];
    for (var _i = 0; _i < array_length(_terms); _i++) {
        var _term = _terms[_i];
        if (!_term.negative) return undefined;
        array_push(_columns, variable_struct_get(_s.searchBlobs, _term.field));
    }
    // Sample only to choose whether to join short runs of apparently empty blocks.
    var _bulk = array_length(_terms) == 1 && _terms[0].field != "tooltip";
    var _blocks = array_length(_columns[0]);
    for (var _b = 0; _bulk && _b < _blocks; _b += max(1, _blocks div 8))
        _bulk = string_pos(_terms[0].value, _columns[0][_b]) == 0;
    if (!_bulk && array_length(_branches) == 1 && array_length(_terms) == 1) {
        var _dense = JEI_PlanDenseSearch(_s, _branches);
        if (is_struct(_dense)) return _dense;
    }
    var _alternatives = [];
    for (var _i = 0; _i < array_length(_branches); _i++) if (_i != _branch) array_push(_alternatives, _branches[_i]);
    // When the only alternative requires a positive term, its absence from
    // a block rules out that entire branch for every excluded row in it.
    var _required = undefined, _includeBlocks = undefined;
    if (array_length(_alternatives) == 1) {
        var _other = _alternatives[0];
        for (var _i = 0; _i < array_length(_other); _i++) {
            if (_other[_i].negative) continue;
            _required = _other[_i].value;
            _includeBlocks = variable_struct_get(_s.searchBlobs, _other[_i].field);
            break;
        }
    }
    return {query:_s.search, developer:_s.developer, exclusions:true, terms:_terms, alternatives:_alternatives,
        required:_required, includeBlocks:_includeBlocks, checkAlternatives:array_length(_alternatives) > 0,
        columns:_columns, bulk:_bulk,
        cursor:0, rowEnd:0, active:[], ordinal:-1, copyFrom:0, items:[]};
}

function JEI_ExcludeKeepGap(_job, _base, _at) {
    var _keep = _at - _job.copyFrom;
    if (_keep > 0) array_copy(_job.items, array_length(_job.items), _base, _job.copyFrom, _keep);
    _job.copyFrom = _at + 1;
}

// With the original marker counts proven, a sparse block needs at most eight
// native substring hits. Otherwise use the exact, time-sliced row path.
function JEI_ExcludeSparseBlock(_job, _rows, _base, _term, _blob) {
    var _needle = _term.value; var _sep = chr(31); var _stop = chr(30);
    if (string_pos(_sep, _needle) || string_pos(_stop, _needle) || string_count(_needle, _blob) > 8) return false;
    var _size = _job.rowEnd - _job.cursor;
    if (string_count(_sep, _blob) != _size || string_count(_stop, _blob) != _size) return false;
    var _needleLength = string_length(_needle); var _offset = 1;
    while (true) {
        var _pos = string_pos_ext(_needle, _blob, _offset);
        if (_pos <= 0) break;
        var _rowEnd = string_pos_ext(_stop, _blob, _pos);
        _offset = _rowEnd + 1;
        if (_pos + _needleLength > _rowEnd - 2) continue;
        var _row = string_ord_at(_blob, _rowEnd - 1) - 57344;
        var _doc = _rows[_row];
        if ((!_job.developer && _doc.hidden) || (_term.field == "nativeId" && _doc.nativeId != _needle) ||
            (_job.checkAlternatives && JEI_SearchMatches(_doc, _job.alternatives))) continue;
        var _at = _job.developer ? _row : array_get_index(_base, _doc.id, _job.copyFrom);
        JEI_ExcludeKeepGap(_job, _base, _at);
    }
    return true;
}

function JEI_ExcludeTick(_s, _job, _deadline) {
    var _rows = _s.searchRows; var _length = array_length(_rows);
    var _base = _job.developer ? _s.items : _s.normalItems;
    while (_job.cursor < _length) {
        if (_job.cursor == _job.rowEnd) {
            var _block = _job.cursor div 32;
            if (_job.bulk) {
                // Join small runs only as temporary scratch; no second retained index.
                var _column = _job.columns[0];
                var _blocks = min(12, array_length(_column) - _block);
                var _raw = string_concat_ext(_column, _block, _blocks);
                if (string_pos(_job.terms[0].value, _raw) == 0) {
                    _job.rowEnd = min(_length, (_block + _blocks) * 32);
                    _job.cursor = _job.rowEnd;
                    if (get_timer() >= _deadline) return;
                    continue;
                }
                _job.bulk = false;
            }
            _job.rowEnd = min(_length, (_block + 1) * 32);
            _job.ordinal = -1;
            // Absence from a packed block proves absence in each row.
            var _active = []; var _last = "";
            for (var _i = 0; _i < array_length(_job.terms); _i++) {
                var _term = _job.terms[_i]; var _blob = _job.columns[_i][_block];
                if (string_pos(_term.value, _blob) > 0) { array_push(_active, _term); _last = _blob; }
            }
            _job.active = _active;
            if (array_length(_active) > 0 && !is_undefined(_job.includeBlocks))
                _job.checkAlternatives = string_pos(_job.required, _job.includeBlocks[_block]) > 0;
            if (array_length(_active) == 0 || (array_length(_active) == 1 && JEI_ExcludeSparseBlock(_job, _rows, _base, _active[0], _last))) {
                _job.cursor = _job.rowEnd;
                if (get_timer() >= _deadline) return;
                continue;
            }
        }
        JEI_ExcludeScanRows(_job, _rows, _base);
        if (get_timer() >= _deadline) return;
    }
    var _tail = array_length(_base) - _job.copyFrom;
    if (_job.copyFrom == 0) _job.items = _base;
    else if (_tail > 0) array_copy(_job.items, array_length(_job.items), _base, _job.copyFrom, _tail);
    JEI_PublishSearch(_s, _job.query, _job.items, _deadline);
}

function JEI_ExcludeScanRows(_job, _rows, _base) {
    var _active = _job.active; var _count = array_length(_active);
    var _alternatives = _job.alternatives; var _other = _job.checkAlternatives;
    var _developer = _job.developer;
    var _at = _job.cursor; var _ordinal = _job.ordinal;
    // Bound the dense scan without paying a timer call and job-field writes per row.
    var _end = min(_job.rowEnd, _at + (_other || _count > 2 ? 1 : 8));
    var _field = _active[0].field; var _needle = _active[0].value;
    var _exact = _field == "nativeId";
    var _from = _job.copyFrom;
    for (; _at < _end; _at++) {
        var _doc = _rows[_at];
        if (!_developer && _doc.hidden) continue;
        var _value = variable_struct_get(_doc, _field);
        var _drop = _exact ? _value == _needle : string_pos(_needle, _value) > 0;
        for (var _i = 1; !_drop && _i < _count; _i++) _drop = JEI_SearchTermMatches(_doc, _active[_i]);
        if (_drop && (!_other || !JEI_SearchMatches(_doc, _alternatives))) {
            if (_ordinal < 0) _ordinal = _developer ? _at : array_get_index(_base, _doc.id, _from);
            if (_ordinal > _from) array_copy(_job.items, array_length(_job.items), _base, _from, _ordinal - _from);
            _from = _ordinal + 1;
        }
        if (_ordinal >= 0) _ordinal += 1;
    }
    _job.copyFrom = _from; _job.ordinal = _ordinal; _job.cursor = _end;
}

// A frequent term, its complement, or up to three frequent positive alternatives
// can visit each row once. Sampling only chooses the scan method.
function JEI_PlanDenseSearch(_s, _branches) {
    if (array_length(_branches) > 3 || array_length(_branches[0]) != 1) return undefined;
    var _first = _branches[0][0];
    var _field = _first.field;
    if (_field == "nativeId" || _field == "tooltip") return undefined;
    var _other = "", _third = "";
    if (array_length(_branches) >= 2) {
        if (_first.negative || array_length(_branches[1]) != 1) return undefined;
        var _second = _branches[1][0];
        if (_second.negative || _second.field != _field) return undefined;
        _other = _second.value;
        if (array_length(_branches) == 3) {
            if (array_length(_branches[2]) != 1) return undefined;
            var _last = _branches[2][0];
            if (_last.negative || _last.field != _field) return undefined;
            _third = _last.value;
        }
    }
    var _blocks = variable_struct_get(_s.searchBlobs, _field);
    var _column = undefined, _needle = _first.value;
    if (!_s.developer && _field == "modName" && array_length(_s.origins.runs) <= 32) _column = _s.origins.runs;
    else {
        var _step = max(1, array_length(_blocks) div 8);
        var _left = ceil(array_length(_blocks) / _step), _hits = 0;
        // At most 12 hits per sample, so 40 already requires four occupied blocks.
        for (var _i = 0; _hits < 40; _i += _step) {
            if (_hits + 12 * _left < 40) return undefined;
            var _blob = _blocks[_i];
            var _count = string_count(_needle, _blob);
            if (_other != "") _count += string_count(_other, _blob);
            if (_third != "") _count += string_count(_third, _blob);
            _hits += min(_count, 12);
            _left--;
        }
        if (!_s.developer && variable_struct_exists(_s.queryCache, "orders")) {
            var _columns = variable_struct_get(_s.queryCache.orders, "columns");
            if (is_struct(_columns)) _column = variable_struct_get(_columns, _field);
        }
    }
    return {query:_s.search, developer:_s.developer, exclusions:false, dense:true, column:_column,
        field:_field, needle:_needle, other:_other, third:_third, negative:_first.negative, blocks:_blocks, cursor:0, items:[]};
}
