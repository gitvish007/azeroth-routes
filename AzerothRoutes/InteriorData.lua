-- Classic and Burning Crusade encounter atlas. Coordinates are fractions of a north-up floor.
-- Each encounter is one line: name|x|y|NPC IDs|flags|hint[|summon instructions].
-- NPC IDs and flags are comma-separated. Leave flags empty for a regular boss.
-- Only access hints appear on tooltips. Quest summons have their own line.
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
         encounters = [[
            Rethilgore|0.8391|0.5726|3914||Release a prisoner in the cells and ask for help opening the courtyard door.
            Apothecary Hummel|0.4823|0.4061|36296|optional,access|During Love is in the Air, speak to Hummel in the courtyard to start the fight.
            Razorclaw the Butcher|0.3288|0.3853|3886|optional,access|After Rethilgore, free a prisoner and ask them to open the courtyard door.
            Baron Silverlaine|0.1798|0.6606|3887|optional|Optional. Continue to the far end of the dining hall.
         ]]},
        {name = "Ramparts", west = 2292.567, north = -99.044, size = 210.734,
         encounters = [[
            Commander Springvale|0.1572|0.5863|4278|optional|Optional. Take the stairs from the dining hall toward the chapel.
            Odo the Blindwatcher|0.6951|0.6533|4279|optional|Optional. Follow the battlements to the room with bats.
            Deathsworn Captain|0.7973|0.4412|3872|optional|Optional. Rare spawn near the ramparts.
         ]]},
        {name = "Arugal's tower", west = 2226.050, north = -66.628, size = 128.900,
         encounters = [[
            Fenrus the Devourer|0.4452|0.5352|4274||Climb to the library. Defeat the voidwalkers after Fenrus falls.
            Wolf Master Nandos|0.4967|0.4197|3927|access|Defeat Fenrus and the voidwalkers to open the way up the tower.
            Archmage Arugal|0.5713|0.0786|4275|access|Defeat Wolf Master Nandos to open Arugal's door.
         ]]},
    }, variants = {}},
    [34] = {name = "The Stockade", file = "TheStockade", bounds = {
        [1] = {189.822, 220.633, 378.153, 252.102},
    }, floors = {
        {name = "The prison", west = 167.395, north = 258.470, size = 328.852,
         entry = {0.5082, 0.6211},
         encounters = [[
            Targorr the Dread|0.5052|0.3007|1696|optional|Optional. Check the cells along the central hall. His cell can vary.
            Bruegal Ironknuckle|0.3700|0.2993|1720|optional|Optional. Rare spawn in a prison cell.
            Dextren Ward|0.0992|0.2788|1663|optional|Optional. Clear the west cell block, then return to the central junction.
            Kam Deepfury|0.7275|0.3522|1666|optional|Optional. Check the side cells of the east block.
            Hamhock|0.8307|0.4651|1717|optional|Optional. Fight through the guards near the end of the east hall.
            Bazil Thredd|0.9254|0.5137|1716||Find the Defias leader in the last room of the east block.
         ]]},
    }, variants = {}},
    [36] = {name = "The Deadmines", file = "TheDeadmines", bounds = {
        [0] = {1966.67, 1133.33, 5000, 3333.33},
        [1] = {-237.358, 35.3335, 559.264, 372.842},
        [2] = {-517.357, 65.3333, 499.263, 332.842},
    }, floors = {
        {name = "The mines", west = -321.333, north = 10.567, size = 341.600,
         entry = {0.1807, 0.0789},
         encounters = [[
            Rhahk'Zor|0.3714|0.5957|644||Defeat the foreman by the first large door.
            Miner Johnson|0.6004|0.4775|3586|optional|Optional. Rare spawn in a side tunnel before the lumber room.
            Sneed and his Shredder|0.5611|0.8783|643|access|Defeat Rhahk'Zor to open the factory. Destroy the Shredder to face Sneed.
            Gilnid|0.7410|0.5501|1763|access|Defeat Sneed to open the way to the foundry.
         ]]},
        {name = "Ironclad Cove", west = -722.283, north = 47.094, size = 205.433,
         encounters = [[
            Mr. Smite|0.3651|0.3405|646|access|After Gilnid, use Defias Gunpowder on the cannon, then approach the gangplank.
            Cookie|0.6399|0.5582|645|optional|Optional. Circle the lower deck to the far side of the ship.
            Captain Greenskin|0.4763|0.5195|647||Follow the ramp up onto the ship and watch for his patrol.
            Edwin VanCleef|0.4752|0.6545|639||Enter the cabin at the top of the ship.
         ]]},
    }, variants = {}},
    [43] = {name = "Wailing Caverns", file = "WailingCaverns", bounds = {
        [1] = {560.529, 214.17, 936.475, 624.316},
    }, floors = {
        {name = "The Wailing Caverns", west = 589.206, north = 355.220, size = 1011.106,
         entry = {0.4513, 0.513},
         encounters = [[
            Lady Anacondra|0.2888|0.3361|3671||Check the ledges around the first large pool. Her position can vary.
            Lord Cobrahn|0.1729|0.5008|3669||Climb the winding west passage to its end.
            Kresh|0.2672|0.4150|3653|optional|Optional. This turtle patrols the water in the main cavern.
            Lord Pythas|0.8212|0.3149|3670||Take the eastern tunnels and look for druids near the bend.
            Deviate Faerie Dragon|0.6381|0.3513|5912|optional|Optional. Rare spawn in the eastern caves.
            Skum|0.8923|0.6338|3674|optional|Optional. Follow the eastern loop south into the thunder lizard caves.
         ]]},
        {name = "Serpent's Overlook", west = 108.560, north = -22.940, size = 165.387,
         encounters = [[
            Lord Serpentis|0.8053|0.5879|3673||Climb the ramp from Skum to the upper ledge.
            Verdan the Everliving|0.4614|0.3562|5775|optional|Optional. Continue along the upper path beyond Lord Serpentis.
         ]]},
        {name = "Dreamer's Rock", west = 306.312, north = 182.625, size = 132.757,
         encounters = [[
            Mutanus the Devourer|0.4993|0.5063|3654|access|Defeat the four Fanglords, then escort the Disciple of Naralex from the entrance.
         ]]},
    }, variants = {}},
    [47] = {name = "Razorfen Kraul", file = "RazorfenKraul", bounds = {
        [0] = {2766.67, 2733.33, 1800, 1200},
        [1] = {2058.92, 2349.64, 736.45, 490.96},
    }, floors = {
        {name = "Razorfen Kraul", west = 2072.012, north = 2448.923, size = 717.024,
         entry = {0.7355, 0.7056},
         encounters = [[
            Roogug|0.6840|0.4267|6168|optional|Optional. Follow the side branch above the trench.
            Aggem Thorncurse|0.8486|0.5113|4424|optional|Optional. Climb to the quilboar camp at the end of the branch.
            Death Speaker Jargba|0.9215|0.4219|4428|optional|Optional. Watch for mind control in the Death's Head camp.
            Overlord Ramtusk|0.6024|0.3428|4420|optional|Optional. Head back along the ridge to the guarded platform.
            Earthcaller Halmgar|0.5254|0.4607|4842|optional|Optional. Rare spawn accompanied by an elemental.
            Agathelos the Raging|0.1333|0.6339|4422|optional,access|Kill the Death's Head Ward Keepers to open the boar pen.
            Blind Hunter|0.1308|0.3461|4425|optional|Optional. Rare bat in the caves beyond the boar pen.
            Charlga Razorflank|0.2897|0.3605|4421||Climb onto the high ledge above the captive goblin.
         ]]},
    }, variants = {}},
    [48] = {name = "Blackfathom Deeps", file = "BlackfathomDeeps", bounds = {
        [1] = {502.924, -87.667, 884.22, 589.48},
        [2] = {302.924, -337.667, 884.22, 589.48},
        [3] = {2.926, -687.666, 284.224, 189.483},
    }, floors = {
        {name = "The pools", west = 456.836, north = -50.202, size = 583.117,
         entry = {0.6, 0.1744},
         encounters = [[
            Ghamoo-ra|0.4202|0.6726|4887|optional|Optional. Cross the broken platforms and look for the large turtle on the island.
            Lady Sarevess|0.0739|0.4282|4831|optional|Optional. Swim into the northwest cave off the turtle pool.
            Gelihast|0.7133|0.6216|6243|optional|Optional. Take the east passage through the murlocs to the shrine.
         ]]},
        {name = "The temple", west = 153.824, north = -355.109, size = 681.159,
         encounters = [[
            Lorgus Jett|0.2410|0.3923|12902|optional|Optional. Search the Twilight's Hammer passages for this quest target.
            Baron Aquanis|0.3192|0.6267|12876|optional|Optional. Interact with the Fathom Stone underwater during the Horde quest.|Horde quest • Amongst the Ruins. Use the Fathom Stone.
            Old Serra'kis|0.4746|0.5750|4830|optional|Optional. Dive under the temple walkway to find the threshadon.
            Twilight Lord Kelris|0.4542|0.6808|4832||After Kelris falls, light the four braziers one at a time and clear each wave.
            Aku'mai|0.8921|0.7243|4829|access|Defeat Kelris, light the four braziers one at a time and defeat the waves.
         ]]},
    }, variants = {}},
    [70] = {name = "Uldaman", file = "Uldaman", bounds = {
        [1] = {645.119, 204.306, 893.668, 595.779},
        [2] = {545.119, 270.607, 492.57, 328.38},
    }, floors = {
        {name = "Dig site", west = 489.065, north = 139.965, size = 550.841,
         entry = {0.7987, 0.6658},
         encounters = [[
            Revelosh|0.5952|0.6636|6910|optional|Optional. Loot the Shaft of Tsol from this trogg.
            Baelog, Eric and Olaf|0.6650|0.9006|6906,6907,6908|optional|Optional. Hostile to the Horde. Search their chest for the Gni'kiv Medallion.
            Ironaya|0.3257|0.6819|7228|optional,access|Combine the medallion and shaft, then use the Staff of Prehistoria on the model city.
            Obsidian Sentinel|0.1835|0.5514|7023|optional|Optional. Check the passage beside the back entrance.
            Ancient Stone Keeper|0.4862|0.3239|7206|optional|Optional. Follow the tunnels to the stone guardian in the Hall of the Crafters.
            Galgann Firehammer|0.1350|0.2729|7291|optional|Optional. Look for the fire caster and his guards in the dwarf camp.
            Grimlok|0.0613|0.1511|4854|optional|Optional. Clear the trogg camp on the way to the vault.
         ]]},
        {name = "The vault", west = 330.587, north = 171.353, size = 133.529,
         encounters = [[
            Archaedas|0.4364|0.5019|2748|access|Activate the Keepers' altar, defeat the stone guardians, then use Archaedas' altar.
         ]]},
    }, variants = {}},
    [90] = {name = "Gnomeregan", file = "Gnomeregan", bounds = {
        [1] = {491.896, -180.888, 769.668, 513.112},
        [2] = {691.896, -200.888, 769.668, 513.112},
        [3] = {741.896, -387.555, 869.668, 579.778},
        [4] = {942.669, -357.554, 869.67, 579.78},
    }, floors = {
        {name = "The Hall of Gears", west = 250.558, north = -224.350, size = 411.122,
         entry = {0.615, 0.2624},
         encounters = [[
            Grubbis|0.9464|0.7068|7361|optional,access|Talk to Blastmaster Emi Shortfuse and defend her through both cave blasts.
            Viscous Fallout|0.4915|0.6009|7079|optional|Optional. Look for a large slime in the lower radioactive pool.
         ]]},
        {name = "The Launch Bay", west = 569.456, north = -485.044, size = 133.579,
         encounters = [[
            Electrocutioner 6000|0.4982|0.5016|6235|optional|Optional. Climb the raised platform. Loot the Workshop Key for the side entrance.
         ]]},
        {name = "Engineering", west = 768.141, north = -432.963, size = 505.682,
         encounters = [[
            Crowd Pummeler 9-60|0.8058|0.9021|6229|optional|Optional. Take the upper ramp in the engineering section to the mechanical platform.
            Dark Iron Ambassador|0.4012|0.5639|6228|optional|Optional. Rare spawn among the Dark Iron dwarves.
            Mekgineer Thermaplugg|0.1938|0.1945|7800||Descend into the final chamber. Use the switches to stop incoming bombs.
         ]]},
    }, variants = {}},
    [109] = {name = "The Temple of Atal'Hakkar", file = "TheTempleOfAtalHakkar", bounds = {
        [1] = {442.758, -255.166, 695.029, 463.353},
        [2] = {223.869, -256.976, 248.177, 166.036},
        [3] = {373.495, -250.396, 556.169, 370.388},
    }, floors = {
        {name = "Pit of Sacrifice", west = 251.436, north = -264.813, size = 343.228,
         entry = {0.4415, 0.1586},
         encounters = [[
            Spawn of Hakkar|0.6627|0.7755|5708|optional|Optional. Rare patrol on the lower ring.
            Atal'alarion|0.4512|0.6281|8580|optional,access|Activate the statues in order (S, N, SW, SE, NW, NE), then descend to the pit.
         ]]},
        {name = "Upper balconies", west = 246.855, north = -315.923, size = 305.088,
         encounters = [[
            Gasher|0.6143|0.6950|5713||Clear all six balcony guardians to break the seal on Jammal'an's chamber.
            Loro|0.7291|0.4941|5714||Follow the upper ring to the east balcony.
            Hukku|0.6110|0.2936|5715||Look for the guardian and his pets on the northeast balcony.
            Mijan|0.3795|0.2959|5717||Check the northwest balcony. Interrupt his healing spells.
            Zul'Lor|0.2650|0.4965|5716||Follow the ring to the western balcony.
            Zolo|0.3825|0.6973|5712||Check the southwest balcony, then return to the dragonkin hall.
         ]]},
        {name = "The Hall of the Dreamers", west = 349.357, north = -277.143, size = 508.181,
         encounters = [[
            Avatar of Hakkar|0.1505|0.3732|8443|optional|Optional. Use the Egg of Hakkar in the western chamber and extinguish the flames.|The God Hakkar • Use the Egg of Hakkar or Yeh'kinya's Scroll.
            Jammal'an and Ogom|0.8642|0.2925|5710,5711|access|Defeat all six balcony guardians to remove the barrier.
            Dreamscythe and Weaver|0.4269|0.3522|5721,5720|access|Defeat Jammal'an, then return to the central hall for the dragons.
            Morphaz and Hazzas|0.5065|0.7681|5719,5722||Clear the pair guarding the southern passage toward Eranikus.
            Shade of Eranikus|0.7578|0.7502|5709|access|Defeat Jammal'an to wake the shade. Clear the dragonkin before engaging.
         ]]},
    }, variants = {}},
    [129] = {name = "Razorfen Downs", file = "RazorfenDowns", bounds = {
        [0] = {2766.67, 3266.67, 3400, 2266.67},
        [1] = {1279.94, 2682.55, 709.049, 472.7},
    }, floors = {
        {name = "Razorfen Downs", west = 1229.520, north = 2801.187, size = 655.573,
         entry = {0.1861, 0.3183},
         encounters = [[
            Tuten'kash|0.5683|0.3794|7355|optional,access|Ring the gong, clear the spiders and repeat until Tuten'kash appears.
            Plaguemaw the Rotting|0.7611|0.2906|7356|optional|Optional. Escort Belnistrasz from the cages and protect his ritual.|Extinguishing the Idol • Escort Belnistrasz to the ritual site.
            Mordresh Fire Eye|0.8513|0.5103|7357|optional|Optional. Look for the large pile of bones surrounded by skeletons.
            Ragglesnout|0.4957|0.6657|7354|optional|Optional. Rare quilboar near the lower path.
            Glutton|0.3397|0.5072|8567|optional|Optional. Watch the path around the base of the spiral for this abomination.
            Amnennar the Coldbringer|0.4097|0.6068|7358||Follow the spiral to the summit. Expect waves of frost spectres.
         ]]},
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
         encounters = [[
            Interrogator Vishas|0.6703|0.4072|3983|optional|Optional. Enter the torture chamber before the graveyard.
            Ironspine|0.4300|0.4794|6489|optional|Optional. Rare skeleton patrolling the graveyard.
            Fallen Champion|0.2383|0.4666|6488|optional|Optional. Rare undead champion in the graveyard.
            Azshir the Sleepless|0.1457|0.2812|6490|optional|Optional. Rare ghost in the graveyard.
            Headless Horseman|0.2321|0.4269|23682|optional|Optional. During Hallow's End, use the Pumpkin Shrine in the graveyard.|Hallow's End • Call the Headless Horseman at the Pumpkin Shrine.
            Bloodmage Thalnos|0.0990|0.3411|4543||Descend into the crypt at the far end of the graveyard.
         ]]},
        {name = "Library", west = -133.100, north = 367.633, size = 334.133,
         entry = {0.2274, 0.3361},
         encounters = [[
            Houndmaster Loksey|0.3824|0.7413|3974|optional|Optional. Check the side chamber off the courtyard for the houndmaster and his dogs.
            Arcanist Doan|0.8847|0.6564|6487||Continue through the library. Loot the Scarlet Key from his strongbox.
         ]]},
        {name = "Armory", west = -104.184, north = 2013.249, size = 499.943,
         entry = {0.4385, 0.8049},
         encounters = [[
            Herod|0.6549|0.0963|3975|access|If the Armory is locked, get the Scarlet Key from Doan's Strongbox in the Library.
         ]]},
        {name = "Cathedral", west = 1597.795, north = 1241.717, size = 475.079,
         entry = {0.5816, 0.8126},
         encounters = [[
            High Inquisitor Fairbanks|0.5126|0.1744|4542|optional,access|Pull the torch in the room right of the Cathedral altar to reveal the hidden chamber.
            Mograine and Whitemane|0.4190|0.1341|3976,3977|access|Use the Scarlet Key for the Cathedral. Defeat Mograine to bring out Whitemane.
         ]]},
    }, variants = {}},
    [209] = {name = "Zul'Farrak", file = "ZulFarrak", bounds = {
        [0] = {1625, 2052.08, 1383.33, 922.917},
    }, floors = {
        {name = "Zul'Farrak", west = 1532.405, north = 2110.534, size = 1095.121,
         entry = {0.6308, 0.8191},
         encounters = [[
            Zerillis|0.5730|0.3984|10082|optional|Optional. Rare troll patrolling the early courtyards.
            Antu'sul|0.7871|0.2691|8127|optional,access|Approach the cave entrance to draw out Antu'sul and his basilisks.
            Theka the Martyr|0.6143|0.3036|7272|optional|Optional. Pass the fountain and watch the scarabs around Theka.
            Witch Doctor Zum'rah|0.4715|0.1811|7271|optional,access|Approach Zum'rah among the graves to start the fight.
            Sandfury Executioner|0.2215|0.2043|7274||Climb the pyramid, loot the key and free the prisoners.
            Nekrum and Sezz'ziz|0.3038|0.2095|7796,7275|access|Loot the Executioner's key, free the prisoners and fight through the pyramid waves.
            Sergeant Bly|0.2129|0.2079|7604|optional,access|Ask Weegli to open the gate before challenging Bly for the Divino-matic Rod.
            Dustwraith|0.3477|0.2252|10081|optional|Optional. Rare spawn in the pyramid courtyard.
            Hydromancer Velratha|0.2937|0.3765|7795|optional|Optional. Look along the edge of the western pool.
            Gahz'rilla|0.3292|0.4197|7273|optional,access|Strike the gong beside the pool to summon Gahz'rilla.
            Sandarr Dunereaver|0.4720|0.5154|10080|optional|Optional. Rare troll in the southern ruins.
            Chief Ukorz Sandscalp and Ruuzlu|0.4713|0.3485|7267,7797|access|After the pyramid waves, ask Weegli Blastfuse to blow open the gate.
         ]]},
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
         encounters = [[
            Spirestone Butcher|0.6081|0.6075|9219|optional|Optional. Rare ogre in the Spirestone halls.
            Spirestone Battle Lord|0.5488|0.6034|9218|optional|Optional. Rare ogre on the route to Omokk.
            Spirestone Lord Magus|0.4136|0.5935|9217|optional|Optional. Rare caster near Omokk's platform.
            Highlord Omokk|0.2706|0.5745|9196|optional|Optional. Clear the ogre hall. Keep Omokk's Head to summon Urok later.
            Shadow Hunter Vosh'gajin|0.7044|0.8097|9236|optional|Optional. Enter the Smolderthorn troll chambers and follow the upper passage.
            Bannok Grimaxe|0.5762|0.5838|9596|optional|Optional. Rare orc in the lower troll area.
            War Master Voone|0.6493|0.5606|9237|optional|Optional. Descend into the troll stronghold and check the last room.
         ]]},
        {name = "Lower Spire • Hordemar", west = -273.849, north = 47.722, size = 320.156,
         encounters = [[
            Mother Smolderweb|0.9121|0.5723|10596|optional|Optional. Climb out of the troll area into the spider tunnels.
            Crystal Fang|0.4008|0.4790|10376|optional|Optional. Rare spider in the webs.
            Urok Doomhowl|0.3810|0.1939|10584|optional,access|Bring Omokk's Head and a Roughshod Pike to the tribute pile and defeat the waves.
            Quartermaster Zigris|0.6301|0.7440|9736|optional|Optional. Climb into the Bloodaxe barracks and check the supply room.
            Halycon|0.2008|0.7547|10220|optional|Optional. Enter the worg pens. A second worg joins the fight when Halycon is wounded.
            Gizrul the Slavener|0.4308|0.6737|10268|optional,access|Defeat Halycon in the worg den to draw out Gizrul.
            Ghok Bashguud|0.0544|0.4301|9718|optional|Optional. Rare orc in the upper Bloodaxe rooms.
            Overlord Wyrmthalak|0.6632|0.2198|9568||Take the high passage to the final hall of Lower Blackrock Spire.
         ]]},
        {name = "Upper Spire", west = -209.453, north = 297.769, size = 389.760,
         encounters = [[
            Pyroguard Emberseer|0.1246|0.3934|9816|access|Clear the seven rune rooms, channel the altar and defeat the Incarcerators.
            Solakar Flamewreath|0.1810|0.5587|10264|optional,access|Loot the Father Flame in the Rookery and clear the waves.
            Jed Runewatcher|0.3400|0.3404|10509|optional|Optional. Rare patrol in the hall above the rookery.
            Goraluk Anvilcrack|0.0853|0.3915|10899|optional|Optional. Climb to the upper forge above Emberseer's room.
            Gyth and Warchief Rend Blackhand|0.5402|0.3740|10339,10429|access|Drop into Blackrock Stadium and defeat the waves until Gyth and Rend arrive.
            The Beast|0.9091|0.4453|10430|optional,access|Defeat Gyth and Rend to open the stadium exit, then enter the Beast's lair.
            General Drakkisath|0.1964|0.6705|10363||Cross the final bridge to the general and his guards.
         ]]},
    }, variants = {}},
    [230] = {name = "Blackrock Depths", file = "BlackrockDepths", bounds = {
        [1] = {522.337, 1186.68, 1407.06, 938.041},
        [2] = {572.337, 1500.01, 1507.06, 1004.71},
    }, floors = {
        {name = "Detention Block", west = 106.158, north = 700.043, size = 463.730,
         entry = {0.1554, 0.5243},
         encounters = [[
            Lord Roccor|0.8055|0.1823|9025|optional|Optional. Look for the elemental patrolling the large entrance chamber.
            High Interrogator Gerstahn|0.5443|0.8399|9018|optional|Optional. Follow the prison corridor to the interrogation room. Loot the Prison Cell Key.
            Houndmaster Grebmar|0.6058|0.1992|9319|optional|Optional. Look below the arena for the houndmaster and his dogs.
            Ring of Law|0.6341|0.2233|9027,9028,9029,9030,9031,9032,16059|any,access|Step into the center of the arena and survive the waves.
         ]]},
        {name = "The Black Vault", west = -19.546, north = 1045.338, size = 544.331,
         encounters = [[
            Pyromancer Loregrain|0.4122|0.9464|9024|optional|Optional. Take the upper route above the arena to the shrine.
            Warder Stilgiss and Verek|0.5912|0.4093|9041,9042|optional|Optional. Look for the warder and his dog in the vault.
            Watchman Doomgrip|0.5857|0.4105|9476|optional,access|Open all 12 Relic Coffers in the vault to summon Doomgrip.
            Fineous Darkvire|0.5956|0.1508|9056||Check the quarry ramps for this patrolling dwarf. Loot Ironfel for the Shadowforge Key quest.
            Lord Incendius|0.4547|0.2789|9017|optional|Optional. Descend to the Black Anvil overlooking the lava.
         ]]},
        {name = "Shadowforge City", west = 230.643, north = 878.354, size = 290.354,
         encounters = [[
            Bael'Gar|0.1591|0.6059|9016|optional|Optional. Follow the Dark Iron Highway away from the prison toward the giant.
            General Angerforge|0.7207|0.7782|9033|optional,access|Use the Shadowforge Key on the Shadowforge Lock to form the bridge.
            Golem Lord Argelmach|0.7383|0.1087|8983|optional|Optional. Clear the manufactory before pulling the golem lord and his constructs.
         ]]},
        {name = "The Grim Guzzler", west = -56.548, north = 998.445, size = 236.171,
         encounters = [[
            Coren Direbrew|0.3076|0.4514|23872|optional|Optional. The Brewfest encounter takes place in a side room of the tavern.|Brewfest • Insult Coren Direbrew at the Grim Guzzler.
            Hurley Blackbreath|0.4087|0.5095|9537|optional,access|Smash the three kegs in the Grim Guzzler's storeroom.
            Ribbly Screwspigot|0.4708|0.5080|9543|optional,access|Speak to Ribbly in the Grim Guzzler and challenge him.
            Plugger Spazzring|0.5140|0.4657|9499|optional,access|Stealing food or ale can provoke Plugger and the bar patrons.
            Phalanx|0.7132|0.5482|9502|access|Give Private Rocknot six Dark Iron Ale Mugs to start the bar fight.
         ]]},
        {name = "The Imperial Seat", west = -73.325, north = 1620.755, size = 811.537,
         encounters = [[
            Ambassador Flamelash|0.2042|0.7529|9156|optional,access|Open the rear bar door with Plugger's key or finish the Rocknot event.
            Panzor the Invincible|0.1105|0.5980|8923|optional|Optional. Rare construct patrolling the halls beyond Flamelash.
            The Seven|0.2573|0.4185|9039|access|Challenge Doom'rel in the Summoners' Tomb to begin the seven fights.
            Magmus|0.7221|0.2958|9938|access|Loot two Shadowforge Torches from Flame Keepers and light both Lyceum braziers.
            Emperor Dagran Thaurissan|0.9344|0.2964|9019|access|Defeat Magmus to open the throne room.
         ]]},
    }, variants = {}},
    [249] = {name = "Onyxia's Lair", file = "OnyxiasLair", bounds = {
        [1] = {111.383, 98.2458, 483.118, 322.079},
    }, floors = {
        {name = "The broodmother's lair", west = 4.406, north = 88.951, size = 299.612,
         entry = {0.2528, 0.1996},
         encounters = [[
            Onyxia|0.7468|0.3323|10184||Face her away from the raid. Move to the sides during Deep Breath.
         ]]},
    }, variants = {[36538] = 10184}},
    [269] = {name = "The Black Morass", file = "CoTTheBlackMorass", bounds = {
        [0] = {7650, -1500, 1087.5, 725},
    }, floors = {
        {name = "The Dark Portal", west = 7484.015, north = -1346.196, size = 836.341,
         entry = {0.5372, 0.1794},
         encounters = [[
            Chrono Lord Deja|0.5489|0.8186|17879|access|Approach Medivh to begin. Defend him until the sixth portal opens.
            Temporus|0.5434|0.7360|17880|access|Defend Medivh until the twelfth portal opens.
            Aeonus|0.4513|0.6475|17881|access|Defend Medivh until the eighteenth and final portal opens.
         ]]},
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
         encounters = [[
            Blood Steward of Kirtonos|0.8058|0.5917|14861|optional,access|In the first library, loot Blood of Innocents from her to summon Kirtonos.
            Kirtonos the Herald|0.4875|0.0536|10506|optional,access|Use Blood of Innocents at the balcony brazier to summon Kirtonos.
            Jandice Barov|0.5547|0.2447|10503|optional,access|Clear the group by the side stairs and go down. Skip the locked Viewing Room door.
            Rattlegore|0.2254|0.6849|11622|access|Take the stairs down to the Great Ossuary. Loot the Viewing Room Key from Rattlegore.
         ]]},
        {name = "Viewing Room and laboratory", west = 256.102, north = 220.504, size = 289.831,
         encounters = [[
            Vectus and Marduk Blackpool|0.5122|0.2539|10432,10433|optional,access|Use Rattlegore's Viewing Room Key. For the quest, use Dawn's Gambit inside.
            Ras Frostwhisper|0.3962|0.8474|10508|access|Open the Viewing Room with Rattlegore's key and continue to the laboratory.
         ]]},
        {name = "Headmaster's Study • upper", west = 73.343, north = 290.843, size = 219.819,
         encounters = [[
            Instructor Malicia|0.3426|0.9289|10505||Clear the south room of the upper gallery. Interrupt her heals.
            Doctor Theolen Krastinov|0.7678|0.4940|11261||Enter the eastern room on the upper gallery.
            Lorekeeper Polkelt|0.3276|0.0726|10901||Search the northern chamber on the upper gallery.
         ]]},
        {name = "Headmaster's Study • lower", west = 76.665, north = 276.709, size = 200.729,
         encounters = [[
            Lady Illucia Barov|0.3774|0.0536|10502||Descend to the north room on the lower level.
            Lord Alexei Barov|0.8354|0.4881|10504||Clear the eastern room below Doctor Krastinov.
            The Ravenian|0.3903|0.8639|10507||Check the southern chamber below Instructor Malicia.
            Darkmaster Gandling|0.4090|0.4779|1853|access|Defeat all six bosses in the study's side rooms, three above and three below.
         ]]},
    }, variants = {}},
    [309] = {name = "Zul'Gurub", file = "ZulGurub", bounds = {
        [0] = {-612.5, -11225, 2120.83, 1414.58},
    }, floors = {
        {name = "Gurubashi city", west = -981.654, north = -11288.176, size = 1266.048,
         entry = {0.1966, 0.496},
         encounters = [[
            High Priest Venoxis|0.5737|0.5858|14507||Leave the poison cloud when he changes into a serpent.
            High Priestess Jeklik|0.3147|0.7928|14517||Interrupt her healing casts and move away from fire bombs.
            High Priestess Mar'li|0.4703|0.8201|14510||Kill the small spiders before they grow stronger.
            Bloodlord Mandokir|0.7469|0.6948|11382|optional,access|Kill the Vilebranch Speaker at the base of Mandokir's platform.
            Edge of Madness|0.7304|0.4842|15082,15083,15084,15085|optional,any,access|Use Gurubashi Mojo Madness at the Brazier of Madness.
            High Priest Thekal|0.8035|0.3259|14509||Bring Thekal and both zealots down together to prevent revivals.
            Gahz'ranka|0.5861|0.3162|15114|optional,access|Use a Mudskunk Lure with five Zulian Mudskunks at Pagle's Pointe.
            High Priestess Arlokk|0.5099|0.1816|14515|access|Have everyone enter the temple, then strike the Gong of Bethekk.
            Jin'do the Hexxer|0.2321|0.1798|11380|optional|Optional. Destroy his healing and mind control totems quickly.
            Hakkar|0.5274|0.3943|14834||Defeat all five high priests first to remove their powers from Hakkar.
         ]]},
    }, variants = {}},
    [329] = {name = "Stratholme", file = "Stratholme", bounds = {
        [0] = {-1766.67, 4333.33, 3400, 2266.67},
        [1] = {-2911.96, 3809.45, 705.72, 470.48},
        [2] = {-2961.96, 4169.45, 1005.72, 670.48},
    }, floors = {
        {name = "Main gate • Living", west = -2893.363, north = 3932.971, size = 733.675,
         entry = {0.6636, 0.7331},
         encounters = [[
            Skul|0.5789|0.6151|10393|optional|Optional. Rare skeleton near the main gate. Its position can vary.
            Hearthsinger Forresten|0.8404|0.4596|10558|optional|Optional. Check the city streets for the singing ghost. His position can vary.
            The Unforgiven|0.7082|0.3083|10516|optional,access|Walk through the archway to trigger the ambush.
            Timmy the Cruel|0.4044|0.3835|10808|optional,access|Clear the Scarlet guards outside the Bastion to draw out Timmy.
            Malor the Zealous|0.3182|0.4251|11032|optional,access|If the Scarlet Bastion is locked, use the Scarlet Key from the Monastery Library.
            Cannon Master Willey|0.0599|0.4899|10997|optional|Optional. Take the western hall. Use the cannons against his reinforcements.
            Archivist Galford|0.2863|0.6502|10811|optional|Optional. Turn back and take the library branch of the Bastion.
            Balnazzar|0.2061|0.7049|10813|access|Attack Grand Crusader Dathrohan to reveal Balnazzar.
         ]]},
        {name = "Service gate • Undead", west = -3242.944, north = 4151.234, size = 599.623,
         entry = {0.6731, 0.9307},
         encounters = [[
            Baroness Anastari|0.7885|0.4935|10436||Defeat the baroness and clear the acolytes inside her ziggurat.
            Nerub'enkan|0.4768|0.4941|10437||Clear the spider's ziggurat, including the acolytes inside.
            Stonespine|0.5708|0.2501|10809|optional|Optional. Rare gargoyle flying above the streets.
            Maleki the Pallid|0.6752|0.1925|10438||Clear the third ziggurat and its acolytes to open the path to the Slaughterhouse.
            Magistrate Barthilas|0.4887|0.1376|10435|optional|Optional. If the magistrate fled from the service gate, look for him near the Slaughterhouse.
            Ramstein the Gorger|0.2253|0.1985|10439|access|Clear all three ziggurats, including the acolytes, then kill the square's abominations.
            Baron Rivendare|0.1557|0.1925|10440|access|Defeat Ramstein, the undead wave and the Black Guards to open the Slaughterhouse.
         ]]},
    }, variants = {}},
    [349] = {name = "Maraudon", file = "Maraudon", bounds = {
        [1] = {147.5, 1200, 975, 650},
        [2] = {478.75, 883.333, 1637.5, 1091.67},
    }, floors = {
        {name = "Orange entrance", west = 36.825, north = 1306.280, size = 603.770,
         entry = {0.8201, 0.4747},
         encounters = [[
            Noxxion|0.3779|0.2913|13282|optional|Optional. Take the orange entrance. Clear the smaller elementals when Noxxion splits.
            Razorlash|0.0778|0.5422|12258|optional|Optional. Follow the orange tunnel beyond Noxxion toward the central falls.
         ]]},
        {name = "Purple entrance", west = 125.943, north = 1159.454, size = 809.486,
         entry = {0.9172, 0.5022},
         encounters = [[
            Lord Vyletongue|0.4269|0.5072|12236|optional|Optional. Take the purple entrance through the satyr caves to his alcove.
            Meshlok the Harvester|0.2473|0.4816|12237|optional|Optional. Rare giant near the path leading to Celebras.
         ]]},
        {name = "Poison Falls", west = 193.504, north = 880.451, size = 330.982,
         encounters = [[
            Celebras the Cursed|0.3490|0.4663|12225|optional|Optional. The orange and purple paths meet by the waterfall. Speak to Celebras after the fight for his quest.
         ]]},
        {name = "Earth Song Falls", west = 280.865, north = 577.143, size = 775.264,
         encounters = [[
            Landslide|0.6015|0.2844|12203|optional|Optional. Follow the high branch to the earth elemental's cave.
            Tinkerer Gizlock|0.7670|0.5704|13601|optional|Optional. Descend the eastern branch to the goblin workshop.
            Rotgrip|0.4474|0.6902|13596|optional|Optional. This crocolisk patrols the water below the princess.
            Princess Theradras|0.2550|0.7085|12201||Follow the ledge around the falls to the princess's island.
         ]]},
    }, variants = {}},
    [389] = {name = "Ragefire Chasm", file = "Ragefire", bounds = {
        [1] = {452.871, 39.6232, 738.864, 492.576},
    }, floors = {
        {name = "Ragefire Chasm", west = 363.316, north = 118.636, size = 559.432,
         entry = {0.6759, 0.2053},
         -- Zelemar's Blood Filled Orb 182024 is at -370.133, 162.519 on the lower path.
         encounters = [[
            Oggleflint|0.5802|0.4758|11517|optional|Optional. Look in the side cave by Maur Grimtotem's body.
            Taragaman the Hungerer|0.3812|0.6495|11520|final|Cross the lava bridges to the central platform. This kill gives dungeon credit.
            Jergosh the Invoker|0.2754|0.8856|11518|optional|Optional. Follow the lower path into the cultists' camp.
            Bazzalan|0.3884|0.9000|11519|optional|Optional. Follow the ramp up from the camp to the ledge above it.
            Zelemar the Wrathful|0.3589|0.8737|17830|optional,questOnly|The Path of the Adept|Paladin quest summon  •  The Path of the Adept
         ]]},
    }, variants = {}},
    [409] = {name = "Molten Core", file = "MoltenCore", bounds = {
        [1] = {-130.76, 1303.06, 1264.8, 843.199},
    }, floors = {
        {name = "Molten Core", west = -251.134, north = 1428.253, size = 1050.306,
         entry = {0.2055, 0.3203},
         encounters = [[
            Lucifron|0.7000|0.3725|12118|optional|Optional. Kill the two guards and dispel their mind control.
            Magmadar|0.7325|0.2700|11982||Use Tranquilizing Shot to remove Frenzy. Step out of the fire.
            Gehennas|0.2806|0.5048|12259||Remove the healing reduction curse and avoid Rain of Fire.
            Garr|0.2354|0.7019|12057||Separate or banish the Firesworn. They explode on death.
            Shazzrah|0.5245|0.8007|12264||Spread out and stop casting briefly when he blinks into the raid.
            Baron Geddon|0.6956|0.6481|12056||Move away from the raid immediately if you get Living Bomb.
            Golemagg the Incinerator|0.7113|0.6046|11988||Keep his two Core Ragers away from him.
            Sulfuron Harbinger|0.8835|0.7875|12098||Interrupt the priests' heals and focus down one priest at a time.
            Majordomo Executus|0.8781|0.6367|12018|access|Defeat the seven rune bosses to summon Executus. The runes go out automatically.
            Ragnaros|0.5525|0.5617|11502|access|Defeat the guards, then speak to Executus at Ragnaros's pool.
         ]]},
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
         encounters = [[
            Pusillin|0.2863|0.2707|14354|optional,access|Speak to Pusillin at each stop and follow him until he turns hostile.
            Lethtendris|0.8410|0.4796|14327|optional|Optional. Follow the upper walkway to the warlock and her imp Pimgib.
         ]]},
        {name = "East • conservatory", west = -147.030, north = 365.032, size = 546.918,
         encounters = [[
            Hydrospawn|0.5328|0.6591|13280|optional|Optional. Descend to the pool at the base of the ramp.
            Zevrim Thornhoof|0.5503|0.7314|11490||Climb from the pool to the sacrificial altar. Return to Old Ironbark after the fight.
            Alzzin the Wildshaper|0.5124|0.1649|11492|access|Defeat Zevrim Thornhoof, then ask Old Ironbark in the courtyard to break the door.
         ]]},
        {name = "West • capital gardens", west = 691.097, north = 346.686, size = 648.928,
         entry = {0.8186, 0.6313},
         encounters = [[
            Tendris Warpwood|0.3317|0.5121|11489|optional|Optional. Follow the main garden path. Clear the elementals guarding the pylons.
            Magister Kalendris|0.1781|0.4832|11487|optional|Optional. Search the hall behind the courtyard.
            Tsu'zee|0.1993|0.3360|11467|optional|Optional. Rare ghost in the Highborne halls.
            Illyanna Ravenoak|0.2267|0.6642|11488|optional|Optional. Climb to the balcony and look for the hunter and her bear Ferra.
         ]]},
        {name = "West • prison", west = 886.860, north = 241.233, size = 396.853,
         encounters = [[
            Immol'thar|0.1875|0.7038|11496|access|Kill the mana elementals guarding all five pylons to drop the barrier.
            Prince Tortheldrin|0.6575|0.2737|11486|access|Defeat Immol'thar, then return to the library to fight the prince.
         ]]},
        {name = "North • Gordok Commons", west = 677.931, north = 967.175, size = 872.306,
         entry = {0.7956, 0.8161},
         encounters = [[
            Guard Mol'dar|0.7808|0.6379|14326|optional|Optional. Bypass the first guard for a tribute run.
            Stomper Kreeg|0.6655|0.5456|14322|optional|Optional. Leave the drunken ogre alive for tribute.
            Guard Fengus|0.4811|0.6997|14321|optional|Optional. Loot the Gordok Courtyard Key from Fengus's chest.
            Guard Slip'kik|0.1653|0.4778|14323|optional,access|Get the Gordok Courtyard Key from Fengus's chest to open the courtyard door.
            Captain Kromcrush|0.2249|0.3893|14325|optional,access|Get the inner door key from Guard Mol'dar or pick the lock.
            King Gordok|0.2260|0.1595|11501|access|Use the keys from Fengus's chest and Guard Mol'dar to pass the two locked doors.
         ]]},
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
         encounters = [[
            Razorgore the Untamed|0.7088|0.5579|12435|access|Use the Orb of Domination to control Razorgore and destroy every egg.
            Vaelastrasz the Corrupt|0.4623|0.2687|13020|access|Defeat Razorgore to open the gate, then speak to Vaelastrasz.
         ]]},
        {name = "Halls of Strife", west = -908.096, north = -7426.516, size = 241.742,
         encounters = [[
            Broodlord Lashlayer|0.5224|0.6100|12017|access|Defeat Vaelastrasz to open the way to the Suppression Room.
            Firemaw|0.4868|0.3877|11983|access|Defeat Broodlord Lashlayer to open the gate to the drakes.
         ]]},
        {name = "Crimson Laboratories", west = -889.588, north = -7301.388, size = 246.202,
         encounters = [[
            Ebonroc|0.4254|0.2307|14601|optional|Optional. Swap tanks when Shadow of Ebonroc lands to prevent healing.
            Flamegor|0.5745|0.4328|11981|optional|Optional. Use Tranquilizing Shot to stop his Frenzy.
            Chromaggus|0.5688|0.8690|14020|access|Pull the lever by the gate to release Chromaggus.
         ]]},
        {name = "Nefarian's Lair", west = -1171.962, north = -7491.895, size = 133.454,
         encounters = [[
            Nefarian|0.6672|0.7201|11583|access|After Chromaggus, speak to Lord Victor Nefarius and defeat the waves.
         ]]},
    }, variants = {}},
    [509] = {name = "Ruins of Ahn'Qiraj", file = "RuinsofAhnQiraj", bounds = {
        [0] = {3035.42, -8233.33, 2512.5, 1675},
    }, floors = {
        {name = "The ruins", west = 2648.607, north = -8173.173, size = 1802.947,
         entry = {0.6303, 0.1423},
         encounters = [[
            Kurinnaxx|0.5673|0.3600|15348||Move off Sand Traps and swap tanks as Mortal Wound stacks.
            General Rajaxx|0.5802|0.5306|15341|access|After Kurinnaxx, speak to Lieutenant General Andorov and defeat the waves.
            Moam|0.2155|0.3729|15340|optional|Optional. Drain his mana before he can use Arcane Eruption.
            Buru the Gorger|0.7846|0.5895|15370|optional|Optional. Lead Buru over an egg and break it while he is close.
            Ayamiss the Hunter|0.6289|0.8577|15369|optional|Optional. Kill larvae before they reach the sacrificial altar.
            Ossirian the Unscarred|0.3361|0.7375|15339||Lead him to a crystal and activate it to weaken him.
         ]]},
    }, variants = {}},
    [531] = {name = "Temple of Ahn'Qiraj", file = "AhnQiraj", bounds = {
        [0] = {3033.33, -7933.33, 1800, 1200},
        [1] = {2915.62, -7659.29, 2777.54, 1851.7},
        [2] = {2515.63, -8051.8, 977.56, 651.707},
        [3] = {2315.63, -8335.13, 577.56, 385.04},
    }, floors = {
        {name = "Temple gates", west = 2283.321, north = -8045.312, size = 486.553,
         entry = {0.5605, 0.3823},
         encounters = [[
            The Prophet Skeram|0.4159|0.6181|15263||Split tanks across the platforms to pick up his images.
         ]]},
        {name = "The Hive Undergrounds", west = 2377.876, north = -7777.111, size = 1656.778,
         encounters = [[
            The Bug Trio|0.1241|0.4873|15511,15543,15544|optional,access|Defeat the Prophet Skeram to open the temple gate.
            Battleguard Sartura|0.4347|0.3171|15516|access|Defeat the Prophet Skeram to open the temple gate.
            Fankriss the Unyielding|0.7129|0.1861|15510||Pick up the worms quickly and protect players caught in webs.
            Viscidus|0.8871|0.1299|15299|optional|Optional. Use repeated frost hits to freeze him, then melee hits to shatter him.
            Princess Huhuran|0.4130|0.4459|15509||Prepare nature resistance for the poison volleys near the end.
            The Twin Emperors|0.7164|0.7055|15275,15276|access|Defeat Princess Huhuran to open the Twin Emperors' chamber.
            Ouro|0.1732|0.8516|15517|optional,access|Defeat the Twin Emperors, then approach the sand in Ouro's chamber.
         ]]},
        {name = "Vault of C'Thun", west = 2165.045, north = -8399.566, size = 358.200,
         encounters = [[
            C'Thun|0.5003|0.5000|15727|access|Defeat the Twin Emperors to open the passage to C'Thun.
         ]]},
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
         entry = {0.564, 0.7369}, stairsUp = 2,
         encounters = [[
            Attumen the Huntsman|0.3433|0.8134|16152|optional,access|Attack Midnight in the stables to draw out Attumen.
            Hyakiss the Lurker|0.3761|0.3277|16179|optional,access|Clear spiders, bats and hounds in the Servants' Quarters to draw out one of three beasts.
            Shadikith the Glider|0.6705|0.2830|16180|optional,access|Clear spiders, bats and hounds in the Servants' Quarters to draw out one of three beasts.
            Rokad the Ravager|0.8041|0.1480|16181|optional,access|Clear spiders, bats and hounds in the Servants' Quarters to draw out one of three beasts.
         ]]},
        {name = "Banquet Hall", west = -1844.694, north = -10934.092, size = 135.146,
         encounters = [[
            Moroes|0.2459|0.3597|15687||Control his dinner guests. Defeat Moroes to unlock the Opera event.
         ]]},
        {name = "Guest Chambers and Opera", west = -1690.760, north = -10683.446, size = 478.613,
         encounters = [[
            Maiden of Virtue|0.8630|0.5484|16457|optional|Optional. Spread out and dispel Holy Fire quickly.
            Opera Hall|0.1405|0.4357|18168,17521,17533,17534|any,access|Defeat Moroes, then speak to Barnes backstage to start the performance.
         ]]},
        {name = "Master's Terrace", west = -1662.546, north = -10927.683, size = 166.198,
         encounters = [[
            Nightbane|0.5875|0.4574|17225|optional|Optional. Use the Blackened Urn on the terrace and clear skeletons during flight.|Nightbane • Use the Blackened Urn on the Master's Terrace.
         ]]},
        {name = "Menagerie", west = -1785.487, north = -11079.442, size = 177.985,
         encounters = [[
            The Curator|0.6915|0.5037|15691|access|Finish the Opera performance to open the stage exit and the side entrance.
         ]]},
        {name = "The Repository", west = -1634.724, north = -11149.435, size = 180.596,
         encounters = [[
            Terestian Illhoof|0.3851|0.5048|15688|optional,access|Open the suspicious bookshelf in the library and follow the secret passage down.
         ]]},
        {name = "Guardian's Library", west = -1824.332, north = -11132.021, size = 121.557,
         encounters = [[
            Shade of Aran|0.7188|0.2754|16524|optional|Optional. Stand still during Flame Wreath and run to the walls for Arcane Explosion.
         ]]},
        {name = "Celestial Watch", west = -1524.382, north = -11053.681, size = 171.036,
         encounters = [[
            Netherspite|0.3417|0.4696|15689|optional|Optional. Rotate players through the beams to manage their effects.
         ]]},
        {name = "Gamesman's Hall", west = -1786.189, north = -10989.394, size = 183.023,
         encounters = [[
            Chess Event|0.5016|0.5005|22520|access|Take control of your faction's king to start the chess match.
         ]]},
        {name = "Netherspace", west = -1912.831, north = -10906.138, size = 144.257,
         encounters = [[
            Prince Malchezaar|0.7341|0.3886|15690|access|Win the Chess Event to open the door beyond the board.
         ]]},
    }, variants = {}},
    [534] = {name = "The Battle for Mount Hyjal", file = "CoTMountHyjal", bounds = {
        [0] = {-1525, 6145.83, 2500, 1666.67},
    }, floors = {
        {name = "Alliance base", west = -1587.630, north = 5301.514, size = 421.518,
         entry = {0.4846, 0.5569},
         encounters = [[
            Rage Winterchill|0.4778|0.5159|17767|access|Speak to Jaina in the Alliance base and defend it through the waves.
            Anetheron|0.4601|0.5324|17808|access|After Winterchill, speak to Jaina again and clear the next waves.
         ]]},
        {name = "Horde base", west = -2505.374, north = 5722.430, size = 458.194,
         entry = {0.5487, 0.4855},
         encounters = [[
            Kaz'rogal|0.4771|0.5934|17888|access|After Anetheron, speak to Jaina to retreat, then talk to Thrall at the Horde base.
            Azgalor|0.4422|0.5968|17842|access|After Kaz'rogal, speak to Thrall again and clear the next waves.
         ]]},
        {name = "Nordrassil", west = -3029.193, north = 5813.429, size = 823.125,
         entry = {0.4849, 0.7902},
         encounters = [[
            Archimonde|0.5067|0.2569|17968|access|After Azgalor, speak to Thrall to retreat and head toward the World Tree.
         ]]},
    }, variants = {}},
    [540] = {name = "The Shattered Halls", file = "TheShatteredHalls", bounds = {
        [1] = {631.108, 617.417, 1063.75, 709.165},
    }, floors = {
        {name = "Shattered Halls", west = 467.242, north = 602.608, size = 724.839,
         entry = {0.6719, 0.8878},
         encounters = [[
            Grand Warlock Nethekurse|0.2451|0.5932|16807|access|Bypass the locked door through the sewers, then kill the four Fel Orc Converts.
            Blood Guard Porung|0.2091|0.1241|20923|heroic,access|Defeat Nethekurse and run the archer gauntlet on Heroic.
            Warbringer O'mrogg|0.5652|0.3138|16809|access|Defeat Nethekurse to open the way, then pass the archer gauntlet.
            Warchief Kargath Bladefist|0.7600|0.5123|16808||Spread across the arena during Blade Dance and watch for reinforcements.
            Shattered Hand Executioner|0.7594|0.6205|17301|optional,heroic,access|Defeat Kargath on Heroic, then hurry past his arena to the prisoners.
         ]]},
    }, variants = {[20568] = 16807, [20585] = 17301, [20596] = 16809, [20597] = 16808, [20993] = 20923}},
    [542] = {name = "The Blood Furnace", file = "TheBloodFurnace", bounds = {
        [1] = {498.989, 603.136, 1003.52, 669.013},
    }, floors = {
        {name = "Upper halls", west = 374.095, north = 577.379, size = 638.012,
         entry = {0.5634, 0.9112},
         encounters = [[
            The Maker|0.3703|0.3922|17381||Watch for mind control and keep the party clear of his frontal attacks.
            Broggok|0.5892|0.1913|17380|access|Defeat The Maker, pull the lever in the prison and clear four waves of orcs.
         ]]},
        {name = "Summoning chamber", west = -18.930, north = 392.274, size = 132.887,
         encounters = [[
            Keli'dan the Breaker|0.5047|0.4949|17377|access|Defeat Broggok, then kill the Shadowmoon Channelers around Keli'dan.
         ]]},
    }, variants = {[18601] = 17380, [18607] = 17377, [18621] = 17381}},
    [543] = {name = "Hellfire Ramparts", file = "HellfireRamparts", bounds = {
        [0] = {1935.42, -1041.67, 658.333, 437.5},
        [1] = {1989.28, -1029.44, 694.56, 463.04},
    }, floors = {
        {name = "Lower ramparts", west = 1695.832, north = -1113.690, size = 268.775,
         entry = {0.2036, 0.8987},
         encounters = [[
            Watchkeeper Gargolmar|0.6153|0.2735|17306||Patrols the lower walkway with two healers. Interrupt their heals first.
         ]]},
        {name = "Upper ramparts", west = 1917.308, north = -1056.966, size = 418.029,
         encounters = [[
            Omor the Unscarred|0.4758|0.1564|17308||Take the upper path to his platform. Spread out when he curses a party member.
            Vazruden and Nazan|0.4086|0.8361|17537,17536|access|Defeat both Hellfire Sentries on the bridge to bring down Vazruden.
         ]]},
    }, variants = {[18432] = 17536, [18433] = 17308, [18434] = 17537, [18436] = 17306}},
    [544] = {name = "Magtheridon's Lair", file = "MagtheridonsLair", bounds = {
        [1] = {385.5, 255.333, 556, 370.667},
    }, floors = {
        {name = "The pit", west = 201.062, north = 255.155, size = 371.258,
         entry = {0.4448, 0.1813},
         encounters = [[
            Magtheridon|0.5355|0.7376|17257|access|Attack the Hellfire Channelers around Magtheridon to start the release.
         ]]},
    }, variants = {}},
    [545] = {name = "The Steamvault", file = "TheSteamvault", bounds = {
        [1] = {160.022, 158.567, 876.764, 584.509},
        [2] = {160.022, 158.567, 876.764, 584.509},
    }, floors = {
        {name = "Steamvault", west = 91.588, north = 229.921, size = 731.509,
         entry = {0.116, 0.3332},
         encounters = [[
            Hydromancer Thespia|0.5573|0.1935|17797||Avoid Lightning Cloud and defeat the water elementals. Activate the nearby control panel after the fight.
            Mekgineer Steamrigger|0.2913|0.7655|17796||Stop the mechanics repairing him. Activate his control panel to help open the final chamber.
            Warlord Kalithresh|0.8799|0.4448|17798|access|Defeat Thespia and Steamrigger. Activate the panel behind each boss to open the door.
         ]]},
    }, variants = {[20629] = 17797, [20630] = 17796, [20633] = 17798}},
    [546] = {name = "The Underbog", file = "TheUnderbog", bounds = {
        [1] = {240.977, 423.735, 894.92, 596.613},
    }, floors = {
        {name = "Underbog", west = 124.900, north = 437.055, size = 672.199,
         entry = {0.2099, 0.6357},
         encounters = [[
            Hungarfen|0.7639|0.8307|17770||Keep moving away from growing mushrooms before they release spores.
            Ghaz'an|0.8181|0.3621|18105||Fight on the platform. Stand beside the hydra to avoid its breath and tail.
            Swamplord Musel'ek|0.3670|0.2209|17826||Watch for Freezing Trap and keep his bear, Claw, under control.
            The Black Stalker|0.1722|0.4368|17882||Spread out for Chain Lightning and allow room for players lifted by Levitate.
         ]]},
    }, variants = {[20168] = 18105, [20169] = 17770, [20183] = 17826, [20184] = 17882}},
    [547] = {name = "The Slave Pens", file = "TheSlavePens", bounds = {
        [1] = {53.9341, 201.72, 890.058, 593.372},
    }, floors = {
        {name = "Slave Pens", west = 76.951, north = 375.951, size = 942.368,
         entry = {0.2217, 0.2715},
         encounters = [[
            Ahune|0.3297|0.5041|25740|optional|Optional Midsummer encounter. Use the Ice Stone when available and attack the Frozen Core while Ahune is submerged.|Midsummer • Start Summon Ahune at the Ice Stone.
            Mennu the Betrayer|0.4851|0.3464|17941||Destroy his healing totem. Move away from the Corrupted Nova Totem before it explodes.
            Rokmar the Crackler|0.5575|0.3795|17991||Heal the target of Grievous Wound to full health to remove the bleed.
            Quagmirran|0.7896|0.6972|17942||Face him away from the party and be ready to remove poison.
         ]]},
    }, variants = {[19893] = 17941, [19894] = 17942, [19895] = 17991}},
    [548] = {name = "Serpentshrine Cavern", file = "CoilfangReservoir", bounds = {
        [1] = {212.502, 650.002, 1575, 1050},
    }, floors = {
        {name = "Coilfang Reservoir", west = 182.772, north = 779.483, size = 1347.211,
         entry = {0.1357, 0.5767},
         encounters = [[
            Hydross the Unstable|0.4077|0.7566|21216|optional|Optional. Crossing the beam boundary changes his form and resets threat.
            The Lurker Below|0.4452|0.5486|21217|optional,access|Fish in the Strange Pool until The Lurker Below surfaces.
            Leotheras the Blind|0.4613|0.2991|21215|optional,access|Kill the three Greyheart Spellbinders to free Leotheras.
            Fathom-Lord Karathress|0.5363|0.2395|21214|optional|Optional. Separate his three advisers and interrupt the healer.
            Morogrim Tidewalker|0.6730|0.3033|21213|optional|Optional. Gather the murlocs after Earthquake and keep them away from healers.
            Lady Vashj|0.8203|0.5563|21212|access|Use the bridge console to extend the walkway to Lady Vashj.
         ]]},
    }, variants = {}},
    [550] = {name = "The Eye", file = "TempestKeep", bounds = {
        [1] = {787.5, 950, 1575, 1050},
    }, floors = {
        {name = "Tempest Keep", west = 537.484, north = 1007.717, size = 1089.835,
         entry = {0.4942, 0.9346},
         encounters = [[
            Al'ar|0.5102|0.5781|19514|optional|Optional. Follow the phoenix between platforms and avoid Flame Quills.
            Void Reaver|0.1230|0.5354|19516|optional|Optional. Keep moving when an Arcane Orb heads toward you.
            High Astromancer Solarian|0.8360|0.5276|18805|optional|Optional. Run away from the raid when you receive Wrath of the Astromancer.
            Kael'thas Sunstrider|0.4947|0.1948|19622||Defeat the advisers and equip the legendary weapons. Interrupt his Pyroblast after breaking the shield.
         ]]},
    }, variants = {}},
    [552] = {name = "The Arcatraz", file = "TheArcatraz", bounds = {
        [1] = {284.579, 384.365, 689.684, 459.789},
        [2] = {300.761, 408.032, 546.048, 364.032},
        [3] = {214.079, 575.289, 636.684, 424.456},
    }, floors = {
        {name = "Lower cells", west = 96.124, north = 317.253, size = 341.973,
         entry = {0.281, 0.9313},
         encounters = [[
            Zereketh the Unbound|0.6407|0.1276|20870|optional|Optional. Move out of Void Zones and spread away from the target of Seed of Corruption.
         ]]},
        {name = "Middle cells", west = 224.795, north = 224.713, size = 155.879,
         encounters = [[
            Dalliah the Doomsayer|0.6177|0.5612|20885||Step away during Whirlwind and interrupt the heal that follows.
            Wrath-Scryer Soccothrates|0.3624|0.5678|20886||Leave the trail of fire after his charge and keep the group out of his path.
         ]]},
        {name = "Upper containment", west = -124.138, north = 482.217, size = 82.457,
         encounters = [[
            Harbinger Skyriss|0.8186|0.4421|20912|access|Defeat Dalliah and Soccothrates. Attack Warden Mellichar and clear the prison waves.
         ]]},
    }, variants = {[21590] = 20885, [21601] = 20912, [21624] = 20886, [21626] = 20870}},
    [553] = {name = "The Botanica", file = "TheBotanica", bounds = {
        [1] = {649.753, 248.025, 757.403, 504.935},
    }, floors = {
        {name = "Botanica", west = 662.221, north = 370.921, size = 793.109,
         entry = {0.871, 0.4172},
         encounters = [[
            Commander Sarannis|0.4617|0.2773|17976|optional|Optional. Defeat the reinforcements she calls, starting with the healer.
            High Botanist Freywinn|0.2606|0.3210|17975|optional|Optional. Kill the seedlings and interrupt Tranquility while he is in tree form.
            Thorngrin the Tender|0.0828|0.4614|17978|optional|Optional. Move out during Hellfire and heal the target of Sacrifice.
            Laj|0.3417|0.7251|17980|optional|Optional. Watch for the plants summoned when Laj teleports back to the platform.
            Warp Splinter|0.3409|0.3872|17977||Destroy the saplings before they reach him and restore his health.
         ]]},
    }, variants = {[21551] = 17976, [21558] = 17975, [21559] = 17980, [21581] = 17978, [21582] = 17977}},
    [554] = {name = "The Mechanar", file = "TheMechanar", bounds = {
        [1] = {334.458, 349.986, 676.238, 450.825},
        [2] = {334.458, 412.986, 676.238, 450.825},
    }, floors = {
        {name = "Lower level", west = 163.360, north = 282.249, size = 348.942,
         entry = {0.4662, 0.8917},
         encounters = [[
            Gatewatcher Gyro-Kill|0.4103|0.5638|19218||Face him away from the group to avoid spraying them with Stream of Machine Fluid.
            Mechano-Lord Capacitus|0.5056|0.2121|19219|optional|Optional. Avoid the moving Nether Charges. On Heroic, group with players of the same polarity.
            Gatewatcher Iron-Hand|0.6892|0.2877|19710||Move out during Jack Hammer. Defeat both gatewatchers to unlock the lift.
         ]]},
        {name = "Upper level", west = 212.778, north = 358.170, size = 291.379,
         encounters = [[
            Nethermancer Sepethrea|0.6850|0.1086|19221|optional,access|Defeat both Gatewatchers to unlock the lift to the upper floor.
            Pathaleon the Calculator|0.2178|0.7503|19220|access|Take the lift after both Gatewatchers fall. Clear the waves on the bridge.
         ]]},
    }, variants = {[21525] = 19218, [21526] = 19710, [21533] = 19219, [21536] = 19221, [21537] = 19220}},
    [555] = {name = "Shadow Labyrinth", file = "ShadowLabyrinth", bounds = {
        [1] = {185.079, 62.7969, 841.522, 561.015},
    }, floors = {
        {name = "Shadow Labyrinth", west = 110.339, north = 130.450, size = 693.255,
         entry = {0.1595, 0.1875},
         encounters = [[
            Ambassador Hellmaw|0.1520|0.4142|18731|access|Kill the Cabal Ritualists in the room to release Hellmaw.
            Blackheart the Inciter|0.2155|0.6616|18667||Save major cooldowns until after he forces the party to fight each other.
            Grandmaster Vorpil|0.5395|0.5539|18732|access|Defeat Blackheart the Inciter to open the Refectory door.
            Murmur|0.8765|0.4159|18708|access|Defeat Grandmaster Vorpil to open the door to the Screaming Hall.
         ]]},
    }, variants = {[20636] = 18731, [20637] = 18667, [20653] = 18732, [20657] = 18708}},
    [556] = {name = "Sethekk Halls", file = "SethekkHalls", bounds = {
        [1] = {515.797, 173.654, 703.495, 468.997},
        [2] = {515.797, 173.654, 703.495, 468.997},
    }, floors = {
        {name = "Lower halls", west = 246.879, north = 69.399, size = 286.959,
         entry = {0.8607, 0.2582},
         encounters = [[
            Darkweaver Syth|0.2555|0.7465|18472||Prepare for waves of elementals as Syth loses health.
         ]]},
        {name = "Upper halls", west = 415.689, north = 104.233, size = 263.200,
         encounters = [[
            Anzu|0.4858|0.7272|23035|optional,heroic|Heroic only. Optional summon with the Essence-Infused Moonstone. Kill the ravens while Anzu is banished.|Druid quest • Vanquish the Raven God. Use the Essence-Infused Moonstone.
            Talon King Ikiss|0.4891|0.2261|18473||Hide behind a pillar when he blinks and starts Arcane Explosion.
         ]]},
    }, variants = {[20690] = 18472, [20706] = 18473}},
    [557] = {name = "Mana-Tombs", file = "ManaTombs", bounds = {
        [1] = {276.934, 90.0708, 823.285, 548.857},
    }, floors = {
        {name = "Mana-Tombs", west = 129.821, north = 53.277, size = 474.820,
         entry = {0.2714, 0.1122},
         encounters = [[
            Pandemonius|0.5239|0.2554|18341|optional|Optional. Stop attacking during Dark Shell to avoid reflected damage.
            Tavarok|0.7413|0.7898|18343|optional|Optional. Stay clear of Earthquake and heal anyone caught in Crystal Prison.
            Yor|0.3017|0.6083|22930|optional,heroic|Heroic only. Optional summon in the final chamber. Use Shaffar's Stasis Chamber Key to release him.|Quest item • Use Shaffar's Stasis Chamber Key.
            Nexus-Prince Shaffar|0.2538|0.5005|18344||Destroy the Ethereal Beacons before they summon apprentices.
         ]]},
    }, variants = {[20266] = 18344, [20267] = 18341, [20268] = 18343}},
    [558] = {name = "Auchenai Crypts", file = "AuchenaiCrypts", bounds = {
        [1] = {327.557, 354.951, 742.54, 495.027},
        [2] = {215.057, 334.951, 817.54, 545.027},
    }, floors = {
        {name = "Auchenai Crypts", west = 72.424, north = 324.331, size = 530.581,
         entry = {0.1362, 0.6525},
         encounters = [[
            Shirrak the Dead Watcher|0.4440|0.7072|18371||Cross the Bridge of Souls. Move away from the player targeted by Focus Fire.
            Exarch Maladaar|0.8674|0.4829|18373||Kill stolen soul copies quickly. Be ready for the Avatar of the Martyred near the end.
         ]]},
    }, variants = {[20306] = 18373, [20318] = 18371}},
    [560] = {name = "Old Hillsbrad Foothills", file = "CoTHillsbradFoothills", bounds = {
        [0] = {1854.17, 3127.08, 2331.25, 1554.17},
    }, floors = {
        {name = "Durnholde and Tarren Mill", west = 1564.336, north = 3234.380, size = 1663.872,
         entry = {0.1497, 0.296},
         encounters = [[
            Lieutenant Drake|0.8503|0.6380|17848|access|Get bombs from Erozion and set charges on the five lodge barrels at Durnholde.
            Captain Skarloc|0.8020|0.7041|17862|access|After burning the lodges, speak to Thrall in the keep's basement and escort him out.
            Epoch Hunter|0.5218|0.3569|18096|access|Escort Thrall to the inn at Tarren Mill, then speak to Taretha upstairs.
         ]]},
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
         encounters = [[
            High Warlord Naj'entus|0.7818|0.1759|22887||Remove Impaling Spines from allies and throw one to break his shield.
         ]]},
        {name = "Training Grounds", west = 735.545, north = 793.278, size = 181.490,
         encounters = [[
            Supremus|0.4674|0.5022|22898|access|Defeat Naj'entus to open the gate to the courtyard.
         ]]},
        {name = "Sanctuary of Shadows", west = 489.464, north = 560.630, size = 179.150,
         encounters = [[
            Shade of Akama|0.4927|0.6198|22841|access|Defeat Supremus, then speak to the hidden Akama at the entrance to the Refectory.
         ]]},
        {name = "Gorefiend's Vigil", west = 449.977, north = 613.911, size = 94.155,
         encounters = [[
            Teron Gorefiend|0.5077|0.0772|22871|access|Defeat Supremus to open the way into the temple.
         ]]},
        {name = "Halls of Anguish", west = 403.761, north = 848.853, size = 432.390,
         encounters = [[
            Gurtogg Bloodboil|0.2930|0.2418|22948|access|Defeat Supremus to open the way into the temple.
            Reliquary of Souls|0.4990|0.8114|23420|access|Defeat Supremus, then approach the Reliquary to start the encounter.
         ]]},
        {name = "Den of Mortal Delights", west = 239.138, north = 1001.371, size = 154.809,
         encounters = [[
            Mother Shahraz|0.5817|0.3621|22947|access|Clear the Shade of Akama, Teron Gorefiend, Gurtogg and the Reliquary of Souls.
         ]]},
        {name = "Chamber of Command", west = 396.525, north = 780.868, size = 180.713,
         encounters = [[
            Illidari Council|0.5065|0.4524|22949,22950,22951,22952|access|Defeat Mother Shahraz to open the way to the council.
         ]]},
        {name = "Temple Summit", west = 393.335, north = 794.424, size = 177.159,
         encounters = [[
            Illidan Stormrage|0.4987|0.5006|22917|access|Defeat the Illidari Council, then speak to Akama at the summit.
         ]]},
    }, variants = {}},
    [565] = {name = "Gruul's Lair", file = "GruulsLair", bounds = {
        [1] = {475, 337.5, 525, 350},
    }, floors = {
        {name = "The lair", west = 449.332, north = 390.521, size = 494.020,
         entry = {0.8378, 0.6634},
         encounters = [[
            High King Maulgar|0.5230|0.4954|18831||Assign tanks to the four council members and interrupt the priest's heals.
            Gruul the Dragonkiller|0.1827|0.3048|19044|access|Defeat High King Maulgar and his council to open Gruul's gate.
         ]]},
    }, variants = {}},
    [568] = {name = "Zul'Aman", file = "ZulAman", bounds = {
        [0] = {1852.08, 568.75, 1268.75, 845.833},
    }, floors = {
        {name = "Amani stronghold", west = 2021.301, north = 964.092, size = 1592.292,
         entry = {0.1541, 0.5297},
         encounters = [[
            Akil'zon|0.3856|0.3691|23574|access|Speak to Harrison Jones and help strike the gong to open the main gate.
            Nalorakk|0.3810|0.5948|23576|access|Help Harrison strike the gong, then defeat each wave Nalorakk sends down the steps.
            Jan'alai|0.5469|0.6172|23578|access|Speak to Harrison Jones and help strike the gong to open the main gate.
            Halazzi|0.5562|0.3729|23577|access|Speak to Harrison Jones and help strike the gong to open the main gate.
            Hex Lord Malacrass|0.6894|0.5318|24239|access|Defeat the four animal bosses to open the Hex Lord's gate.
            Zul'jin|0.8460|0.5301|23863|access|Defeat Hex Lord Malacrass to open the gate to Zul'jin.
         ]]},
    }, variants = {}},
    [580] = {name = "Sunwell Plateau", file = "SunwellPlateau", bounds = {
        [0] = {1206.25, 2012.5, 906.25, 604.167},
        [1] = {842.5, 1890, 465, 310},
    }, floors = {
        {name = "Sunwell Plateau", west = 1148.048, north = 1995.148, size = 735.940,
         entry = {0.3022, 0.2779},
         encounters = [[
            Kalecgos|0.3031|0.3956|24892||Use the portal to enter the spectral realm. Defeat Sathrovarr to free Kalecgos.
            Brutallus|0.7290|0.7220|24882||Split into two groups to share Meteor Slash. Move out with Burn.
            Felmyst|0.7257|0.6728|25038|access|Defeat Brutallus and wait for Felmyst to rise from Madrigosa's body.
         ]]},
        {name = "The Shrine of the Eclipse", west = 797.599, north = 2044.165, size = 349.664,
         encounters = [[
            Eredar Twins|0.4915|0.6509|25165,25166|access|Defeat Felmyst and wait for the fire barrier to clear.
         ]]},
        {name = "The Sunwell", west = 856.728, north = 1973.961, size = 459.723,
         encounters = [[
            M'uru|0.5041|0.3436|25840||Control the adds through the first phase and defeat Entropius in the second.
            Kil'jaeden|0.4959|0.5984|25315|access|Defeat M'uru, then kill the three Hands of the Deceiver at the Sunwell.
         ]]},
    }, variants = {}},
    [585] = {name = "Magisters' Terrace", file = "MagistersTerrace", bounds = {
        [0] = {250, 325, 547.917, 364.583},
        [1] = {226.108, 325.76, 530.334, 353.556},
        [2] = {226.108, 325.76, 530.334, 353.556},
    }, floors = {
        {name = "Upper terrace", west = 46.509, north = 305.631, size = 338.862,
         entry = {0.1386, 0.881},
         encounters = [[
            Selin Fireheart|0.1364|0.1876|24723||Destroy the fel crystal he drains to cut off his mana supply.
            Vexallus|0.7698|0.2192|24744|access|Defeat Selin Fireheart to open the way to Vexallus.
         ]]},
        {name = "Lower terrace", west = 224.796, north = 266.219, size = 280.349,
         encounters = [[
            Priestess Delrissa|0.7335|0.4969|24560|access|Defeat Vexallus to open the way to Delrissa.
            Kael'thas Sunstrider|0.1349|0.4197|24664|access|Defeat Delrissa and her companions to open the final door.
         ]]},
    }, variants = {[24857] = 24664, [25560] = 24560, [25562] = 24723, [25573] = 24744}},
}

-- Mutually exclusive bosses with separate spawn points keep their own
-- names, locations and loot. Shared-location events use a single "any" pin.
local alternatives = {}
for _, group in ipairs({
    {16179, 16180, 16181}, -- Karazhan, Servants' Quarters
    {35119, 34928}, -- Trial of the Champion, Argent challenger
    {29315, 29316, 29313, 29266, 29312, 29314, count = 2}, -- Violet Hold prisoners
}) do
    for _, npc in ipairs(group) do alternatives[npc] = group end
end

-- Boss levels generated by tools/addon/trace-boss-levels.py. Positive node IDs mean boss above.
local levels = [[
@639|144
@643|-2,-36,-37,-38
@645|162
@646|-151,-152,175,176,177
@1763|-58,-59,-60,-61
@1853|-9,-10,-11,-18,-23,-25,-45,-46,-49,-99,-101,-104,-105,-106,-123,-131,-134,-140,-141,-142,-207,-208,-216,-228
@3653|-280
@3872|83,84,85,86,87,88,89,90,91,92,93,94
@3886|-15,-192
@3887|-1,-2,-3,-4,-31,-32,-33,-34,-37,-38,-42,-43,-44
@3914|-5,-8,-49,-50,-54,-56,-69,-191
@3927|21,23,24,134,135,136,137,138,147,148,149,150,151,152,153,164,165,166,167,171,172,173,174,178,179,180,195
@3975|-186
@4274|-22,23,134,-144,-145,-146,-147,-148,-149,-150,-151,-152,-153,-159,-160,-161,-162,-163,171,172,173,174,175,176,177,178,179,180,-196
@4275|167,168
@4278|11,17,18,100,101,102,107,108,109,194
@4279|9,26,57,58,73,74,75,76,78,79,80,81,82,198
@4424|-225,-226,-227
@4543|-18,-20,-120,-121,-122,-123,-124,-125,-126,-127,-128,-129,-135
@4832|274
@4842|1,37,39,40
@5708|-1,-3,-4,-89,-98,-99,-103,-115,-116,-117,-118,-127,-128,-129,-373,-374,-375,-376,-379,-380,-381,-403
@5712|10,12,133,134,135,150,151,156,157,158,165,-399,-400
@5713|5,6,88,90,110,111,112,127,130,131,132,138,139,-402,-403,406,407,408,409
@5714|15,-100,-101,107,114,142,143,173,174,198,199,200,201
@5716|17,20,154,155,181,182,183,-258
@5717|28,29,39,238,244,249,250,291,292
@5721|154,155
@6228|165
@6906|110
@7354|-104
@7356|-34,-249,-250,-251,-252
@7357|16,177,178
@8127|-290
@8567|-153,-154
@8580|-14,-19,-176,-177,-178,-180
@8923|-136,-137,-138,-139,-140
@9024|112,325,403,404,405,406
@9025|-351,-352,-366,-370,-371,-422,-423,-424
@9217|86,-342,404,405,406,407,408
@9218|78,84,336,-384,401,402,403,425,-430
@9219|78,83,84,335,336,378,379,380,381,382,389,425,429
@9236|54,60,61,62,297,298,299,301,302,303,304,311,327
@9237|-75,-76,-77,-388,-389,-390,-391,-424
@9319|-47,-48,-63,-367,-413
@9502|449,450,451
@9596|-77,-79,-392,-424,-426
@9718|69,368
@9816|-28,-30,-234,-235,-236,-247,-248,-413
@10268|290
@10363|5,128,129,130,131
@10376|309,-313,-314
@10502|-36,-139
@10503|-37,-40,-175,-176,-177,-178,-179,-186,-188,-189,-192
@10504|-48,-212,-230
@10505|43,198,199,227
@10507|-42,-193,-194,-226
@10584|392,393,402,403,404,405,406,407,426
@10899|27,29,224,238,239,412
@11261|47,209,229
@11467|201,202,203,-211,222
@11486|-198,-199
@11488|171
@11517|-25,-26,-28,-121,-164,-165,-166,-177,-178,-179,-180,-190
@11518|-62,-63
@11622|-94,-95
@11983|-18,19,111,112,113,114,-118,-119,-120,122,123,124,125,126,127,131,132,133,134,-173
@12017|16,99,103,104,109,110,111
@12236|228,229
@12876|-204,-254,-255,-256
@13020|-116,-117
@13280|-102,-445,-446,-456,-599
@14020|17,19,94,112,113,114,115,116,122,123,124,125,126,127,133,134,172
@14327|62,103,382,383,384,385,430,431,438,440,441,445,446,578,579,589
@14515|35,333,334,335,338,339,340,341,345,346,347
@14517|96,359,360,361
@14861|9,10,18,19,20,44,45,49,50,99,100,101,123,124,125,126,127,128,142,195,196,197,203,204,205,206,207,208,217,231
@15263|-143
@15690|68,70,330,331,332,348,349,350,381,385,387,388,537
@15691|6,-11,17,-158,-159,-160,180,181,182,183,187,188,-529
@16152|-20,-25,-180,-184,-185,-186,-201
@16179|-64,-73,-80,-353,-354,-355,-356,-357,-358,-390
@16180|-69,-70,-330,-331,-332,-387,-538
@16181|-373,-374,-375,-376,-377,-422,-423,-424,-425
@16524|12,17,18,133,141,142,143,144,166,167,180,181,182,183,187,188,197,202,530
@17225|-56,-301
@17770|212,213
@17830|-5
@17975|34
@18105|-95,-96
@18168|489,490,492
@19219|-50
@22917|10,89,90,315
@22948|-12,-18,-19,-80,-81,-82,-120,-121,-122,-127
@22949|-13,-316
@23576|87
@24560|-52,-54,-55
@25165|-21,-23,-92,-222,-242,-316
@25840|20,22,221,222,315
]]
-- End boss levels

-- Entrance lookup needs only the directory. A live visit examines all
-- encounters, while a preview reads only the floors the player opens.
local function readFloor(floor, key)
    if key ~= "bosses" then return end
    local bosses = {}
    for line in floor.encounters:gmatch("%S[^\r\n]*") do
        local name, x, y, ids, flags, hint, summon =
            line:match("^([^|]+)|([%d.]+)|([%d.]+)|([%d,]+)|([^|]*)|([^|]+)|?([^|]*)$")
        local npcs = {}
        for npc in ids:gmatch("%d+") do npcs[#npcs+1] = tonumber(npc) end
        local boss = {name, hint, tonumber(x), tonumber(y), npcs}
        boss.alternatives = alternatives[npcs[1]]
        boss.levels = levels:match("@" .. npcs[1] .. "|([%d,%-]+)")
        for flag in flags:gmatch("%a+") do boss[flag] = true end
        if summon ~= "" then boss.summon = summon end
        bosses[#bosses+1] = boss
    end
    floor.bosses = bosses
    return bosses
end

local lazy = {__index = readFloor}
function AzerothRouteRegisterInteriors(maps, moreLevels)
    if moreLevels then levels = levels .. moreLevels end
    for id, map in pairs(maps) do
        AzerothRouteInteriors[id] = map
        for _, floor in ipairs(map.floors) do setmetatable(floor, lazy) end
    end
end
AzerothRouteRegisterInteriors(AzerothRouteInteriors)

function AzerothRouteReleaseEncounters(map)
    for _, floor in ipairs(map.floors) do floor.bosses = nil end
end
