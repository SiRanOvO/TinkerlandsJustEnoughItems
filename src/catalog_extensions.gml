// Keep every row in the disk signature. Only append-only content can also
// use a separately verified projection for the packaged relationships.
function JEI_ModRow(_row) {
    return is_array(_row) && array_length(_row)>1 && is_string(_row[1]) && string_pos("@", _row[1])>1;
}

function JEI_TablePrefix(_rows, _count) {
    var _prefix = array_create(_count);
    array_copy(_prefix, 0, _rows, 0, _count);
    return _prefix;
}

function JEI_BaseTables(_work) {
    var _items = variable_global_get("__DB_ITEM"), _recipes = variable_global_get("__DB_RECIPE");
    var _npcs = variable_global_get("__DB_NPC");
    var _firstItem = array_length(_items), _firstRecipe = array_length(_recipes), _firstNPC = array_length(_npcs);
    var _keys = {};
    while (_firstItem > 1 && JEI_ModRow(_items[_firstItem-1])) {
        _firstItem--;
        var _r = _items[_firstItem];
        if (_r[0] != _r[1] || variable_struct_exists(_keys, _r[1])) return undefined;
        variable_struct_set(_keys, _r[1], _firstItem);
    }
    var _recipeKeys={};
    while (_firstRecipe > 1 && JEI_ModRow(_recipes[_firstRecipe-1])) {
        _firstRecipe--;
        var _r = _recipes[_firstRecipe];
        if ((_r[0] != _firstRecipe && _r[0] != _r[1]) || variable_struct_exists(_recipeKeys,_r[1])) return undefined;
        variable_struct_set(_recipeKeys,_r[1],true);
    }
    // The native Codex skips the final slot. Some visitors append an empty
    // slot after their row. Only visitors without a shop or quests qualify.
    var _npcFields = variable_global_get("__STR_E_NPC_DATA");
    while (_firstNPC > 1) {
        var _npc = _npcs[_firstNPC-1];
        if (is_undefined(_npc)) { _firstNPC--; continue; }
        if (!JEI_ModRow(_npc)) break;
        var _links = [_npc[_npcFields.shop],_npc[_npcFields.shop_custom],_npc[_npcFields.quests]];
        for (var _i=0; _i<3; _i++) if (is_array(_links[_i]) && array_length(_links[_i])) return undefined;
        // The generic source scanner also recognises embedded item rewards.
        var _extra={sources:{}};
        JEI_SourceWalk(_extra,_npc,1,asset_get_index("db_item"));
        if (array_length(variable_struct_get_names(_extra.sources))>0) return undefined;
        _firstNPC--;
    }
    var _fixed = {};
    if (_firstItem < array_length(_items)) _fixed.__DB_ITEM = JEI_TablePrefix(_items, _firstItem);
    if (_firstNPC < array_length(_npcs)) _fixed.__DB_NPC = JEI_TablePrefix(_npcs, _firstNPC);
    if (_firstRecipe < array_length(_recipes)) {
        _fixed.__DB_RECIPE = JEI_TablePrefix(_recipes, _firstRecipe);
        // Strip only appended singleton links to the recipes being replayed.
        // Keep all previous links, the station definitions and their order.
        var _tables = variable_global_get("__DB_CRAFT_TABLE");
        var _copy = JEI_TablePrefix(_tables, array_length(_tables));
        for (var _i=1; _i<array_length(_tables); _i++) {
            var _r = _tables[_i];
            if (!is_array(_r) || !is_array(_r[2])) continue;
            var _groups = _r[2], _count = array_length(_groups);
            while (_count > 0) {
                var _group = _groups[_count-1];
                if (!is_array(_group) || array_length(_group)!=1 || !JEI_Number(_group[0]) ||
                    _group[0] < _firstRecipe || _group[0] >= array_length(_recipes)) break;
                _count--;
            }
            if (_count == array_length(_groups)) continue;
            var _station = JEI_TablePrefix(_r, array_length(_r));
            _station[2] = JEI_TablePrefix(_groups, _count);
            _copy[_i] = _station;
        }
        _fixed.__DB_CRAFT_TABLE = _copy;
    }
    return {work:_work, firstItem:_firstItem, firstRecipe:_firstRecipe, firstNPC:_firstNPC, keys:_keys,
        fixedTables:_fixed, hash:md5_string_utf8(JEI_CatalogSeed(_work)), rebuildSources:false};
}

// Re-key the previous mod suffix before adding anything at its old positions.
// A newly loaded item can be inserted before an existing mod, not just after it.
function JEI_PrepareExtension(_j, _data) {
    var _e = _j.extension, _old = _e.previousKeys;
    var _relocate = [];
    for (var _i=0; _i<array_length(_old); _i++) {
        var _key = _old[_i], _pos = variable_struct_get(_e.keys, _key);
        if (is_undefined(_pos)) return false;
        var _from = string(_e.firstItem+_i);
        if (variable_struct_exists(_data.development, _from)) {
            variable_struct_remove(_data.development, _from);
            _data.meta.hiddenCount--;
        }
        if (variable_struct_exists(_data.sources, _from)) {
            var _links = variable_struct_get(_data.acquisitions, _from);
            array_push(_relocate, [string(_pos),_links]);
            variable_struct_remove(_data.sources, _from);
            if (!is_undefined(_links)) variable_struct_remove(_data.acquisitions, _from);
        }
    }
    for (var _i=0; _i<array_length(_relocate); _i++) {
        var _move = _relocate[_i];
        variable_struct_set(_data.sources,_move[0],true);
        if (!is_undefined(_move[1])) variable_struct_set(_data.acquisitions,_move[0],_move[1]);
    }
    var _suffix = _data.items, _at = array_length(_suffix);
    while (_at>0 && _suffix[_at-1]>=JEI_VirtualBase()) _at--;
    _e.virtual = [];
    if (_at<array_length(_suffix)) array_copy(_e.virtual,0,_suffix,_at,array_length(_suffix)-_at);
    while (_at>0 && _suffix[_at-1]>=_e.firstItem) _at--;
    array_resize(_suffix,_at);
    _data.items = _suffix;
    _e.add = {items:[],allRecipes:[],byItem:{},byUses:{}};
    _e.seen = {};
    _e.catalog = {items:[]};
    _e.staticSet = 0;
    return true;
}

// The reference index has native crafting, cooking, then cube rows. The live
// order inserts appended crafting before cooking and static providers before
// cube. Apply that order to the full list and only the changed lookup buckets.
function JEI_MergeRecipeList(_list,_added) {
    if (is_undefined(_list)) return _added;
    var _n=array_length(_list), _m=array_length(_added);
    if (_m==0) return _list;
    var _cube=_n, _static=_m;
    while (_cube>0 && _list[_cube-1].provider=="cube") _cube--;
    var _cook=_cube;
    while (_cook>0 && _list[_cook-1].provider=="cooking") _cook--;
    while (_static>0 && _added[_static-1].provider!="craft") _static--;
    var _out=array_create(_n+_m);
    if (_cook>0) array_copy(_out,0,_list,0,_cook);
    if (_static>0) array_copy(_out,_cook,_added,0,_static);
    if (_cube>_cook) array_copy(_out,_cook+_static,_list,_cook,_cube-_cook);
    if (_m>_static) array_copy(_out,_cube+_static,_added,_static,_m-_static);
    if (_n>_cube) array_copy(_out,_cube+_m,_list,_cube,_n-_cube);
    return _out;
}

function JEI_ExtensionFallback(_j) {
    _j.extension=undefined;
    _j.work=JEI_NewCatalogWork();
    _j.stage=0; _j.part=0; _j.at=1;
}

// A new crafting path can change which mining and dismantling sources
// qualify. The complete build owns those rules, including their exceptions.
function JEI_ExtensionSources(_w,_r) {
    var _key=string(_r.item), _links=variable_struct_get(_w.acquisitions,_key);
    if (is_array(_links) && !variable_struct_exists(_w.byItem,_key)) {
        for (var _i=0; _i<array_length(_links); _i++) {
            var _table=_links[_i].table;
            if (_table=="INTERACTABLE" || _table=="BLOCK" || _table=="TOP" || _table=="TILE") return false;
        }
    }
    if (variable_struct_get(_w.development,_key)=="native_retired") return false;
    JEI_SourceAdd(_w,_r.item);
    for (var _i=0; _i<array_length(_r.groups); _i++) {
        var _ids=_r.groups[_i].ids;
        for (var _k=0; _k<array_length(_ids); _k++) JEI_SourceAdd(_w,_ids[_k]);
    }
    return true;
}

// Advance one item, recipe, or lookup bucket within the existing frame budget.
function JEI_ExtensionStep(_j) {
    var _e=_j.extension, _w=_j.work, _a=_e.add, _i=_j.at;
    if (_j.part==0) {
        var _id=_e.firstItem+_i;
        if (_id<_w.itemCount) {
            var _row=_j.items[_id], _old=variable_struct_get(_w.keyCache.keys,_row[1]);
            if (!is_undefined(_old) && _old<_e.firstItem) { JEI_ExtensionFallback(_j); return; }
            variable_struct_set(_w.keyCache.keys,_row[1],_id);
            JEI_AddCatalogItem(_e.catalog,_id,_row,_e.seen);
            _j.at++; return;
        }
        variable_global_set("__JEI_ItemKeys",_w.keyCache);
        _w.acquisitionsReady=!_e.rebuildSources;
        if (!_e.rebuildSources) _w.policyColumns=JEI_ItemPolicyColumns();
    } else if (_j.part==1) {
        var _at=_e.firstRecipe+_i;
        if (_at<_w.recipeCount) {
            JEI_BuildRecipeRow(_a,_j.recipes[_at],_at);
            _j.at++; return;
        }
    } else if (_j.part==2) {
        var _sets=JEI_API().staticRecipes;
        if (_e.staticSet<array_length(_sets)) {
            var _set=_sets[_e.staticSet];
            if (_i<array_length(_set[1])) {
                JEI_AddStaticRecipe(_a,_set[0],_set[1][_i]); _j.at++;
            } else { _e.staticSet++; _j.at=0; }
            return;
        }
    } else if (_j.part==3) {
        if (_i<array_length(_a.allRecipes)) {
            if (!JEI_ExtensionSources(_w,_a.allRecipes[_i])) { JEI_ExtensionFallback(_j); return; }
            _j.at++; return;
        }
        _w.allRecipes=JEI_MergeRecipeList(_w.allRecipes,_a.allRecipes);
    } else if (_j.part==4 || _j.part==5) {
        var _target=_j.part==4 ? _w.byItem : _w.byUses;
        var _map=_j.part==4 ? _a.byItem : _a.byUses;
        if (_i==0) _e.buckets=variable_struct_get_names(_map);
        if (_i<array_length(_e.buckets)) {
            var _key=_e.buckets[_i];
            if (variable_struct_get(_w.development,_key)=="no_runtime_source" && variable_struct_exists(_w.sources,_key)) {
                variable_struct_remove(_w.development,_key); _w.hiddenCount--;
            }
            var _merged=JEI_MergeRecipeList(variable_struct_get(_target,_key),variable_struct_get(_map,_key));
            variable_struct_set(_target,_key,_merged);
            _j.at++; return;
        }
    } else {
        var _added=_e.catalog.items;
        if (!_e.rebuildSources && _i<array_length(_added)+array_length(_a.items)) {
            var _id=_i<array_length(_added) ? _added[_i] : _a.items[_i-array_length(_added)];
            var _reason=JEI_DefaultItemPolicy(_w,_id,JEI_ItemRow(_id));
            if (_reason!="") {variable_struct_set(_w.development,string(_id),_reason); _w.hiddenCount++;}
            _j.at++; return;
        }
        var _prior=_e.virtual, _bp=array_length(_prior);
        while (_bp>0 && JEI_IsRitual(_prior[_bp-1])) _bp--;
        var _tail=array_create(array_length(_prior)+array_length(_a.items));
        if (_bp>0) array_copy(_tail,0,_prior,0,_bp);
        if (array_length(_a.items)) array_copy(_tail,_bp,_a.items,0,array_length(_a.items));
        if (_bp<array_length(_prior)) array_copy(_tail,_bp+array_length(_a.items),_prior,_bp,array_length(_prior)-_bp);
        _w.items=array_concat(_w.items,_added,_tail);
        _w.policyColumns=undefined;
        _j.extension=undefined; _j.extendedIndex=true; _j.usedNativeIndex=true;
        if (_e.rebuildSources) {
            _w.hiddenCount = 0;
            _j.part = 0; _j.at = 1; _j.stage = 10;
            return;
        }
        _j.part=0; _j.at=0; _j.stage=9;
        JEI_StartSearchReuse(_j,_e.firstItem);
        return;
    }
    _j.at=0; _j.part++;
}
