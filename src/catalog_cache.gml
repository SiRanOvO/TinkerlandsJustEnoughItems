// Two checked files sharing a fingerprint; both are ready before publication.
function JEI_CacheEligible() {
    var _api = JEI_API();
    return _api.itemPolicy == JEI_DefaultItemPolicy && _api.searchMetadata == JEI_DefaultSearchMetadata &&
        array_length(variable_struct_get_names(_api.itemAliases)) == 0 &&
        array_length(_api.providers) == 1 && _api.providers[0].key == "native_cube_v1" && _api.providers[0].load == JEI_LoadCubeRecipes;
}
function JEI_CachePath(_kind) {
    var _prefix = variable_global_exists("__JEI_CachePath") ? variable_global_get("__JEI_CachePath") : "jei-catalog-";
    return _prefix + _kind + ".cache";
}
function JEI_CacheSignature(_kind) {
    var _path = JEI_CachePath(_kind);
    if (!file_exists(_path)) return "";
    var _file = file_text_open_read(_path);
    if (_file < 0) return "";
    var _line = file_text_read_string(_file);
    file_text_close(_file);
    return string_pos("JEI-CATALOG-4:", _line) == 1 ? string_copy(_line, 15, 32) : "";
}
function JEI_CatalogSeed(_work) {
    return "JEI catalog detail 16:" + string(_work.language);
}
function JEI_CacheHashStart(_j, _tablesOnly = undefined, _withoutNames = false) {
    var _tables = ["ITEM","RECIPE","COOK","CRAFT_TABLE","ITEM_TYPE","ITEM_POOL","MOB","NPC","QUEST","CONTRACT",
        "BIOME","LOOT","FISH","INTERACTABLE","BLOCK","TOP","ROOF","UPGRADE","WORLDGEN","CUBE","ISLAND","TILE"];
    var _globals = [];
    for (var _i = 0; _i < array_length(_tables); _i++) {
        array_push(_globals, "__DB_" + _tables[_i]); array_push(_globals, "__STR_E_" + _tables[_i] + "_DATA");
    }
    if (!_withoutNames) array_push(_globals, "__LANG");
    array_push(_globals, "__DB_SCRIPT", "__CUBE_RECIPES");
    var _seed = JEI_CatalogSeed(_j.work);
    var _sets = JEI_API().staticRecipes;
    // A static extension changes both the recipe links and which items are visible.
    // Include its entire ordered data before looking up the disk or packaged index.
    if (is_undefined(_tablesOnly) && array_length(_sets) > 0) _seed += ":static-v1:" + json_stringify(_sets);
    _j.hashJob = {globals:_globals, table:0, at:0, keys:[], hashes:[], hash:md5_string_utf8(_seed), data:undefined,
        fixedTables:_tablesOnly, base:undefined, withoutNames:_withoutNames};
}
// On a fresh install, the full catalog and the fixed tables usually differ
// only at the ends of a few arrays. Serialize each shared page once. Both
// hashes keep the same page boundaries as independent version 4 readers.
function JEI_HashBasePage(_base, _name, _at, _end, _text) {
    var _fixed = _base.fixed;
    if (is_array(_fixed)) {
        var _count = array_length(_fixed);
        if (_at >= _count) return;
        if (_end > _count || _name == "__DB_CRAFT_TABLE") {
            var _page = [];
            array_copy(_page, 0, _fixed, _at, min(_count, _end) - _at);
            _text = json_stringify(_page);
        }
    }
    _base.hash = md5_string_utf8(_base.hash + _text);
}

function JEI_CacheHashStep(_j) {
    var _h = _j.hashJob;
    if (_h.table >= array_length(_h.globals)) { _j.signature = _h.hash; return true; }
    var _name = _h.globals[_h.table];
    var _base = _h.base;
    if (_h.at == 0) {
        // Item tooltips use the language grid. Packaged relationships depend
        // on the selected language and the translated fields in the DB rows.
        if (_name == "__LANG") {
            _h.beforeLanguage = _h.hash;
            if (is_struct(_base)) _base.beforeLanguage = _base.hash;
        }
        // Native reference tables are independent of UI-only mod script identities.
        // The compiled index separately validates unresolved item callbacks against live scripts.
        if (_name == "__DB_SCRIPT") {
            _h.nativeTables = _h.hash;
            _h.hash = md5_string_utf8(_h.hash + ":native-ingredient-keys-v1");
            if (is_struct(_base)) _base.nativeTables = _base.hash;
        } else if (is_struct(_base)) {
            _base.fixed = variable_struct_get(_base.fixedTables, _name);
            _base.hash = md5_string_utf8(_base.hash + _name);
        }
        _h.data = variable_global_exists(_name) ? variable_global_get(_name) : undefined;
        if (is_struct(_h.fixedTables) && variable_struct_exists(_h.fixedTables, _name))
            _h.data = variable_struct_get(_h.fixedTables, _name);
        _h.keys = is_struct(_h.data) ? variable_struct_get_names(_h.data) : [];
        _h.hash = md5_string_utf8(_h.hash + _name);
    }
    var _v = _h.data; var _page = [];
    if (_name == "__LANG" && !is_undefined(_v)) {
        var _height = ds_grid_height(_v); var _width = ds_grid_width(_v); var _end = min(_height,_h.at + 128);
        var _part = ds_grid_create(_width,max(1,_end - _h.at));
        if (_end > _h.at) ds_grid_set_grid_region(_part,_v,0,_h.at,_width - 1,_end - 1,0,0);
        var _text = ds_grid_write(_part);
        ds_grid_destroy(_part);
        if (is_struct(_base)) _base.hash = md5_string_utf8(_base.hash + _text);
        _h.hash = md5_string_utf8(_h.hash + _text); _h.at = _end;
        if (_end >= _height) { array_push(_h.hashes,[_name,_h.hash]); _h.table += 1; _h.at = 0; }
        return false;
    }
    var _length = is_array(_v) ? array_length(_v) : (is_struct(_v) ? array_length(_h.keys) : 1);
    var _end = min(_length, _h.at + 32);
    if (_name == "__DB_SCRIPT" && is_array(_v)) {
        for (var _i = _h.at; _i < _end; _i++) {
            var _r = _v[_i];
            // Only script identities affect classification. JEI's own fixture code is irrelevant.
            if (is_array(_r) && array_length(_r) > 1 && string_pos("JEI@", string(_r[1])) != 1) array_push(_page, [_r[0], _r[1]]);
        }
    } else if (is_array(_v)) array_copy(_page, 0, _v, _h.at, _end - _h.at);
    else if (is_struct(_v)) {
        for (var _i = _h.at; _i < _end; _i++) array_push(_page, [_h.keys[_i], variable_struct_get(_v, _h.keys[_i])]);
    } else _page = [_v];
    if (_h.withoutNames && _name == "__DB_ITEM") {
        // A translated name can change visibility and source grouping. This
        // projection only authorizes recipe links. Work on private row copies.
        for (var _i = 0; _i < array_length(_page); _i++) {
            var _row = _page[_i];
            if (!is_array(_row) || array_length(_row) <= 2 || !is_string(_row[2])) continue;
            var _copy = JEI_TablePrefix(_row, array_length(_row));
            _copy[2] = "";
            _page[@ _i] = _copy;
        }
    }
    var _text = json_stringify(_page);
    if (is_struct(_base) && _name != "__DB_SCRIPT" && _name != "__CUBE_RECIPES")
        JEI_HashBasePage(_base, _name, _h.at, _end, _text);
    _h.hash = md5_string_utf8(_h.hash + _text); _h.at = _end;
    if (_end >= _length) {
        if (_name == "__CUBE_RECIPES") {
            var _cubes = json_stringify(_v);
            _j.nativeSignature = md5_string_utf8(_h.nativeTables + _cubes);
            if (!_h.withoutNames) _j.relationshipSignature = md5_string_utf8(_h.beforeLanguage + _cubes);
            if (is_struct(_base)) {
                _base.nativeSignature = md5_string_utf8(_base.nativeTables + _cubes);
                _base.relationshipSignature = md5_string_utf8(_base.beforeLanguage + _cubes);
            }
        }
        array_push(_h.hashes,[_name,_h.hash]); _h.table += 1; _h.at = 0;
    }
    return false;
}
function JEI_CacheFields(_kind) {
    // [field, type: scalar/array/struct, entries per packet]
    // The reader accepts any packet length; amortize the checksum and framing.
    if (_kind == "sources") return [["acquisitions",2,16]];
    return [["meta",0,1],["items",1,256],["normalItems",1,256],["itemKeys",2,128],["allRecipes",1,32],["byItem",2,96],["byUses",2,96],
        ["sources",2,128],["development",2,128],["scriptKeys",2,128],
        ["searchRows",1,32],["blob_name",1,8],["blob_modName",1,8],
        ["blob_tooltip",1,8],["blob_tags",1,8],["blob_category",1,8],["blob_nativeId",1,8],["blob_resourceKey",1,8]];
}
function JEI_CacheRecipeKey(_recipe) {
    if (_recipe.provider == "craft") return "craft:" + string(_recipe.nativeRecipeIndex);
    if (string_pos("static:", _recipe.provider) == 1)
        return json_stringify([_recipe.provider, _recipe.id, _recipe.item]);
    return _recipe.provider + ":" + string(_recipe.id) + ":" + string(_recipe.item);
}

function JEI_RestoreCubeIds(_w) {
    if (_w.cubeCount == 0) return;
    // JSON reads small native int64 IDs as Real. Preserve the actual game's ID type for API clients.
    var _native = variable_global_get("__CUBE_RECIPES");
    var _ids = {};
    for (var _i = 1; _i < array_length(_native); _i++) {
        var _row = _native[_i];
        if (is_array(_row) && array_length(_row) == 4 && is_array(_row[3]) && array_length(_row[3]) >= 4) {
            var _id = _row[3][3];
            if (JEI_Number(_id)) variable_struct_set(_ids, string(_id), _id);
        }
    }
    for (var _i = array_length(_w.allRecipes) - _w.cubeCount; _i < array_length(_w.allRecipes); _i++) {
        var _recipe = _w.allRecipes[_i];
        _recipe.id = variable_struct_get(_ids, string(_recipe.id));
    }
}

function JEI_CacheLinks(_rows, _indices) {
    if (!is_array(_indices)) throw "Invalid cached row list";
    // Each list was just parsed from its packet. Replace its ordinals before publication.
    var _count = array_length(_indices); var _length = array_length(_rows);
    for (var _i = 0; _i < _count; _i++) {
        var _at = _indices[_i];
        // Avoid a script dispatch per link while retaining every disk check.
        if (!is_numeric(_at) || is_bool(_at) || _at < 0 || _at >= _length || floor(_at) != _at)
            throw "Invalid cached row ordinal";
        _indices[@ _i] = _rows[_at];
    }
    return _indices;
}
function JEI_CacheValue(_w, _key) {
    if (_key == "meta") {
        var _meta={hiddenCount:_w.hiddenCount,cubeCount:_w.cubeCount,cubeSkipped:_w.cubeSkipped};
        if (variable_struct_exists(_w,"searchBase")) _meta.searchBase=_w.searchBase;
        return _meta;
    }
    if (_key == "itemKeys") return _w.keyCache.keys;
    if (string_pos("blob_", _key) == 1) return variable_struct_get(_w.searchBlobs, string_delete(_key,1,5));
    return variable_struct_get(_w, _key);
}
function JEI_CacheSet(_w, _key, _value) {
    if (_key == "meta") {
        _w.hiddenCount = _value.hiddenCount; _w.cubeCount = _value.cubeCount; _w.cubeSkipped = _value.cubeSkipped;
        _w.searchBase = variable_struct_get(_value,"searchBase");
    }
    else if (_key == "itemKeys") _w.keyCache.keys = _value;
    else if (string_pos("blob_", _key) == 1) variable_struct_set(_w.searchBlobs, string_delete(_key,1,5), _value);
    else variable_struct_set(_w, _key, _value);
}
function JEI_CacheReadBegin(_kind, _signature) {
    var _path = JEI_CachePath(_kind); if (!file_exists(_path)) return undefined;
    var _f = file_text_open_read(_path); if (_f < 0) return undefined;
    var _header = file_text_read_string(_f); file_text_readln(_f);
    var _shared = _kind == "sources" && _header == "JEI-SOURCES-1:" + _signature;
    if (!_shared && _header != "JEI-CATALOG-4:" + _signature) { file_text_close(_f); return undefined; }
    return {file:_f,fields:JEI_CacheFields(_kind),field:0,at:0,hash:_signature,done:false,failed:false,searchOnly:false,
        sharedSources:_shared,sourceRows:[]};
}
function JEI_CacheReadStep(_w, _io) {
    if (_io.done) return;
    var _valid = true;
    try {
        if (file_text_eof(_io.file)) _valid = false;
        else {
            var _line = file_text_read_string(_io.file); file_text_readln(_io.file);
            if (string_pos("END:", _line) == 1) {
                _valid = _line == "END:" + _io.hash && _io.field == array_length(_io.fields);
                _io.done = true;
            } else {
                var _checksum = string_copy(_line,1,32); var _json = string_delete(_line,1,33);
                _valid = string_length(_line) > 35 && string_char_at(_line,33) == ":" && md5_string_utf8(_json) == _checksum && _io.field < array_length(_io.fields);
                if (_valid) {
                    var _packet = json_parse(_json); var _field = _io.fields[_io.field];
                    _valid = is_array(_packet) && array_length(_packet) == 3 && _packet[0] == _io.field;
                    if (_valid) {
                        var _data = _packet[2];
                        // The preceding snapshot's recipe links refer to old row numbers.
                        // Check every packet, but never bind these to the new database.
                        var _skip = _io.searchOnly && _field[0]!="meta" && _field[0]!="searchRows" && string_pos("blob_",_field[0])!=1;
                        var _value = _skip ? undefined : JEI_CacheValue(_w, _field[0]);
                        if (_io.sharedSources) {
                            if (!is_array(_data) || array_length(_data) != 2 || !is_array(_data[0])) throw "Invalid source packet";
                            var _newRows = _data[0];
                            array_copy(_io.sourceRows, array_length(_io.sourceRows), _newRows, 0, array_length(_newRows));
                            _data = _data[1];
                        }
                        if (_skip) {
                            _valid = _field[1]==1 ? is_array(_data) : is_struct(_data);
                        } else if (_field[1] == 1 && is_array(_data)) {
                            if (_io.at == 0) _value = [];
                            array_copy(_value, array_length(_value), _data, 0, array_length(_data));
                            if (!_io.searchOnly && _field[0] == "searchRows") {
                                for (var _i = 0; _i < array_length(_data); _i++) {
                                    variable_struct_set(_w.searchDocs, string(_data[_i].id), _data[_i]);
                                    JEI_IndexOrigin(_w,_data[_i]);
                                }
                            }
                        } else if (_field[1] == 2 && is_struct(_data)) {
                            if (_io.at == 0) _value = {};
                            var _keys = variable_struct_get_names(_data);
                            var _recipeLinks = _field[0] == "byItem" || _field[0] == "byUses";
                            for (var _i = 0; _i < array_length(_keys); _i++) {
                                var _entry = variable_struct_get(_data,_keys[_i]);
                                if (_recipeLinks) _entry = JEI_CacheLinks(_w.allRecipes, _entry);
                                else if (_io.sharedSources) _entry = JEI_CacheLinks(_io.sourceRows, _entry);
                                variable_struct_set(_value,_keys[_i],_entry);
                            }
                        } else if (_field[1] == 0 && is_struct(_data)) _value = _data;
                        else _valid = false;
                        if (_valid) {
                            if (!_skip) JEI_CacheSet(_w,_field[0],_value);
                            _io.at += 1;
                            if (!_skip && _packet[1] && _field[0] == "allRecipes") JEI_RestoreCubeIds(_w);
                            _io.hash = md5_string_utf8(_io.hash + _checksum);
                            if (_packet[1]) { _io.field += 1; _io.at = 0; }
                        }
                    }
                }
            }
        }
    } catch (_e) { _valid = false; }
    if (!_valid) { _io.failed = true; _io.done = true; }
    if (_io.done) { file_text_close(_io.file); _io.file = -1; }
}
function JEI_CancelCatalog(_s) {
    var _j = _s.catalogJob; if (!is_struct(_j)) return;
    if (is_struct(_j.reader) && _j.reader.file >= 0) file_text_close(_j.reader.file);
    if (is_struct(_j.writer) && _j.writer.file >= 0) file_text_close(_j.writer.file);
    _s.catalogJob = undefined;
}

// The disk cache is a complete snapshot of the previous installation.
// Only take whole, still-aligned search blocks from the verified stock
// prefix. Nothing from the former recipe or item indexes is published.
function JEI_StartSearchReuse(_j,_firstItem) {
    var _previous=JEI_CacheSignature("core");
    if (_previous=="") return;
    _j.reader=JEI_CacheReadBegin("core",_previous);
    if (!is_struct(_j.reader)) return;
    _j.reader.searchOnly=true;
    _j.previous={hiddenCount:0,cubeCount:0,cubeSkipped:0,searchRows:[],searchBlobs:{},searchBase:undefined};
    _j.firstModItem=_firstItem;
    _j.stage=-5;
}

function JEI_ReadSearchReuse(_j) {
    var _io=_j.reader;
    JEI_CacheReadStep(_j.previous,_io);
    if (_io.failed || _j.previous.searchBase!=_j.work.searchBase) {
        if (!_io.done) file_text_close(_io.file);
        _j.previous=undefined;
    } else if (!_io.done) return;
    _j.reader=undefined;
    _j.stage=9;
}

function JEI_UseSearchBlock(_j,_start) {
    var _w=_j.work, _old=_j.previous, _end=_start+32;
    if (_end>array_length(_w.items) || _end>array_length(_old.searchRows) || _w.items[_end-1]>=_j.firstModItem) {
        _j.previous=undefined;
        return false;
    }
    var _context=_w.searchMetadataContext;
    for (var _i=_start; _i<_end; _i++) {
        var _doc=_old.searchRows[_i], _id=_w.items[_i], _row=_j.items[_id];
        if (_doc.id!=_id || _doc.hidden!=JEI_DevelopmentItem(_w,_id) || _doc.rawName!=_row[2] ||
            _doc.internalKey!=_row[1] || _doc.pinyinEnabled!=_w.pinyinEnabled) return false;
    }
    var _block=_start div 32, _fields=_context.packFields;
    for (var _i=0; _i<array_length(_fields); _i++) {
        var _field=_fields[_i];
        var _blobs=variable_struct_get(_w.searchBlobs,_field);
        _blobs[@ _block]=variable_struct_get(_old.searchBlobs,_field)[_block];
    }
    for (var _i=_start; _i<_end; _i++) {
        var _doc=_old.searchRows[_i];
        _w.searchRows[@ _i]=_doc;
        JEI_IndexOrigin(_w,_doc);
        variable_struct_set(_w.searchDocs,string(_doc.id),_doc);
        if (!_doc.hidden) {
            _w.normalItems[@ _context.visibleAt]=_doc.id;
            _context.visibleAt++;
        }
    }
    _j.reusedSearchBlocks++;
    return true;
}
