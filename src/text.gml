function JEI_Text(_key) {
    if (!variable_global_exists("__JEI_TextTable")) {
        variable_global_set("__JEI_TextTable", json_parse(@JEI_TEXT@));
    }
    var _pair = variable_struct_get(variable_global_get("__JEI_TextTable"), _key);
    return is_undefined(_pair) ? _key : _pair[JEI_Locale()];
}

function JEI_UIFont(_text) {
    if (JEI_Locale() != 1) return "";
    // A direct Traditional launch only registers the active Fusion font.
    // Supply the Simplified labels to that font, including after a switch.
    var _fonts = variable_global_get("__FONTS");
    var _cache = variable_global_exists("__JEI_UIGlyphText") ? variable_global_get("__JEI_UIGlyphText") : undefined;
    if (is_undefined(_cache) || _cache.font != _fonts.normal) {
        _cache = {font:_fonts.normal, labels:{}};
        variable_global_set("__JEI_UIGlyphText", _cache);
    }
    if (!variable_struct_exists(_cache.labels, _text)) {
        var _ensure = JEI_Runtime().ensureFont;
        if (!is_undefined(_ensure)) _ensure(_text, _fonts.normalString);
        variable_struct_set(_cache.labels, _text, true);
    }
    return _fonts.normalString;
}

function JEI_InlineUI(_text) {
    var _font = JEI_UIFont(_text);
    return _font == "" ? _text : "[" + _font + "]" + _text + "[/font]";
}

// Measure with the same Scribble font and scale conversion as native GUI.DrawText.
function JEI_TextWidth(_text, _scale, _font = "") {
    var _a = JEI_Runtime(); var _measure = _a.textWidth; var _convert = _a.textScale;
    var _fonts = variable_global_get("__FONTS");
    if (_font == "") _font = _fonts.normalString;
    return _measure("[" + _font + "]" + _text) * _convert(_scale);
}

function JEI_FitWidth(_text, _scale, _width, _font = "") {
    if (JEI_TextWidth(_text, _scale, _font) <= _width) return _text;
    while (string_length(_text) > 0 && JEI_TextWidth(_text + "..", _scale, _font) > _width) _text = string_delete(_text, string_length(_text), 1);
    return _text + "..";
}

function JEI_WrapText(_text, _scale, _width, _font = "", _measured = undefined) {
    if (_text == "") return [];
    // Most labels fit on one line. Measure them once instead of measuring every prefix.
    if (string_pos(chr(10), _text) == 0 && string_pos(chr(13), _text) == 0 &&
        (_measured ?? JEI_TextWidth(_text, _scale, _font)) <= _width) {
        return [string_trim(_text)];
    }
    var _lines = []; var _line = "";
    for (var _i = 1; _i <= string_length(_text); _i++) {
        var _c = string_char_at(_text, _i);
        if (_c == chr(13)) continue;
        if (_c == chr(10)) { array_push(_lines, string_trim(_line)); _line = ""; continue; }
        if (_line != "" && JEI_TextWidth(_line + _c, _scale, _font) > _width) {
            var _space = 0;
            for (var _j = string_length(_line); _j > 0; _j--) if (string_char_at(_line, _j) == " ") { _space = _j; break; }
            if (_space > 0) {
                array_push(_lines, string_copy(_line, 1, _space - 1));
                _line = string_delete(_line, 1, _space);
            } else { array_push(_lines, _line); _line = ""; }
        }
        _line += _c;
    }
    if (_line != "") array_push(_lines, string_trim(_line));
    return _lines;
}

function JEI_Description(_value) {
    if (!is_string(_value)) {
        if (is_array(_value)) {
            var _parts = "";
            for (var _i = 0; _i < array_length(_value); _i++) _parts += (_i == 0 ? "" : chr(10)) + JEI_Description(_value[_i]);
            return _parts;
        }
        if (!JEI_Number(_value) || _value <= 0) return "";
        var _lang = JEI_Runtime().language; _value = _lang(_value);
        if (!is_string(_value)) return "";
    }
    if (_value == "") return "";
    // Expand explicit item references without running reward or gameplay callbacks.
    var _at = string_pos("||Item:", _value);
    while (_at > 0) {
        var _tail = string_delete(_value, 1, _at + 6);
        var _end = string_pos("||", _tail);
        if (_end == 0) break;
        var _key = string_copy(_tail, 1, _end - 1);
        var _id = JEI_NativeItemIndex(_key);
        if (_id < 0 && string_digits(_key) == _key && _key != "") _id = JEI_NativeItemIndex(real(_key));
        var _name = _id >= 0 ? JEI_Name(_id) : _key;
        _value = string_copy(_value, 1, _at - 1) + _name + string_delete(_tail, 1, _end + 1);
        _at = string_pos("||Item:", _value);
    }
    // Skip markup in spans. Walking each UTF-8 character individually repeats
    // length/index scans and allocates a new prefix for every character.
    _at = string_pos("[", _value);
    if (_at > 0) {
        var _plain = "";
        var _start = 1;
        while (_at > 0) {
            _plain += string_copy(_value, _start, _at - _start);
            var _end = string_pos_ext("]", _value, _at + 1);
            if (_end <= 0) {
                // The old scanner never flushed a line ending inside an open tag.
                var _lastLine = string_last_pos(chr(10), _plain);
                _plain = string_copy(_plain, 1, _lastLine);
                break;
            }
            _start = _end + 1;
            _at = string_pos_ext("[", _value, _start);
        }
        if (_at <= 0) _plain += string_copy(_value, _start, string_length(_value) - _start + 1);
        _value = _plain;
    }
    if (string_pos(chr(13), _value)) _value = string_replace_all(_value, chr(13), "");
    if (string_pos("<", _value)) _value = string_replace_all(_value, "<", "");
    if (string_pos(">", _value)) _value = string_replace_all(_value, ">", "");
    if (string_pos(chr(10), _value) <= 0) return string_pos("%verb_", _value) > 0 ? "" : string_trim(_value);
    var _lines = string_split(_value, chr(10), true);
    var _out = "";
    for (var _i = 0; _i < array_length(_lines); _i++) {
        var _line = string_trim(_lines[_i]);
        if (_line != "" && string_pos("%verb_", _line) <= 0) _out += (_out == "" ? "" : chr(10)) + _line;
    }
    return _out;
}
