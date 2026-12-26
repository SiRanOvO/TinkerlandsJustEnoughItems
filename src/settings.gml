function JEI_DefaultSettings() {
    return {autoPause: true, overlayEnabled: true, developer: false, imeFix: true, opacity: 0.79, font: 1, columns: 8, catalogOrder: 0, hiddenItems: {}, hiddenCount: 0, bindings: {
        recipes: {key: 82, ctrl: false, shift: false, alt: false},
        uses: {key: 85, ctrl: false, shift: false, alt: false},
        overlay: {key: 79, ctrl: true, shift: false, alt: false},
        search: {key: 70, ctrl: true, shift: false, alt: false},
        previous: {key: 33, ctrl: false, shift: false, alt: false},
        next: {key: 34, ctrl: false, shift: false, alt: false},
        copy_recipe: {key: 67, ctrl: true, shift: false, alt: false}}};
}

function JEI_BindingNames() { return ["recipes", "uses", "overlay", "search", "previous", "next", "copy_recipe"]; }

function JEI_Settings() {
    if (variable_global_exists("__JEI_Settings")) return variable_global_get("__JEI_Settings");
    var _c = JEI_DefaultSettings();
    ini_open("jei.ini");
    _c.autoPause = ini_read_real("ui", "autoPause", 1) != 0;
    _c.overlayEnabled = ini_read_real("ui", "overlayEnabled", 1) != 0;
    _c.developer = ini_read_real("ui", "developer", 0) != 0;
    _c.imeFix = ini_read_real("ui", "imeFix", 1) != 0;
    _c.opacity = clamp(ini_read_real("ui", "opacity", 0.79), 0.6, 0.97);
    if (ini_read_real("ui", "styleRevision", 0) < 2 && (abs(_c.opacity - 0.90) < 0.001 || abs(_c.opacity - 0.82) < 0.001)) _c.opacity = 0.79;
    _c.font = clamp(ini_read_real("ui", "font", 1), 0.9, 1.2);
    _c.columns = JEI_ClampColumns(ini_read_real("ui", "columns", 8));
    _c.catalogOrder = clamp(floor(ini_read_real("ui", "catalogOrder", 0)), 0, 2);
    var _count = ini_read_real("hiddenCatalog", "count", 0);
    for (var _i = 0; _i < _count; _i++) {
        var _key = ini_read_string("hiddenCatalog", "item" + string(_i), "");
        if (_key != "") variable_struct_set(_c.hiddenItems, _key, true);
    }
    var _names = JEI_BindingNames();
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _n = _names[_i];
        var _b = variable_struct_get(_c.bindings, _n);
        var _key = ini_read_real(_n, "key", _b.key);
        if (_key >= 8 && _key <= 222 && _key != 27 && _key != 16 && _key != 17 && _key != 18) _b.key = floor(_key);
        _b.ctrl = ini_read_real(_n, "ctrl", _b.ctrl) != 0;
        _b.shift = ini_read_real(_n, "shift", _b.shift) != 0;
        _b.alt = ini_read_real(_n, "alt", _b.alt) != 0;
        variable_struct_set(_c.bindings, _n, _b);
    }
    ini_close();
    _c.hiddenCount = array_length(variable_struct_get_names(_c.hiddenItems));
    variable_global_set("__JEI_Settings", _c);
    return _c;
}

function JEI_UserHidden(_s, _id) {
    var _doc = variable_struct_get(_s.searchDocs, string(_id));
    return is_struct(_doc) && variable_struct_exists(_s.settings.hiddenItems, _doc.internalKey);
}

function JEI_ToggleUserHidden(_s, _id) {
    var _key = JEI_ItemRow(_id)[1];
    var _hidden = _s.settings.hiddenItems;
    if (variable_struct_exists(_hidden, _key)) variable_struct_remove(_hidden, _key);
    else variable_struct_set(_hidden, _key, true);
    var _keys = variable_struct_get_names(_hidden);
    _s.settings.hiddenCount = array_length(_keys);
    ini_open("jei.ini");
    ini_write_real("hiddenCatalog", "count", _s.settings.hiddenCount);
    for (var _i = 0; _i < array_length(_keys); _i++) ini_write_string("hiddenCatalog", "item" + string(_i), _keys[_i]);
    ini_close();
    JEI_ApplyCatalogVisibility(_s, true);
}

function JEI_SaveSettings(_s) {
    var _c = _s.settings;
    variable_global_set("__JEI_Settings", _c);
    ini_open("jei.ini");
    ini_write_real("ui", "autoPause", _c.autoPause);
    ini_write_real("ui", "overlayEnabled", _c.overlayEnabled);
    ini_write_real("ui", "developer", _c.developer);
    ini_write_real("ui", "imeFix", _c.imeFix);
    ini_write_real("ui", "opacity", _c.opacity);
    ini_write_real("ui", "styleRevision", 2);
    ini_write_real("ui", "font", _c.font);
    ini_write_real("ui", "columns", _c.columns);
    ini_write_real("ui", "catalogOrder", _c.catalogOrder);
    var _names = JEI_BindingNames();
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _n = _names[_i];
        var _b = variable_struct_get(_c.bindings, _n);
        ini_write_real(_n, "key", _b.key);
        ini_write_real(_n, "ctrl", _b.ctrl);
        ini_write_real(_n, "shift", _b.shift);
        ini_write_real(_n, "alt", _b.alt);
    }
    ini_close();
}

function JEI_KeyName(_key) {
    if (_key == 8) return "Backspace";
    if (_key == 13) return "Enter";
    if (_key == 32) return "Space";
    if (_key == 33) return "Page Up";
    if (_key == 34) return "Page Down";
    if (_key == 37) return "Left";
    if (_key == 38) return "Up";
    if (_key == 39) return "Right";
    if (_key == 40) return "Down";
    if (_key >= 112 && _key <= 123) return "F" + string(_key - 111);
    if (_key >= 48 && _key <= 90) return chr(_key);
    return "Key " + string(_key);
}

function JEI_BindingText(_b) {
    return (_b.ctrl ? "Ctrl + " : "") + (_b.shift ? "Shift + " : "") + (_b.alt ? "Alt + " : "") + JEI_KeyName(_b.key);
}

function JEI_KeyAction(_s, _name, _input) {
    var _b = variable_struct_get(_s.settings.bindings, _name);
    return _input.ctrl == _b.ctrl && _input.shift == _b.shift && _input.alt == _b.alt && JEI_KeyPressed(_input, _b.key);
}

function JEI_AssignBinding(_s, _name, _b) {
    if (_b.key == 27 || _b.key == 16 || _b.key == 17 || _b.key == 18 || _b.key < 8) {
        _s.bindingNotice = "binding_reserved"; return false;
    }
    var _names = JEI_BindingNames();
    for (var _i = 0; _i < array_length(_names); _i++) {
        if (_names[_i] == _name) continue;
        var _other = variable_struct_get(_s.settings.bindings, _names[_i]);
        if (_other.key == _b.key && _other.ctrl == _b.ctrl && _other.shift == _b.shift && _other.alt == _b.alt) {
            _s.bindingNotice = "binding_conflict"; return false;
        }
    }
    variable_struct_set(_s.settings.bindings, _name, _b);
    _s.binding = "";
    _s.bindingNotice = "";
    return true;
}

function JEI_CloseConfig(_s) {
    _s.configOpen = false;
    _s.configGeometry = undefined;
    _s.configScrollDrag = undefined;
    _s.binding = "";
    _s.bindingNotice = "";
}

function JEI_ConfigClick(_s, _l, _input) {
    var _x = _input.x; var _y = _input.y;
    var _tab = _s.configTab;
    var _inside = JEI_Hit(_l.configViewport, _x, _y);
    var _track = _l.configTrack;
    var _thumb = _l.configThumb;
    var _onTrack = !is_undefined(_thumb) && JEI_Hit(_track, _x, _y);
    if (_l.configScrollMax > 0 && _input.wheel != 0 && (_inside || _onTrack)) {
        _s.configScroll[@ _tab] = clamp(_s.configScroll[_tab] + _input.wheel * 44, 0, _l.configScrollMax);
        return;
    }
    if (_onTrack && _input.leftPressed) {
        _s.configScrollDrag = JEI_Hit(_thumb, _x, _y) ? _y - _thumb[1] : (_thumb[3] - _thumb[1]) / 2;
    }
    if (!is_undefined(_s.configScrollDrag) && !is_undefined(_thumb)) {
        var _travel = (_track[3] - _track[1]) - (_thumb[3] - _thumb[1]);
        _s.configScroll[@ _tab] = clamp((_y - _track[1] - _s.configScrollDrag) / _travel, 0, 1) * _l.configScrollMax;
        return;
    }
    if (!_input.leftPressed) return;
    for (var _i = 0; _i < array_length(_l.tabs); _i++) {
        if (!JEI_Hit(_l.tabs[_i], _input.x, _input.y)) continue;
        if (_s.configTab != _i) {
            _s.configTab = _i;
            _s.binding = "";
            _s.bindingNotice = "";
        }
        return;
    }
    if (!_inside) return;
    if (_s.configTab == 0) {
        if (JEI_Hit(_l.options[0], _input.x, _input.y)) { _s.settings.autoPause = !_s.settings.autoPause; JEI_SaveSettings(_s); }
        else if (JEI_Hit(_l.developer, _input.x, _input.y)) {
            JEI_ToggleDeveloper(_s);
            _s.settings.developer = _s.developer;
            JEI_SaveSettings(_s);
        }
        else if (JEI_Hit(_l.editCatalog, _input.x, _input.y)) {
            _s.editCatalog = !_s.editCatalog;
            _s.page = 0;
            JEI_ApplyCatalogVisibility(_s, true);
        } else if (JEI_Hit(_l.catalogOrder, _input.x, _input.y)) {
            _s.settings.catalogOrder = (_s.settings.catalogOrder + 1) mod 3;
            _s.page = 0;
            JEI_ApplyCatalogVisibility(_s, true);
            JEI_SaveSettings(_s);
        } else {
            var _delta = JEI_Hit(_l.columnControls[0], _input.x, _input.y) ? -1 :
                (JEI_Hit(_l.columnControls[1], _input.x, _input.y) ? 1 : 0);
            var _cols = JEI_ClampColumns(_s.settings.columns + _delta);
            if (_cols != _s.settings.columns) {
                _s.settings.columns = _cols;
                _s.page = floor(_s.page * _l.capacity / (_l.rows * _cols));
                JEI_SaveSettings(_s);
            }
        }
        return;
    }
    var _names = JEI_BindingNames();
    for (var _i = 0; _i < array_length(_names); _i++) {
        if (JEI_Hit(_l.bindings[_i], _input.x, _input.y)) { _s.binding = _names[_i]; _s.bindingNotice = ""; return; }
    }
}
