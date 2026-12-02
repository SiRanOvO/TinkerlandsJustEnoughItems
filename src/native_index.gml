// Static game relationships. Player state, live item names and third-party providers stay dynamic.
function JEI_NativeIndexInfo() {
    if (!variable_global_exists("__JEI_NativeIndex")) variable_global_set("__JEI_NativeIndex", @NATIVE_INDEX@);
    return variable_global_get("__JEI_NativeIndex");
}

function JEI_NativeIndexPart(_file, _offset, _part) {
    var _packed = buffer_create(_part[1], buffer_fixed, 1);
    buffer_load_partial(_packed, _file, _offset + _part[0], _part[1], 0);
    var _raw = -1;
    if (buffer_sha1(_packed, 0, _part[1]) == _part[2]) _raw = buffer_decompress(_packed);
    buffer_delete(_packed);
    if (_raw < 0) return undefined;
    var _json = buffer_read(_raw, buffer_string);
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
    _w.hiddenCount = _data.meta.hiddenCount; _w.cubeCount = _data.meta.cubeCount; _w.cubeSkipped = _data.meta.cubeSkipped;
    JEI_RestoreCubeIds(_w);
    _j.nativeLinks = [[_data.sourceRows, _data.sourceLabels], [_data.byItem, _w.byItem, _w.allRecipes], [_data.byUses, _w.byUses, _w.allRecipes],
        [_data.acquisitions, _w.acquisitions, _data.sourceRows]];
    _j.part = 0; _j.at = 0; _j.stage = -1;
    return true;
}

function JEI_NativeIndexStep(_j) {
    var _read = _j.nativeRead;
    if (is_struct(_read)) {
        var _part = _read.blocks[_read.entry[_read.at]];
        var _value = JEI_NativeIndexPart(_read.file, _read.offset, _part);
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
    var _labels = _j.part == 0;
    if (!_labels && _j.at == 0) _j.nativeKeys = variable_struct_get_names(_links[0]);
    var _length = _labels ? array_length(_links[0]) : array_length(_j.nativeKeys);
    var _end = min(_j.at + 64, _length);
    for (var _i = _j.at; _i < _end; _i++) {
        if (_labels) {
            var _source = _links[0][_i]; _source.name = _links[1][_source.name];
        } else {
            var _key = _j.nativeKeys[_i];
            variable_struct_set(_links[1], _key, JEI_CacheLinks(_links[2], variable_struct_get(_links[0], _key)));
        }
    }
    _j.at = _end;
    if (_end < _length) return;
    _j.at = 0; _j.part++;
    if (_j.part == array_length(_j.nativeLinks)) {
        _j.nativeLinks = undefined; _j.nativeKeys = undefined; _j.part = 0;
        _j.work.acquisitionsReady = true; _j.usedNativeIndex = true; _j.stage = 9;
    }
}
