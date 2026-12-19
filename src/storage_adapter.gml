function JEI_IsNativeStorageRecipe(_recipe) {
    return _recipe.provider == "craft" && variable_struct_exists(_recipe, "nativeRecipeIndex");
}

function JEI_CanSelectStorageRecipe(_recipe) {
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return false;
    var _storage = variable_global_get("__TinkerlandsStorageAPI");
    if (!JEI_IsNativeStorageRecipe(_recipe))
        return variable_struct_exists(_storage, "selectOwnedRecipe") && JEI_StorageRecipeReason(_recipe) == "";
    if (!variable_struct_exists(_storage, "canSelectRecipe") ||
        !variable_struct_exists(_storage, "selectNativeRecipe")) return false;
    var _canSelect = variable_struct_get(_storage, "canSelectRecipe");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _canSelect(_row, _output);
}

function JEI_SelectStorageRecipe(_recipe) {
    var _storage = variable_global_get("__TinkerlandsStorageAPI");
    if (!JEI_IsNativeStorageRecipe(_recipe)) {
        var _owned = variable_struct_get(_storage, "selectOwnedRecipe");
        return !is_undefined(_owned) && _owned(_recipe.provider, _recipe.id, _recipe.item);
    }
    var _select = variable_struct_get(_storage, "selectNativeRecipe");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _select(_row, _output);
}

function JEI_StorageRecipeReason(_recipe) {
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return "unavailable";
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!JEI_IsNativeStorageRecipe(_recipe)) {
        var _owned = variable_struct_get(_api, "ownedRecipeReason");
        if (is_undefined(_owned) || _recipe.cooking || _recipe.ritual) return "unsupported";
        return _owned(_recipe.provider, _recipe.id, _recipe.item);
    }
    if (!variable_struct_exists(_api, "nativeRecipeReason")) return "unavailable";
    var _reason = variable_struct_get(_api, "nativeRecipeReason");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _reason(_row, _output);
}

function JEI_StorageHoveredItem(_x, _y) {
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return -1;
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "hoveredStockItem")) return -1;
    var _hover = variable_struct_get(_api, "hoveredStockItem");
    return _hover(_x, _y);
}

function JEI_StorageMaterialInfo(_recipe, _group) {
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return undefined;
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!JEI_IsNativeStorageRecipe(_recipe)) {
        var _owned = variable_struct_get(_api, "ownedRecipeMaterial");
        return is_undefined(_owned) ? undefined : _owned(_recipe.provider, _recipe.id, _recipe.item, _group);
    }
    if (!variable_struct_exists(_api, "nativeRecipeMaterial")) return undefined;
    var _query = variable_struct_get(_api, "nativeRecipeMaterial");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _query(_row, _output, _group);
}

function JEI_StorageMaterialPreview(_s, _l) {
    if (!_l.storageSelect) {
        _s.storageMaterialPreview = undefined;
        return;
    }
    var _slots = _l.materialSlots;
    var _now = get_timer();
    var _preview = _s.storageMaterialPreview;
    // The Storage query runs its crafting planner. Share a short-lived result
    // between the visible slots and their tooltip rather than planning every draw.
    if (is_undefined(_preview) || _preview.recipe != _l.recipe ||
        _preview.page != _s.detailPage || _now >= _preview.expiresAt) {
        var _details = [];
        for (var _i = 0; _i < array_length(_slots); _i++)
            array_push(_details, JEI_StorageMaterialInfo(_l.recipe, _slots[_i].group));
        _preview = {recipe:_l.recipe, page:_s.detailPage, expiresAt:_now + 500000, details:_details};
        _s.storageMaterialPreview = _preview;
    }
    for (var _i = 0; _i < array_length(_slots); _i++) _slots[_i].stockInfo = _preview.details[_i];
}

function JEI_StorageOrderRecipes(_recipes) {
    if (array_length(_recipes) < 2 || !variable_global_exists("__TinkerlandsStorageAPI")) return _recipes;
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "craftableNativeRecipes")) return _recipes;
    var _pairs = [];
    for (var _i = 0; _i < array_length(_recipes); _i++) {
        var _recipe = _recipes[_i];
        if (JEI_IsNativeStorageRecipe(_recipe)) array_push(_pairs, [real(_recipe.nativeRecipeIndex), real(_recipe.item)]);
    }
    if (array_length(_pairs) == 0) return _recipes;
    var _query = variable_struct_get(_api, "craftableNativeRecipes");
    var _ready = _query(_pairs);
    var _first = []; var _rest = [];
    for (var _i = 0; _i < array_length(_recipes); _i++) {
        var _recipe = _recipes[_i];
        if (JEI_IsNativeStorageRecipe(_recipe) && variable_struct_exists(_ready, string(_recipe.nativeRecipeIndex)))
            array_push(_first, _recipe);
        else array_push(_rest, _recipe);
    }
    return array_concat(_first, _rest);
}

function JEI_StoragePanelOpen(_s) {
    // The current Storage API has no open-panel query. Read the candidate's
    // panel visibility without changing its lifecycle, searches, or quantity.
    if (!_s.open || !variable_global_exists("__StoragePreview")) return false;
    var _storage = variable_global_get("__StoragePreview");
    return _storage.open;
}

function JEI_StorageDetailModal(_s) { return _s.detailOpen && JEI_StoragePanelOpen(_s); }
function JEI_StoragePopupOnTop(_s) { return (_s.configOpen || _s.detailOpen) && JEI_StoragePanelOpen(_s); }
