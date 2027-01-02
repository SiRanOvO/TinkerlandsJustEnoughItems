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

function JEI_BeginNativeIndex(_j, _tryBase = false) {
    var _info = JEI_NativeIndexInfo();
    if (is_undefined(_info)) return false;
    var _file = JEI_NativeIndexFile();
    if (_file == "") return false;
    var _manifest = JEI_NativeIndexPart(_file, 0, _info);
    if (!is_struct(_manifest)) return false;
    var _entry = variable_struct_get(_manifest.sets, _j.nativeSignature);
    if (is_undefined(_entry)) {
        if (!_tryBase || !variable_struct_exists(_manifest,"bases")) return false;
        var _base = _j.hashJob.base;
        if (is_undefined(_base)) {
            _base = JEI_BaseTables(_j.work);
            if (!is_struct(_base)) return false;
            JEI_CacheHashStart(_base, _base.fixedTables);
        }
        _base.manifest = _manifest;
        _j.extension = _base;
    }
    _j.hashJob.base = undefined;
    var _stamp = variable_struct_exists(_manifest,"identities") ? variable_struct_get(_manifest.identities,_j.nativeSignature) : undefined;
    // An exact catalog with mod recipes cannot serve as an append-only base.
    // Its search plan belongs only to the full validated signature.
    if (!is_undefined(_entry) && is_undefined(_stamp)) _stamp = _j.nativeSignature;
    _j.nativeRead = {file:_file, offset:_info[0] + _info[1], fields:_manifest.fields,
        blocks:_manifest.blocks, entry:_entry, data:{}, at:0, searchBase:_stamp, translated:false,
        searchPlans:variable_struct_get(_manifest,"searchPlans")};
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
    if (is_struct(_j.extension) && !JEI_PrepareExtension(_j, _data)) return false;
    _w.scriptKeys = _live; _w.keyCache.keys = _data.itemKeys;
    if (!is_struct(_j.extension)) variable_global_set("__JEI_ItemKeys", _w.keyCache);
    _w.items = _data.items; _w.allRecipes = _data.allRecipes;
    _w.sources = _data.sources; _w.development = _data.development;
    _w.byItem = _data.byItem; _w.byUses = _data.byUses; _w.acquisitions = _data.acquisitions;
    _w.hiddenCount = _data.meta.hiddenCount; _w.cubeCount = _data.meta.cubeCount; _w.cubeSkipped = _data.meta.cubeSkipped;
    JEI_RestoreCubeIds(_w);
    if (is_struct(_j.extension) && _j.extension.rebuildSources) {
        // Live acquisition processing owns the translated names and deduplication.
        _j.nativeLinks = [undefined, [_w.byItem, _w.allRecipes], [_w.byUses, _w.allRecipes]];
        _j.part = 1; _j.at = 0;
        return true;
    }
    if (_j.cache) _w.cacheLinks = JEI_SaveNativeLinks(_data, !is_struct(_j.extension));
    _j.nativeLinks = [[_data.sourceRows, _data.sourceLabels], [_w.byItem, _w.allRecipes], [_w.byUses, _w.allRecipes],
        [_w.acquisitions, _data.sourceRows]];
    _j.part = 0; _j.at = 0; _j.stage = -1;
    return true;
}

function JEI_SelectBase(_j, _read) {
    var _base = _j.extension, _manifest = _base.manifest;
    if (!variable_struct_exists(_base, "nativeSignature") && !JEI_CacheHashStep(_base)) return;
    var _stamp = _base.nativeSignature;
    if (!variable_struct_exists(_manifest.bases, _stamp) && variable_struct_exists(_manifest, "relations")) {
        _read.translated = true;
        _stamp = variable_struct_get(_manifest.relations, _base.relationshipSignature);
        if (is_undefined(_stamp)) {
            // This independent job leaves the exact search cache key intact.
            if (!_base.rebuildSources) {
                _base.rebuildSources = true;
                _base.recipeJob = {work:_j.work};
                JEI_CacheHashStart(_base.recipeJob, _base.fixedTables, true);
            }
            if (!JEI_CacheHashStep(_base.recipeJob)) return;
            _stamp = variable_struct_get(_manifest.recipes, _base.recipeJob.nativeSignature);
            _base.recipeJob = undefined;
        }
    }
    var _record = is_undefined(_stamp) ? undefined : variable_struct_get(_manifest.bases, _stamp);
    if (!is_array(_record) || _record[1] != _base.firstItem || _record[2] != _base.firstRecipe || _record[3] != _base.firstNPC) {
        _j.nativeRead = undefined; _j.extension = undefined; _j.stage = 0;
        return;
    }
    _read.entry = variable_struct_get(_manifest.sets, _record[0]);
    _read.searchBase = _stamp;
    _base.previousKeys = _record[4];
    _base.manifest = undefined; _base.hashJob = undefined; _base.fixedTables = undefined;
}

function JEI_NativeIndexStep(_j) {
    var _read = _j.nativeRead;
    if (is_struct(_read)) {
        if (is_undefined(_read.entry)) { JEI_SelectBase(_j, _read); return; }
        var _field = _read.fields[_read.at];
        var _skip = is_struct(_j.extension) && _j.extension.rebuildSources &&
            (_field == "acquisitions" || _field == "sourceLabels" || _field == "sourceRows" || _field == "development");
        var _part = _read.blocks[_read.entry[_read.at]];
        var _value = _skip ? {} : JEI_NativeIndexPart(_read.file, _read.offset, _part, _read.blocks);
        if (is_undefined(_value)) { _j.nativeRead = undefined; _j.extension = undefined; _j.stage = 0; return; }
        variable_struct_set(_read.data, _field, _value);
        _read.at++;
        if (_read.at == array_length(_read.fields)) {
            if (!JEI_BindNativeIndex(_j, _read.data)) { _j.extension = undefined; _j.stage = 0; }
            else {
                // Reuse search blocks only for the exact localized DB, even
                // when its structural plan can be used with other text.
                _j.work.searchBase = _read.translated ? _j.extension.nativeSignature : _read.searchBase;
                if (is_struct(_read.searchPlans) && !is_undefined(_read.searchBase)) {
                    var _part=variable_struct_get(_read.searchPlans,_read.searchBase);
                    if (is_array(_part)) _j.plan={file:_read.file,offset:_read.offset,part:_part,translated:_read.translated};
                }
            }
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
        if (is_struct(_j.extension)) { _j.stage = -4; return; }
        _j.work.acquisitionsReady = true; _j.usedNativeIndex = true; _j.stage = 9;
    }
}
