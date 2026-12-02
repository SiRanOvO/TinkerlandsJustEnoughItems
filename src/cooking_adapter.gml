// Native Cooking Pot preparation uses two one-cell ingredient containers, not the spice slots.
function JEI_CookingController() {
    if (!instance_exists(objCookingMinigameController)) return undefined;
    var _cook = instance_find(objCookingMinigameController, 0);
    return !_cook.minigameStarted && !_cook.closePressed ? _cook : undefined;
}

function JEI_CookingPopupOnTop(_s) {
    return (_s.detailOpen || _s.configOpen) && !is_undefined(JEI_CookingController());
}

function JEI_CookingEditorCreate() {
    var _ctor = JEI_NativeFunction("mTextInput");
    if (is_undefined(_ctor)) return undefined;
    var _editor = new _ctor();
    // Keep the native keyboard bridge, but use JEI for drawing, focus and update order.
    _editor.Destroy();
    return _editor;
}

function JEI_CookingEditorUpdate(_editor, _prefix = undefined) {
    var _click = variable_global_get("__K_MENU_LEFT_CLICK_PRESSED");
    var _seed = !is_undefined(_prefix);
    if (_seed) {
        // The widget seeds the runner's keyboard buffer on selection. Deliver that
        // signal only to this call, including when JEI moves the caret without a click.
        var _hover = _editor.__IsHovered;
        _editor.__IsHovered = function() { return true; };
        var _data = _editor.__;
        _data.value = _prefix;
    }
    variable_global_set("__K_MENU_LEFT_CLICK_PRESSED", _seed);
    _editor.__Update();
    variable_global_set("__K_MENU_LEFT_CLICK_PRESSED", _click);
    if (_seed) _editor.__IsHovered = _hover;
    return _editor.GetValue();
}

function JEI_CookingCanOffer(_recipe) {
    return variable_struct_exists(_recipe, "nativeCookingStationItem") && _recipe.nativeCookingStationItem > 0 &&
        array_length(_recipe.groups) == 2 && _recipe.groups[0].amount == 1 && _recipe.groups[1].amount == 1 &&
        !JEI_DefaultMultiplayer();
}

function JEI_CookingPlan(_bag, _groups) {
    var _items = json_parse(Container.Export(_bag)).items;
    var _eligible = [];
    for (var _i = 0; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        if (_item[3] > 0 && _item[4] == 0 && is_undefined(_item[5]) && !_item[6]) array_push(_eligible, _item);
    }
    for (var _a = 0; _a < array_length(_eligible); _a++) {
        var _first = _eligible[_a]; var _matchesFirst = false;
        for (var _i = 0; _i < array_length(_groups[0].ids); _i++)
            if (_groups[0].ids[_i] == _first[0]) { _matchesFirst = true; break; }
        if (!_matchesFirst) continue;
        for (var _b = 0; _b < array_length(_eligible); _b++) {
            if (_a == _b && _first[3] < 2) continue;
            var _second = _eligible[_b];
            for (var _i = 0; _i < array_length(_groups[1].ids); _i++)
                if (_groups[1].ids[_i] == _second[0]) return [_first, _second];
        }
    }
    return [];
}

function JEI_PrepareCookingFill(_cook, _recipe) {
    if (is_undefined(_cook) || !JEI_CookingCanOffer(_recipe)) return {reason:"cooking_fill_unavailable"};
    var _bag = variable_global_get("__INVENTORY");
    var _pots = [_cook.ingredient1, _cook.ingredient2];
    var _picked = JEI_NativeFunction("container_get_global_picked_item");
    if (!Container.Exists(_bag) || !Container.Exists(_pots[0]) || !Container.Exists(_pots[1]) ||
        !is_undefined(_picked())) return {reason:"cooking_fill_unavailable"};
    if (!is_undefined(Container.GetItem(_pots[0], 0, 0)) || !is_undefined(Container.GetItem(_pots[1], 0, 0)))
        return {reason:"cooking_fill_occupied"};
    var _plan = JEI_CookingPlan(_bag, _recipe.groups);
    if (array_length(_plan) != 2) return {reason:"cooking_fill_missing"};
    var _first = Container.GetItem(_bag, _plan[0][1], _plan[0][2]);
    var _second = Container.GetItem(_bag, _plan[1][1], _plan[1][2]);
    if (is_undefined(_first) || is_undefined(_second)) return {reason:"cooking_fill_unavailable"};
    return {reason:"", pots:_pots, plan:_plan, first:_first, second:_second};
}

function JEI_CookingFillStatus(_s, _recipe) {
    var _cook = JEI_CookingController();
    var _now = get_timer(); var _preview = _s.cookingFillPreview;
    // Layout runs in both input and draw; do not export the backpack for each pass.
    if (is_struct(_preview) && _preview.cook == _cook && _preview.recipe == _recipe && _now < _preview.expiresAt)
        return _preview.reason;
    var _ready = JEI_PrepareCookingFill(_cook, _recipe);
    _s.cookingFillPreview = {cook:_cook, recipe:_recipe, reason:_ready.reason, expiresAt:_now + 150000};
    return _ready.reason;
}

function JEI_FillCookingPot(_recipe) {
    // The preview only governs the button appearance. Recheck live stock before writing.
    var _ready = JEI_PrepareCookingFill(JEI_CookingController(), _recipe);
    if (_ready.reason != "") return _ready.reason;
    var _pots = _ready.pots; var _plan = _ready.plan;
    var _first = _ready.first; var _second = _ready.second;
    var _add = JEI_NativeFunction("container_item_add_position");
    var _remove = JEI_NativeFunction("container_item_map_delete");
    if (is_undefined(_add) || is_undefined(_remove)) return "cooking_fill_unavailable";

    // Both target slots must accept their exact ingredient before touching the backpack.
    var _created = [];
    for (var _i = 0; _i < 2; _i++) {
        _add(0, 0, _plan[_i][0], _pots[_i], 1);
        var _item = Container.GetItem(_pots[_i], 0, 0);
        if (!is_undefined(_item)) array_push(_created, _item);
        if (is_undefined(_item) || Item.GetProperty(_item, E_ITEM_DATA.id) != _plan[_i][0]) {
            for (var _j = 0; _j < array_length(_created); _j++) _remove(_created[_j], 1);
            return "cooking_fill_unavailable";
        }
    }
    if (_first == _second) _remove(_first, 2);
    else { _remove(_first, 1); _remove(_second, 1); }
    return "";
}
