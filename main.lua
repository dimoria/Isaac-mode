local mod = RegisterMod("Disney Princesses of the Basement", 1)
local game = Game()

------------------------------------------------------------
-- 1. ID персонажів (беруться з content/players.xml)
------------------------------------------------------------
local function pt(name, tainted)
    local id = Isaac.GetPlayerTypeByName(name, tainted)
    if id == -1 then
        Isaac.DebugString("[Princesses] Player not found: " .. name .. (tainted and " (tainted)" or ""))
    end
    return id
end

local P = {
    SNOW_WHITE   = pt("Snow White", false), SNOW_WHITE_T = pt("Snow White", true),
    MULAN        = pt("Mulan", false),      MULAN_T      = pt("Mulan", true),
    TIANA        = pt("Tiana", false),      TIANA_T      = pt("Tiana", true),
    ELSA         = pt("Elsa", false),       ELSA_T       = pt("Elsa", true),
    BELLE        = pt("Belle", false),      BELLE_T      = pt("Belle", true),
    VANELLOPE    = pt("Vanellope", false),  VANELLOPE_T  = pt("Vanellope", true),
}

------------------------------------------------------------
-- 1b. Кастомні предмети (content/items.xml)
------------------------------------------------------------
local ITEM = {
    POISON_APPLE = Isaac.GetItemIdByName("Poisoned Apple"),
    OLAF         = Isaac.GetItemIdByName("Olaf"),
    MUSHU        = Isaac.GetItemIdByName("Mushu"),
}
if ITEM.OLAF  == -1 then Isaac.DebugString("[Princesses] Not found: item Olaf") end
if ITEM.MUSHU == -1 then Isaac.DebugString("[Princesses] Not found: item Mushu") end
if ITEM.POISON_APPLE == -1 then Isaac.DebugString("[Princesses] Not found: item Poisoned Apple") end

------------------------------------------------------------
-- 2. Допоміжні функції
------------------------------------------------------------
-- Випадкова активна книга. Спершу пробуємо тег "book" з ItemConfig,
-- якщо тегів нема - беремо ручний список.
local FALLBACK_BOOKS = {
    CollectibleType.COLLECTIBLE_BOOK_OF_BELIAL,
    CollectibleType.COLLECTIBLE_BOOK_OF_SHADOWS,
    CollectibleType.COLLECTIBLE_BOOK_OF_SIN,
    CollectibleType.COLLECTIBLE_BOOK_REVELATIONS,
    CollectibleType.COLLECTIBLE_BOOK_OF_SECRETS,
    CollectibleType.COLLECTIBLE_BOOK_OF_THE_DEAD,
    CollectibleType.COLLECTIBLE_NECRONOMICON,
    CollectibleType.COLLECTIBLE_BIBLE,
    CollectibleType.COLLECTIBLE_SATANIC_BIBLE,
    CollectibleType.COLLECTIBLE_MONSTER_MANUAL,
    CollectibleType.COLLECTIBLE_TELEPATHY_BOOK,
    CollectibleType.COLLECTIBLE_ANARCHIST_COOKBOOK,
}

local function getBookList()
    local books = {}
    local cfg = Isaac.GetItemConfig()
    if ItemConfig.TAG_BOOK then
        for id = 1, cfg:GetCollectibles().Size - 1 do
            local item = cfg:GetCollectible(id)
            if item and item.Type == ItemType.ITEM_ACTIVE
               and item:HasTags(ItemConfig.TAG_BOOK) and not item.Hidden then
                books[#books + 1] = id
            end
        end
    end
    if #books == 0 then books = FALLBACK_BOOKS end
    return books
end

local function giveRandomBook(player)
    local books = getBookList()
    local rng = RNG()
    rng:SetSeed(game:GetSeeds():GetStartSeed(), 35)
    player:AddCollectible(books[rng:RandomInt(#books) + 1])
end

local function giveRandomCards(player, count)
    local rng = RNG()
    rng:SetSeed(game:GetSeeds():GetStartSeed(), 35)
    for i = 1, count do
        local card = game:GetItemPool():GetCard(rng:Next(), true, false, false)
        if i == 1 then
            player:AddCard(card)
        else -- слот кишені один, тож решту кладемо поруч на підлогу
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_TAROTCARD, card,
                Isaac.GetFreeNearPosition(player.Position, 40), Vector(0, 0), nil)
        end
    end
end

local function setHealth(player, containers, halfHearts)
    player:AddSoulHearts(-player:GetSoulHearts())
    player:AddMaxHearts(containers * 2 - player:GetMaxHearts())
    player:AddHearts(halfHearts - player:GetHearts())
end

------------------------------------------------------------
-- 3. Конфіг персонажів
--    items/trinkets: стартові предмети; luck: бонус до вдачі;
--    damageMult: множник урону; damageAdd: плоский бонус до урону;
--    electricTears: електричні сльози (розділ 7); onInit: довільна логіка на старті;
--    hair: null-костюм зачіски (з content/costumes2.xml).
--    hideCostumes: предмети, чий костюм знімаємо, щоб він не закривав
--          одяг зі скіна (сам предмет при цьому працює).
------------------------------------------------------------
-- Зачіски. -1 = костюм не знайдено (немає запису в content/costumes2.xml).
local function costume(path)
    local id = Isaac.GetCostumeIdByPath(path)
    if id == -1 then Isaac.DebugString("[Princesses] Costume not found: " .. path) end
    return id
end
local HAIR = {
    SNOW_WHITE = costume("gfx/characters/character_snow_white_hair.anm2"),
    ELSA       = costume("gfx/characters/character_elsa_hair.anm2"),
    ELSA_T     = costume("gfx/characters/character_elsa_hair_tainted.anm2"),
    MULAN      = costume("gfx/characters/character_mulan_hair.anm2"),
    MULAN_T    = costume("gfx/characters/character_mulan_hair_tainted.anm2"),
    TIANA      = costume("gfx/characters/character_tiana_hair.anm2"),
    TIANA_T    = costume("gfx/characters/character_tiana_hair_tainted.anm2"),
    BELLE      = costume("gfx/characters/character_belle_hair.anm2"),
    VANELLOPE  = costume("gfx/characters/character_vanellope_hair.anm2"),
}

local CHARACTERS = {}
local function define(id, cfg) if id ~= -1 then CHARACTERS[id] = cfg end end

-- Білосніжка
define(P.SNOW_WHITE, {
    hair = HAIR.SNOW_WHITE,
    items = { CollectibleType.COLLECTIBLE_BUDDY_IN_A_BOX },
})
define(P.SNOW_WHITE_T, {
    hair = HAIR.SNOW_WHITE,
    -- TODO: заміни на кастомне "Отруйне яблуко"
    items = { CollectibleType.COLLECTIBLE_SCORPIO },
})

-- Мулан
define(P.MULAN, {
    hair = HAIR.MULAN,
    items = { CollectibleType.COLLECTIBLE_SPIRIT_SWORD },
})
define(P.MULAN_T, {
    hair = HAIR.MULAN_T,
    luck = -1,
    trinkets = { TrinketType.TRINKET_PURPLE_HEART }, -- більше чемпіонів = складніше
})

-- Тіана
define(P.TIANA, {
    hair = HAIR.TIANA,
    coins = 15, keys = 1, luck = 1,
})
define(P.TIANA_T, {
    hair = HAIR.TIANA_T,
    luck = -2,
    onInit = function(player) giveRandomCards(player, 2) end,
})

-- Ельза
define(P.ELSA, {
    hair = HAIR.ELSA,
    items = { CollectibleType.COLLECTIBLE_URANUS },
    hideCostumes = { CollectibleType.COLLECTIBLE_URANUS }, -- інакше костюм ховає сукню
})
define(P.ELSA_T, {
    hair = HAIR.ELSA_T,
    items = { CollectibleType.COLLECTIBLE_URANUS },
    hideCostumes = { CollectibleType.COLLECTIBLE_URANUS },
    damageMult = 1.5, luck = -2,
    onInit = function(player) setHealth(player, 1, 1) end, -- 1 контейнер, половина серця
})

-- Бель
define(P.BELLE, {
    hair = HAIR.BELLE,
    onInit = giveRandomBook,
})
define(P.BELLE_T, {
    hair = HAIR.BELLE, -- окремої порченої зачіски поки нема
    items = { CollectibleType.COLLECTIBLE_MY_REFLECTION },
})

-- Венелопа
define(P.VANELLOPE, {
    hair = HAIR.VANELLOPE,
    damageAdd = 0.19, -- 3.69 замість базових 3.5
    luck = 0.67,
    electricTears = true,
})
define(P.VANELLOPE_T, {
    hair = HAIR.VANELLOPE,
    items = { CollectibleType.COLLECTIBLE_MISSING_NO },
})

------------------------------------------------------------
-- 4. Видача стартового набору (тільки на новому забігу)
------------------------------------------------------------
local applyHair -- визначена нижче, в розділі 5

mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, isContinued)
    if isContinued then return end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        local cfg = CHARACTERS[player:GetPlayerType()]
        if cfg then
            for _, id in ipairs(cfg.items or {}) do player:AddCollectible(id) end
            for _, id in ipairs(cfg.trinkets or {}) do player:AddTrinket(id) end
            if cfg.coins then player:AddCoins(cfg.coins) end
            if cfg.keys  then player:AddKeys(cfg.keys) end
            if cfg.bombs then player:AddBombs(cfg.bombs) end
            if cfg.onInit then cfg.onInit(player) end
            player:AddCacheFlags(CacheFlag.CACHE_ALL)
            player:EvaluateItems()
            applyHair(player) -- зняти костюми щойно виданих предметів
        end
    end
end)

------------------------------------------------------------
-- 5. Зачіски (null-костюми) і зняття костюмів предметів
--    Вішаємо при появі гравця і ще раз у кожній новій кімнаті:
--    костюми предметів можуть перекрити зачіску чи одяг зі скіна.
------------------------------------------------------------
function applyHair(player)
    local cfg = CHARACTERS[player:GetPlayerType()]
    if not cfg then return end
    if cfg.hair and cfg.hair ~= -1 then player:AddNullCostume(cfg.hair) end
    local itemConfig = Isaac.GetItemConfig()
    for _, id in ipairs(cfg.hideCostumes or {}) do
        if player:HasCollectible(id) then
            player:RemoveCostume(itemConfig:GetCollectible(id))
        end
    end
end

mod:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, function(_, player)
    applyHair(player)
end)

mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
    for i = 0, game:GetNumPlayers() - 1 do
        applyHair(Isaac.GetPlayer(i))
    end
end)

------------------------------------------------------------
-- 6. Стати (вдача, урон)
------------------------------------------------------------
mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, function(_, player, flag)
    local cfg = CHARACTERS[player:GetPlayerType()]
    if not cfg then return end
    if flag == CacheFlag.CACHE_LUCK and cfg.luck then
        player.Luck = player.Luck + cfg.luck
    elseif flag == CacheFlag.CACHE_DAMAGE then
        if cfg.damageAdd then player.Damage = player.Damage + cfg.damageAdd end
        if cfg.damageMult then player.Damage = player.Damage * cfg.damageMult end
    end
end)

------------------------------------------------------------
-- 7. Електричні сльози (Венелопа)
--    Кожна сльоза з шансом 20% (+5% за кожне очко вдачі, максимум 50%)
--    стає "суперзарядженою": при влучанні б'є ціль на 1.5x урону
--    і вдаряє струмом усіх ворогів у радіусі 160 на 0.8x урону.
------------------------------------------------------------
local ELECTRIC = {
    radius       = 160,
    baseChance   = 0.20,
    luckChance   = 0.05,
    maxChance    = 0.50,
    hitMult      = 1.5,
    chainMult    = 0.8,
    colorNormal  = Color(0.3, 0.9, 0.7, 1, 0.1, 0.4, 0.3),
    colorSuper   = Color(0.8, 1.0, 1.0, 1, 0.5, 0.8, 1.0),
    colorShock   = Color(0.5, 1.2, 1.5, 1, 0.4, 0.8, 1.0),
    -- на випадок, якщо якоїсь константи нема в цій версії гри
    damageFlag   = DamageFlag.DAMAGE_ELECTRIC or 0,
    ignoreArmor  = DamageFlag.DAMAGE_IGNORE_ARMOR or 0,
    sound        = SoundEffect.SOUND_STATIC or SoundEffect.SOUND_REDLIGHTNING_ZAP,
}
local sfx = SFXManager()

local function electricOwner(tear)
    local player = tear.SpawnerEntity and tear.SpawnerEntity:ToPlayer()
    if not player then return nil end
    local cfg = CHARACTERS[player:GetPlayerType()]
    if cfg and cfg.electricTears then return player end
    return nil
end

mod:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, function(_, tear)
    local player = electricOwner(tear)
    if not player then return end
    local chance = math.min(ELECTRIC.maxChance,
        ELECTRIC.baseChance + math.max(0, player.Luck) * ELECTRIC.luckChance)
    local data = tear:GetData()
    if tear:GetDropRNG():RandomFloat() < chance then
        tear.Color = ELECTRIC.colorSuper
        tear.Scale = tear.Scale * 1.3
        data.PrincessSuperCharged = true
    else
        tear.Color = ELECTRIC.colorNormal
        data.PrincessSuperCharged = false
    end
end)

mod:AddCallback(ModCallbacks.MC_PRE_TEAR_COLLISION, function(_, tear, collider)
    local npc = collider:ToNPC()
    if not npc or not npc:IsVulnerableEnemy() then return end
    local data = tear:GetData()
    if not data.PrincessSuperCharged then return end
    local player = electricOwner(tear)
    if not player then return end
    data.PrincessSuperCharged = false -- пробивні сльози розряджаються один раз

    local ref = EntityRef(tear)
    npc:SetColor(ELECTRIC.colorShock, 10, 3, true, true)
    npc:TakeDamage(player.Damage * ELECTRIC.hitMult,
        ELECTRIC.damageFlag | ELECTRIC.ignoreArmor, ref, 0)
    if ELECTRIC.sound then sfx:Play(ELECTRIC.sound, 1, 0, false, 1.2) end

    local hitHash = GetPtrHash(npc)
    for _, enemy in ipairs(Isaac.FindInRadius(npc.Position, ELECTRIC.radius, EntityPartition.ENEMY)) do
        if enemy:Exists() and GetPtrHash(enemy) ~= hitHash and enemy:IsVulnerableEnemy() then
            enemy:SetColor(ELECTRIC.colorShock, 10, 3, true, true)
            enemy:TakeDamage(player.Damage * ELECTRIC.chainMult, ELECTRIC.damageFlag, ref, 0)
        end
    end
end)

------------------------------------------------------------
-- 8. Отруйне яблуко (артефакт, його можна знайти в грі): усі сльози отруйні
------------------------------------------------------------
if ITEM.POISON_APPLE ~= -1 then
    local APPLE_COLOR = Color(0.5, 1.0, 0.4, 1, 0.1, 0.3, 0.0)
    mod:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, function(_, tear)
        local player = tear.SpawnerEntity and tear.SpawnerEntity:ToPlayer()
        if not player or not player:HasCollectible(ITEM.POISON_APPLE) then return end
        if tear.AddTearFlags then
            tear:AddTearFlags(TearFlags.TEAR_POISON)
        else
            tear.TearFlags = tear.TearFlags | TearFlags.TEAR_POISON
        end
        tear.Color = APPLE_COLOR
    end)
end

-- Іконки на постаменті (items.xml сам їх не підставляє в цій збірці гри)
local ICONS = {}
if ITEM.POISON_APPLE ~= -1 then ICONS[ITEM.POISON_APPLE] = "gfx/items/collectibles/poisoned_apple.png" end
if ITEM.OLAF  ~= -1 then ICONS[ITEM.OLAF]  = "gfx/items/collectibles/olaf.png" end
if ITEM.MUSHU ~= -1 then ICONS[ITEM.MUSHU] = "gfx/items/collectibles/mushu.png" end

mod:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE, function(_, pickup)
    local icon = ICONS[pickup.SubType]
    if not icon then return end
    local data = pickup:GetData()
    if data.iconSet then return end
    local sprite = pickup:GetSprite()
    sprite:ReplaceSpritesheet(1, icon)
    sprite:LoadGraphics()
    data.iconSet = true
end, PickupVariant.PICKUP_COLLECTIBLE)


------------------------------------------------------------
-- 9. Фамільяри: Олаф (льодяні сльози) і Му Шу (вогняні сльози)
--    anm2: resources/gfx/characters/olaf.anm2, mushu.anm2
--    спрайти: resources/gfx/characters/familiar/olaf.png, mushu.png
------------------------------------------------------------
local FAM = {
    OLAF  = Isaac.GetEntityVariantByName("Olaf Familiar"),
    MUSHU = Isaac.GetEntityVariantByName("Mushu Familiar"),
}
if FAM.OLAF  == -1 then Isaac.DebugString("[Princesses] Not found: familiar Olaf Familiar") end
if FAM.MUSHU == -1 then Isaac.DebugString("[Princesses] Not found: familiar Mushu Familiar") end

local FAMILIAR_FIRE_DELAY = 12 -- кадрів між пострілами

local FAMILIARS = {
    { item = ITEM.OLAF,  variant = FAM.OLAF,  flag = "TEAR_ICE",
      color = Color(0.7, 0.9, 1.0, 1, 0, 0.1, 0.3) },
    { item = ITEM.MUSHU, variant = FAM.MUSHU, flag = "TEAR_BURN",
      color = Color(1.0, 0.5, 0.2, 1, 0.3, 0, 0) },
}

-- Кількість фамільярів від предметів
mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, function(_, player, flag)
    if flag ~= CacheFlag.CACHE_FAMILIARS then return end
    local cfg = Isaac.GetItemConfig()
    for _, def in ipairs(FAMILIARS) do
        if def.item ~= -1 and def.variant ~= -1 then
            local n = player:GetCollectibleNum(def.item)
                    + player:GetEffects():GetCollectibleEffectNum(def.item)
            player:CheckFamiliar(def.variant, n, player:GetCollectibleRNG(def.item),
                cfg:GetCollectible(def.item))
        end
    end
end)

-- Анімації з anm2: Float / FloatShoot + Down / Up / Side.
-- Side намальований у один бік, другий дзеркалимо через FlipX.
local SIDE_FACES_RIGHT = true -- якщо в спрайті Side дивиться вліво, постав false

local function updateFamiliarAnim(fam, aim)
    local data = fam:GetData()
    local sprite = fam:GetSprite()

    local look = aim
    if aim:Length() <= 0.1 then look = fam.Velocity end -- не стріляємо: дивимось, куди йдемо
    if look:Length() > 0.5 then
        if math.abs(look.X) > math.abs(look.Y) then
            data.dir = "Side"
            data.left = look.X < 0
        else
            data.dir = look.Y < 0 and "Up" or "Down"
        end
    end

    local dir = data.dir or "Down"
    local name = (aim:Length() > 0.1 and "FloatShoot" or "Float") .. dir
    sprite.FlipX = (dir == "Side") and (data.left == SIDE_FACES_RIGHT) or false
    if sprite:GetAnimation() ~= name then sprite:Play(name, false) end
end

for _, def in ipairs(FAMILIARS) do
    if def.item ~= -1 and def.variant ~= -1 then
        mod:AddCallback(ModCallbacks.MC_FAMILIAR_INIT, function(_, fam)
            fam:AddToFollowers()
        end, def.variant)

        mod:AddCallback(ModCallbacks.MC_FAMILIAR_UPDATE, function(_, fam)
            fam:FollowParent()

            local aim = fam.Player:GetShootingInput()
            updateFamiliarAnim(fam, aim)

            if fam.FireCooldown > 0 then fam.FireCooldown = fam.FireCooldown - 1 end
            if aim:Length() > 0.1 and fam.FireCooldown <= 0 then
                local tear = fam:FireProjectile(aim:Normalized())
                fam.FireCooldown = FAMILIAR_FIRE_DELAY
                if tear then
                    local f = TearFlags[def.flag]
                    if f then
                        if tear.AddTearFlags then tear:AddTearFlags(f)
                        else tear.TearFlags = tear.TearFlags | f end
                    end
                    tear.Color = def.color
                end
            end
        end, def.variant)
    end
end
