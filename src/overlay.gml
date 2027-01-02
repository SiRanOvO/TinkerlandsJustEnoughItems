function JEI_Layout(_s, _gw, _gh, _fitScale = undefined) {
    var _z = min(_gw / 1920, _gh / 1080);
    var _cooking = !is_undefined(JEI_CookingController());
    var _cols = _cooking ? min(_s.settings.columns, 8) : _s.settings.columns;
    var _w = JEI_SidebarWidth(_z, _cols);
    var _hudScale = variable_global_exists("__CUSTOMIZATION_GUI_SCALE") ? variable_global_get("__CUSTOMIZATION_GUI_SCALE") : 4 * _z;
    var _top = max(245 * _z, 56 * _hudScale + 24 * _z);
    _top = min(_top, _gh - 198 * _z);
    var _rows = max(1, floor((_gh - 64 * _z - _top) / (48 * _z)));
    var _capacity = _cols * _rows;
    var _pages = max(1, ceil(array_length(_s.filtered) / _capacity));
    var _storageModal = JEI_StorageDetailModal(_s);
    var _l = {z: JEI_PanelScale(_z), catalogScale: _z, gw: _gw, gh: _gh, w: _w, h: _gh, x: 0, y: 0, cols: _cols, rows: _rows,
        detailOpen:_s.detailOpen, configOpen:_s.configOpen, revision:_s.catalogDrawRevision,
        slot: 48 * _z, capacity: _capacity, pages: _pages, panel: JEI_Rect(0, 0, _w, _gh),
        sidebar: JEI_Rect(0, 0, _w, _gh), grid: JEI_Rect(16 * _z, _top, _cols * 48 * _z, _rows * 48 * _z),
        previous: JEI_Rect(16 * _z, _top - 36 * _z, 34 * _z, 30 * _z),
        next: JEI_Rect(_w - 62 * _z, _top - 36 * _z, 34 * _z, 30 * _z),
        search: JEI_Rect(12 * _z, _gh - 54 * _z, _w - 64 * _z, 46 * _z),
        toggle: JEI_Rect(_w - 52 * _z, _gh - 54 * _z, 40 * _z, 46 * _z),
        materialSlots: [], cubeSlots: [], sourceSlots: [], sourceGroups: [], sourceMaxOffset: 0, sourceRowLimit: 5,
        recipeViewport: undefined, descriptionRect: undefined, tabs: [], options: [], bindings: [],
        popup: [0, 0, 0, 0], header: [0, 0, 0, 0],
        category: [0, 0, 0, 0], variant: [0, 0, 0, 0],
        recipePrevious: [0, 0, 0, 0], recipeNext: [0, 0, 0, 0],
        materialPrevious: [0, 0, 0, 0], materialNext: [0, 0, 0, 0],
        transfer: [0, 0, 0, 0], storageSelect: false, storageModal: _storageModal, cookingModal: _cooking, cookingTransfer: false, cookingStatus: "",
        outputSlot: [0, 0, 0, 0], outputItem: -1, detailPages: 1, variants: 0};
    JEI_ApplyCatalogExclusions(_s, _l);
    _l.pages = _l.capacity > 0 ? max(1, ceil(array_length(_s.filtered) / _l.capacity)) : 1;
    _s.page = clamp(_s.page, 0, _l.pages - 1);
    if (!_s.configOpen && !_s.detailOpen) return _l;
    // The hidden catalog reserves no width. Use the same limits for drawing and dragging.
    var _sidebar = _s.open ? _w : 0;
    var _margin = 8 * _l.z;
    _l.minX = _sidebar + _margin;
    _l.minY = _s.pauseOwned ? 62 * _l.catalogScale : _margin;
    _z = min(_l.z, (_gw - _sidebar - 2 * _margin) / 650);
    if (!is_undefined(_fitScale)) _z = min(_z, _fitScale);
    _l.z = _z;
    // Narrow side placements can use the window's height. Keep text and
    // line spacing at least as large as in the smallest native window.
    var _v = is_undefined(_fitScale) ? _z : max(_z, JEI_PanelScale(640 / 1920));
    _l.lineScale = _v;
    var _pw = 650 * _z;
    var _recipes = _s.configOpen ? [] : JEI_ViewRecipes(_s);
    var _recipeCount = array_length(_recipes);
    var _current = _recipeCount > 0 ? _recipes[clamp(_s.variant, 0, _recipeCount - 1)] : undefined;
    var _compact = _recipeCount > 0 && _current.provider != "cube" && array_length(_current.groups) <= 3;
    var _entries = _s.configOpen ? [] : JEI_AcquisitionEntries(_s);
    var _entryCount = array_length(_entries);
    if (_recipeCount == 0 && _entryCount > 0)
        _l.sourceRowLimit = clamp(_entryCount, 2, _l.sourceRowLimit);
    var _sourceHeight = _entryCount == 0 ? 208 : 170 + _l.sourceRowLimit * 55;
    var _bodyHeight = (_s.configOpen ? 510 :
        (_recipeCount == 0 ? _sourceHeight : (_compact ? 320 : 449))) * _v;
    var _sourceReserve = _entryCount > 0 ? 55 * _v : 0;
    // Use the original inventory-sized slots in small windows. Save the extra
    // height for wrapped labels, rather than magnifying the empty margins.
    var _slotSize = 68 * min(_l.catalogScale, _z);
    var _rowPitch = 110 * _v;
    _l.materialScale = JEI_ReadingScale(1.75 * _v * _s.settings.font);
    var _tight = (_z > _l.catalogScale || _v > _z) && _recipeCount > 0 && _current.provider != "cube";
    if (_tight) {
        _rowPitch = _slotSize + 12 * _v + 29 * _l.materialScale;
        var _pagesHeight = array_length(_current.groups) > 6 ? 30 * _v : 0;
        _bodyHeight = 150 * _v + (_compact ? 1 : 2) * _rowPitch + _pagesHeight + _sourceReserve;
    }
    var _tagHeight = 0;
    var _descriptionHeight = 0;
    if (!_s.configOpen) {
        _l.tagLayout = JEI_DetailTagLayout(_s, _z);
        var _tagLines = array_length(_l.tagLayout.lines);
        if (_tagLines > 0) _tagHeight = (10 + _tagLines * 24) * _v;
        _l.descriptionLayout = JEI_DetailDescriptionLayout(_s, _z);
        var _descriptionLines = array_length(_l.descriptionLayout.lines);
        if (_descriptionLines > 0) _descriptionHeight = (7 + _descriptionLines * 23) * _v;
    }
    var _ph = _bodyHeight + _tagHeight + _descriptionHeight;
    var _x = _s.positioned ? _s.x : _gw * 0.53 - _pw / 2;
    var _y = _s.positioned ? _s.y : _gh * 0.31 - _ph / 2;
    _l.maxX = _gw - _pw - _margin;
    _l.maxY = _gh - _ph - _margin;
    var _px = clamp(_x, _l.minX, _l.maxX);
    var _py = clamp(_y, _l.minY, _l.maxY);
    // Anchor to the original shortcut, never to the moving cursor. Keep
    // enough space to query the same slot again after changing views.
    if (!_s.configOpen && is_array(_s.lookupOrigin)) {
        var _mx = _s.lookupOrigin[0] * _gw, _my = _s.lookupOrigin[1] * _gh;
        var _gap = 22 * GUI_SCALE;
        if (_mx + _gap > _px && _mx - _gap < _px + _pw &&
            _my + _gap > _py && _my - _gap < _py + _ph) {
            var _left = _mx - _gap - _l.minX, _right = _gw - _margin - _mx - _gap;
            if (_my - _gap - _ph >= _l.minY) _py = _my - _gap - _ph;
            else if (_my + _gap <= _l.maxY) _py = _my + _gap;
            else if (max(_left, _right) >= _pw || !is_undefined(_fitScale))
                _px = _left > _right ? _mx - _gap - _pw : _mx + _gap;
            else {
                // Neither vertical side fits. Remeasure text and slots once
                // at the width of the larger free side, including the margins.
                return JEI_Layout(_s, _gw, _gh, max(_left, _right) / 650);
            }
        }
    }
    _l.popup = JEI_Rect(_px, _py, _pw, _ph);
    _l.header = JEI_Rect(_px + 20 * _z, _py + 16 * _v, _pw - 66 * _z, 65 * _v);
    if (_s.configOpen) {
        JEI_LayoutSettings(_s, _l, _px, _py);
        return _l;
    }
    _l.variants = _recipeCount;
    // Notes stay below the answer, outside the recipe/source scrolling area.
    _l.notesY = _tagHeight + _descriptionHeight > 0 ? _py + _bodyHeight - 18 * _v : undefined;
    if (_descriptionHeight > 0)
        _l.descriptionRect = JEI_Rect(_px + 26 * _z, _l.notesY + _tagHeight, 596 * _z, _descriptionHeight);
    if (_recipeCount == 0) {
        _l.sourceMaxOffset = max(0, _entryCount - _l.sourceRowLimit);
        _s.sourceOffset = clamp(_s.sourceOffset, 0, _l.sourceMaxOffset);
        JEI_LayoutSourceRows(_l, _entries, _px, _py + 130 * _v, _s.sourceOffset, _l.sourceRowLimit);
        return _l;
    }
    // Reserve one source row in the original recipe frame; only subsequent rows need scrolling.
    _l.sourceMaxOffset = max(0, _entryCount - 1);
    _s.sourceOffset = clamp(_s.sourceOffset, 0, _l.sourceMaxOffset);
    _l.recipeY = _py - _s.sourceOffset * 55 * _v;
    if (_entryCount > 0) {
        _l.recipeViewport = [_px + 22 * _z, _py + 82 * _v, _px + 629 * _z, _py + _bodyHeight - 25 * _v];
        JEI_LayoutSourceRows(_l, _entries, _px, _l.recipeY + _bodyHeight - 25 * _v - _sourceReserve, 0, _entryCount);
    }
    var _ry = _l.recipeY;
    _l.variant = JEI_Rect(_px + 504 * _z, _ry + 87 * _v, 119 * _z, 30 * _v);
    _l.recipePrevious = JEI_Rect(_l.variant[0], _l.variant[1], 32 * _z, 30 * _v);
    _l.recipeNext = JEI_Rect(_l.variant[2] - 32 * _z, _l.variant[1], 32 * _z, 30 * _v);
    _s.variant = clamp(_s.variant, 0, _l.variants - 1);
    var _recipe = _recipes[_s.variant];
    _l.recipe = _recipe;
    _l.ingredientTick = floor(get_timer() / 1500000);
    _l.stationItem = JEI_StationItem(_recipe);
    _l.outputItem = _recipe.item;
    _l.outputAmount = _recipe.amount;
    var _cube = _recipe.provider == "cube" && array_length(_recipe.grid) == 3;
    var _cubeClearance = _cube && _sourceReserve > 0 ? 20 * _z : 0;
    // The taller cube uses the center of the answer area so its housing clears the station label.
    var _flowY = _ry + 125 * _v + (_bodyHeight - 152 * _v - _sourceReserve - _cubeClearance) / 2 - (_cube ? 0 : 14 * _v);
    var _inputWidth, _flowLeft;
    if (_cube) {
        // The doors occupy the sides of the native sprite. Size the housing for
        // the central opening, then center the already enlarged slots inside it.
        _inputWidth = 344 * _z;
        _flowLeft = _px + (_pw - _inputWidth - 188 * _z) / 2;
        var _cellSize = 65 * _z; var _cellPitch = 67 * _z;
        var _gridSize = 2 * _cellPitch + _cellSize;
        var _gridX = _flowLeft + (_inputWidth - _gridSize) / 2;
        var _gridY = _flowY - _gridSize / 2;
        _l.cubeHousing = JEI_Rect(_flowLeft, _flowY - 131 * _z, _inputWidth, 262 * _z);
        for (var _cx = 0; _cx < 3; _cx++) for (var _cy = 0; _cy < 3; _cy++) {
            var _cell = _recipe.grid[_cx][_cy];
            array_push(_l.cubeSlots, {rect: JEI_Rect(_gridX + _cx * _cellPitch, _gridY + _cy * _cellPitch, _cellSize, _cellSize),
                id: _cell.id, amount: _cell.amount, alternatives: 1});
        }
    } else {
        var _groups = _recipe.groups;
        _l.detailPages = max(1, ceil(array_length(_groups) / 6));
        _s.detailPage = clamp(_s.detailPage, 0, _l.detailPages - 1);
        var _visible = min(6, array_length(_groups) - _s.detailPage * 6);
        var _cols = min(3, max(1, _visible));
        _inputWidth = (_cols - 1) * 124 * _z + _slotSize;
        _flowLeft = _px + (_pw - _inputWidth - 154 * _z - _slotSize / 2) / 2;
        if (_tight) _flowY = _ry + 125 * _v + _slotSize / 2 + (_compact ? 0 : _rowPitch / 2);
        else if (_l.detailPages > 1) _flowY -= 14 * _z;
        for (var _i = 0; _i < _visible; _i++) {
            var _group = _s.detailPage * 6 + _i;
            var _g = _groups[_group];
            var _tick = _l.ingredientTick;
            var _hold = _s.ingredientHold;
            if (is_struct(_hold) && _hold.recipe == _recipe && _hold.group == _group) _tick = _hold.tick;
            var _alt = _tick mod max(1, array_length(_g.ids));
            var _rowCols = min(3, _visible - floor(_i / 3) * 3);
            var _left = _flowLeft + (_cols - _rowCols) * 62 * _z;
            var _rowY = _flowY + (_visible <= 3 ? 0 : floor(_i / 3) - 0.5) * _rowPitch;
            array_push(_l.materialSlots, {rect: JEI_Rect(_left + (_i mod 3) * 124 * _z, _rowY - _slotSize / 2, _slotSize, _slotSize),
                id: _g.ids[_alt], ids: _g.ids, group: _group, amount: _g.amount, alternatives: array_length(_g.ids)});
        }
        var _pagerY = _ry + 370 * _z - (_sourceReserve > 0 ? 32 * _z : 0);
        if (_tight) _pagerY = _ry + 125 * _v + 2 * _rowPitch;
        _l.materialPrevious = JEI_Rect(_px + 30 * _z, _pagerY, 28 * _z, 24 * _z);
        _l.materialNext = JEI_Rect(_px + 310 * _z, _pagerY, 28 * _z, 24 * _z);
    }
    // One centerline drives ingredients, output and the arrow in every recipe shape.
    _l.flowY = _flowY;
    var _outputSize = _cube ? 80 * _z : _slotSize;
    _l.outputSlot = JEI_Rect(_flowLeft + _inputWidth + 154 * _z - _outputSize / 2, _l.flowY - _outputSize / 2, _outputSize, _outputSize);
    _l.arrowX = _flowLeft + _inputWidth + (_cube ? 60 * _z : 77 * _z - _slotSize / 4);
    var _iconSpan = (_l.stationItem >= 0 ? 41 : 0) * _z;
    var _stationScale = 2.12 * _v * _s.settings.font;
    var _stationRight = _l.variants > 1 ? _l.variant[0] - 14 * _z : _px + 624 * _z;
    var _stationWidth = _stationRight - (_px + 24 * _z) - _iconSpan - 16 * _z;
    var _label = JEI_DetailStationLabel(_s, _recipe, _stationScale, _stationWidth);
    _l.stationName = _label.text;
    // Align the clickable icon/name with the recipe arrow without encroaching on paging.
    var _stationBlock = _label.width + _iconSpan + 16 * _z;
    var _stationX = clamp(_l.arrowX - _stationBlock / 2, _px + 24 * _z, _stationRight - _stationBlock);
    _l.category = JEI_Rect(_stationX, _ry + 86 * _v, _stationBlock, 34 * _v);
    _l.stationSlot = JEI_Rect(_stationX + 8 * _z, _l.category[1], 34 * _z, 34 * _v);
    _l.cookingTransfer = !_l.storageModal && _l.cookingModal && JEI_CookingCanOffer(_recipe);
    if (_l.storageModal || _l.cookingTransfer) {
        // Pin transfer to the answer area, clear of the context notes underneath it.
        _l.transfer = JEI_Rect(_l.popup[2] - 60 * _z, _py + _bodyHeight - 56 * _z, 34 * _z, 34 * _z);
        if (_l.storageModal) _l.storageSelect = JEI_CanSelectStorageRecipe(_recipe);
        else _l.cookingStatus = JEI_CookingFillStatus(_s, _recipe);
    } else if (!is_undefined(JEI_API().transferRecipe)) {
        var _transfer = JEI_Rect(_px + 530 * _z, _ry + _bodyHeight - 54 * _z - _sourceReserve, 28 * _z, 28 * _z);
        if (is_undefined(_l.recipeViewport) || _transfer[1] >= _l.recipeViewport[1]) _l.transfer = _transfer;
    }
    return _l;
}
