function JEI_Uses(_s, _id) {
    var _key = string(_id);
    return variable_struct_exists(_s.byUses, _key) ? variable_struct_get(_s.byUses, _key) : [];
}

function JEI_CategoryKey(_r) { return _r.provider + ":" + string(_r.station); }

function JEI_ViewRecipes(_s) {
    if (!JEI_StorageDetailModal(_s)) return JEI_UnsortedViewRecipes(_s);
    if (is_undefined(_s.storageRecipeOrder)) {
        var _recipes = JEI_UnsortedViewRecipes(_s);
        _s.storageRecipeOrder = JEI_StorageOrderRecipes(_recipes);
    }
    return _s.storageRecipeOrder;
}

function JEI_CategoryRecipes(_s, _category, _stationItem) {
    // The use list is in catalog order. A station can also be an ingredient,
    // so keep the same provider and station test even when using that list.
    var _pool = _stationItem >= 0 ? JEI_Uses(_s, _stationItem) : _s.allRecipes;
    var _out = [];
    for (var _i = 0; _i < array_length(_pool); _i++) {
        var _r = _pool[_i];
        if (JEI_CategoryKey(_r) == _category) array_push(_out, _r);
    }
    return _out;
}

function JEI_UnsortedViewRecipes(_s) {
    if (_s.viewMode == "category") {
        // Catalog activation discards the selection's previous row numbers.
        if (is_undefined(_s.categoryRecipes)) _s.categoryRecipes = JEI_CategoryRecipes(_s, _s.category, -1);
        return _s.categoryRecipes;
    }
    return _s.viewMode == "uses" ? JEI_Uses(_s, _s.selected) : JEI_Recipes(_s, _s.selected);
}

function JEI_AddTagQueries(_doc, _labels, _result) {
    if (is_array(_labels)) {
        for (var _i = 0; _i < array_length(_labels); _i++) JEI_AddTagQueries(_doc, _labels[_i], _result);
        return;
    }
    var _label = string_trim(JEI_SearchScalar(_labels));
    if (_label == "" || string_pos(chr(34), _label) || string_pos(chr(10), _label) || string_pos(chr(13), _label)) return;
    var _query = "#" + _label;
    if (string_pos(" ", _label) || string_pos("　", _label) || string_pos(chr(9), _label) ||
        string_pos("|", _label) || string_pos("｜", _label)) _query = "#" + chr(34) + _label + chr(34);
    var _key = string_lower(_query);
    if (!variable_struct_exists(_result.seen, _key) && JEI_SearchMatches(_doc, JEI_ParseSearch(_query))) {
        variable_struct_set(_result.seen, _key, true);
        array_push(_result.queries, _query);
    }
}

// Spaces AND terms, | OR branches. Quotes protect spaces and separators.
function JEI_ParseSearch(_text, _developer = false) {
    var _branches = [];
    var _terms = [];
    var _token = "";
    var _quote = false;
    var _literal = false;
    _text = string_lower(_text);
    for (var _i = 1; _i <= string_length(_text) + 1; _i++) {
        var _c = _i <= string_length(_text) ? string_char_at(_text, _i) : " ";
        if (_c == chr(34)) {
            if (!_quote && (_token == "" || _token == "-")) _literal = true;
            _quote = !_quote; continue;
        }
        if (!_quote && (_c == " " || _c == "　" || _c == "|" || _c == "｜" || _c == chr(9)) || _i > string_length(_text)) {
            if (_token != "") {
                var _negative = string_char_at(_token, 1) == "-";
                if (_negative) _token = string_delete(_token, 1, 1);
                var _prefix = string_char_at(_token, 1);
                var _field = "name";
                if (!_literal) {
                    if (_prefix == "@" || _prefix == "＠") _field = "modName";
                    if (_prefix == "#" || _prefix == "＃") _field = "tags";
                    if (_prefix == "$" || _prefix == "＄") _field = "tooltip";
                    if (_prefix == "%" || _prefix == "％") _field = "category";
                    if (_prefix == "&" || _prefix == "＆") _field = "resourceKey";
                    if (_field != "name") _token = string_delete(_token, 1, 1);
                    else if (_developer) {
                        var _idPrefix = string_copy(_token, 1, 3);
                        if (_idPrefix == "id:" || _idPrefix == "id：") {
                            _field = "nativeId"; _token = string_delete(_token, 1, 3);
                        } else if (_token != "" && string_digits(_token) == _token) _field = "nativeId";
                    }
                }
                if (_token != "") array_push(_terms, {field: _field, value: _token, negative: _negative});
                _token = "";
            }
            _literal = false;
            if (_c == "|" || _c == "｜" || _i > string_length(_text)) {
                if (array_length(_terms) > 0) array_push(_branches, _terms);
                _terms = [];
            }
        } else _token += _c;
    }
    return _branches;
}

function JEI_SearchTermMatches(_doc, _term) {
    var _text = variable_struct_get(_doc, _term.field);
    if (_term.field == "nativeId") return _text == _term.value;
    return string_pos(_term.value, _text) > 0;
}

function JEI_SearchMatches(_doc, _branches) {
    if (array_length(_branches) == 0) return true;
    for (var _b = 0; _b < array_length(_branches); _b++) {
        var _terms = _branches[_b];
        var _match = true;
        for (var _t = 0; _t < array_length(_terms); _t++) {
            var _term = _terms[_t];
            var _found = JEI_SearchTermMatches(_doc, _term);
            if (_found == _term.negative) { _match = false; break; }
        }
        if (_match) return true;
    }
    return false;
}

// Synchronous API for explicit callers; the live UI uses bounded search jobs.
function JEI_Filter(_s) {
    JEI_SearchNamesTick(_s, 10000000, true);
    JEI_RequestSearch(_s);
    while (is_struct(_s.searchJob)) JEI_SearchTick(_s, 10000000);
}

function JEI_RememberSearch(_s) {
    var _text = string_trim(_s.search);
    if (_text == "") return;
    var _h = _s.searchHistory;
    if (array_length(_h) == 0 || _h[array_length(_h) - 1] != _text) array_push(_h, _text);
    if (array_length(_h) > 32) array_delete(_h, 0, 1);
    _s.searchHistory = _h;
    _s.searchHistoryAt = array_length(_h);
}
