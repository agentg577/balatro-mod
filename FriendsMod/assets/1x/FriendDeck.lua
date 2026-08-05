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
    path = "friend_jokers.png",
    px = 71,
    py = 95,
})

-- Skateboard tarot art. Single cell.
SMODS.Atlas({
    key = "friend_tarot",
    path = "friend_jokers.png",
    px = 71,
    py = 95,
})

-- Friend Deck card-back art. Single cell.
SMODS.Atlas({
    key = "friend_back",
    path = "friend_jokers.png",
    px = 71,
    py = 95,
})

-- Trick Seal art (transparent stamp drawn on the card). Placeholder skateboard.
SMODS.Atlas({
    key = "friend_seals",
    path = "friend_seals.png",  -- swap for your own 71x95 transparent skateboard stamp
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
    pos = { x = 7, y = 2 },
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
-- LEGEND DECK
-- Start each run with one random modded Legendary (Camelia/Zander/Grant).
----------------------------------------------------------------------
SMODS.Back({
    key = "legend",
    atlas = "friend_back",
    pos = { x = 8, y = 2 },
    config = {},
    loc_txt = {
        name = "Legend Deck",
        text = {
            "Start each run with a random",
            "{C:legendary}Friend Legendary{} Joker",
            "{C:inactive}(Camelia, Zander, or Grant)",
        },
    },
    apply = function(self, back)
        G.E_MANAGER:add_event(Event({
            func = function()
                if not G.jokers then return false end          -- wait until jokers area exists
                if G.GAME.legend_deck_done then return true end -- only once per run
                G.GAME.legend_deck_done = true
                local legs = { 'j_friend_camelia', 'j_friend_zander', 'j_friend_grant' }
                local key = pseudorandom_element(legs, pseudoseed('legend_deck'))
                local j = create_card('Joker', G.jokers, nil, 'Legendary', nil, nil, key)
                j:add_to_deck()
                G.jokers:emplace(j)
                return true
            end,
        }))
    end,
})

----------------------------------------------------------------------
-- TRICK SEAL  (the visual + tooltip for "trick cards")
-- Applied by the Skateboard tarot. 1-in-4 chance to retrigger when scored.
----------------------------------------------------------------------

SMODS.Seal({
    key = "trick",
    atlas = "friend_seals",
    pos = { x = 0, y = 0 },
    badge_colour = HEX("9640DC"),
    loc_txt = {
        label = "Trick Seal",
        name = "Trick Seal",
        text = {
            "{C:green}1 in 4{} chance to",
            "{C:attention}retrigger{} this card",
        },
    },
    calculate = function(self, card, context)
        if context.repetition and context.cardarea == G.play then
            if pseudorandom('friend_trick') < 0.25 then
                return {
                    repetitions = 1,
                    card = card,
                    message = localize('k_again_ex'),
                }
            end
        end
    end,
})

----------------------------------------------------------------------
-- SKATEBOARD TAROT
-- "Makes 1 selected card a trick card (applies the Trick Seal)."
----------------------------------------------------------------------

SMODS.Consumable({
    key = "skateboard",
    set = "Tarot",
    atlas = "friend_tarot",
    pos = { x = 6, y = 2 },
    cost = 3,
    config = { max_highlighted = 1 },
    loc_txt = {
        name = "Skateboard",
        text = {
            "Add a {C:attention}Trick Seal{} to",
            "{C:attention}1{} selected card",
            "{C:inactive}(1 in 4 to retrigger)",
        },
    },
    can_use = function(self, card)
        return G.hand and #G.hand.highlighted == 1
    end,
    use = function(self, card, area, copier)
        local target = G.hand.highlighted[1]
        G.E_MANAGER:add_event(Event({
            func = function()
                target:set_seal("friend_trick", nil, true)
                target:juice_up()
                return true
            end,
        }))
    end,
})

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
    pos = { x = 7, y = 0 },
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
    pos = { x = 2, y = 0 },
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
    pos = { x = 5, y = 0 },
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
    ["j_friend_viktoria"] = true,
    ["j_friend_kuze"]    = true,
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
    pos = { x = 1, y = 0 },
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
    pos = { x = 4, y = 0 },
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
    pos = { x = 3, y = 0 },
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
            return { x_mult = card.ability.extra.xmult, card = card }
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
    pos = { x = 6, y = 0 },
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
            "{C:inactive}(Simmons, Tomas, Oliver, Maddox, Roger,",
            "{C:inactive}Camelia, Zander, Grant, Viktoria, Kuze)",
        },
    },
    config = { extra = { reps = 2 } },
    rarity = 3,
    cost = 8,
    atlas = "friend_jokers",
    pos = { x = 8, y = 0 },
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
    pos = { x = 1, y = 1 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.xmult } }
    end,
    calculate = function(self, card, context)
        if context.setting_blind and not context.blueprint then
            local cr = G.GAME and G.GAME.current_round
            if cr and cr.hands_left and cr.hands_left > 1 then
                local extra = cr.hands_left - 1
                cr.hands_left = 1
                cr.discards_left = (cr.discards_left or 0) + extra
                -- Do NOT return a scoring table here (setting_blind isn't a
                -- scoring context; returning one can crash). Just juice + refresh.
                G.E_MANAGER:add_event(Event({
                    func = function()
                        card:juice_up()
                        if G.hand and G.hand.update_ui then G.hand:update_ui() end
                        return true
                    end,
                }))
            end
            return
        end
        -- Weed forces a single hand, so the hand you play is the final one.
        if context.joker_main and ((G.GAME.current_round.hands_left or 1) <= 1) then
            return { x_mult = card.ability.extra.xmult, card = card }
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
    pos = { x = 0, y = 1 },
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

-- CAMELIA  (Legendary)  -  Played Queens gain Polychrome; X1.5 per scored Queen;
--                          gains +1 Mult after each Ante.
SMODS.Joker({
    key = "camelia",
    loc_txt = {
        name = "Camelia",
        text = {
            "Each played {C:attention}Queen{} gains {C:dark_edition}Polychrome{}",
            "{X:mult,C:white}X#1#{} Mult for each scored {C:attention}Queen{}",
            "Gains {C:mult}+#2#{} Mult after each {C:attention}Ante{}",
            "{C:inactive}(Currently {C:mult}+#3#{C:inactive} Mult)",
        },
    },
    config = { extra = { xmult_per = 1.5, mult_gain = 1, mult = 0, last_ante = 1 } },
    rarity = 4, -- Legendary
    cost = 20,
    atlas = "friend_jokers",
    pos = { x = 2, y = 1 },
    soul_pos = { x = 2, y = 1 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.xmult_per, card.ability.extra.mult_gain, card.ability.extra.mult } }
    end,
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
        -- +1 Mult when the ante advances.
        if context.end_of_round and not context.blueprint and not context.repetition then
            local ante = (G.GAME.round_resets and G.GAME.round_resets.ante) or 1
            if ante > (card.ability.extra.last_ante or 1) then
                card.ability.extra.last_ante = ante
                card.ability.extra.mult = card.ability.extra.mult + card.ability.extra.mult_gain
                return { message = localize('k_upgrade_ex'), colour = G.C.MULT, card = card }
            end
        end
        if context.joker_main then
            local q = 0
            for _, c in ipairs(context.scoring_hand or {}) do
                if c:get_id() == 12 then q = q + 1 end
            end
            local ret = {}
            if card.ability.extra.mult > 0 then ret.mult = card.ability.extra.mult end
            if q > 0 then ret.x_mult = card.ability.extra.xmult_per ^ q end
            if ret.mult or ret.x_mult then ret.card = card; return ret end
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
    pos = { x = 3, y = 1 },
    soul_pos = { x = 3, y = 1 },
    calculate = function(self, card, context)
        if context.joker_main and #context.full_hand == 1 then
            local held = (G.hand and G.hand.cards) or {}
            local chips = 0
            for _, c in ipairs(held) do
                chips = chips + (c.base and c.base.nominal or 0)
            end
            local xm = card.ability.extra.xmult ^ #held
            if #held > 0 then
                return { chips = chips, x_mult = xm, card = card }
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
    pos = { x = 4, y = 1 },
    soul_pos = { x = 4, y = 1 },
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
-- JOKERS  (Stage 3 - the new batch)
----------------------------------------------------------------------

-- VIKTORIA  (Rare)  -  A scored Heart/Diamond whose immediate-left neighbor is
-- the opposite red suit contributes rank^1.3 as both Chips and Mult.
SMODS.Joker({
    key = "viktoria",
    loc_txt = {
        name = "Viktoria",
        text = {
            "Scored {C:hearts}Hearts{}/{C:diamonds}Diamonds{} give",
            "their {C:attention}rank^1.3{} as {C:chips}Chips{} and {C:mult}Mult{}",
            "if the card to their {C:attention}immediate left{}",
            "is the {C:attention}opposite{} red suit",
        },
    },
    config = { extra = { pow = 1.3 } },
    rarity = 3,
    cost = 8,
    atlas = "friend_jokers",
    pos = { x = 5, y = 1 },
    calculate = function(self, card, context)
        if context.individual and context.cardarea == G.play and not context.blueprint then
            local c = context.other_card
            local sh = context.scoring_hand
            if not (c and sh) then return end
            local suit
            if c:is_suit("Hearts") then suit = "Hearts"
            elseif c:is_suit("Diamonds") then suit = "Diamonds" end
            if not suit then return end
            -- find c's index in the scoring hand
            local idx
            for i, v in ipairs(sh) do if v == c then idx = i break end end
            if not idx or idx < 2 then return end
            local left = sh[idx - 1]
            local opp = (suit == "Hearts") and "Diamonds" or "Hearts"
            if left and left:is_suit(opp) then
                local base = (c.base and c.base.nominal) or 0
                local val = math.floor(base ^ card.ability.extra.pow)
                return { chips = val, mult = val, card = card }
            end
        end
    end,
})

-- KUZE  (Rare)  -  First hand of the round: if it's a Pair, bump the 2 paired
-- cards' rank by 1, destroy the lowest card in hand, and upgrade Zander to X2.
SMODS.Joker({
    key = "kuze",
    loc_txt = {
        name = "Kuze",
        text = {
            "{C:attention}First hand{} each round:",
            "if a {C:attention}Pair{}, raise the 2 paired",
            "cards' rank by {C:attention}1{} and destroy the",
            "{C:attention}lowest{} card in hand",
            "{C:inactive}Upgrades {C:legendary}Zander{C:inactive} to {X:mult,C:white}X2{}",
        },
    },
    config = { extra = { used_this_round = false } },
    rarity = 3,
    cost = 8,
    atlas = "friend_jokers",
    pos = { x = 6, y = 1 },
    calculate = function(self, card, context)
        if context.after and not context.blueprint
           and not card.ability.extra.used_this_round
           and context.scoring_name == 'Pair' then
            card.ability.extra.used_this_round = true
            -- bump the two paired (scoring) cards by one rank
            for _, c in ipairs(context.scoring_hand or {}) do
                local cc = c
                G.E_MANAGER:add_event(Event({
                    func = function()
                        cc:juice_up()
                        assert(SMODS.modify_rank(cc, 1))
                        return true
                    end,
                }))
            end
            -- destroy the lowest-rank card held in hand
            if G.hand and #G.hand.cards > 0 then
                local low
                for _, c in ipairs(G.hand.cards) do
                    if not low or (c:get_id() < low:get_id()) then low = c end
                end
                if low then
                    local target = low
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            target:start_dissolve()
                            return true
                        end,
                    }))
                end
            end
            -- upgrade any owned Zander to X2
            for _, j in ipairs(G.jokers.cards) do
                if j.config and j.config.center and j.config.center.key == 'j_friend_zander' then
                    j.ability.extra.xmult = 2
                end
            end
            return { message = "Fixed!", colour = G.C.RED, card = card }
        end
    end,
})

-- GROUP JANITOR  (Uncommon)  -  When a card is destroyed, earn its base Chips as $
SMODS.Joker({
    key = "group_janitor",
    loc_txt = {
        name = "Group Janitor",
        text = {
            "When a card is {C:attention}destroyed{},",
            "earn its base {C:chips}Chips{} as {C:money}$",
        },
    },
    config = { extra = {} },
    rarity = 2,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 7, y = 1 },
    calculate = function(self, card, context)
        if context.remove_playing_cards and not context.blueprint then
            local total = 0
            for _, c in ipairs(context.removed or {}) do
                total = total + ((c.base and c.base.nominal) or 0)
            end
            if total > 0 then
                return { dollars = total, card = card }
            end
        end
    end,
})

-- BASKETBALL PRACTICE  (Uncommon)  -  Scored 2s and 3s permanently gain a random
--                                     Enhancement and a random Seal.
SMODS.Joker({
    key = "basketball_practice",
    loc_txt = {
        name = "Basketball Practice",
        text = {
            "Scored {C:attention}2s{} and {C:attention}3s{} permanently",
            "gain a random {C:attention}Enhancement{}",
            "and a random {C:attention}Seal{}",
        },
    },
    config = { extra = {} },
    rarity = 2,
    cost = 7,
    atlas = "friend_jokers",
    pos = { x = 8, y = 1 },
    calculate = function(self, card, context)
        if context.after and not context.blueprint then
            for _, c in ipairs(context.scoring_hand or {}) do
                if c:get_id() == 2 or c:get_id() == 3 then
                    local cc = c
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            local enh = SMODS.poll_enhancement({ guaranteed = true, key = 'bball_enh' .. G.GAME.round })
                            if enh then cc:set_ability(G.P_CENTERS[enh], true) end
                            local seals = {}
                            for k, _ in pairs(G.P_SEALS) do seals[#seals + 1] = k end
                            if #seals > 0 then
                                cc:set_seal(pseudorandom_element(seals, pseudoseed('bball_seal')), true)
                            end
                            cc:juice_up()
                            return true
                        end,
                    }))
                end
            end
        end
    end,
})

-- MINOR  (Uncommon)  -  If total base Chips of played cards < 18, retrigger all
--                       played cards once.
SMODS.Joker({
    key = "minor",
    loc_txt = {
        name = "Minor",
        text = {
            "If total base {C:chips}Chips{} of played",
            "cards is less than {C:attention}18{},",
            "{C:attention}retrigger{} all played cards once",
        },
    },
    config = { extra = { threshold = 18 } },
    rarity = 2,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 0, y = 2 },
    calculate = function(self, card, context)
        if context.repetition and context.cardarea == G.play and not context.blueprint then
            local total = 0
            for _, c in ipairs(context.full_hand or {}) do
                total = total + ((c.base and c.base.nominal) or 0)
            end
            if total < card.ability.extra.threshold then
                return { repetitions = 1, card = context.other_card }
            end
        end
    end,
})

-- MALPRACTICE  (Uncommon)  -  If a played hand doesn't beat the Blind yet,
--                             1 in 2 to create a Planet of that hand. (Needs room)
SMODS.Joker({
    key = "malpractice",
    loc_txt = {
        name = "Malpractice",
        text = {
            "If a played hand does not",
            "{C:attention}defeat the Blind{}, {C:green}1 in 2{}",
            "to create a {C:planet}Planet{} of that hand",
            "{C:inactive}(Must have room)",
        },
    },
    config = { extra = { odds = 2 } },
    rarity = 2,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 1, y = 2 },
    calculate = function(self, card, context)
        if context.after and not context.blueprint then
            local beaten = G.GAME.chips and G.GAME.blind and (G.GAME.chips >= G.GAME.blind.chips)
            if not beaten and context.scoring_name then
                if pseudorandom('malpractice') < 1 / card.ability.extra.odds then
                    if #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit then
                        G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
                        local hand_name = context.scoring_name
                        G.E_MANAGER:add_event(Event({
                            func = function()
                                local planet_key
                                for k, v in pairs(G.P_CENTERS) do
                                    if v.set == 'Planet' and v.config and v.config.hand_type == hand_name then
                                        planet_key = k break
                                    end
                                end
                                if planet_key then
                                    local c = create_card('Planet', G.consumeables, nil, nil, nil, nil, planet_key)
                                    c:add_to_deck(); G.consumeables:emplace(c)
                                end
                                G.GAME.consumeable_buffer = 0
                                return true
                            end,
                        }))
                        return { message = "Malpractice!", colour = G.C.SECONDARY_SET.Planet, card = card }
                    end
                end
            end
        end
    end,
})

-- AMBER & BELLA  (Uncommon)  -  If the round-winning hand is a Full House,
--                               create a random Tarot and a random Spectral.
SMODS.Joker({
    key = "amber_bella",
    loc_txt = {
        name = "Amber & Bella",
        text = {
            "If the {C:attention}round-winning{} hand",
            "is a {C:attention}Full House{}, create a random",
            "{C:tarot}Tarot{} and random {C:spectral}Spectral{}",
            "{C:inactive}(Must have room)",
        },
    },
    config = { extra = {} },
    rarity = 2,
    cost = 7,
    atlas = "friend_jokers",
    pos = { x = 2, y = 2 },
    calculate = function(self, card, context)
        if context.after and not context.blueprint and context.scoring_name == 'Full House' then
            local wins = G.GAME.chips and G.GAME.blind and (G.GAME.chips >= G.GAME.blind.chips)
            if wins then
                for _, set in ipairs({ 'Tarot', 'Spectral' }) do
                    if #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit then
                        G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
                        local s = set
                        G.E_MANAGER:add_event(Event({
                            func = function()
                                local c = create_card(s, G.consumeables, nil, nil, nil, nil, nil, 'amberbella')
                                c:add_to_deck(); G.consumeables:emplace(c)
                                G.GAME.consumeable_buffer = 0
                                return true
                            end,
                        }))
                    end
                end
                return { message = "Sisters!", colour = G.C.PURPLE, card = card }
            end
        end
    end,
})

-- MACLOUB  (Common)  -  +12 Mult. (Also spawned Eternal by Croc Nivert.)
SMODS.Joker({
    key = "macloub",
    loc_txt = {
        name = "Macloub",
        text = { "{C:mult}+#1#{} Mult" },
    },
    config = { extra = { mult = 12 } },
    rarity = 1,
    cost = 4,
    atlas = "friend_jokers",
    pos = { x = 3, y = 2 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.mult } }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            return { mult = card.ability.extra.mult, card = card }
        end
    end,
})

-- DUPLEX  (Uncommon)  -  +50 Chips for each Mercury used this run
SMODS.Joker({
    key = "duplex",
    loc_txt = {
        name = "Duplex",
        text = {
            "Gains {C:chips}+#1#{} Chips for each",
            "{C:planet}Mercury{} used this run",
            "{C:inactive}(Currently {C:chips}+#2#{C:inactive} Chips)",
        },
    },
    config = { extra = { gain = 50, chips = 0 } },
    rarity = 2,
    cost = 6,
    atlas = "friend_jokers",
    pos = { x = 4, y = 2 },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.gain, card.ability.extra.chips } }
    end,
    calculate = function(self, card, context)
        if context.using_consumeable and not context.blueprint then
            if context.consumeable and context.consumeable.config.center.key == 'c_mercury' then
                card.ability.extra.chips = card.ability.extra.chips + card.ability.extra.gain
                return { message = localize('k_upgrade_ex'), colour = G.C.CHIPS, card = card }
            end
        end
        if context.joker_main and card.ability.extra.chips > 0 then
            return { chips = card.ability.extra.chips, card = card }
        end
    end,
})

----------------------------------------------------------------------
-- SPECTRAL:  CROC NIVERT
-- Destroy all Jokers, then create an Eternal Macloub + 1 random Legendary.
----------------------------------------------------------------------
SMODS.Consumable({
    key = "croc_nivert",
    set = "Spectral",
    atlas = "friend_jokers",
    pos = { x = 5, y = 2 },
    cost = 4,
    loc_txt = {
        name = "Croc Nivert",
        text = {
            "{C:red}Destroy{} all Jokers",
            "Create an {C:attention}Eternal {C:legendary}Macloub{}",
            "and {C:attention}1{} random {C:legendary}Legendary{} Joker",
            "{C:inactive}(Must have room)",
        },
    },
    can_use = function(self, card)
        return true
    end,
    use = function(self, card, area, copier)
        -- destroy all current jokers
        local to_destroy = {}
        for _, j in ipairs(G.jokers.cards) do to_destroy[#to_destroy + 1] = j end
        G.E_MANAGER:add_event(Event({
            func = function()
                for _, j in ipairs(to_destroy) do j:start_dissolve() end
                return true
            end,
        }))
        -- create Eternal Macloub
        G.E_MANAGER:add_event(Event({
            func = function()
                local m = create_card('Joker', G.jokers, nil, nil, nil, nil, 'j_friend_macloub')
                m:add_to_deck(); G.jokers:emplace(m)
                m:set_eternal(true)
                return true
            end,
        }))
        -- create a random Legendary joker
        G.E_MANAGER:add_event(Event({
            func = function()
                local leg = create_card('Joker', G.jokers, nil, 'Legendary', nil, nil, nil, 'crocnivert')
                leg:add_to_deck(); G.jokers:emplace(leg)
                return true
            end,
        }))
    end,
})

----------------------------------------------------------------------
-- HOOKS
----------------------------------------------------------------------

-- (Trick-card retrigger now lives on the Trick Seal above.)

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
