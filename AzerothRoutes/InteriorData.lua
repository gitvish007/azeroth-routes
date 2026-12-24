-- Classic and Burning Crusade encounter atlas. Coordinates are fractions of a north-up floor.
-- Boss fields: name, hint, x, y, NPC IDs. IndoorPaths.lua supplies the corridors.
AzerothRouteInteriors = {
    [33] = {name = "Shadowfang Keep", file = "ShadowfangKeep", bounds = {
        [0] = {4500, 1133.33, 4200, 2800},
        [1] = {2356.2, -84.9296, 352.43, 234.953},
        [2] = {2359.98, -161.597, 212.427, 141.618},
        [3] = {2256.2, -91.5961, 152.43, 101.62},
        [4] = {2256.2, -91.5903, 152.43, 101.625},
        [5] = {2256.2, -91.5903, 152.43, 101.625},
        [6] = {2279.2, -50.2594, 198.43, 132.287},
        [7] = {2296.2, -96.5961, 272.43, 181.62},
    }, floors = {
        {name = "Prison and courtyard", west = 2344.870, north = -100.753, size = 264.295,
         entry = {0.8918, 0.4858},
         bosses = {
            {"Rethilgore", "Release a prisoner in the cells and ask for help opening the courtyard door.", 0.8391, 0.5726, {3914}},
            {"Apothecary Hummel", "Optional. The Crown Chemical Co. event runs during Love is in the Air.", 0.4823, 0.4061, {36296}, optional = true},
            {"Razorclaw the Butcher", "Head through the courtyard into the kitchens.", 0.3288, 0.3853, {3886}},
            {"Baron Silverlaine", "Continue to the far end of the dining hall.", 0.1798, 0.6606, {3887}},
         }},
        {name = "Ramparts", west = 2292.567, north = -99.044, size = 210.734,
         bosses = {
            {"Commander Springvale", "Take the stairs from the dining hall toward the chapel.", 0.1572, 0.5863, {4278}},
            {"Odo the Blindwatcher", "Follow the battlements to the room with bats.", 0.6951, 0.6533, {4279}},
            {"Deathsworn Captain", "Optional. Rare spawn near the ramparts.", 0.7973, 0.4412, {3872}, optional = true},
         }},
        {name = "Arugal's tower", west = 2226.050, north = -66.628, size = 128.900,
         bosses = {
            {"Fenrus the Devourer", "Climb to the library. Defeat the voidwalkers after Fenrus falls.", 0.4452, 0.5352, {4274}},
            {"Wolf Master Nandos", "Climb the tower to the wolf pack outside Arugal's chamber.", 0.4967, 0.4197, {3927}},
            {"Archmage Arugal", "Watch the upper ledges when Arugal teleports.", 0.5713, 0.0786, {4275}},
         }},
    }, variants = {}},
    [34] = {name = "The Stockade", file = "TheStockade", bounds = {
        [1] = {189.822, 220.633, 378.153, 252.102},
    }, floors = {
        {name = "The prison", west = 167.395, north = 258.470, size = 328.852,
         entry = {0.5082, 0.6211},
         bosses = {
            {"Targorr the Dread", "Check the cells along the central hall. His cell can vary.", 0.5052, 0.3007, {1696}},
            {"Bruegal Ironknuckle", "Optional. Rare spawn in a prison cell.", 0.3700, 0.2993, {1720}, optional = true},
            {"Dextren Ward", "Clear the west cell block, then return to the central junction.", 0.0992, 0.2788, {1663}},
            {"Kam Deepfury", "Check the side cells of the east block.", 0.7275, 0.3522, {1666}},
            {"Hamhock", "Fight through the guards near the end of the east hall.", 0.8307, 0.4651, {1717}},
            {"Bazil Thredd", "Find the Defias leader in the last room of the east block.", 0.9254, 0.5137, {1716}},
         }},
    }, variants = {}},
    [36] = {name = "The Deadmines", file = "TheDeadmines", bounds = {
        [0] = {1966.67, 1133.33, 5000, 3333.33},
        [1] = {-237.358, 35.3335, 559.264, 372.842},
        [2] = {-517.357, 65.3333, 499.263, 332.842},
    }, floors = {
        {name = "The mines", west = -321.333, north = 10.567, size = 341.600,
         entry = {0.1807, 0.0789},
         bosses = {
            {"Rhahk'Zor", "Defeat the foreman by the first large door.", 0.3714, 0.5957, {644}},
            {"Miner Johnson", "Optional. Rare spawn in a side tunnel before the lumber room.", 0.6004, 0.4775, {3586}, optional = true},
            {"Sneed and his Shredder", "Destroy the shredder in the lumber room, then defeat Sneed.", 0.5611, 0.8783, {643}},
            {"Gilnid", "Clear the foundry. Bring Defias Gunpowder to the cannon beyond the next door.", 0.7410, 0.5501, {1763}},
         }},
        {name = "Ironclad Cove", west = -722.283, north = 47.094, size = 205.433,
         bosses = {
            {"Mr. Smite", "Approach the gangplank to draw him and his guards.", 0.3651, 0.3405, {646}},
            {"Cookie", "Optional. Circle the lower deck to the far side of the ship.", 0.6399, 0.5582, {645}, optional = true},
            {"Captain Greenskin", "Follow the ramp up onto the ship and watch for his patrol.", 0.4763, 0.5195, {647}},
            {"Edwin VanCleef", "Enter the cabin at the top of the ship.", 0.4752, 0.6545, {639}},
         }},
    }, variants = {}},
    [43] = {name = "Wailing Caverns", file = "WailingCaverns", bounds = {
        [1] = {560.529, 214.17, 936.475, 624.316},
    }, floors = {
        {name = "The Wailing Caverns", west = 589.206, north = 355.220, size = 1011.106,
         entry = {0.4513, 0.513},
         bosses = {
            {"Lady Anacondra", "Check the ledges around the first large pool. Her position can vary.", 0.2888, 0.3361, {3671}},
            {"Lord Cobrahn", "Climb the winding west passage to its end.", 0.1729, 0.5008, {3669}},
            {"Kresh", "Optional. This turtle patrols the water in the main cavern.", 0.2672, 0.4150, {3653}, optional = true},
            {"Lord Pythas", "Take the eastern tunnels and look for druids near the bend.", 0.8212, 0.3149, {3670}},
            {"Deviate Faerie Dragon", "Optional. Rare spawn in the eastern caves.", 0.6381, 0.3513, {5912}, optional = true},
            {"Skum", "Follow the eastern loop south into the thunder lizard caves.", 0.8923, 0.6338, {3674}},
         }},
        {name = "Serpent's Overlook", west = 108.560, north = -22.940, size = 165.387,
         bosses = {
            {"Lord Serpentis", "Climb the ramp from Skum to the upper ledge.", 0.8053, 0.5879, {3673}},
            {"Verdan the Everliving", "Continue along the upper path beyond Lord Serpentis.", 0.4614, 0.3562, {5775}},
         }},
        {name = "Dreamer's Rock", west = 306.312, north = 182.625, size = 132.757,
         bosses = {
            {"Mutanus the Devourer", "After all four Fanglords, return to the entrance and escort the Disciple of Naralex to this pool.", 0.4993, 0.5063, {3654}},
         }},
    }, variants = {}},
    [47] = {name = "Razorfen Kraul", file = "RazorfenKraul", bounds = {
        [0] = {2766.67, 2733.33, 1800, 1200},
        [1] = {2058.92, 2349.64, 736.45, 490.96},
    }, floors = {
        {name = "Razorfen Kraul", west = 2072.012, north = 2448.923, size = 717.024,
         entry = {0.7355, 0.7056},
         bosses = {
            {"Roogug", "Optional. Follow the side branch above the trench.", 0.6840, 0.4267, {6168}, optional = true},
            {"Aggem Thorncurse", "Climb to the quilboar camp at the end of the branch.", 0.8486, 0.5113, {4424}},
            {"Death Speaker Jargba", "Watch for mind control in the Death's Head camp.", 0.9215, 0.4219, {4428}},
            {"Overlord Ramtusk", "Head back along the ridge to the guarded platform.", 0.6024, 0.3428, {4420}},
            {"Earthcaller Halmgar", "Optional. Rare spawn accompanied by an elemental.", 0.5254, 0.4607, {4842}, optional = true},
            {"Agathelos the Raging", "Follow the path west to the fenced boar pen.", 0.1333, 0.6339, {4422}},
            {"Blind Hunter", "Optional. Rare bat in the caves beyond the boar pen.", 0.1308, 0.3461, {4425}, optional = true},
            {"Charlga Razorflank", "Climb onto the high ledge above the captive goblin.", 0.2897, 0.3605, {4421}},
         }},
    }, variants = {}},
    [48] = {name = "Blackfathom Deeps", file = "BlackfathomDeeps", bounds = {
        [1] = {502.924, -87.667, 884.22, 589.48},
        [2] = {302.924, -337.667, 884.22, 589.48},
        [3] = {2.926, -687.666, 284.224, 189.483},
    }, floors = {
        {name = "The pools", west = 456.836, north = -50.202, size = 583.117,
         entry = {0.6, 0.1744},
         bosses = {
            {"Ghamoo-ra", "Cross the broken platforms and look for the large turtle on the island.", 0.4202, 0.6726, {4887}},
            {"Lady Sarevess", "Swim into the northwest cave off the turtle pool.", 0.0739, 0.4282, {4831}},
            {"Gelihast", "Take the east passage through the murlocs to the shrine.", 0.7133, 0.6216, {6243}},
         }},
        {name = "The temple", west = 153.824, north = -355.109, size = 681.159,
         bosses = {
            {"Lorgus Jett", "Optional. Search the Twilight's Hammer passages for this quest target.", 0.2410, 0.3923, {12902}, optional = true},
            {"Baron Aquanis", "Optional. Interact with the Fathom Stone underwater during the Horde quest.", 0.3192, 0.6267, {12876}, optional = true, summon = "Horde quest • Amongst the Ruins. Use the Fathom Stone."},
            {"Old Serra'kis", "Optional. Dive under the temple walkway to find the threshadon.", 0.4746, 0.5750, {4830}, optional = true},
            {"Twilight Lord Kelris", "After Kelris falls, light the four braziers one at a time and clear each wave.", 0.4542, 0.6808, {4832}},
            {"Aku'mai", "Follow the tunnel through the door opened by the brazier event.", 0.8921, 0.7243, {4829}},
         }},
    }, variants = {}},
    [70] = {name = "Uldaman", file = "Uldaman", bounds = {
        [1] = {645.119, 204.306, 893.668, 595.779},
        [2] = {545.119, 270.607, 492.57, 328.38},
    }, floors = {
        {name = "Dig site", west = 489.065, north = 139.965, size = 550.841,
         entry = {0.7987, 0.6658},
         bosses = {
            {"Revelosh", "Loot the Shaft of Tsol from this trogg.", 0.5952, 0.6636, {6910}},
            {"Baelog, Eric and Olaf", "Optional. Hostile to the Horde. Search their chest for the Gni'kiv Medallion.", 0.6650, 0.9006, {6906, 6907, 6908}, optional = true},
            {"Ironaya", "Combine the shaft and medallion, then use the Staff of Prehistoria at the model city.", 0.3257, 0.6819, {7228}},
            {"Obsidian Sentinel", "Optional. Check the passage beside the back entrance.", 0.1835, 0.5514, {7023}, optional = true},
            {"Ancient Stone Keeper", "Follow the tunnels to the stone guardian in the Hall of the Crafters.", 0.4862, 0.3239, {7206}},
            {"Galgann Firehammer", "Look for the fire caster and his guards in the dwarf camp.", 0.1350, 0.2729, {7291}},
            {"Grimlok", "Clear the trogg camp on the way to the vault.", 0.0613, 0.1511, {4854}},
         }},
        {name = "The vault", west = 330.587, north = 171.353, size = 133.529,
         bosses = {
            {"Archaedas", "Activate the keepers in the upper room, then descend and channel the altar to awaken Archaedas.", 0.4364, 0.5019, {2748}},
         }},
    }, variants = {}},
    [90] = {name = "Gnomeregan", file = "Gnomeregan", bounds = {
        [1] = {491.896, -180.888, 769.668, 513.112},
        [2] = {691.896, -200.888, 769.668, 513.112},
        [3] = {741.896, -387.555, 869.668, 579.778},
        [4] = {942.669, -357.554, 869.67, 579.78},
    }, floors = {
        {name = "The Hall of Gears", west = 250.558, north = -224.350, size = 411.122,
         entry = {0.615, 0.2624},
         bosses = {
            {"Grubbis", "Talk to Blastmaster Emi Shortfuse and defend her until Grubbis and Chomper appear.", 0.9464, 0.7068, {7361}},
            {"Viscous Fallout", "Look for a large slime in the lower radioactive pool.", 0.4915, 0.6009, {7079}},
         }},
        {name = "The Launch Bay", west = 569.456, north = -485.044, size = 133.579,
         bosses = {
            {"Electrocutioner 6000", "Climb the raised platform. Loot the Workshop Key for the side entrance.", 0.4982, 0.5016, {6235}},
         }},
        {name = "Engineering", west = 768.141, north = -432.963, size = 505.682,
         bosses = {
            {"Crowd Pummeler 9-60", "Take the upper ramp in the engineering section to the mechanical platform.", 0.8058, 0.9021, {6229}},
            {"Dark Iron Ambassador", "Optional. Rare spawn among the Dark Iron dwarves.", 0.4012, 0.5639, {6228}, optional = true},
            {"Mekgineer Thermaplugg", "Descend into the final chamber. Use the switches to stop incoming bombs.", 0.1938, 0.1945, {7800}},
         }},
    }, variants = {}},
    [109] = {name = "The Temple of Atal'Hakkar", file = "TheTempleOfAtalHakkar", bounds = {
        [1] = {442.758, -255.166, 695.029, 463.353},
        [2] = {223.869, -256.976, 248.177, 166.036},
        [3] = {373.495, -250.396, 556.169, 370.388},
    }, floors = {
        {name = "Pit of Sacrifice", west = 251.436, north = -264.813, size = 343.228,
         entry = {0.4415, 0.1586},
         bosses = {
            {"Spawn of Hakkar", "Optional. Rare patrol on the lower ring.", 0.6627, 0.7755, {5708}, optional = true},
            {"Atal'alarion", "Optional. Activate the six serpent statues in order, then descend to the central pit.", 0.4512, 0.6281, {8580}, optional = true},
         }},
        {name = "Upper balconies", west = 246.855, north = -315.923, size = 305.088,
         bosses = {
            {"Gasher", "Clear all six balcony guardians to break the seal on Jammal'an's chamber.", 0.6143, 0.6950, {5713}},
            {"Loro", "Follow the upper ring to the east balcony.", 0.7291, 0.4941, {5714}},
            {"Hukku", "Look for the guardian and his pets on the northeast balcony.", 0.6110, 0.2936, {5715}},
            {"Mijan", "Check the northwest balcony. Interrupt his healing spells.", 0.3795, 0.2959, {5717}},
            {"Zul'Lor", "Follow the ring to the western balcony.", 0.2650, 0.4965, {5716}},
            {"Zolo", "Check the southwest balcony, then return to the dragonkin hall.", 0.3825, 0.6973, {5712}},
         }},
        {name = "The Hall of the Dreamers", west = 349.357, north = -277.143, size = 508.181,
         bosses = {
            {"Avatar of Hakkar", "Optional. Use the Egg of Hakkar in the western chamber and extinguish the flames.", 0.1505, 0.3732, {8443}, optional = true, summon = "The God Hakkar • Use the Egg of Hakkar or Yeh'kinya's Scroll."},
            {"Jammal'an and Ogom", "After the six guardians, enter the eastern hall. Defeat Jammal'an the Prophet and Ogom the Wretched.", 0.8642, 0.2925, {5710, 5711}},
            {"Dreamscythe and Weaver", "Return to the central hall and clear both green dragons.", 0.4269, 0.3522, {5721, 5720}},
            {"Morphaz and Hazzas", "Clear the pair guarding the southern passage toward Eranikus.", 0.5065, 0.7681, {5719, 5722}},
            {"Shade of Eranikus", "Clear the nearby dragonkin before approaching the sleeping dragon.", 0.7578, 0.7502, {5709}},
         }},
    }, variants = {}},
    [129] = {name = "Razorfen Downs", file = "RazorfenDowns", bounds = {
        [0] = {2766.67, 3266.67, 3400, 2266.67},
        [1] = {1279.94, 2682.55, 709.049, 472.7},
    }, floors = {
        {name = "Razorfen Downs", west = 1229.520, north = 2801.187, size = 655.573,
         entry = {0.1861, 0.3183},
         bosses = {
            {"Tuten'kash", "Use the gong after each spider wave until the boss appears.", 0.5683, 0.3794, {7355}},
            {"Plaguemaw the Rotting", "Optional. Escort Belnistrasz from the cages and protect his ritual.", 0.7611, 0.2906, {7356}, optional = true, summon = "Extinguishing the Idol • Escort Belnistrasz to the ritual site."},
            {"Mordresh Fire Eye", "Look for the large pile of bones surrounded by skeletons.", 0.8513, 0.5103, {7357}},
            {"Ragglesnout", "Optional. Rare quilboar near the lower path.", 0.4957, 0.6657, {7354}, optional = true},
            {"Glutton", "Watch the path around the base of the spiral for this abomination.", 0.3397, 0.5072, {8567}},
            {"Amnennar the Coldbringer", "Follow the spiral to the summit. Expect waves of frost spectres.", 0.4097, 0.6068, {7358}},
         }},
    }, variants = {}},
    [189] = {name = "Scarlet Monastery", file = "ScarletMonastery", bounds = {
        [0] = {3033.33, 2733.33, 5000, 3333.33},
        [1] = {1567.97, 2030.18, 619.984, 413.323},
        [2] = {-162.273, 307.366, 320.191, 213.46},
        [3] = {50.2726, 2009.1, 612.697, 408.46},
        [4] = {1743.99, 1281.29, 703.3, 468.867},
    }, floors = {
        {name = "Graveyard", west = 1467.337, north = 1994.837, size = 511.542,
         entry = {0.809, 0.5979},
         bosses = {
            {"Interrogator Vishas", "Enter the torture chamber before the graveyard.", 0.6703, 0.4072, {3983}},
            {"Ironspine", "Optional. Rare skeleton patrolling the graveyard.", 0.4300, 0.4794, {6489}, optional = true},
            {"Fallen Champion", "Optional. Rare undead champion in the graveyard.", 0.2383, 0.4666, {6488}, optional = true},
            {"Azshir the Sleepless", "Optional. Rare ghost in the graveyard.", 0.1457, 0.2812, {6490}, optional = true},
            {"Headless Horseman", "Optional. During Hallow's End, use the Pumpkin Shrine in the graveyard.", 0.2321, 0.4269, {23682}, optional = true, summon = "Hallow's End • Call the Headless Horseman at the Pumpkin Shrine."},
            {"Bloodmage Thalnos", "Descend into the crypt at the far end of the graveyard.", 0.0990, 0.3411, {4543}},
         }},
        {name = "Library", west = -133.100, north = 367.633, size = 334.133,
         entry = {0.2274, 0.3361},
         bosses = {
            {"Houndmaster Loksey", "Check the side chamber off the courtyard for the houndmaster and his dogs.", 0.3824, 0.7413, {3974}},
            {"Arcanist Doan", "Continue through the library. Loot the Scarlet Key from his strongbox.", 0.8847, 0.6564, {6487}},
         }},
        {name = "Armory", west = -104.184, north = 2013.249, size = 499.943,
         entry = {0.4385, 0.8049},
         bosses = {
            {"Herod", "Enter the arena at the end of the barracks. Move away during Whirlwind.", 0.6549, 0.0963, {3975}},
         }},
        {name = "Cathedral", west = 1597.795, north = 1241.717, size = 475.079,
         entry = {0.5816, 0.8126},
         bosses = {
            {"High Inquisitor Fairbanks", "Optional. Pull the torch in the side room to reveal his hidden chamber.", 0.5126, 0.1744, {4542}, optional = true},
            {"Mograine and Whitemane", "Clear the church before fighting Mograine. Defeat Whitemane and the resurrected commander.", 0.4190, 0.1341, {3976, 3977}},
         }},
    }, variants = {}},
    [209] = {name = "Zul'Farrak", file = "ZulFarrak", bounds = {
        [0] = {1625, 2052.08, 1383.33, 922.917},
    }, floors = {
        {name = "Zul'Farrak", west = 1532.405, north = 2110.534, size = 1095.121,
         entry = {0.6308, 0.8191},
         bosses = {
            {"Zerillis", "Optional. Rare troll patrolling the early courtyards.", 0.5730, 0.3984, {10082}, optional = true},
            {"Antu'sul", "Approach the cave entrance to trigger this fight and the basilisk adds.", 0.7871, 0.2691, {8127}},
            {"Theka the Martyr", "Pass the fountain and watch the scarabs around Theka.", 0.6143, 0.3036, {7272}},
            {"Witch Doctor Zum'rah", "Approach the witch doctor beside the graves to begin combat.", 0.4715, 0.1811, {7271}},
            {"Sandfury Executioner", "Climb the pyramid, loot the key and free the prisoners.", 0.2215, 0.2043, {7274}},
            {"Nekrum and Sezz'ziz", "Hold the pyramid through the waves until Nekrum Gutchewer and Shadowpriest Sezz'ziz arrive.", 0.3038, 0.2095, {7796, 7275}},
            {"Sergeant Bly", "Optional. Ask Weegli to open the final gate before challenging Bly for the Divino-matic Rod.", 0.2129, 0.2079, {7604}, optional = true},
            {"Dustwraith", "Optional. Rare spawn in the pyramid courtyard.", 0.3477, 0.2252, {10081}, optional = true},
            {"Hydromancer Velratha", "Look along the edge of the western pool.", 0.2937, 0.3765, {7795}},
            {"Gahz'rilla", "Optional. Strike the gong beside the pool to summon the hydra.", 0.3292, 0.4197, {7273}, optional = true},
            {"Sandarr Dunereaver", "Optional. Rare troll in the southern ruins.", 0.4720, 0.5154, {10080}, optional = true},
            {"Chief Ukorz Sandscalp and Ruuzlu", "Enter the gate opened by Weegli after the pyramid event and climb to the chief.", 0.4713, 0.3485, {7267, 7797}},
         }},
    }, variants = {}},
    [229] = {name = "Blackrock Spire", file = "BlackrockSpire", bounds = {
        [1] = {10.587, 304.398, 886.839, 591.226},
        [2] = {10.587, 304.398, 886.839, 591.226},
        [3] = {10.587, 304.398, 886.839, 591.226},
        [4] = {10.587, 304.398, 886.839, 591.226},
        [5] = {10.587, 304.398, 886.839, 591.226},
        [6] = {10.587, 304.398, 886.839, 591.226},
        [7] = {10.587, 304.398, 886.839, 591.226},
    }, floors = {
        {name = "Lower Spire", west = -187.451, north = 217.599, size = 418.432,
         entry = {0.0898, 0.3324},
         bosses = {
            {"Spirestone Butcher", "Optional. Rare ogre in the Spirestone halls.", 0.6081, 0.6075, {9219}, optional = true},
            {"Spirestone Battle Lord", "Optional. Rare ogre on the route to Omokk.", 0.5488, 0.6034, {9218}, optional = true},
            {"Spirestone Lord Magus", "Optional. Rare caster near Omokk's platform.", 0.4136, 0.5935, {9217}, optional = true},
            {"Highlord Omokk", "Clear the ogre hall. Keep Omokk's Head to summon Urok later.", 0.2706, 0.5745, {9196}},
            {"Shadow Hunter Vosh'gajin", "Enter the Smolderthorn troll chambers and follow the upper passage.", 0.7044, 0.8097, {9236}},
            {"Bannok Grimaxe", "Optional. Rare orc in the lower troll area.", 0.5762, 0.5838, {9596}, optional = true},
            {"War Master Voone", "Descend into the troll stronghold and check the last room.", 0.6493, 0.5606, {9237}},
         }},
        {name = "Lower Spire • Hordemar", west = -273.849, north = 47.722, size = 320.156,
         bosses = {
            {"Mother Smolderweb", "Climb out of the troll area into the spider tunnels.", 0.9121, 0.5723, {10596}},
            {"Crystal Fang", "Optional. Rare spider in the webs.", 0.4008, 0.4790, {10376}, optional = true},
            {"Urok Doomhowl", "Optional. Place Omokk's Head and a Roughshod Pike on the tribute pile, then clear the waves.", 0.3810, 0.1939, {10584}, optional = true},
            {"Quartermaster Zigris", "Climb into the Bloodaxe barracks and check the supply room.", 0.6301, 0.7440, {9736}},
            {"Halycon", "Enter the worg pens. A second worg joins the fight when Halycon is wounded.", 0.2008, 0.7547, {10220}},
            {"Gizrul the Slavener", "Stay near Halycon's pen as Gizrul charges down the ramp.", 0.4308, 0.6737, {10268}},
            {"Ghok Bashguud", "Optional. Rare orc in the upper Bloodaxe rooms.", 0.0544, 0.4301, {9718}, optional = true},
            {"Overlord Wyrmthalak", "Take the high passage to the final hall of Lower Blackrock Spire.", 0.6632, 0.2198, {9568}},
         }},
        {name = "Upper Spire", west = -209.453, north = 297.769, size = 389.760,
         bosses = {
            {"Pyroguard Emberseer", "Clear the rune rooms, then channel the altar to free Emberseer.", 0.1246, 0.3934, {9816}},
            {"Solakar Flamewreath", "Optional. Use Father Flame in the rookery and survive the waves.", 0.1810, 0.5587, {10264}, optional = true},
            {"Jed Runewatcher", "Optional. Rare patrol in the hall above the rookery.", 0.3400, 0.3404, {10509}, optional = true},
            {"Goraluk Anvilcrack", "Climb to the upper forge above Emberseer's room.", 0.0853, 0.3915, {10899}},
            {"Gyth and Warchief Rend Blackhand", "Enter the stadium and defeat the waves, then the drake and its rider.", 0.5402, 0.3740, {10339, 10429}},
            {"The Beast", "Cross the walkway beyond the stadium and check the furnace room.", 0.9091, 0.4453, {10430}},
            {"General Drakkisath", "Cross the final bridge to the general and his guards.", 0.1964, 0.6705, {10363}},
         }},
    }, variants = {}},
    [230] = {name = "Blackrock Depths", file = "BlackrockDepths", bounds = {
        [1] = {522.337, 1186.68, 1407.06, 938.041},
        [2] = {572.337, 1500.01, 1507.06, 1004.71},
    }, floors = {
        {name = "Detention Block", west = 106.158, north = 700.043, size = 463.730,
         entry = {0.1554, 0.5243},
         bosses = {
            {"Lord Roccor", "Look for the elemental patrolling the large entrance chamber.", 0.8055, 0.1823, {9025}},
            {"High Interrogator Gerstahn", "Follow the prison corridor to the interrogation room. Loot the Prison Cell Key.", 0.5443, 0.8399, {9018}},
            {"Houndmaster Grebmar", "Look below the arena for the houndmaster and his dogs.", 0.6058, 0.1992, {9319}},
            {"Ring of Law", "Step inside the arena, then defeat the waves and the selected champion.", 0.6341, 0.2233, {9027, 9028, 9029, 9030, 9031, 9032, 16059}, any = true},
         }},
        {name = "The Black Vault", west = -19.546, north = 1045.338, size = 544.331,
         bosses = {
            {"Pyromancer Loregrain", "Take the upper route above the arena to the shrine.", 0.4122, 0.9464, {9024}},
            {"Warder Stilgiss and Verek", "Look for the warder and his dog in the vault.", 0.5912, 0.4093, {9041, 9042}},
            {"Watchman Doomgrip", "Optional. Open all twelve Relic Coffers to awaken the vault guards.", 0.5857, 0.4105, {9476}, optional = true},
            {"Fineous Darkvire", "Check the quarry ramps for this patrolling dwarf. Loot Ironfel for the Shadowforge Key quest.", 0.5956, 0.1508, {9056}},
            {"Lord Incendius", "Descend to the Black Anvil overlooking the lava.", 0.4547, 0.2789, {9017}},
         }},
        {name = "Shadowforge City", west = 230.643, north = 878.354, size = 290.354,
         bosses = {
            {"Bael'Gar", "Optional. Follow the Dark Iron Highway away from the prison toward the giant.", 0.1591, 0.6059, {9016}, optional = true},
            {"General Angerforge", "Use the Shadowforge Lock, cross the passage and take the stairs down to the general.", 0.7207, 0.7782, {9033}},
            {"Golem Lord Argelmach", "Clear the manufactory before pulling the golem lord and his constructs.", 0.7383, 0.1087, {8983}},
         }},
        {name = "The Grim Guzzler", west = -56.548, north = 998.445, size = 236.171,
         bosses = {
            {"Coren Direbrew", "Optional. The Brewfest encounter takes place in a side room of the tavern.", 0.3076, 0.4514, {23872}, optional = true, summon = "Brewfest • Insult Coren Direbrew at the Grim Guzzler."},
            {"Hurley Blackbreath", "Optional. Break the Thunderbrew Lager kegs in the store room.", 0.4087, 0.5095, {9537}, optional = true},
            {"Ribbly Screwspigot", "Optional. Speak with Ribbly on the lower level to challenge him.", 0.4708, 0.5080, {9543}, optional = true},
            {"Plugger Spazzring", "Optional. The barkeeper holds the key to the rear exit.", 0.5140, 0.4657, {9499}, optional = true},
            {"Phalanx", "The golem guards the rear exit. Give Private Rocknot enough ale to start the bar event.", 0.7132, 0.5482, {9502}},
         }},
        {name = "The Imperial Seat", west = -73.325, north = 1620.755, size = 811.537,
         bosses = {
            {"Ambassador Flamelash", "Follow the passage behind the tavern. Stop the spirits from reaching the ambassador.", 0.2042, 0.7529, {9156}},
            {"Panzor the Invincible", "Optional. Rare construct patrolling the halls beyond Flamelash.", 0.1105, 0.5980, {8923}, optional = true},
            {"The Seven", "Challenge Doom'rel to begin. Defeat all seven dwarves to open the way to the Lyceum.", 0.2573, 0.4185, {9039}},
            {"Magmus", "Light both Lyceum braziers with torches from Flame Keepers to reach Magmus.", 0.7221, 0.2958, {9938}},
            {"Emperor Dagran Thaurissan", "Interrupt Moira's heals in the throne room. Spare her if you are on the rescue quest.", 0.9344, 0.2964, {9019}},
         }},
    }, variants = {}},
    [249] = {name = "Onyxia's Lair", file = "OnyxiasLair", bounds = {
        [1] = {111.383, 98.2458, 483.118, 322.079},
    }, floors = {
        {name = "The broodmother's lair", west = 4.406, north = 88.951, size = 299.612,
         entry = {0.2528, 0.1996},
         bosses = {
            {"Onyxia", "Face her away from the raid. Move to the sides during Deep Breath.", 0.7468, 0.3323, {10184}},
         }},
    }, variants = {[36538] = 10184}},
    [269] = {name = "The Black Morass", file = "CoTTheBlackMorass", bounds = {
        [0] = {7650, -1500, 1087.5, 725},
    }, floors = {
        {name = "The Dark Portal", west = 7484.015, north = -1346.196, size = 836.341,
         entry = {0.5372, 0.1794},
         bosses = {
            {"Chrono Lord Deja", "Rift 6. The pin shows one possible site. Follow the active rift and protect Medivh.", 0.5489, 0.8186, {17879}},
            {"Temporus", "Rift 12. Spawn location varies. Dispel Hasten and watch the tank's healing reduction.", 0.5434, 0.7360, {17880}},
            {"Aeonus", "Rift 18. Spawn location varies. Intercept the dragon before he reaches Medivh and face him away from the group.", 0.4513, 0.6475, {17881}},
         }},
    }, variants = {[20737] = 17881, [20738] = 17879, [20745] = 17880}},
    [289] = {name = "Scholomance", file = "Scholomance", bounds = {
        [0] = {633.333, 600, 1800, 1200},
        [1] = {251.41, 317.698, 320.049, 213.365},
        [2] = {311.41, 337.699, 440.049, 293.366},
        [3] = {296.439, 307.707, 410.078, 273.386},
        [4] = {356.92, 287.707, 531.042, 354.028},
    }, floors = {
        {name = "The Reliquary", west = 238.776, north = 341.070, size = 297.731,
         entry = {0.3753, 0.486},
         bosses = {
            {"Blood Steward of Kirtonos", "Optional. Collect Blood of Innocents for the balcony brazier.", 0.8058, 0.5917, {14861}, optional = true},
            {"Kirtonos the Herald", "Optional. Use Blood of Innocents at the balcony brazier.", 0.4875, 0.0536, {10506}, optional = true},
            {"Jandice Barov", "Find the real Jandice among her illusions in the basement.", 0.5547, 0.2447, {10503}},
            {"Rattlegore", "Clear the bone piles in the Great Ossuary. Loot the Viewing Room Key.", 0.2254, 0.6849, {11622}},
         }},
        {name = "Viewing Room and laboratory", west = 256.102, north = 220.504, size = 289.831,
         bosses = {
            {"Vectus and Marduk Blackpool", "Optional. Use the Dawn's Gambit in the Viewing Room for the quest encounter.", 0.5122, 0.2539, {10432, 10433}, optional = true},
            {"Ras Frostwhisper", "Open the Viewing Room with Rattlegore's key and continue down to the laboratory.", 0.3962, 0.8474, {10508}},
         }},
        {name = "Headmaster's Study • upper", west = 73.343, north = 290.843, size = 219.819,
         bosses = {
            {"Instructor Malicia", "Clear the south room of the upper gallery. Interrupt her heals.", 0.3426, 0.9289, {10505}},
            {"Doctor Theolen Krastinov", "Enter the eastern room on the upper gallery.", 0.7678, 0.4940, {11261}},
            {"Lorekeeper Polkelt", "Search the northern chamber on the upper gallery.", 0.3276, 0.0726, {10901}},
         }},
        {name = "Headmaster's Study • lower", west = 76.665, north = 276.709, size = 200.729,
         bosses = {
            {"Lady Illucia Barov", "Descend to the north room on the lower level.", 0.3774, 0.0536, {10502}},
            {"Lord Alexei Barov", "Clear the eastern room below Doctor Krastinov.", 0.8354, 0.4881, {10504}},
            {"The Ravenian", "Check the southern chamber below Instructor Malicia.", 0.3903, 0.8639, {10507}},
            {"Darkmaster Gandling", "Defeat the six room bosses to summon Gandling in the centre of the lower study.", 0.4090, 0.4779, {1853}},
         }},
    }, variants = {}},
    [309] = {name = "Zul'Gurub", file = "ZulGurub", bounds = {
        [0] = {-612.5, -11225, 2120.83, 1414.58},
    }, floors = {
        {name = "Gurubashi city", west = -981.654, north = -11288.176, size = 1266.048,
         entry = {0.1966, 0.496},
         bosses = {
            {"High Priest Venoxis", "Leave the poison cloud when he changes into a serpent.", 0.5737, 0.5858, {14507}},
            {"High Priestess Jeklik", "Interrupt her healing casts and move away from fire bombs.", 0.3147, 0.7928, {14517}},
            {"High Priestess Mar'li", "Kill the small spiders before they grow stronger.", 0.4703, 0.8201, {14510}},
            {"Bloodlord Mandokir", "Optional. Stop attacking while he watches you.", 0.7469, 0.6948, {11382}, optional = true},
            {"Edge of Madness", "Optional. Use Gurubashi Mojo Madness at the brazier. The boss rotates between Gri'lek, Hazza'rah, Renataki and Wushoolay.", 0.7304, 0.4842, {15082, 15083, 15084, 15085}, optional = true, any = true},
            {"High Priest Thekal", "Bring Thekal and both zealots down together to prevent revivals.", 0.8035, 0.3259, {14509}},
            {"Gahz'ranka", "Optional. Use a Mudskunk Lure at Pagle's Pointe to summon this hydra.", 0.5861, 0.3162, {15114}, optional = true},
            {"High Priestess Arlokk", "Ring the gong to summon her. Protect the player marked for the panthers.", 0.5099, 0.1816, {14515}},
            {"Jin'do the Hexxer", "Optional. Destroy his healing and mind control totems quickly.", 0.2321, 0.1798, {11380}, optional = true},
            {"Hakkar", "Defeat all five high priests first to remove their powers from Hakkar.", 0.5274, 0.3943, {14834}},
         }},
    }, variants = {}},
    [329] = {name = "Stratholme", file = "Stratholme", bounds = {
        [0] = {-1766.67, 4333.33, 3400, 2266.67},
        [1] = {-2911.96, 3809.45, 705.72, 470.48},
        [2] = {-2961.96, 4169.45, 1005.72, 670.48},
    }, floors = {
        {name = "Main gate • Living", west = -2893.363, north = 3932.971, size = 733.675,
         entry = {0.6636, 0.7331},
         bosses = {
            {"Skul", "Optional. Rare skeleton near the main gate. Its position can vary.", 0.5789, 0.6151, {10393}, optional = true},
            {"Hearthsinger Forresten", "Optional. Check the city streets for the singing ghost. His position can vary.", 0.8404, 0.4596, {10558}, optional = true},
            {"The Unforgiven", "Approach the archway to trigger the ambush.", 0.7082, 0.3083, {10516}},
            {"Timmy the Cruel", "Clear the guards outside the Scarlet Bastion to draw out Timmy.", 0.4044, 0.3835, {10808}},
            {"Malor the Zealous", "Check the first side room inside the Scarlet Bastion.", 0.3182, 0.4251, {11032}},
            {"Cannon Master Willey", "Take the western hall. Use the cannons against his reinforcements.", 0.0599, 0.4899, {10997}},
            {"Archivist Galford", "Turn back and take the library branch of the Bastion.", 0.2863, 0.6502, {10811}},
            {"Balnazzar", "Engage Grand Crusader Dathrohan in the final chamber to reveal the dreadlord.", 0.2061, 0.7049, {10813}},
         }},
        {name = "Service gate • Undead", west = -3242.944, north = 4151.234, size = 599.623,
         entry = {0.6731, 0.9307},
         bosses = {
            {"Baroness Anastari", "Defeat the baroness and clear the acolytes inside her ziggurat.", 0.7885, 0.4935, {10436}},
            {"Nerub'enkan", "Clear the spider's ziggurat, including the acolytes inside.", 0.4768, 0.4941, {10437}},
            {"Stonespine", "Optional. Rare gargoyle flying above the streets.", 0.5708, 0.2501, {10809}, optional = true},
            {"Maleki the Pallid", "Clear the third ziggurat and its acolytes to open the path to the Slaughterhouse.", 0.6752, 0.1925, {10438}},
            {"Magistrate Barthilas", "If the magistrate fled from the service gate, look for him near the Slaughterhouse.", 0.4887, 0.1376, {10435}},
            {"Ramstein the Gorger", "Clear all abominations in the square to draw Ramstein out.", 0.2253, 0.1985, {10439}},
            {"Baron Rivendare", "Defeat the waves and Black Guard sentries, then enter the Slaughterhouse.", 0.1557, 0.1925, {10440}},
         }},
    }, variants = {}},
    [349] = {name = "Maraudon", file = "Maraudon", bounds = {
        [1] = {147.5, 1200, 975, 650},
        [2] = {478.75, 883.333, 1637.5, 1091.67},
    }, floors = {
        {name = "Orange entrance", west = 36.825, north = 1306.280, size = 603.770,
         entry = {0.8201, 0.4747},
         bosses = {
            {"Noxxion", "Take the orange entrance. Clear the smaller elementals when Noxxion splits.", 0.3779, 0.2913, {13282}},
            {"Razorlash", "Follow the orange tunnel beyond Noxxion toward the central falls.", 0.0778, 0.5422, {12258}},
         }},
        {name = "Purple entrance", west = 125.943, north = 1159.454, size = 809.486,
         entry = {0.9172, 0.5022},
         bosses = {
            {"Lord Vyletongue", "Take the purple entrance through the satyr caves to his alcove.", 0.4269, 0.5072, {12236}},
            {"Meshlok the Harvester", "Optional. Rare giant near the path leading to Celebras.", 0.2473, 0.4816, {12237}, optional = true},
         }},
        {name = "Poison Falls", west = 193.504, north = 880.451, size = 330.982,
         bosses = {
            {"Celebras the Cursed", "The orange and purple paths meet by the waterfall. Speak to Celebras after the fight for his quest.", 0.3490, 0.4663, {12225}},
         }},
        {name = "Earth Song Falls", west = 280.865, north = 577.143, size = 775.264,
         bosses = {
            {"Landslide", "Follow the high branch to the earth elemental's cave.", 0.6015, 0.2844, {12203}},
            {"Tinkerer Gizlock", "Optional. Descend the eastern branch to the goblin workshop.", 0.7670, 0.5704, {13601}, optional = true},
            {"Rotgrip", "Optional. This crocolisk patrols the water below the princess.", 0.4474, 0.6902, {13596}, optional = true},
            {"Princess Theradras", "Follow the ledge around the falls to the princess's island.", 0.2550, 0.7085, {12201}},
         }},
    }, variants = {}},
    [389] = {name = "Ragefire Chasm", file = "Ragefire", bounds = {
        [1] = {452.871, 39.6232, 738.864, 492.576},
    }, floors = {
        {name = "Ragefire Chasm", west = 363.316, north = 118.636, size = 559.432,
         entry = {0.6759, 0.2053},
         bosses = {
            {"Oggleflint", "Look in the side cave by Maur Grimtotem's body.", 0.5802, 0.4758, {11517}},
            {"Taragaman the Hungerer", "Cross the lava bridges to the central platform. This kill gives dungeon credit.", 0.3812, 0.6495, {11520}},
            {"Jergosh the Invoker", "Follow the lower path into the cultists' camp.", 0.2754, 0.8856, {11518}},
            {"Bazzalan", "Follow the ramp up from the camp to the ledge above it.", 0.3884, 0.9000, {11519}},
            -- Blood Filled Orb 182024, at -370.133, 162.519 on the lower path.
            {"Zelemar the Wrathful", "The Path of the Adept", 0.3589, 0.8737, {17830}, optional = true, questOnly = true, summon = "Paladin quest summon  •  The Path of the Adept"},
         }},
    }, variants = {}},
    [409] = {name = "Molten Core", file = "MoltenCore", bounds = {
        [1] = {-130.76, 1303.06, 1264.8, 843.199},
    }, floors = {
        {name = "Molten Core", west = -251.134, north = 1428.253, size = 1050.306,
         entry = {0.2055, 0.3203},
         bosses = {
            {"Lucifron", "Kill the two guards and dispel their mind control.", 0.7000, 0.3725, {12118}},
            {"Magmadar", "Use Tranquilizing Shot to remove Frenzy. Step out of the fire.", 0.7325, 0.2700, {11982}},
            {"Gehennas", "Remove the healing reduction curse and avoid Rain of Fire.", 0.2806, 0.5048, {12259}},
            {"Garr", "Separate or banish the Firesworn. They explode on death.", 0.2354, 0.7019, {12057}},
            {"Shazzrah", "Spread out and stop casting briefly when he blinks into the raid.", 0.5245, 0.8007, {12264}},
            {"Baron Geddon", "Move away from the raid immediately if you get Living Bomb.", 0.6956, 0.6481, {12056}},
            {"Golemagg the Incinerator", "Keep his two Core Ragers away from him.", 0.7113, 0.6046, {11988}},
            {"Sulfuron Harbinger", "Interrupt the priests' heals and focus down one priest at a time.", 0.8835, 0.7875, {12098}},
            {"Majordomo Executus", "Defeat the eight Flamewakers to force his surrender. Meet him again at the lava pool.", 0.8781, 0.6367, {12018}},
            {"Ragnaros", "Speak to Executus at the pool to start. Keep a safe landing spot behind you.", 0.5525, 0.5617, {11502}},
         }},
    }, variants = {}},
    [429] = {name = "Dire Maul", file = "DireMaul", bounds = {
        [1] = {887.5, 1050, 1275, 850},
        [2] = {650, 200, 525, 350},
        [3] = {718.75, 175, 487.5, 325},
        [4] = {1075, 250, 750, 500},
        [5] = {-99.9992, 251.667, 800.001, 533.334},
        [6] = {112.5, 450, 975, 650},
    }, floors = {
        {name = "East • upper halls", west = -72.329, north = 204.893, size = 438.542,
         entry = {0.1881, 0.3659},
         bosses = {
            {"Pusillin", "Speak to the imp near the east entrance and follow his chase to obtain the Crescent Key.", 0.2863, 0.2707, {14354}},
            {"Lethtendris", "Follow the upper walkway to the warlock and her imp Pimgib.", 0.8410, 0.4796, {14327}},
         }},
        {name = "East • conservatory", west = -147.030, north = 365.032, size = 546.918,
         bosses = {
            {"Hydrospawn", "Descend to the pool at the base of the ramp.", 0.5328, 0.6591, {13280}},
            {"Zevrim Thornhoof", "Climb from the pool to the sacrificial altar. Return to Old Ironbark after the fight.", 0.5503, 0.7314, {11490}},
            {"Alzzin the Wildshaper", "Ask Old Ironbark to open the door, then descend into the conservatory.", 0.5124, 0.1649, {11492}},
         }},
        {name = "West • capital gardens", west = 691.097, north = 346.686, size = 648.928,
         entry = {0.8186, 0.6313},
         bosses = {
            {"Tendris Warpwood", "Follow the main garden path. Clear the elementals guarding the pylons.", 0.3317, 0.5121, {11489}},
            {"Magister Kalendris", "Search the hall behind the courtyard.", 0.1781, 0.4832, {11487}},
            {"Tsu'zee", "Optional. Rare ghost in the Highborne halls.", 0.1993, 0.3360, {11467}, optional = true},
            {"Illyanna Ravenoak", "Climb to the balcony and look for the hunter and her bear Ferra.", 0.2267, 0.6642, {11488}},
         }},
        {name = "West • prison", west = 886.860, north = 241.233, size = 396.853,
         bosses = {
            {"Immol'thar", "Deactivate all five pylons by defeating their guardians to open the prison.", 0.1875, 0.7038, {11496}},
            {"Prince Tortheldrin", "After Immol'thar, return to the library and confront the prince.", 0.6575, 0.2737, {11486}},
         }},
        {name = "North • Gordok Commons", west = 677.931, north = 967.175, size = 872.306,
         entry = {0.7956, 0.8161},
         bosses = {
            {"Guard Mol'dar", "Optional. Bypass the first guard for a tribute run.", 0.7808, 0.6379, {14326}, optional = true},
            {"Stomper Kreeg", "Optional. Leave the drunken ogre alive for tribute.", 0.6655, 0.5456, {14322}, optional = true},
            {"Guard Fengus", "Optional. Loot the Gordok Courtyard Key from Fengus's chest.", 0.4811, 0.6997, {14321}, optional = true},
            {"Guard Slip'kik", "Optional. Repair the broken trap to freeze this guard during a tribute run.", 0.1653, 0.4778, {14323}, optional = true},
            {"Captain Kromcrush", "Optional. Use a Gordok Ogre Suit to send the captain away.", 0.2249, 0.3893, {14325}, optional = true},
            {"King Gordok", "Defeat the king on the raised platform. Spare Cho'Rush the Observer for full tribute.", 0.2260, 0.1595, {11501}},
         }},
    }, variants = {}},
    [469] = {name = "Blackwing Lair", file = "BlackwingLair", bounds = {
        [0] = {633.333, -6333.33, 3400, 2266.67},
        [1] = {-844.622, -7394.12, 499.428, 332.95},
        [2] = {-729.623, -7344.12, 649.427, 432.95},
        [3] = {-719.623, -7324.12, 649.427, 432.95},
        [4] = {-769.623, -7204.12, 649.427, 432.95},
    }, floors = {
        {name = "Dragonmaw Garrison", west = -877.157, north = -7403.112, size = 300.309,
         entry = {0.7623, 0.8988},
         bosses = {
            {"Razorgore the Untamed", "Control Razorgore with the orb to destroy every egg before killing him.", 0.7088, 0.5579, {12435}},
            {"Vaelastrasz the Corrupt", "Speak to him to start. Leave the group if you get Burning Adrenaline.", 0.4623, 0.2687, {13020}},
         }},
        {name = "Halls of Strife", west = -908.096, north = -7426.516, size = 241.742,
         bosses = {
            {"Broodlord Lashlayer", "Pass through the suppression rooms. Fight near the wall to limit knockback.", 0.5224, 0.6100, {12017}},
            {"Firemaw", "Use the doorway to break line of sight and clear Flame Buffet stacks.", 0.4868, 0.3877, {11983}},
         }},
        {name = "Crimson Laboratories", west = -889.588, north = -7301.388, size = 246.202,
         bosses = {
            {"Ebonroc", "Swap tanks when Shadow of Ebonroc lands to prevent healing.", 0.4254, 0.2307, {14601}},
            {"Flamegor", "Use Tranquilizing Shot to stop his Frenzy.", 0.5745, 0.4328, {11981}},
            {"Chromaggus", "Pull the lever to open the pen. Take cover before each breath.", 0.5688, 0.8690, {14020}},
         }},
        {name = "Nefarian's Lair", west = -1171.962, north = -7491.895, size = 133.454,
         bosses = {
            {"Nefarian", "Speak to Lord Victor Nefarius on the throne. Defend the two passages until Nefarian lands.", 0.6672, 0.7201, {11583}},
         }},
    }, variants = {}},
    [509] = {name = "Ruins of Ahn'Qiraj", file = "RuinsofAhnQiraj", bounds = {
        [0] = {3035.42, -8233.33, 2512.5, 1675},
    }, floors = {
        {name = "The ruins", west = 2648.607, north = -8173.173, size = 1802.947,
         entry = {0.6303, 0.1423},
         bosses = {
            {"Kurinnaxx", "Move off Sand Traps and swap tanks as Mortal Wound stacks.", 0.5673, 0.3600, {15348}},
            {"General Rajaxx", "Speak to Lieutenant General Andorov to begin the waves.", 0.5802, 0.5306, {15341}},
            {"Moam", "Optional. Drain his mana before he can use Arcane Eruption.", 0.2155, 0.3729, {15340}, optional = true},
            {"Buru the Gorger", "Optional. Lead Buru over an egg and break it while he is close.", 0.7846, 0.5895, {15370}, optional = true},
            {"Ayamiss the Hunter", "Optional. Kill larvae before they reach the sacrificial altar.", 0.6289, 0.8577, {15369}, optional = true},
            {"Ossirian the Unscarred", "Lead him to a crystal and activate it to weaken him.", 0.3361, 0.7375, {15339}},
         }},
    }, variants = {}},
    [531] = {name = "Temple of Ahn'Qiraj", file = "AhnQiraj", bounds = {
        [0] = {3033.33, -7933.33, 1800, 1200},
        [1] = {2915.62, -7659.29, 2777.54, 1851.7},
        [2] = {2515.63, -8051.8, 977.56, 651.707},
        [3] = {2315.63, -8335.13, 577.56, 385.04},
    }, floors = {
        {name = "Temple gates", west = 2283.321, north = -8045.312, size = 486.553,
         entry = {0.5605, 0.3823},
         bosses = {
            {"The Prophet Skeram", "Split tanks across the platforms to pick up his images.", 0.4159, 0.6181, {15263}},
         }},
        {name = "The Hive Undergrounds", west = 2377.876, north = -7777.111, size = 1656.778,
         bosses = {
            {"The Bug Trio", "Optional. The last survivor among Kri, Yauj and Vem determines the loot.", 0.1241, 0.4873, {15511, 15543, 15544}, optional = true},
            {"Battleguard Sartura", "Keep clear of Whirlwind and stun the guards when possible.", 0.4347, 0.3171, {15516}},
            {"Fankriss the Unyielding", "Pick up the worms quickly and protect players caught in webs.", 0.7129, 0.1861, {15510}},
            {"Viscidus", "Optional. Use repeated frost hits to freeze him, then melee hits to shatter him.", 0.8871, 0.1299, {15299}, optional = true},
            {"Princess Huhuran", "Prepare nature resistance for the poison volleys near the end.", 0.4130, 0.4459, {15509}},
            {"The Twin Emperors", "Keep Vek'nilash and Vek'lor apart. Switch targets when they teleport.", 0.7164, 0.7055, {15275, 15276}},
            {"Ouro", "Optional. Move away from the burrowing worm and avoid the sand eruptions.", 0.1732, 0.8516, {15517}, optional = true},
         }},
        {name = "Vault of C'Thun", west = 2165.045, north = -8399.566, size = 358.200,
         bosses = {
            {"C'Thun", "Spread out as you enter. Inside the stomach, kill the flesh tentacles to weaken him.", 0.5003, 0.5000, {15727}},
         }},
    }, variants = {}},
    [532] = {name = "Karazhan", file = "Karazhan", bounds = {
        [0] = {-1191.67, -10389.6, 1758.33, 1172.92},
        [1] = {-1674.98, -10822.9, 550.049, 366.699},
        [2] = {-1823.56, -11017.1, 257.86, 171.906},
        [3] = {-1787.43, -10836.2, 345.149, 230.1},
        [4] = {-1669.98, -10772.9, 520.049, 346.699},
        [5] = {-1698.43, -10813.2, 234.15, 156.1},
        [6] = {-1624.23, -10802.9, 581.549, 387.699},
        [7] = {-1875.23, -10987.9, 191.549, 127.699},
        [8] = {-1898.33, -11012.3, 139.351, 92.9004},
        [9] = {-1509.98, -10952.9, 760.049, 506.699},
        [10] = {-1589.88, -11086.2, 450.25, 300.166},
        [11] = {-1554.48, -11104.4, 271.05, 180.699},
        [12] = {-1587.48, -11047.9, 595.049, 396.699},
        [13] = {-1433.98, -10986.4, 529.049, 352.699},
        [14] = {-1787.38, -10979.5, 245.25, 163.5},
        [15] = {-1813.93, -10972.9, 211.15, 140.766},
        [16] = {-1918.88, -11029.5, 101.25, 67.5},
        [17] = {-1813.88, -10874.5, 341.25, 227.5},
    }, floors = {
        {name = "Stables and Servants' Quarters", west = -1812.342, north = -10849.619, size = 339.783,
         entry = {0.564, 0.7369},
         bosses = {
            {"Attumen the Huntsman", "Optional. Engage Midnight in the stables. Finish Attumen after he mounts.", 0.3433, 0.8134, {16152}, optional = true},
            {"Hyakiss the Lurker", "Optional. Clearing the servants' quarters can summon this spider or one of two other beasts.", 0.3761, 0.3277, {16179}, optional = true},
            {"Shadikith the Glider", "Optional. This bat is one of three possible servants' quarters bosses.", 0.6705, 0.2830, {16180}, optional = true},
            {"Rokad the Ravager", "Optional. This hound is one of three possible servants' quarters bosses.", 0.8041, 0.1480, {16181}, optional = true},
         }},
        {name = "Banquet Hall", west = -1844.694, north = -10934.092, size = 135.146,
         bosses = {
            {"Moroes", "Control his dinner guests. Defeat Moroes to unlock the Opera event.", 0.2459, 0.3597, {15687}},
         }},
        {name = "Guest Chambers and Opera", west = -1690.760, north = -10683.446, size = 478.613,
         bosses = {
            {"Maiden of Virtue", "Optional. Spread out and dispel Holy Fire quickly.", 0.8630, 0.5484, {16457}, optional = true},
            {"Opera Hall", "Speak to Barnes for the week's performance. Expect the Crone, the Big Bad Wolf, or Romulo and Julianne.", 0.1405, 0.4357, {18168, 17521, 17533, 17534}, any = true},
         }},
        {name = "Master's Terrace", west = -1662.546, north = -10927.683, size = 166.198,
         bosses = {
            {"Nightbane", "Optional. Use the Blackened Urn on the terrace and clear skeletons during flight.", 0.5875, 0.4574, {17225}, optional = true, summon = "Nightbane • Use the Blackened Urn on the Master's Terrace."},
         }},
        {name = "Menagerie", west = -1785.487, north = -11079.442, size = 177.985,
         bosses = {
            {"The Curator", "Destroy Astral Flares as they appear. Attack the Curator during Evocation.", 0.6915, 0.5037, {15691}},
         }},
        {name = "The Repository", west = -1634.724, north = -11149.435, size = 180.596,
         bosses = {
            {"Terestian Illhoof", "Optional. Enter through the hidden bookcase and destroy the Demon Chains around sacrificed players.", 0.3851, 0.5048, {15688}, optional = true},
         }},
        {name = "Guardian's Library", west = -1824.332, north = -11132.021, size = 121.557,
         bosses = {
            {"Shade of Aran", "Optional. Stand still during Flame Wreath and run to the walls for Arcane Explosion.", 0.7188, 0.2754, {16524}, optional = true},
         }},
        {name = "Celestial Watch", west = -1524.382, north = -11053.681, size = 171.036,
         bosses = {
            {"Netherspite", "Optional. Rotate players through the beams to manage their effects.", 0.3417, 0.4696, {15689}, optional = true},
         }},
        {name = "Gamesman's Hall", west = -1786.189, north = -10989.394, size = 183.023,
         bosses = {
            {"Chess Event", "Control your king to begin. Defeat the opposing king to open the way to the Prince.", 0.5016, 0.5005, {22520}},
         }},
        {name = "Netherspace", west = -1912.831, north = -10906.138, size = 144.257,
         bosses = {
            {"Prince Malchezaar", "Move away from infernals. If you get Enfeeble, run out of Shadow Nova range.", 0.7341, 0.3886, {15690}},
         }},
    }, variants = {}},
    [534] = {name = "The Battle for Mount Hyjal", file = "CoTMountHyjal", bounds = {
        [0] = {-1525, 6145.83, 2500, 1666.67},
    }, floors = {
        {name = "Alliance base", west = -1587.630, north = 5301.514, size = 421.518,
         entry = {0.4846, 0.5569},
         bosses = {
            {"Rage Winterchill", "Speak to Jaina to start the first eight waves. Leave Death and Decay immediately.", 0.4778, 0.5159, {17767}},
            {"Anetheron", "Start the second defense with Jaina. Move summoned infernals away from the raid.", 0.4601, 0.5324, {17808}},
         }},
        {name = "Horde base", west = -2505.374, north = 5722.430, size = 458.194,
         entry = {0.5487, 0.4855},
         bosses = {
            {"Kaz'rogal", "After the Alliance retreat, talk to Thrall. Move away from allies if your mana runs out.", 0.4771, 0.5934, {17888}},
            {"Azgalor", "Defend Thrall through the second set of waves. Move away from the group if afflicted by Doom.", 0.4422, 0.5968, {17842}},
         }},
        {name = "Nordrassil", west = -3029.193, north = 5813.429, size = 823.125,
         entry = {0.4849, 0.7902},
         bosses = {
            {"Archimonde", "Collect Tears of the Goddess from Tyrande before the pull. Use them to slow your fall after Air Burst.", 0.5067, 0.2569, {17968}},
         }},
    }, variants = {}},
    [540] = {name = "The Shattered Halls", file = "TheShatteredHalls", bounds = {
        [1] = {631.108, 617.417, 1063.75, 709.165},
    }, floors = {
        {name = "Shattered Halls", west = 467.242, north = 602.608, size = 724.839,
         entry = {0.6719, 0.8878},
         bosses = {
            {"Grand Warlock Nethekurse", "Clear the peons around him. Avoid the purple fissures that open under players.", 0.2451, 0.5932, {16807}},
            {"Blood Guard Porung", "Heroic only. Push through the archers' gauntlet to reach him at the far end.", 0.2091, 0.1241, {20923}, heroic = true},
            {"Warbringer O'mrogg", "The two heads can switch targets suddenly. Give the tank time to regain control.", 0.5652, 0.3138, {16809}},
            {"Warchief Kargath Bladefist", "Spread across the arena during Blade Dance and watch for reinforcements.", 0.7600, 0.5123, {16808}},
            {"Shattered Hand Executioner", "Heroic only. Optional timed rescue beyond Kargath. Reach the prisoners before the executions.", 0.7594, 0.6205, {17301}, optional = true, heroic = true},
         }},
    }, variants = {[20568] = 16807, [20585] = 17301, [20596] = 16809, [20597] = 16808, [20993] = 20923}},
    [542] = {name = "The Blood Furnace", file = "TheBloodFurnace", bounds = {
        [1] = {498.989, 603.136, 1003.52, 669.013},
    }, floors = {
        {name = "Upper halls", west = 374.095, north = 577.379, size = 638.012,
         entry = {0.5634, 0.9112},
         bosses = {
            {"The Maker", "Watch for mind control and keep the party clear of his frontal attacks.", 0.3703, 0.3922, {17381}},
            {"Broggok", "Pull the lever and defeat four waves of prisoners. Move away from the poison clouds.", 0.5892, 0.1913, {17380}},
         }},
        {name = "Summoning chamber", west = -18.930, north = 392.274, size = 132.887,
         bosses = {
            {"Keli'dan the Breaker", "Defeat the channelers around the circle. Run out when he starts Burning Nova.", 0.5047, 0.4949, {17377}},
         }},
    }, variants = {[18601] = 17380, [18607] = 17377, [18621] = 17381}},
    [543] = {name = "Hellfire Ramparts", file = "HellfireRamparts", bounds = {
        [0] = {1935.42, -1041.67, 658.333, 437.5},
        [1] = {1989.28, -1029.44, 694.56, 463.04},
    }, floors = {
        {name = "Lower ramparts", west = 1695.832, north = -1113.690, size = 268.775,
         entry = {0.2036, 0.8987},
         bosses = {
            {"Watchkeeper Gargolmar", "Patrols the lower walkway with two healers. Interrupt their heals first.", 0.6153, 0.2735, {17306}},
         }},
        {name = "Upper ramparts", west = 1917.308, north = -1056.966, size = 418.029,
         bosses = {
            {"Omor the Unscarred", "Take the upper path to his platform. Spread out when he curses a party member.", 0.4758, 0.1564, {17308}},
            {"Vazruden and Nazan", "Kill the two sentries to start the fight. Face Nazan away from the party when he lands.", 0.4086, 0.8361, {17537, 17536}},
         }},
    }, variants = {[18432] = 17536, [18433] = 17308, [18434] = 17537, [18436] = 17306}},
    [544] = {name = "Magtheridon's Lair", file = "MagtheridonsLair", bounds = {
        [1] = {385.5, 255.333, 556, 370.667},
    }, floors = {
        {name = "The pit", west = 201.062, north = 255.155, size = 371.258,
         entry = {0.4448, 0.1813},
         bosses = {
            {"Magtheridon", "Interrupt the channelers. Coordinate five cube users to stop Blast Nova.", 0.5355, 0.7376, {17257}},
         }},
    }, variants = {}},
    [545] = {name = "The Steamvault", file = "TheSteamvault", bounds = {
        [1] = {160.022, 158.567, 876.764, 584.509},
        [2] = {160.022, 158.567, 876.764, 584.509},
    }, floors = {
        {name = "Steamvault", west = 91.588, north = 229.921, size = 731.509,
         entry = {0.116, 0.3332},
         bosses = {
            {"Hydromancer Thespia", "Avoid Lightning Cloud and defeat the water elementals. Activate the nearby control panel after the fight.", 0.5573, 0.1935, {17797}},
            {"Mekgineer Steamrigger", "Stop the mechanics repairing him. Activate his control panel to help open the final chamber.", 0.2913, 0.7655, {17796}},
            {"Warlord Kalithresh", "Both control panels open the chamber. Destroy the distiller he channels to prevent his enrage.", 0.8799, 0.4448, {17798}},
         }},
    }, variants = {[20629] = 17797, [20630] = 17796, [20633] = 17798}},
    [546] = {name = "The Underbog", file = "TheUnderbog", bounds = {
        [1] = {240.977, 423.735, 894.92, 596.613},
    }, floors = {
        {name = "Underbog", west = 124.900, north = 437.055, size = 672.199,
         entry = {0.2099, 0.6357},
         bosses = {
            {"Hungarfen", "Keep moving away from growing mushrooms before they release spores.", 0.7639, 0.8307, {17770}},
            {"Ghaz'an", "Fight on the platform. Stand beside the hydra to avoid its breath and tail.", 0.8181, 0.3621, {18105}},
            {"Swamplord Musel'ek", "Watch for Freezing Trap and keep his bear, Claw, under control.", 0.3670, 0.2209, {17826}},
            {"The Black Stalker", "Spread out for Chain Lightning and allow room for players lifted by Levitate.", 0.1722, 0.4368, {17882}},
         }},
    }, variants = {[20168] = 18105, [20169] = 17770, [20183] = 17826, [20184] = 17882}},
    [547] = {name = "The Slave Pens", file = "TheSlavePens", bounds = {
        [1] = {53.9341, 201.72, 890.058, 593.372},
    }, floors = {
        {name = "Slave Pens", west = 76.951, north = 375.951, size = 942.368,
         entry = {0.2217, 0.2715},
         bosses = {
            {"Ahune", "Optional Midsummer encounter. Use the Ice Stone when available and attack the Frozen Core while Ahune is submerged.", 0.3297, 0.5041, {25740}, optional = true, summon = "Midsummer • Start Summon Ahune at the Ice Stone."},
            {"Mennu the Betrayer", "Destroy his healing totem. Move away from the Corrupted Nova Totem before it explodes.", 0.4851, 0.3464, {17941}},
            {"Rokmar the Crackler", "Heal the target of Grievous Wound to full health to remove the bleed.", 0.5575, 0.3795, {17991}},
            {"Quagmirran", "Face him away from the party and be ready to remove poison.", 0.7896, 0.6972, {17942}},
         }},
    }, variants = {[19893] = 17941, [19894] = 17942, [19895] = 17991}},
    [548] = {name = "Serpentshrine Cavern", file = "CoilfangReservoir", bounds = {
        [1] = {212.502, 650.002, 1575, 1050},
    }, floors = {
        {name = "Coilfang Reservoir", west = 182.772, north = 779.483, size = 1347.211,
         entry = {0.1357, 0.5767},
         bosses = {
            {"Hydross the Unstable", "Crossing the beam boundary changes his form and resets threat.", 0.4077, 0.7566, {21216}},
            {"The Lurker Below", "Fish in the Strange Pool to summon him. Dive underwater to avoid Spout.", 0.4452, 0.5486, {21217}},
            {"Leotheras the Blind", "Stop attacking briefly after Whirlwind. Kill your own Inner Demon.", 0.4613, 0.2991, {21215}},
            {"Fathom-Lord Karathress", "Separate his three advisers and interrupt the healer.", 0.5363, 0.2395, {21214}},
            {"Morogrim Tidewalker", "Gather the murlocs after Earthquake and keep them away from healers.", 0.6730, 0.3033, {21213}},
            {"Lady Vashj", "Pass Tainted Cores to the four shield generators to bring down her barrier.", 0.8203, 0.5563, {21212}},
         }},
    }, variants = {}},
    [550] = {name = "The Eye", file = "TempestKeep", bounds = {
        [1] = {787.5, 950, 1575, 1050},
    }, floors = {
        {name = "Tempest Keep", west = 537.484, north = 1007.717, size = 1089.835,
         entry = {0.4942, 0.9346},
         bosses = {
            {"Al'ar", "Follow the phoenix between platforms and avoid Flame Quills.", 0.5102, 0.5781, {19514}},
            {"Void Reaver", "Keep moving when an Arcane Orb heads toward you.", 0.1230, 0.5354, {19516}},
            {"High Astromancer Solarian", "Run away from the raid when you receive Wrath of the Astromancer.", 0.8360, 0.5276, {18805}},
            {"Kael'thas Sunstrider", "Defeat the advisers and equip the legendary weapons. Interrupt his Pyroblast after breaking the shield.", 0.4947, 0.1948, {19622}},
         }},
    }, variants = {}},
    [552] = {name = "The Arcatraz", file = "TheArcatraz", bounds = {
        [1] = {284.579, 384.365, 689.684, 459.789},
        [2] = {300.761, 408.032, 546.048, 364.032},
        [3] = {214.079, 575.289, 636.684, 424.456},
    }, floors = {
        {name = "Lower cells", west = 96.124, north = 317.253, size = 341.973,
         entry = {0.281, 0.9313},
         bosses = {
            {"Zereketh the Unbound", "Move out of Void Zones and spread away from the target of Seed of Corruption.", 0.6407, 0.1276, {20870}},
         }},
        {name = "Middle cells", west = 224.795, north = 224.713, size = 155.879,
         bosses = {
            {"Dalliah the Doomsayer", "Step away during Whirlwind and interrupt the heal that follows.", 0.6177, 0.5612, {20885}},
            {"Wrath-Scryer Soccothrates", "Leave the trail of fire after his charge and keep the group out of his path.", 0.3624, 0.5678, {20886}},
         }},
        {name = "Upper containment", west = -124.138, north = 482.217, size = 82.457,
         bosses = {
            {"Harbinger Skyriss", "Defeat the prisoners released by the warden. Focus down Skyriss's mirror images.", 0.8186, 0.4421, {20912}},
         }},
    }, variants = {[21590] = 20885, [21601] = 20912, [21624] = 20886, [21626] = 20870}},
    [553] = {name = "The Botanica", file = "TheBotanica", bounds = {
        [1] = {649.753, 248.025, 757.403, 504.935},
    }, floors = {
        {name = "Botanica", west = 662.221, north = 370.921, size = 793.109,
         entry = {0.871, 0.4172},
         bosses = {
            {"Commander Sarannis", "Defeat the reinforcements she calls, starting with the healer.", 0.4617, 0.2773, {17976}},
            {"High Botanist Freywinn", "Kill the seedlings and interrupt Tranquility while he is in tree form.", 0.2606, 0.3210, {17975}},
            {"Thorngrin the Tender", "Move out during Hellfire and heal the target of Sacrifice.", 0.0828, 0.4614, {17978}},
            {"Laj", "Watch for the plants summoned when Laj teleports back to the platform.", 0.3417, 0.7251, {17980}},
            {"Warp Splinter", "Destroy the saplings before they reach him and restore his health.", 0.3409, 0.3872, {17977}},
         }},
    }, variants = {[21551] = 17976, [21558] = 17975, [21559] = 17980, [21581] = 17978, [21582] = 17977}},
    [554] = {name = "The Mechanar", file = "TheMechanar", bounds = {
        [1] = {334.458, 349.986, 676.238, 450.825},
        [2] = {334.458, 412.986, 676.238, 450.825},
    }, floors = {
        {name = "Lower level", west = 163.360, north = 282.249, size = 348.942,
         entry = {0.4662, 0.8917},
         bosses = {
            {"Gatewatcher Gyro-Kill", "Face him away from the group to avoid spraying them with Stream of Machine Fluid.", 0.4103, 0.5638, {19218}},
            {"Mechano-Lord Capacitus", "Avoid the moving Nether Charges. On Heroic, group with players of the same polarity.", 0.5056, 0.2121, {19219}},
            {"Gatewatcher Iron-Hand", "Move out during Jack Hammer. Defeat both gatewatchers to unlock the lift.", 0.6892, 0.2877, {19710}},
         }},
        {name = "Upper level", west = 212.778, north = 358.170, size = 291.379,
         bosses = {
            {"Nethermancer Sepethrea", "Take the lift up and kite the fire elementals away from other players.", 0.6850, 0.1086, {19221}},
            {"Pathaleon the Calculator", "Cross the bridge and defeat the waves. Interrupt the Nether Wraiths' spells.", 0.2178, 0.7503, {19220}},
         }},
    }, variants = {[21525] = 19218, [21526] = 19710, [21533] = 19219, [21536] = 19221, [21537] = 19220}},
    [555] = {name = "Shadow Labyrinth", file = "ShadowLabyrinth", bounds = {
        [1] = {185.079, 62.7969, 841.522, 561.015},
    }, floors = {
        {name = "Shadow Labyrinth", west = 110.339, north = 130.450, size = 693.255,
         entry = {0.1595, 0.1875},
         bosses = {
            {"Ambassador Hellmaw", "Defeat the Cabal Ritualists to release him. Clear nearby enemies before his fear.", 0.1520, 0.4142, {18731}},
            {"Blackheart the Inciter", "Save major cooldowns until after he forces the party to fight each other.", 0.2155, 0.6616, {18667}},
            {"Grandmaster Vorpil", "Keep Void Travelers away from him and leave the fire after he teleports the party.", 0.5395, 0.5539, {18732}},
            {"Murmur", "Run out of Sonic Boom, then return to melee range quickly.", 0.8765, 0.4159, {18708}},
         }},
    }, variants = {[20636] = 18731, [20637] = 18667, [20653] = 18732, [20657] = 18708}},
    [556] = {name = "Sethekk Halls", file = "SethekkHalls", bounds = {
        [1] = {515.797, 173.654, 703.495, 468.997},
        [2] = {515.797, 173.654, 703.495, 468.997},
    }, floors = {
        {name = "Lower halls", west = 246.879, north = 69.399, size = 286.959,
         entry = {0.8607, 0.2582},
         bosses = {
            {"Darkweaver Syth", "Prepare for waves of elementals as Syth loses health.", 0.2555, 0.7465, {18472}},
         }},
        {name = "Upper halls", west = 415.689, north = 104.233, size = 263.200,
         bosses = {
            {"Anzu", "Heroic only. Optional summon with the Essence-Infused Moonstone. Kill the ravens while Anzu is banished.", 0.4858, 0.7272, {23035}, optional = true, heroic = true, summon = "Druid quest • Vanquish the Raven God. Use the Essence-Infused Moonstone."},
            {"Talon King Ikiss", "Hide behind a pillar when he blinks and starts Arcane Explosion.", 0.4891, 0.2261, {18473}},
         }},
    }, variants = {[20690] = 18472, [20706] = 18473}},
    [557] = {name = "Mana-Tombs", file = "ManaTombs", bounds = {
        [1] = {276.934, 90.0708, 823.285, 548.857},
    }, floors = {
        {name = "Mana-Tombs", west = 129.821, north = 53.277, size = 474.820,
         entry = {0.2714, 0.1122},
         bosses = {
            {"Pandemonius", "Stop attacking during Dark Shell to avoid reflected damage.", 0.5239, 0.2554, {18341}},
            {"Tavarok", "Stay clear of Earthquake and heal anyone caught in Crystal Prison.", 0.7413, 0.7898, {18343}},
            {"Yor", "Heroic only. Optional summon in the final chamber. Use Shaffar's Stasis Chamber Key to release him.", 0.3017, 0.6083, {22930}, optional = true, heroic = true, summon = "Quest item • Use Shaffar's Stasis Chamber Key."},
            {"Nexus-Prince Shaffar", "Destroy the Ethereal Beacons before they summon apprentices.", 0.2538, 0.5005, {18344}},
         }},
    }, variants = {[20266] = 18344, [20267] = 18341, [20268] = 18343}},
    [558] = {name = "Auchenai Crypts", file = "AuchenaiCrypts", bounds = {
        [1] = {327.557, 354.951, 742.54, 495.027},
        [2] = {215.057, 334.951, 817.54, 545.027},
    }, floors = {
        {name = "Auchenai Crypts", west = 72.424, north = 324.331, size = 530.581,
         entry = {0.1362, 0.6525},
         bosses = {
            {"Shirrak the Dead Watcher", "Cross the Bridge of Souls. Move away from the player targeted by Focus Fire.", 0.4440, 0.7072, {18371}},
            {"Exarch Maladaar", "Kill stolen soul copies quickly. Be ready for the Avatar of the Martyred near the end.", 0.8674, 0.4829, {18373}},
         }},
    }, variants = {[20306] = 18373, [20318] = 18371}},
    [560] = {name = "Old Hillsbrad Foothills", file = "CoTHillsbradFoothills", bounds = {
        [0] = {1854.17, 3127.08, 2331.25, 1554.17},
    }, floors = {
        {name = "Durnholde and Tarren Mill", west = 1564.336, north = 3234.380, size = 1663.872,
         entry = {0.1497, 0.296},
         bosses = {
            {"Lieutenant Drake", "Set fire to all five buildings using incendiary bombs. Drake then patrols Durnholde Keep.", 0.8503, 0.6380, {17848}},
            {"Captain Skarloc", "Free Thrall in the keep and escort him toward the gate. Skarloc rides up with two guards.", 0.8020, 0.7041, {17862}},
            {"Epoch Hunter", "Follow Thrall to Tarren Mill, find Taretha at the inn and defeat the waves outside.", 0.5218, 0.3569, {18096}},
         }},
    }, variants = {[20521] = 17862, [20531] = 18096, [20535] = 17848}},
    [564] = {name = "Black Temple", file = "BlackTemple", bounds = {
        [0] = {1150, 950, 783.333, 522.917},
        [1] = {1276.12, 594.833, 1252.25, 834.833},
        [2] = {799, 1030, 975, 650},
        [3] = {814, 1070, 1005, 670},
        [4] = {575, 636.667, 440.001, 293.334},
        [5] = {600, 1110.83, 670, 446.667},
        [6] = {637.5, 920, 705, 470},
        [7] = {492.5, 843.333, 355, 236.667},
    }, floors = {
        {name = "Karabor Sewers", west = 1163.575, north = 530.411, size = 542.777,
         entry = {0.297, 0.7995},
         bosses = {
            {"High Warlord Naj'entus", "Remove Impaling Spines from allies and throw one to break his shield.", 0.7818, 0.1759, {22887}},
         }},
        {name = "Training Grounds", west = 735.545, north = 793.278, size = 181.490,
         bosses = {
            {"Supremus", "Run from the boss when targeted and stay away from volcanoes.", 0.4674, 0.5022, {22898}},
         }},
        {name = "Sanctuary of Shadows", west = 489.464, north = 560.630, size = 179.150,
         bosses = {
            {"Shade of Akama", "Speak to Akama to start. Eliminate the channelers holding the Shade.", 0.4927, 0.6198, {22841}},
         }},
        {name = "Gorefiend's Vigil", west = 449.977, north = 613.911, size = 94.155,
         bosses = {
            {"Teron Gorefiend", "If you get Shadow of Death, move away and prepare to control a ghost.", 0.5077, 0.0772, {22871}},
         }},
        {name = "Halls of Anguish", west = 403.761, north = 848.853, size = 432.390,
         bosses = {
            {"Gurtogg Bloodboil", "Rotate groups at long range to share the Bloodboil debuff.", 0.2930, 0.2418, {22948}},
            {"Reliquary of Souls", "Defeat the three essences in order. Save defensive abilities for Anger.", 0.4990, 0.8114, {23420}},
         }},
        {name = "Den of Mortal Delights", west = 239.138, north = 1001.371, size = 154.809,
         bosses = {
            {"Mother Shahraz", "When teleported by Fatal Attraction, run away from the other affected players.", 0.5817, 0.3621, {22947}},
         }},
        {name = "Chamber of Command", west = 396.525, north = 780.868, size = 180.713,
         bosses = {
            {"Illidari Council", "Separate the four council members and interrupt Lady Malande's heals.", 0.5065, 0.4524, {22949, 22950, 22951, 22952}},
         }},
        {name = "Temple Summit", west = 393.335, north = 794.424, size = 177.159,
         bosses = {
            {"Illidan Stormrage", "Speak to Akama at the summit. Keep the Flames of Azzinoth near their glaives.", 0.4987, 0.5006, {22917}},
         }},
    }, variants = {}},
    [565] = {name = "Gruul's Lair", file = "GruulsLair", bounds = {
        [1] = {475, 337.5, 525, 350},
    }, floors = {
        {name = "The lair", west = 449.332, north = 390.521, size = 494.020,
         entry = {0.8378, 0.6634},
         bosses = {
            {"High King Maulgar", "Assign tanks to the four council members and interrupt the priest's heals.", 0.5230, 0.4954, {18831}},
            {"Gruul the Dragonkiller", "Spread out after Ground Slam to reduce Shatter damage.", 0.1827, 0.3048, {19044}},
         }},
    }, variants = {}},
    [568] = {name = "Zul'Aman", file = "ZulAman", bounds = {
        [0] = {1852.08, 568.75, 1268.75, 845.833},
    }, floors = {
        {name = "Amani stronghold", west = 2021.301, north = 964.092, size = 1592.292,
         entry = {0.1541, 0.5297},
         bosses = {
            {"Akil'zon", "Group under the player lifted by Electrical Storm.", 0.3856, 0.3691, {23574}},
            {"Nalorakk", "Swap tanks when he changes between troll and bear forms.", 0.3810, 0.5948, {23576}},
            {"Jan'alai", "Control how many eggs hatch at once and find a gap between the bombs.", 0.5469, 0.6172, {23578}},
            {"Halazzi", "Destroy Lightning Totems and dispel Flame Shock.", 0.5562, 0.3729, {23577}},
            {"Hex Lord Malacrass", "Control his companions and watch for abilities he steals from your group.", 0.6894, 0.5318, {24239}},
            {"Zul'jin", "Adjust to each animal form. Avoid tornadoes during the eagle phase.", 0.8460, 0.5301, {23863}},
         }},
    }, variants = {}},
    [580] = {name = "Sunwell Plateau", file = "SunwellPlateau", bounds = {
        [0] = {1206.25, 2012.5, 906.25, 604.167},
        [1] = {842.5, 1890, 465, 310},
    }, floors = {
        {name = "Sunwell Plateau", west = 1148.048, north = 1995.148, size = 735.940,
         entry = {0.3022, 0.2779},
         bosses = {
            {"Kalecgos", "Use the portal to enter the spectral realm. Defeat Sathrovarr to free Kalecgos.", 0.3031, 0.3956, {24892}},
            {"Brutallus", "Split into two groups to share Meteor Slash. Move out with Burn.", 0.7290, 0.7220, {24882}},
            {"Felmyst", "After Brutallus falls, avoid the green fog while Felmyst flies over the battlefield.", 0.7257, 0.6728, {25038}},
         }},
        {name = "The Shrine of the Eclipse", west = 797.599, north = 2044.165, size = 349.664,
         bosses = {
            {"Eredar Twins", "Keep Alythess and Sacrolash separated. Move away from the raid with Conflagration.", 0.4915, 0.6509, {25165, 25166}},
         }},
        {name = "The Sunwell", west = 856.728, north = 1973.961, size = 459.723,
         bosses = {
            {"M'uru", "Control the adds through the first phase and defeat Entropius in the second.", 0.5041, 0.3436, {25840}},
            {"Kil'jaeden", "Defeat the three Hands of the Deceiver. Use the dragon shield during Darkness of a Thousand Souls.", 0.4959, 0.5984, {25315}},
         }},
    }, variants = {}},
    [585] = {name = "Magisters' Terrace", file = "MagistersTerrace", bounds = {
        [0] = {250, 325, 547.917, 364.583},
        [1] = {226.108, 325.76, 530.334, 353.556},
        [2] = {226.108, 325.76, 530.334, 353.556},
    }, floors = {
        {name = "Upper terrace", west = 46.509, north = 305.631, size = 338.862,
         entry = {0.1386, 0.881},
         bosses = {
            {"Selin Fireheart", "Destroy the fel crystal he drains to cut off his mana supply.", 0.1364, 0.1876, {24723}},
            {"Vexallus", "Rotate who kills the Pure Energy sparks to spread the feedback damage.", 0.7698, 0.2192, {24744}},
         }},
        {name = "Lower terrace", west = 224.796, north = 266.219, size = 280.349,
         bosses = {
            {"Priestess Delrissa", "Control her companions and interrupt her heals. Her party changes between runs.", 0.7335, 0.4969, {24560}},
            {"Kael'thas Sunstrider", "Destroy the phoenix egg. During Gravity Lapse, swim away from the arcane spheres.", 0.1349, 0.4197, {24664}},
         }},
    }, variants = {[24857] = 24664, [25560] = 24560, [25562] = 24723, [25573] = 24744}},
}
