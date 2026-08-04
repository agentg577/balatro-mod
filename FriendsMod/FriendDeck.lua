--- Friend Deck  -  Stage 1
--- A Steamodded mod. Registers atlases, the Friend Deck, the Skateboard tarot,
--- and 4 Jokers (Paris, Roger, Tomas, SS Simmons).
--- Everything here is written for the SMODS 1.0 API.
---
--- NOTE: I can't run Balatro, so if something errors on load, copy the red error
--- text from the game (or the terminal/Lovely window) and send it over.

----------------------------------------------------------------------
-- OPTIONAL FEATURES  (must be enabled or some effects silently no-op)
-- retrigger_joker: required by Group Leader and Night Out.
----------------------------------------------------------------------
SMODS.current_mod.optional_features = function()
    return {
        retrigger_joker = true,
    }
end

----------------------------------------------------------------------
-- ATLASES  (your art goes here; see the sprite spec I gave you)
----------------------------------------------------------------------

-- Joker art. One sheet, cells are 71x95 (1x) / 142x190 (2x).
SMODS.Atlas({
    key = "friend_jokers",
    path = "placeholder.png",   -- TEMP borrowed placeholder; swap to friend_jokers.png later
    px = 71,
    py = 95,
})

-- Skateboard tarot art. Single cell.
SMODS.Atlas({
    key = "friend_tarot",
    path = "placeholder.png",   -- TEMP borrowed placeholder
    px = 71,
    py = 95,
})

-- Friend Deck card-back art. Single cell.
SMODS.Atlas({
    key = "friend_back",
    path = "placeholder.png",   -- TEMP borrowed placeholder
    px = 71,
    py = 95,
})

----------------------------------------------------------------------
-- FRIEND DECK
-- "All modded cards have x2 chance to appear."
-- Sets a flag when this deck is active; the 2x pool weighting is applied
-- in the pool hook near the bottom of this file.
----------------------------------------------------------------------

SMODS.Back({
    key = "friend",
    atlas = "friend_back",
    pos = { x = 5, y = 0 },
    config = {},
    loc_txt = {
        name = "Friend Deck",
        text = {
            "Modded cards are",
            "{C:attention}2X{} more likely to appear",
        },
    },
    apply = function(self, back)
        -- Marker the pool hook reads. Nothing else needed here.
        G.GAME.friend_deck_active = true
    end,
})

----------------------------------------------------------------------
-- SKATEBOARD TAROT
-- "Makes 1 card a trick card. Trick cards have 50% chance to retrigger."
-- Implemented as a custom seal-like sticker on the card. The retrigger
-- itself lives on each affected card via the 'repetition' context below.
----------------------------------------------------------------------

SMODS.Consumable({
    key = "skateboard",
    set = "Tarot",
    atlas = "friend_tarot",
    pos = { x = 2, y = 0 },
    cost = 3,
    config = { max_highlighted = 1 },
    loc_txt = {
        name = "Skateboard",
        text = {
            "Turn {C:attention}1{} selected card",
            "into a {C:legendary}trick card{}",
            "{C:inactive}(50% chance to retrigger)",
        },
    },
    can_use = function(self, card)
        return #G.hand.highlighted == 1
    end,
    use = function(self, card, area, copier)
        local target = G.hand.highlighted[1]
        G.E_MANAGER:add_event(Event({
            func = function()
                target.ability.friend_trick = true  -- our custom marker
                target:juice_up()
                return true
            end,
        }))
    end,
})

-- Retrigger logic for trick cards lives in the HOOKS section at the bottom.

----------------------------------------------------------------------
-- JOKERS  (Stage 1)
----------------------------------------------------------------------

-- PARIS  (Common)  -  +10 Mult for each played Heart or Club
SMODS.Joker({
    key = "paris",
    loc_txt = {
        name = "Paris",
        text = {
            "{C:mult}+#1#{} Mult for each played",
            "{C:hearts}Heart{} or {C:clubs}Club{} card",
        },
    },
    config = { extra = { mult = 10 } },
    rarity = 1,
    cost = 5,
    atlas = "friend_jokers",
    pos = { x = 1, y = 1 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.mult } }
    end,
    calculate = function(self, card, context)
        if context.individual and context.cardarea == G.play then
            local c = context.other_card
            if c:is_suit("Hearts") or c:is_suit("Clubs") then
                return {
                    mult = card.ability.extra.mult,
                    card = card,
                }
            end
        end
    end,
})

-- ROGER  (Common)  -  +$1 after each discard; all booster packs are free
SMODS.Joker({
    key = "roger",
    loc_txt = {
        name = "Roger",
        text = {
            "{C:money}+$#1#{} after each discard",
            "All {C:attention}Booster Packs{}",
            "in the shop are {C:money}free{}",
        },
    },
    config = { extra = { dollars = 1 } },
    rarity = 1,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 3, y = 1 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.dollars } }
    end,
    calculate = function(self, card, context)
        -- Fires once per discard action.
        if context.pre_discard and not context.blueprint then
            return {
                dollars = card.ability.extra.dollars,
                card = card,
            }
        end
    end,
    -- Free packs is a shop-generation effect, handled in the hook at the bottom.
})

-- TOMAS  (Uncommon)  -  +1 Mult every hand (permanent). Sells for the Mult earned.
SMODS.Joker({
    key = "tomas",
    loc_txt = {
        name = "Tomas",
        text = {
            "This Joker gains {C:mult}+#1#{} Mult",
            "every hand played",
            "{C:inactive}(Currently {C:mult}+#2#{C:inactive} Mult)",
            "{C:attention}Sells{} for its total Mult",
        },
    },
    config = { extra = { mult_gain = 1, mult = 0 } },
    rarity = 2,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 1, y = 0 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.mult_gain, card.ability.extra.mult } }
    end,
    calculate = function(self, card, context)
        -- Apply the accumulated mult when scoring.
        if context.joker_main then
            if card.ability.extra.mult > 0 then
                return {
                    mult = card.ability.extra.mult,
                    card = card,
                }
            end
        end
        -- Grow by +1 once per hand played (after scoring).
        if context.after and not context.blueprint then
            card.ability.extra.mult = card.ability.extra.mult + card.ability.extra.mult_gain
            -- Keep the joker's sell value in sync with the mult it has earned.
            card.sell_cost = card.ability.extra.mult
            return {
                message = localize('k_upgrade_ex'),
                colour = G.C.MULT,
                card = card,
            }
        end
    end,
})

-- SS SIMMONS  (Uncommon)  -  Permanently turn all played cards into 9s.
--                            If the played hand has five 9s, +88 Mult.
SMODS.Joker({
    key = "ss_simmons",
    loc_txt = {
        name = "SS Simmons",
        text = {
            "Played cards permanently",
            "become {C:attention}9s{}",
            "If a hand has {C:attention}five 9s{},",
            "{C:mult}+#1#{} Mult",
        },
    },
    config = { extra = { mult = 88 } },
    rarity = 2,
    cost = 7,
    atlas = "friend_jokers",
    pos = { x = 0, y = 0 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.mult } }
    end,
    calculate = function(self, card, context)
        -- Permanently convert each played card to a 9 (rank only).
        if context.before and not context.blueprint then
            for _, c in ipairs(context.full_hand) do
                if c:get_id() ~= 9 then
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            assert(SMODS.change_base(c, nil, '9'))
                            c:juice_up()
                            return true
                        end,
                    }))
                end
            end
        end
        -- Count 9s after conversion; five of them => +88 Mult.
        if context.joker_main then
            local nines = 0
            for _, c in ipairs(context.scoring_hand or {}) do
                if c:get_id() == 9 then nines = nines + 1 end
            end
            if nines >= 5 then
                return {
                    mult = card.ability.extra.mult,
                    card = card,
                }
            end
        end
    end,
})

----------------------------------------------------------------------
-- JOKERS  (Stage 2)
----------------------------------------------------------------------

-- The 7 "people" jokers Night Out cares about.
local PERSON_KEYS = {
    ["j_friend_grant"]   = true,
    ["j_friend_zander"]  = true,
    ["j_friend_camelia"] = true,
    ["j_friend_roger"]   = true,
    ["j_friend_maddox"]  = true,
    ["j_friend_oliver"]  = true,
    ["j_friend_tomas"]   = true,
}

-- OLIVER  (Common)  -  Play a High Card hand -> create a Skateboard tarot
SMODS.Joker({
    key = "oliver",
    loc_txt = {
        name = "Oliver",
        text = {
            "If played hand is a",
            "{C:attention}High Card{}, create a",
            "{C:tarot}Skateboard{} Tarot",
            "{C:inactive}(Must have room)",
        },
    },
    config = { extra = {} },
    rarity = 1,
    cost = 5,
    atlas = "friend_jokers",
    pos = { x = 2, y = 0 },
    calculate = function(self, card, context)
        if context.before and not context.blueprint then
            -- context.scoring_name is the poker-hand name in current SMODS.
            if context.scoring_name == 'High Card' then
                if #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit then
                    G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            local c = create_card('Tarot', G.consumeables, nil, nil, nil, nil, 'c_friend_skateboard')
                            c:add_to_deck()
                            G.consumeables:emplace(c)
                            G.GAME.consumeable_buffer = 0
                            return true
                        end,
                    }))
                    return { message = "Skateboard!", colour = G.C.PURPLE, card = card }
                end
            end
        end
    end,
})

-- VINTAGE  (Uncommon)  -  Each Lucky card hit -> gain a Negative Magician
-- NOTE(test): the lucky-hit detection hook is version-sensitive. If this doesn't
-- fire, tell me your Steamodded version and I'll switch the detection method.
SMODS.Joker({
    key = "vintage",
    loc_txt = {
        name = "Vintage",
        text = {
            "When a {C:attention}Lucky{} card",
            "triggers, create a",
            "{C:dark_edition}Negative{} {C:tarot}Magician{}",
        },
    },
    config = { extra = {} },
    rarity = 2,
    cost = 7,
    atlas = "friend_jokers",
    pos = { x = 3, y = 0 },
    calculate = function(self, card, context)
        if context.individual and context.cardarea == G.play and not context.blueprint then
            local c = context.other_card
            if c and c.lucky_trigger then
                if #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit then
                    G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            local mag = create_card('Tarot', G.consumeables, nil, nil, nil, nil, 'c_magician')
                            mag:set_edition({ negative = true }, true)
                            mag:add_to_deck()
                            G.consumeables:emplace(mag)
                            G.GAME.consumeable_buffer = 0
                            return true
                        end,
                    }))
                    return { message = "Vintage!", colour = G.C.PURPLE, card = card }
                end
            end
        end
    end,
})

-- MADDOX  (Uncommon)  -  Each Magician used -> permanent +x0.1 Mult
SMODS.Joker({
    key = "maddox",
    loc_txt = {
        name = "Maddox",
        text = {
            "Gains {X:mult,C:white}X#1#{} Mult for each",
            "{C:tarot}The Magician{} used",
            "{C:inactive}(Currently {X:mult,C:white}X#2#{C:inactive} Mult)",
        },
    },
    config = { extra = { gain = 0.1, xmult = 1 } },
    rarity = 2,
    cost = 7,
    atlas = "friend_jokers",
    pos = { x = 4, y = 0 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.gain, card.ability.extra.xmult } }
    end,
    calculate = function(self, card, context)
        if context.using_consumeable and not context.blueprint then
            if context.consumeable and context.consumeable.config.center.key == 'c_magician' then
                card.ability.extra.xmult = card.ability.extra.xmult + card.ability.extra.gain
                return {
                    message = localize('k_upgrade_ex'),
                    colour = G.C.MULT,
                    card = card,
                }
            end
        end
        if context.joker_main and card.ability.extra.xmult > 1 then
            return { xmult = card.ability.extra.xmult, card = card }
        end
    end,
})

-- GROUP LEADER  (Rare)  -  If leftmost, retrigger every Joker to its right once
-- NOTE(test): joker-retrigger uses SMODS context.retrigger_joker_check.
SMODS.Joker({
    key = "group_leader",
    loc_txt = {
        name = "Group Leader",
        text = {
            "If this is your {C:attention}leftmost{} Joker,",
            "{C:attention}retrigger{} each Joker to",
            "its {C:attention}right{} once",
        },
    },
    config = { extra = {} },
    rarity = 3,
    cost = 8,
    atlas = "friend_jokers",
    pos = { x = 0, y = 1 },
    calculate = function(self, card, context)
        if context.retrigger_joker_check and not context.retrigger_joker then
            local other = context.other_card
            if other and other ~= card and G.jokers.cards[1] == card then
                return { repetitions = 1, card = card }
            end
        end
    end,
})

-- NIGHT OUT  (Rare)  -  People jokers retrigger twice, toggling each ante
SMODS.Joker({
    key = "night_out",
    loc_txt = {
        name = "Night Out",
        text = {
            "Every other {C:attention}Ante{},",
            "{C:attention}person{} Jokers",
            "{C:attention}retrigger twice{}",
            "{C:inactive}(Simmons, Tomas, Oliver, Maddox,",
            "{C:inactive}Roger, Camelia, Zander, Grant)",
        },
    },
    config = { extra = { reps = 2 } },
    rarity = 3,
    cost = 8,
    atlas = "friend_jokers",
    pos = { x = 2, y = 1 },
    calculate = function(self, card, context)
        if context.retrigger_joker_check and not context.retrigger_joker then
            local other = context.other_card
            local active = (G.GAME.round_resets.ante % 2) == 1  -- toggles each ante
            if active and other and other ~= card
               and other.config and other.config.center
               and PERSON_KEYS[other.config.center.key] then
                return { repetitions = card.ability.extra.reps, card = card }
            end
        end
    end,
})

-- WEED  (Uncommon)  -  On blind select, convert all hands but 1 into discards.
--                      X4.2 Mult on the final hand of the round.
SMODS.Joker({
    key = "weed",
    loc_txt = {
        name = "Weed",
        text = {
            "When {C:attention}Blind{} is selected,",
            "all {C:attention}Hands{} but 1 become {C:red}Discards{}",
            "{X:mult,C:white}X#1#{} Mult on the",
            "{C:attention}final hand{} of the round",
        },
    },
    config = { extra = { xmult = 4.2 } },
    rarity = 2,
    cost = 7,
    atlas = "friend_jokers",
    pos = { x = 4, y = 1 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.xmult } }
    end,
    calculate = function(self, card, context)
        if context.setting_blind and not context.blueprint then
            local hands = G.GAME.current_round.hands_left
            if hands and hands > 1 then
                local extra = hands - 1
                G.GAME.current_round.hands_left = 1
                G.GAME.current_round.discards_left = G.GAME.current_round.discards_left + extra
                G.E_MANAGER:add_event(Event({
                    func = function()
                        if G.hand then G.hand:update_ui() end
                        return true
                    end,
                }))
                return { message = "One shot!", colour = G.C.GREEN, card = card }
            end
        end
        -- Final hand of the round -> X4.2. With Weed active there's only 1 hand,
        -- so this is effectively always the closing hand.
        if context.joker_main and (G.GAME.current_round.hands_left or 0) <= 0 then
            return { xmult = card.ability.extra.xmult, card = card }
        end
    end,
})

-- UBER  (Common)  -  Each face card played is shuffled back into the deck
-- NOTE(test): returning cards to the draw pile is engine-sensitive; verify.
SMODS.Joker({
    key = "uber",
    loc_txt = {
        name = "Uber",
        text = {
            "Each {C:attention}face card{} played is",
            "{C:attention}shuffled{} back into your deck",
        },
    },
    config = { extra = {} },
    rarity = 1,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 0, y = 2 },
    calculate = function(self, card, context)
        if context.after and not context.blueprint then
            for _, c in ipairs(context.full_hand or {}) do
                if c:is_face() then
                    local pc = c
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            pc.playing_card = pc.playing_card
                            draw_card(G.play, G.deck, 100, 'up', nil, pc)
                            G.deck:shuffle('uber' .. G.GAME.round)
                            return true
                        end,
                    }))
                end
            end
            return { message = "Uber!", colour = G.C.BLUE, card = card }
        end
    end,
})

-- CAMELIA  (Legendary)  -  Each played Queen gains Polychrome; X2 per scored Queen
SMODS.Joker({
    key = "camelia",
    loc_txt = {
        name = "Camelia",
        text = {
            "Each played {C:attention}Queen{}",
            "gains {C:dark_edition}Polychrome{}",
            "{X:mult,C:white}X2{} Mult for each",
            "scored {C:attention}Queen{}",
        },
    },
    config = { extra = { xmult_per = 2 } },
    rarity = 4, -- Legendary
    cost = 20,
    atlas = "friend_jokers",
    pos = { x = 1, y = 2 },
    soul_pos = { x = 1, y = 2 },
    calculate = function(self, card, context)
        if context.before and not context.blueprint then
            for _, c in ipairs(context.scoring_hand or {}) do
                if c:get_id() == 12 and not (c.edition and c.edition.polychrome) then
                    local cc = c
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            cc:set_edition({ polychrome = true }, true)
                            return true
                        end,
                    }))
                end
            end
        end
        if context.joker_main then
            local q = 0
            for _, c in ipairs(context.scoring_hand or {}) do
                if c:get_id() == 12 then q = q + 1 end
            end
            if q > 0 then
                return { xmult = card.ability.extra.xmult_per ^ q, card = card }
            end
        end
    end,
})

-- ZANDER  (Legendary)  -  Play exactly 1 card: each held card scores base Chips
--                         and gives X1.5 Mult (multiplicative per held card).
SMODS.Joker({
    key = "zander",
    loc_txt = {
        name = "Zander",
        text = {
            "If played hand is exactly",
            "{C:attention}1 card{}, each card held",
            "in hand gives its {C:chips}base Chips{}",
            "and {X:mult,C:white}X1.5{} Mult",
        },
    },
    config = { extra = { xmult = 1.5 } },
    rarity = 4, -- Legendary
    cost = 20,
    atlas = "friend_jokers",
    pos = { x = 2, y = 2 },
    soul_pos = { x = 2, y = 2 },
    calculate = function(self, card, context)
        if context.joker_main and #context.full_hand == 1 then
            local held = (G.hand and G.hand.cards) or {}
            local chips = 0
            for _, c in ipairs(held) do
                chips = chips + (c.base and c.base.nominal or 0)
            end
            local xm = card.ability.extra.xmult ^ #held
            if #held > 0 then
                return { chips = chips, Xmult = xm, card = card }
            end
        end
    end,
})

-- GRANT  (Legendary)  -  Every 5 hands, copy 2 owned Jokers as Negative+Perishable
-- NOTE(test): perishable sticker + negative copy fields can vary by version.
SMODS.Joker({
    key = "grant",
    loc_txt = {
        name = "Grant",
        text = {
            "Every {C:attention}5{} hands played",
            "{C:inactive}(takes a nap){} create",
            "{C:dark_edition}Negative{} {C:attention}Perishable{} copies",
            "of {C:attention}2{} owned Jokers",
            "{C:inactive}(#1#/5 hands)",
        },
    },
    config = { extra = { hands = 0, trigger = 5, copies = 2 } },
    rarity = 4, -- Legendary
    cost = 20,
    atlas = "friend_jokers",
    pos = { x = 3, y = 2 },
    soul_pos = { x = 3, y = 2 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.hands } }
    end,
    calculate = function(self, card, context)
        if context.after and not context.blueprint then
            card.ability.extra.hands = card.ability.extra.hands + 1
            if card.ability.extra.hands >= card.ability.extra.trigger then
                card.ability.extra.hands = 0
                -- gather eligible owned jokers (exclude Grant itself)
                local pool = {}
                for _, j in ipairs(G.jokers.cards) do
                    if j ~= card and j.config and j.config.center
                       and not j.ability.eternal then
                        pool[#pool + 1] = j
                    end
                end
                for i = 1, card.ability.extra.copies do
                    if #pool > 0 then
                        local src = pseudorandom_element(pool, pseudoseed('grant'))
                        G.E_MANAGER:add_event(Event({
                            func = function()
                                local copy = copy_card(src, nil, nil, nil, src.edition and src.edition.negative)
                                copy:set_edition({ negative = true }, true)
                                copy.ability.perishable = true
                                copy.perishable = true
                                copy.ability.perish_tally = copy.ability.perish_tally or 5
                                copy:add_to_deck()
                                G.jokers:emplace(copy)
                                return true
                            end,
                        }))
                    end
                end
                return { message = "Nap over!", colour = G.C.PURPLE, card = card }
            end
        end
    end,
})

----------------------------------------------------------------------
-- HOOKS
----------------------------------------------------------------------

-- (1) Trick-card 50% retrigger.
-- We wrap Card:calculate_repetitions-style behavior by injecting into the
-- global SMODS repetition pass. Trick cards carry ability.friend_trick.
local orig_get_reps = SMODS.calculate_repetitions
if orig_get_reps then
    function SMODS.calculate_repetitions(card, context, reps)
        reps = orig_get_reps(card, context, reps)
        if card.ability and card.ability.friend_trick then
            if pseudorandom('friend_trick') < 0.5 then
                reps[#reps + 1] = {
                    repetitions = 1,
                    card = card,
                    message = "Trick!",
                    colour = G.C.SECONDARY_SET.Spectral or G.C.PURPLE,
                }
            end
        end
        return reps
    end
end

-- (2) Roger: free booster packs.
-- Override Card:set_cost so any Booster costs 0 while Roger is owned.
local ref_set_cost = Card.set_cost
function Card:set_cost()
    ref_set_cost(self)
    if self.ability and self.ability.set == 'Booster' and G.jokers and G.jokers.cards then
        for _, j in ipairs(G.jokers.cards) do
            if j.config and j.config.center and j.config.center.key == 'j_friend_roger' then
                self.cost = 0
                self.extra_cost = 0
                break
            end
        end
    end
end

-- (3) Friend Deck: 2x appearance for modded cards.
-- Doubles the weight of any center whose mod is a loaded SMODS mod when the
-- Friend Deck flag is set. Applied during pool creation.
local orig_poll = get_current_pool
if orig_poll then
    function get_current_pool(_type, _rarity, _legendary, _append)
        local pool, key = orig_poll(_type, _rarity, _legendary, _append)
        if G.GAME and G.GAME.friend_deck_active then
            local boosted = {}
            for _, v in ipairs(pool) do
                boosted[#boosted + 1] = v
                -- If this center is modded (not vanilla), add it a second time
                -- to roughly double its odds.
                local center = G.P_CENTERS[v]
                if center and center.mod and center.mod.id then
                    boosted[#boosted + 1] = v
                end
            end
            return boosted, key
        end
        return pool, key
    end
end
