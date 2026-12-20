// These sources are provided by native gameplay scripts, not their owners' loot fields.
function JEI_AddEclipseAcquisitions(_s) {
    var _mob = JEI_AcquisitionDB("MOB"); var _loot = JEI_AcquisitionDB("LOOT");
    var _day = JEI_AcquisitionRecord(_mob, "boss_day_eclipse");
    var _night = JEI_AcquisitionRecord(_mob, "boss_night_eclipse");
    if (JEI_AcquisitionField(_mob, _day, "cs_onmobdeath") == "cs_progression_phoenix_eclipse" &&
        JEI_AcquisitionField(_mob, _night, "cs_onmobdeath") == "cs_progression_phoenix_eclipse") {
        var _name = JEI_AcquisitionField(_mob, _day, "name") + " / " + JEI_AcquisitionField(_mob, _night, "name");
        var _keys = ["boss_eclipse", "boss_eclipse_pet", "boss_eclipse_soul"];
        for (var _i = 0; _i < array_length(_keys); _i++) {
            var _r = JEI_AcquisitionRecord(_loot, _keys[_i]);
            if (!is_array(_r)) continue;
            var _source = JEI_AcquisitionSource("source_eclipse", _name, JEI_AcquisitionField(_mob, _day, "icon"), "LOOT", _r);
            JEI_AcquisitionLoot(_s, JEI_AcquisitionField(_loot, _r, "loot"), _source);
        }
    }
}

function JEI_AddRecyclingAcquisitions(_s) {
    var _objects = JEI_AcquisitionDB("INTERACTABLE");
    var _recycler = JEI_AcquisitionRecord(_objects, "recycler");
    if (JEI_AcquisitionField(_objects, _recycler, "object") == asset_get_index("objInteractableRecycler")) {
        var _pool = JEI_AcquisitionRecord(_s.acquisitionPoolDB, "industrial_recycled_scrap");
        if (is_array(_pool)) {
            var _source = JEI_AcquisitionSource("source_recycle", JEI_Name(JEI_NativeItemIndex("recycler")),
                JEI_AcquisitionField(_objects, _recycler, "sprite"), "INTERACTABLE", _recycler);
            var _outputs = JEI_AcquisitionPool(_s, _pool[0]);
            for (var _i = 0; _i < array_length(_outputs); _i++) JEI_AcquisitionAdd(_s, _outputs[_i], _source);
        }
    }
    var _fuel = JEI_AcquisitionRecord(_objects, "fuel_recycler");
    if (JEI_AcquisitionField(_objects, _fuel, "object") == asset_get_index("objInteractableFuelRecycler")) {
        var _source = JEI_AcquisitionSource("source_recycle", JEI_Name(JEI_NativeItemIndex("fuel_recycler")),
            JEI_AcquisitionField(_objects, _fuel, "sprite"), "INTERACTABLE", _fuel);
        JEI_AcquisitionAdd(_s, JEI_NativeItemIndex("monster_fuel"), _source);
    }
}

function JEI_AddBoxAcquisitions(_s) {
    var _items = JEI_AcquisitionDB("ITEM");
    var _id = JEI_NativeItemIndex("box_of_frights");
    var _box = JEI_AcquisitionRecord(_items, _id);
    if (JEI_AcquisitionField(_items, _box, "cs_onitemuse") == "cs_item_box_of_frights") {
        // The live script names these outputs directly; membership in the legacy pool alone is not evidence.
        var _source = JEI_AcquisitionSource("source_open_item", JEI_Name(_id), _box[5], "ITEM", _box);
        var _outputs = ["batmerang", "accesory_boomerang_case", "fishing_oldboot", "fishing_plasticbag", "fishing_used_fishbait"];
        for (var _i = 0; _i < array_length(_outputs); _i++) JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_outputs[_i]), _source);
    }
    var _giftId = JEI_NativeItemIndex("xmas_gift_bag");
    var _gift = JEI_AcquisitionRecord(_items, _giftId);
    if (JEI_AcquisitionField(_items, _gift, "cs_onitemuse") == "cs_item_christmas_gift_bag") {
        // The bag rolls the potion pool and chooses additional Xmas items separately.
        var _giftSource = JEI_AcquisitionSource("source_open_item", JEI_Name(_giftId), _gift[5], "ITEM", _gift);
        var _extras = ["gift_wrap", "frost_heart", "xmas_gift_bag", "xmas_cookie", "xmas_milk", "xmas_ornaments"];
        for (var _n = 0; _n < array_length(_extras); _n++)
            JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_extras[_n]), _giftSource);
        var _potions = JEI_AcquisitionRecord(_s.acquisitionPoolDB, "potion_any");
        if (is_array(_potions)) {
            var _pool = JEI_AcquisitionPool(_s, _potions[0]);
            for (var _n = 0; _n < array_length(_pool); _n++) JEI_AcquisitionAdd(_s, _pool[_n], _giftSource);
        }
    }
}

function JEI_AddStarterAcquisitions(_s) {
    var _items = JEI_AcquisitionDB("ITEM");
    var _starter = ["clothing_worn_out_jeans", "clothing_worn_out_shirt"];
    for (var _i = 0; _i < array_length(_starter); _i++) {
        var _id = JEI_NativeItemIndex(_starter[_i]);
        var _r = JEI_AcquisitionRecord(_items, _id);
        if (is_array(_r)) JEI_AcquisitionAdd(_s, _id,
            JEI_AcquisitionSource("source_starter", JEI_Name(_id), _r[5], "ITEM", _r));
    }
}

function JEI_AddAmityAcquisitions(_s) {
    var _db = JEI_AcquisitionDB("NPC");
    // Each native amity callback gives the first good and adds the full list to the shop.
    var _rewards = [
        ["blacksmith", ["accesory_blacksmith_blessing", "npc_blacksmith_helmet", "npc_blacksmith_armor", "npc_blacksmith_pants"]],
        ["farmer", ["accesory_farmer_visor", "npc_farmer_helmet", "npc_farmer_body", "npc_farmer_pants"]],
        ["fisherman", ["accesory_tracker_bait", "npc_fisherman_helmet", "npc_fisherman_armor", "npc_fisherman_pants"]],
        ["skeleton", ["box_of_frights"]],
        ["enchantress", ["accesory_rune_shard_magnet", "npc_enchantress_armor", "npc_enchantress_pants"]]
    ];
    for (var _i = 0; _i < array_length(_rewards); _i++) {
        var _entry = _rewards[_i];
        var _r = JEI_AcquisitionRecord(_db, _entry[0]);
        var _script = asset_get_index("cs_amity_" + _entry[0]);
        if (_script < 0 || JEI_AcquisitionField(_db, _r, "cs_onamityreward") != _script) continue;
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "name"));
        if (_name == "") continue;
        var _icon = JEI_AcquisitionField(_db, _r, "portrait");
        var _gift = JEI_AcquisitionSource("source_amity_gift", _name, _icon, "NPC", _r);
        var _shop = JEI_AcquisitionSource("source_amity_shop", _name, _icon, "NPC", _r);
        var _goods = _entry[1];
        JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_goods[0]), _gift);
        for (var _j = 0; _j < array_length(_goods); _j++) JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_goods[_j]), _shop);
    }
}

function JEI_AddItemPickerAcquisition(_s, _db, _r) {
    // ItemPicker's interact_required_item is what it gives, not a fee.
    var _id = JEI_NativeItemIndex(JEI_AcquisitionField(_db, _r, "interact_required_item"));
    if (_id <= 0 || !JEI_AcquisitionField(_db, _r, "can_player_interact", true)) return;
    var _nameKey = "source_picker";
    switch (_r[1]) {
        case "statue_banshee_candle": _nameKey = "source_picker_candle"; break;
        case "jungle_quetzalcoatl_lectern": _nameKey = "source_picker_jungle"; break;
        case "day_dictionary_altar_01": case "day_dictionary_altar_02": _nameKey = "source_picker_day"; break;
        case "night_dictionary_altar_01": case "night_dictionary_altar_02": _nameKey = "source_picker_night"; break;
        case "hive_royal_jelly_cradle": _nameKey = "source_picker_hive"; break;
        case "bent_barrel_gun_table": _nameKey = "source_picker_gun"; break;
    }
    var _source = JEI_AcquisitionSource("source_interact", JEI_Text(_nameKey),
        JEI_AcquisitionField(_db, _r, "sprite"), "INTERACTABLE", _r);
    _source.uiLabel = true;
    JEI_AcquisitionAdd(_s, _id, _source, true);
}

function JEI_AddFishingAndCookingAcquisitions(_s) {
    var _pool = JEI_AcquisitionRecord(_s.acquisitionPoolDB, "trash_fishing_pool");
    if (is_array(_pool)) {
        // entity_player_use_item rolls this pool in the fishing-rod input branch.
        var _source = JEI_AcquisitionSource("source_fish_junk", JEI_Text("source_fish_junk_label"),
            asset_get_index("sprItemOldBoot"), "ITEM_POOL", _pool);
        _source.uiLabel = true;
        var _ids = JEI_AcquisitionPool(_s, _pool[0]);
        for (var _i = 0; _i < array_length(_ids); _i++) JEI_AcquisitionAdd(_s, _ids[_i], _source);
    }
    // The native cooking minigame's stop method grants this result on failure.
    var _items = JEI_AcquisitionDB("ITEM");
    var _food = JEI_AcquisitionRecord(_items, "dubious_food");
    if (JEI_AcquisitionField(_items, _food, "cs_onitemuse") != "cs_item_dubious_food") return;
    var _pot = JEI_AcquisitionRecord(_items, "cooking_pot");
    if (!is_array(_pot)) return;
    var _source = JEI_AcquisitionSource("source_cook_failed", JEI_Name(JEI_NativeItemIndex(_pot[0])), _pot[5], "ITEM", _pot);
    JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_food[0]), _source);
}

function JEI_AddLibrarianAcquisitions(_s) {
    var _npc = JEI_AcquisitionDB("NPC");
    var _r = JEI_AcquisitionRecord(_npc, "librarian");
    if (JEI_AcquisitionField(_npc, _r, "cs_onnpcshopopen") != "cs_npc_shop_librarian") return;
    var _name = JEI_AcquisitionName(JEI_AcquisitionField(_npc, _r, "name"));
    var _icon = JEI_AcquisitionField(_npc, _r, "portrait");
    var _islands = JEI_AcquisitionDB("ISLAND");
    var _entries = [["T5_day", "dictionary_09"], ["T5_night", "dictionary_19"]];
    for (var _i = 0; _i < array_length(_entries); _i++) {
        var _entry = _entries[_i];
        var _island = JEI_AcquisitionRecord(_islands, _entry[0]);
        var _region = JEI_AcquisitionName(JEI_AcquisitionField(_islands, _island, "name"));
        if (_region == "") continue;
        var _source = JEI_AcquisitionSource("source_shop", _name + " · " + _region, _icon, "NPC", _r);
        JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_entry[1]), _source);
    }
}

function JEI_AddSummonerAcquisitions(_s, _markOnly = false) {
    var _npc = JEI_AcquisitionDB("NPC");
    var _merchant = JEI_AcquisitionRecord(_npc, "summoner");
    var _name = JEI_AcquisitionName(JEI_AcquisitionField(_npc, _merchant, "name"));
    if (_name == "") return;
    var _icon = JEI_AcquisitionField(_npc, _merchant, "portrait");
    var _items = JEI_AcquisitionDB("ITEM");
    // Native cs_shop_summoner_* callbacks add these exact goods to the player's shop stock.
    // Check the soul's callback without invoking it or assuming all summon items are sold.
    var _standard = ["baba_yaga", "banshee", "crab", "day_phoenix", "deep_sea_king", "eclipse_phoenix",
        "frog_prince", "huntress", "iron_devourer", "lord_paxillus", "magma_construct", "magma_worm",
        "metal_spider", "moth", "night_phoenix", "orku_orku", "pirate_leader", "plant", "tut_cmon"];
    var _goods = [
        ["christmas", "soul_xmas", "summon_xmas_boss"],
        ["corrupted_king", "soul_corrupted_slimeking", "summon_corrupted_king"],
        ["fairy", "fae_soul", "fae_gem"],
        ["grim_reaper", "soul_grim_reaper", "cursed_doll"],
        ["mineral_spider", "soul_mineral_spider", "mineral_spider_egg"],
        ["quetzalcoatl", "soul_quetzalcoatl", "quetzalcoatl_summon_scroll"],
        ["slimeclown", "soul_slimeclown", "special_gift_01"],
        ["slimeking", "soul_slimeking", "slime_king_crown"]
    ];
    for (var _i = 0; _i < array_length(_standard); _i++) {
        var _key = _standard[_i];
        array_push(_goods, [_key, "soul_" + _key, "summon_" + _key]);
    }
    for (var _i = 0; _i < array_length(_goods); _i++) {
        var _entry = _goods[_i];
        var _soul = JEI_NativeItemIndex(_entry[1]);
        if (_soul > 0 && JEI_AcquisitionField(_items, _items.rows[_soul], "cs_onitemuse") == "cs_shop_summoner_" + _entry[0]) {
            if (_markOnly) JEI_SourceAdd(_s, _entry[2]);
            else {
                var _condition = string_replace_all(JEI_Text("source_after_soul"), "{item}", JEI_Name(_soul));
                var _source = JEI_AcquisitionSource("source_shop", _name + " · " + _condition, _icon, "NPC", _merchant);
                _source.uiLabel = true;
                JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_entry[2]), _source);
            }
        }
    }
}

function JEI_AcquisitionFinishStep(_s, _index) {
    switch (_index) {
        case 1: JEI_AddEclipseAcquisitions(_s); return false;
        case 2: JEI_AddRecyclingAcquisitions(_s); return false;
        case 3: JEI_AddBoxAcquisitions(_s); return false;
        case 4: JEI_AddStarterAcquisitions(_s); return false;
        case 5: JEI_AddSummonerAcquisitions(_s); return false;
        case 6: JEI_AddAmityAcquisitions(_s); return false;
        case 7: JEI_AddFishingAndCookingAcquisitions(_s); return false;
        case 8: JEI_AddLibrarianAcquisitions(_s); return false;
    }
    // Temporary build caches are deliberately excluded from persistent UI state.
    _s.acquisitionSeen = {};
    _s.acquisitionPools = {};
    _s.acquisitionPoolDB = undefined; _s.acquisitionQuestOwners = {};
    _s.acquisitionFishDB = undefined; _s.acquisitionObjectDB = undefined;
    _s.acquisitionBiomeDB = undefined;
    return true;
}

function JEI_Acquisitions(_s, _id) {
    var _key = string(_id);
    return variable_struct_exists(_s.acquisitions, _key) ? variable_struct_get(_s.acquisitions, _key) : [];
}

function JEI_AcquisitionEntries(_s) {
    if (_s.viewMode != "recipes") return [];
    var _cache = _s.sourceEntries;
    if (is_struct(_cache) && _cache.item == _s.selected) return _cache.entries;
    var _sources = JEI_Acquisitions(_s, _s.selected);
    var _buckets = {}; var _kinds = []; var _entries = [];
    for (var _i = 0; _i < array_length(_sources); _i++) {
        var _source = _sources[_i]; var _kind = _source.kind;
        if (!variable_struct_exists(_buckets, _kind)) {
            array_push(_kinds, _kind);
            variable_struct_set(_buckets, _kind, []);
        }
        if (!variable_struct_exists(_s.sourceExpanded, _kind)) continue;
        var _bucket = variable_struct_get(_buckets, _kind);
        array_push(_bucket, _source); variable_struct_set(_buckets, _kind, _bucket);
    }
    for (var _i = 0; _i < array_length(_kinds); _i++) {
        var _kind = _kinds[_i]; var _bucket = variable_struct_get(_buckets, _kind);
        var _expanded = variable_struct_exists(_s.sourceExpanded, _kind);
        array_push(_entries, {kind:_kind, expanded:_expanded});
        if (_expanded) for (var _j = 0; _j < array_length(_bucket); _j++) array_push(_entries, {source:_bucket[_j]});
    }
    _s.sourceEntries = {item:_s.selected, entries:_entries, totalRows:array_length(_kinds) + array_length(_sources)};
    return _entries;
}
