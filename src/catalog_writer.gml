// The extension has already moved acquisition buckets to the current item IDs.
// Recipes can still move when crafting or static providers insert new rows.
function JEI_SaveNativeLinks(_data, _sameRecipes) {
    var _links = {acquisitions:json_stringify(_data.acquisitions), rows:_data.sourceRows};
    if (_sameRecipes) {
        _links.byItem = json_stringify(_data.byItem);
        _links.byUses = json_stringify(_data.byUses);
    }
    return _links;
}

function JEI_WriteCachePacket(_io, _last, _data) {
    var _json = json_stringify([_io.field, _last, _data]);
    var _checksum = md5_string_utf8(_json);
    file_text_write_string(_io.file, _checksum + ":" + _json); file_text_writeln(_io.file);
    _io.hash = md5_string_utf8(_io.hash + _checksum);
}

function JEI_CacheWriteBegin(_kind, _signature) {
    var _path = JEI_CachePath(_kind); var _f = file_text_open_write(_path + ".tmp");
    if (_f < 0) return undefined;
    var _prefix = _kind == "sources" ? "JEI-SOURCES-1:" : "JEI-CATALOG-4:";
    file_text_write_string(_f,_prefix + _signature); file_text_writeln(_f);
    return {file:_f,path:_path,fields:JEI_CacheFields(_kind),field:0,at:0,keys:[],ordinals:{},sourceCount:0,hash:_signature,done:false};
}
function JEI_CacheWriteStep(_w, _io) {
    if (_io.done) return;
    try {
        if (_io.field >= array_length(_io.fields)) {
            file_text_write_string(_io.file,"END:" + _io.hash); file_text_writeln(_io.file);
            file_text_close(_io.file); _io.file = -1;
            if (file_exists(_io.path)) file_delete(_io.path);
            file_rename(_io.path + ".tmp", _io.path); _io.done = true; return;
        }
        var _field = _io.fields[_io.field], _key = _field[0];
        var _links = variable_struct_get(_w, "cacheLinks");
        var _compiled = is_struct(_links) && variable_struct_exists(_links, _key);
        var _value = JEI_CacheValue(_w, _key);
        if (_compiled) {
            // Sources are shared. Emit the records first so each subsequent
            // ordinal is valid as soon as its packet reaches the disk reader.
            if (_key == "acquisitions" && _io.sourceCount < array_length(_links.rows)) {
                var _rows = [], _n = min(64, array_length(_links.rows) - _io.sourceCount);
                array_copy(_rows, 0, _links.rows, _io.sourceCount, _n);
                JEI_WriteCachePacket(_io, false, [_rows, {}]);
                _io.sourceCount += _n;
                return;
            }
            if (!_io.at) _io.indices = json_parse(variable_struct_get(_links, _key));
            _value = _io.indices;
        }
        if (_io.at == 0 && _field[1] == 2) _io.keys = variable_struct_get_names(_value);
        var _length = _field[1] == 1 ? array_length(_value) : (_field[1] == 2 ? array_length(_io.keys) : 1);
        // A compiled source list contains only numbers. Raw sources keep the
        // smaller batch size while they are classified and serialized.
        var _limit = _compiled && _key == "acquisitions" ? 64 : _field[2];
        var _end = min(_length, _io.at + _limit); var _data = _value;
        if (_field[1] == 1) { _data = []; array_copy(_data,0,_value,_io.at,_end - _io.at); }
        if (_key == "allRecipes" && !(is_struct(_links) && variable_struct_exists(_links,"byItem"))) {
            for (var _i = _io.at; _i < _end; _i++) {
                var _key = JEI_CacheRecipeKey(_value[_i]);
                if (variable_struct_exists(_io.ordinals, _key)) throw "Duplicate cached recipe identity";
                variable_struct_set(_io.ordinals, _key, _i);
            }
        }
        if (_field[1] == 2) {
            _data = {};
            var _recipeLinks = _field[0] == "byItem" || _field[0] == "byUses";
            var _sourceLinks = _field[0] == "acquisitions";
            var _newRows = [];
            for (var _i = _io.at; _i < _end; _i++) {
                var _key = _io.keys[_i];
                var _entry = variable_struct_get(_value, _key);
                if (_recipeLinks && !_compiled) {
                    var _ids = array_create(array_length(_entry));
                    for (var _r = 0; _r < array_length(_entry); _r++)
                        _ids[@ _r] = variable_struct_get(_io.ordinals, JEI_CacheRecipeKey(_entry[_r]));
                    _entry = _ids;
                } else if (_sourceLinks && !_compiled) {
                    var _ids = array_create(array_length(_entry));
                    for (var _r = 0; _r < array_length(_entry); _r++) {
                        // Use every stored field, including probability and native visual identity.
                        var _record = _entry[_r];
                        var _identity = json_stringify(_record);
                        var _ordinal = variable_struct_get(_io.ordinals, _identity);
                        if (is_undefined(_ordinal)) {
                            _ordinal = _io.sourceCount;
                            _io.sourceCount += 1;
                            variable_struct_set(_io.ordinals, _identity, _ordinal);
                            array_push(_newRows, _record);
                        }
                        _ids[@ _r] = _ordinal;
                    }
                    _entry = _ids;
                }
                variable_struct_set(_data,_key,_entry);
            }
            if (_field[0] == "byUses" && _end >= _length) _io.ordinals = undefined;
            if (_sourceLinks) _data = [_newRows, _data];
        }
        JEI_WriteCachePacket(_io, _end >= _length, _data);
        _io.at = _end;
        if (_end >= _length) { _io.field += 1; _io.at = 0; _io.indices = undefined; }
    } catch (_e) { if (_io.file >= 0) file_text_close(_io.file); _io.file = -1; _io.done = true; }
}
