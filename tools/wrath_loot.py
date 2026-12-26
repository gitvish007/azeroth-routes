"""Encounter order and sources for the 3.3.5a native maps.

Keys match nativeMaps in Map.lua. Comments give Map.dbc IDs. Each encounter
uses its first NPC as the packed key. Other members supply additional drops.
Creature variants come from creature_template unless overridden here.
Object IDs and special masks follow the AzerothCore scripts pinned in build-loot.py.
Onyxia uses the existing map pin and two raid sizes.
"""

HEROIC_RAIDS = {"Trial of the Crusader", "Icecrown Citadel", "The Ruby Sanctum"}

# Client Map.dbc IDs. Group encounters by their shared loot source. The
# Argent challengers have different caches and appear as separate choices.
DUNGEON = {
    "Utgarde Keep": [  # 574
        ("Prince Keleseth", (23953,)),
        ("Skarvald and Dalronn", (24200, 24201)),
        ("Ingvar the Plunderer", (23954,)),  # loot on the original template
    ],
    "Utgarde Pinnacle": [  # 575
        ("Svala Sorrowgrave", (26668,)),
        ("Gortok Palehoof", (26687,)),
        ("Skadi the Ruthless", (26693,)),
        ("King Ymiron", (26861,)),
    ],
    "The Nexus": [  # 576
        ("Commander Stoutbeard / Kolurg", (26796, 26798)),
        ("Grand Magus Telestra", (26731,)),
        ("Anomalus", (26763,)),
        ("Ormorok the Tree-Shaper", (26794,)),
        ("Keristrasza", (26723,)),
    ],
    "The Oculus": [  # 578
        ("Drakos the Interrogator", (27654,)),
        ("Varos Cloudstrider", (27447,)),
        ("Mage-Lord Urom", (27655,)),
        ("Ley-Guardian Eregos", (27656,)),
    ],
    "The Culling of Stratholme": [  # 595
        ("Meathook", (26529,)),
        ("Salramm the Fleshcrafter", (26530,)),
        ("Chrono-Lord Epoch", (26532,)),
        ("Infinite Corruptor", (32273,)),
        ("Mal'Ganis", (26533,)),
    ],
    "Halls of Stone": [  # 599
        ("Krystallus", (27977,)),
        ("Maiden of Grief", (27975,)),
        ("Tribunal of the Ages", (28234,)),
        ("Sjonnir the Ironshaper", (27978,)),
    ],
    "Drak'Tharon Keep": [  # 600
        ("Trollgore", (26630,)),
        ("Novos the Summoner", (26631,)),
        ("King Dred", (27483,)),
        ("The Prophet Tharon'ja", (26632,)),
    ],
    "Azjol-Nerub": [  # 601
        ("Krik'thir the Gatewatcher", (28684,)),
        ("Hadronox", (28921,)),
        ("Anub'arak", (29120,)),
    ],
    "Halls of Lightning": [  # 602
        ("General Bjarngrim", (28586,)),
        ("Volkhan", (28587,)),
        ("Ionar", (28546,)),
        ("Loken", (28923,)),
    ],
    "Gundrak": [  # 604
        ("Slad'ran", (29304,)),
        ("Drakkari Colossus", (29307,)),
        ("Moorabi", (29305,)),
        ("Eck the Ferocious", (29932,)),
        ("Gal'darah", (29306,)),
    ],
    "The Violet Hold": [  # 608
        ("Erekem", (29315,)),
        ("Moragg", (29316,)),
        ("Ichoron", (29313,)),
        ("Xevozz", (29266,)),
        ("Lavanthor", (29312,)),
        ("Zuramat the Obliterator", (29314,)),
        ("Cyanigosa", (31134,)),
    ],
    "Ahn'kahet: The Old Kingdom": [  # 619
        ("Elder Nadox", (29309,)),
        ("Prince Taldaram", (29308,)),
        ("Jedoga Shadowseeker", (29310,)),
        ("Amanitar", (30258,)),
        ("Herald Volazj", (29311,)),
    ],
    "The Forge of Souls": [  # 632
        ("Bronjahm", (36497,)),
        ("Devourer of Souls", (36502,)),
    ],
    "Trial of the Champion": [  # 650
        ("Grand Champions", (34705, 34702, 34701, 34657, 34703, 35572, 35569, 35571, 35570, 35617)),
        ("Eadric the Pure", (35119,)),
        ("Argent Confessor Paletress", (34928,)),
        ("The Black Knight", (35451,)),
    ],
    "Pit of Saron": [  # 658
        ("Forgemaster Garfrost", (36494,)),
        ("Ick and Krick", (36476,)),  # only Ick drops loot
        ("Scourgelord Tyrannus", (36658,)),
    ],
    "Halls of Reflection": [  # 668
        ("Falric", (38112,)),
        ("Marwyn", (38113,)),
        ("Escape from the Lich King", (36954,)),
    ],
}

DUNGEON_CHESTS = {
    27656: (191349, 193603),  # Cache of Eregos
    26533: (190663, 193597),  # Dark Runed Chest
    28234: (190586, 193996),  # Tribunal Chest
    # Three champions chosen from either faction unlock one shared cache.
    **{npc: (195709, 195710) for npc in DUNGEON["Trial of the Champion"][0][1]},
    35119: (195374, 195375),  # Eadric's Cache
    34928: (195323, 195324),  # Confessor's Cache
    36954: (201710, 202336),  # The Captain's Chest on either gunship
}

DUNGEON_MODES = {
    29307: ((29573,), (31367,)),  # Drakkari Elemental carries the Colossus loot
}

DUNGEON_HEROIC_ONLY = {26796, 26798, 30258, 29932, 32273}


RAID = {
    "Naxxramas": [  # 533
        ("Anub'Rekhan", (15956,)),
        ("Grand Widow Faerlina", (15953,)),
        ("Maexxna", (15952,)),
        ("Noth the Plaguebringer", (15954,)),
        ("Heigan the Unclean", (15936,)),
        ("Loatheb", (16011,)),
        ("Instructor Razuvious", (16061,)),
        ("Gothik the Harvester", (16060,)),
        ("The Four Horsemen", (30549, 16064, 16065, 16063)),
        ("Patchwerk", (16028,)),
        ("Grobbulus", (15931,)),
        ("Gluth", (15932,)),
        ("Thaddius", (15928,)),
        ("Sapphiron", (15989,)),
        ("Kel'Thuzad", (15990,)),
    ],
    "The Obsidian Sanctum": [  # 615
        ("Tenebron", (30452,)),
        ("Shadron", (30451,)),
        ("Vesperon", (30449,)),
        ("Sartharion", (28860,)),
    ],
    "The Eye of Eternity": [  # 616
        ("Malygos", (28859,)),
    ],
    "Vault of Archavon": [  # 624
        ("Archavon the Stone Watcher", (31125,)),
        ("Emalon the Storm Watcher", (33993,)),
        ("Koralon the Flame Watcher", (35013,)),
        ("Toravon the Ice Watcher", (38433,)),
    ],
    "Ulduar": [  # 603
        ("Flame Leviathan", (33113,)),
        ("Ignis the Furnace Master", (33118,)),
        ("Razorscale", (33186,)),
        ("XT-002 Deconstructor", (33293,)),
        ("The Assembly of Iron", (32857, 32927, 32867)),
        ("Kologarn", (32930,)),
        ("Auriaya", (33515,)),
        ("Hodir", (32845,)),
        ("Thorim", (32865,)),
        ("Freya", (32906,)),
        ("Mimiron", (33350,)),
        ("General Vezax", (33271,)),
        ("Yogg-Saron", (33288,)),
        ("Algalon the Observer", (32871,)),
    ],
    "Trial of the Crusader": [  # 649
        ("Northrend Beasts", (34797, 34796, 35144, 34799)),
        ("Lord Jaraxxus", (34780,)),
        ("Faction Champions", (34781,)),  # Champions Controller
        ("Twin Val'kyr", (34497, 34496)),
        ("Anub'arak", (34564,)),
    ],
    "Icecrown Citadel": [  # 631
        ("Lord Marrowgar", (36612,)),
        ("Lady Deathwhisper", (36855,)),
        ("Gunship Battle", (37215, 37540)),
        ("Deathbringer Saurfang", (37813,)),
        ("Festergut", (36626,)),
        ("Rotface", (36627,)),
        ("Professor Putricide", (36678,)),
        ("Blood Prince Council", (37970, 37972, 37973)),
        ("Blood-Queen Lana'thel", (37955,)),
        ("Sister Svalna", (37126,)),
        ("Valithria Dreamwalker", (36789,)),
        ("Sindragosa", (36853,)),
        ("The Lich King", (36597,)),
    ],
    "The Ruby Sanctum": [  # 724
        ("Baltharus the Warborn", (39751,)),
        ("Saviana Ragefire", (39747,)),
        ("General Zarithrian", (39746,)),
        ("Halion", (39863,)),
    ],
}

# In raid order 10N, 25N[, 10H, 25H]. Each size includes encounter-specific
# hard modes and conditional rewards. Tribute depends on attempts remaining.
RAID_CHESTS = {
    30549: (181366, 193426),                                    # Four Horsemen
    28859: ((193905, 194158), (193967, 194159)),                # Gift and Heart of Magic
    32930: (195046, 195047),                                    # Kologarn
    32845: ((194307, 194200), (194308, 194201)),                # Hodir, plus rare cache
    32865: ((194312, 194313), (194314, 194315)),                # Thorim
    32906: ((194330, 194328, 194326, 194324),                   # Freya, 0–3 elders
            (194331, 194329, 194327, 194325)),
    33350: ((194789, 194957), (194956, 194958)),                # Mimiron
    32871: (194821, 194822),                                    # Algalon
    34781: (195631, 195632, 195633, 195635),                    # Faction Champions
    34564: (None, None, (195668, 195667, 195666, 195665),        # Anub'arak tribute
            (195672, 195671, 195670, 195669)),
    37215: (201873, 201874, 201872, 201875),                    # Alliance Gunship Armory
    37540: (202178, 202180, 202177, 202179),                    # Horde, same loot IDs
    37813: (202239, 202240, 202238, 202241),                    # Deathbringer's Cache
    36789: (201959, 202339, 202338, 202340),                    # Cache of the Dreamwalker
}

# Chest-only events have no direct loot. The minibosses use the same
# creature loot IDs in all four modes in this AzerothCore revision.
RAID_MODES = {
    33350: ((), ()),
    34781: ((), (), (), ()),
    36789: ((), (), (), ()),
    37126: ((37126,), (38258,), (37126,), (38258,)),
    39751: ((39751,), (39920,), (39751,), (39920,)),
    39747: ((39747,), (39823,), (39747,), (39823,)),
    39746: ((39746,), (39805,), (39746,), (39805,)),
}

# LootMode flags from the pinned AzerothCore boss scripts. Yogg-Saron's
# reforged hammer bit is independent of the number of keepers assisting.
RAID_MASKS = {
    28860: (1, 3, 7, 15),                     # Sartharion, 0–3 drakes
    33113: (1, 3, 7, 15, 31),                 # Flame Leviathan, 0–4 towers
    33293: (1, 3),                            # XT-002
    33271: (1, 3),                            # General Vezax
    33288: (1, 3, 7, 15, 31, 33, 35, 39, 47, 63),
    36853: (1, 3),                            # Sindragosa's quest
}
