// Static game relationships. Player state, live item names and third-party providers stay dynamic.
function JEI_NativeIndexInfo() {
    if (!variable_global_exists("__JEI_NativeIndex")) variable_global_set("__JEI_NativeIndex", @NATIVE_INDEX@);
    return variable_global_get("__JEI_NativeIndex");
}

function JEI_NativeIndexBuffer(_file, _offset, _part) {
    var _packed = buffer_create(_part[1], buffer_fixed, 1);
    buffer_load_partial(_packed, _file, _offset + _part[0], _part[1], 0);
    var _raw = -1;
    if (buffer_sha1(_packed, 0, _part[1]) == _part[2]) _raw = buffer_decompress(_packed);
    buffer_delete(_packed);
    return _raw;
}

function JEI_NativeIndexPart(_file, _offset, _part, _blocks = undefined) {
    var _raw = JEI_NativeIndexBuffer(_file, _offset, _part);
    if (_raw < 0) return undefined;
    if (array_length(_part) == 4) {
        var _base = JEI_NativeIndexBuffer(_file, _offset, _blocks[_part[3]]);
        if (_base < 0) { buffer_delete(_raw); return undefined; }
        // Copy the unchanged ends from the base; parse only the exact target JSON.
        var _baseLength = buffer_peek(_raw, 0, buffer_u32);
        var _prefix = buffer_peek(_raw, 4, buffer_u32);
        var _suffix = buffer_peek(_raw, 8, buffer_u32);
        var _middle = buffer_peek(_raw, 12, buffer_u32);
        var _merged = buffer_create(_prefix + _middle + _suffix, buffer_fixed, 1);
        if (_prefix > 0) buffer_copy(_base, 0, _prefix, _merged, 0);
        if (_middle > 0) buffer_copy(_raw, 16, _middle, _merged, _prefix);
        if (_suffix > 0) buffer_copy(_base, _baseLength - _suffix, _suffix, _merged, _prefix + _middle);
        buffer_delete(_base);
        buffer_delete(_raw);
        _raw = _merged;
    }
    var _json = buffer_peek(_raw, 0, buffer_string);
    buffer_delete(_raw);
    return json_parse(_json);
}

function JEI_NativeIndexFile() {
    var _names = array_concat(["Just_Enough_Items_@VERSION@.zip"], variable_global_get("__MOD_LIST__"));
    var _member = "jei-native-index.bin";
    var _length = string_length(_member);
    var _header = buffer_create(_length + 1, buffer_fixed, 1);
    var _found = "";
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _path = "mods/" + _names[_i];
        if (!file_exists(_path)) continue;
        // build.py places a stored index first. Repacked archives can always use live indexing.
        buffer_load_partial(_header, _path, 30, _length, 0);
        if (buffer_peek(_header, 0, buffer_string) == _member) { _found = _path; break; }
    }
    buffer_delete(_header);
    return _found;
}

function JEI_BeginNativeIndex(_j) {
    var _info = JEI_NativeIndexInfo();
    if (is_undefined(_info)) return false;
    var _file = JEI_NativeIndexFile();
    if (_file == "") return false;
    var _manifest = JEI_NativeIndexPart(_file, 0, _info);
    if (!is_struct(_manifest)) return false;
    var _entry = variable_struct_get(_manifest.sets, _j.nativeSignature);
    if (is_undefined(_entry)) return false;
    _j.nativeRead = {file:_file, offset:_info[0] + _info[1], fields:_manifest.fields,
        blocks:_manifest.blocks, entry:_entry, data:{}, at:0};
    _j.stage = -1;
    return true;
}

function JEI_BindNativeIndex(_j, _data) {
    var _live = {};
    var _scripts = variable_global_get("__DB_SCRIPT");
    for (var _i = 0; _i < array_length(_scripts); _i++) {
        var _r = _scripts[_i];
        if (is_array(_r) && array_length(_r) > 1) variable_struct_set(_live, string(_r[1]), true);
    }
    var _callbacks = variable_struct_get_names(_data.callbacks);
    for (var _i = 0; _i < array_length(_callbacks); _i++) {
        var _key = _callbacks[_i];
        if (variable_struct_exists(_live, _key) != variable_struct_get(_data.callbacks, _key)) return false;
    }
    var _w = _j.work;
    _w.scriptKeys = _live; _w.keyCache.keys = _data.itemKeys;
    variable_global_set("__JEI_ItemKeys", _w.keyCache);
    _w.items = _data.items; _w.allRecipes = _data.allRecipes;
    _w.sources = _data.sources; _w.development = _data.development;
    _w.byItem = _data.byItem; _w.byUses = _data.byUses; _w.acquisitions = _data.acquisitions;
    _w.hiddenCount = _data.meta.hiddenCount; _w.cubeCount = _data.meta.cubeCount; _w.cubeSkipped = _data.meta.cubeSkipped;
    JEI_RestoreCubeIds(_w);
    _j.nativeLinks = [[_data.sourceRows, _data.sourceLabels], [_w.byItem, _w.allRecipes], [_w.byUses, _w.allRecipes],
        [_w.acquisitions, _data.sourceRows]];
    _j.part = 0; _j.at = 0; _j.stage = -1;
    return true;
}

function JEI_NativeIndexStep(_j) {
    var _read = _j.nativeRead;
    if (is_struct(_read)) {
        var _part = _read.blocks[_read.entry[_read.at]];
        var _value = JEI_NativeIndexPart(_read.file, _read.offset, _part, _read.blocks);
        if (is_undefined(_value)) { _j.nativeRead = undefined; _j.stage = 0; return; }
        variable_struct_set(_read.data, _read.fields[_read.at], _value);
        _read.at++;
        if (_read.at == array_length(_read.fields)) {
            if (!JEI_BindNativeIndex(_j, _read.data)) _j.stage = 0;
            _j.nativeRead = undefined;
        }
        return;
    }
    var _links = _j.nativeLinks[_j.part];
    var _target = _links[1];
    var _labels = _j.part == 0;
    if (!_labels && _j.at == 0) _j.nativeKeys = variable_struct_get_names(_links[0]);
    var _length = _labels ? array_length(_links[0]) : array_length(_j.nativeKeys);
    var _end = min(_j.at + 64, _length);
    var _i = _j.at;
    var _remaining = 512;
    while (_i < _end) {
        if (_labels) {
            var _source = _links[0][_i]; _source.name = _target[_source.name];
        } else {
            var _ordinals = variable_struct_get(_links[0], _j.nativeKeys[_i]);
            var _count = array_length(_ordinals);
            // Budget by links as well as lists; even one large list must advance the job.
            if (_count > _remaining && _i > _j.at) break;
            // build.py checked the exact blocks verified above. Disk caches still use JEI_CacheLinks.
            for (var _link = 0; _link < _count; _link++)
                _ordinals[@ _link] = _target[_ordinals[_link]];
            _remaining -= _count;
        }
        _i++;
    }
    _j.at = _i;
    if (_i < _length) return;
    _j.at = 0; _j.part++;
    if (_j.part == array_length(_j.nativeLinks)) {
        _j.nativeLinks = undefined; _j.nativeKeys = undefined; _j.part = 0;
        _j.work.acquisitionsReady = true; _j.usedNativeIndex = true; _j.stage = 9;
    }
}
