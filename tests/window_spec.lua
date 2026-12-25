-- The catch window (Core\Window.lua, Core\CatchWindow.lua): when it shows, what its bars say,
-- the view buttons, and its look.

---@return table client, table window
local function fishing(opts)
    local client = NewClient(opts):login():equip(ITEMS.pole)
    return client, client.Addon.catchWindow
end

---The text of each shown row: { left, right, bar value }.
local function shownRows(window)
    local out = {}
    for _, row in ipairs(window.rows) do
        if row.bar:IsShown() then out[#out + 1] = { row.left.text, row.right.text, row.bar.value } end
    end
    return out
end

describe("the catch window", function()
    it("shows while a fishing pole is in hand and hides without it", function()
        local client = NewClient():login()
        local window = client.Addon.catchWindow
        assert.is_false(window.frame:IsShown())
        client:equip(ITEMS.pole)
        assert.is_true(window.frame:IsShown())
        client:equip(ITEMS.sword)
        assert.is_false(window.frame:IsShown())
        client:equip(ITEMS.pole):equip(nil)
        assert.is_false(window.frame:IsShown())
    end)

    it("shows at login when the pole is already in hand", function()
        local client = NewClient()
        client.mainHand = ITEMS.pole
        client:login()
        assert.is_true(client.Addon.catchWindow.frame:IsShown())
    end)

    it("can always show or never", function()
        local client = NewClient():login()
        local window = client.Addon.catchWindow
        client:slash("show always")
        assert.is_true(window.frame:IsShown())
        client:slash("show never"):equip(ITEMS.pole)
        assert.is_false(window.frame:IsShown())
        client:slash("show pole")
        assert.is_true(window.frame:IsShown())
    end)

    it("lists the subzone's catches as bars, most caught first", function()
        local client, window = fishing()
        client:catch(ITEMS.snapper, ITEMS.snapper, ITEMS.snapper, ITEMS.smallfish)
        assert.are.equal("Crystal Lake", window.title.text)
        assert.are.equal("Elwynn Forest · 4 caught · 2/2 kinds", window.subtitle.text)
        local rows = shownRows(window)
        assert.are.equal(2, #rows)
        assert.truthy(rows[1][1]:find("Raw Longjaw Mud Snapper", 1, true))
        assert.truthy(rows[1][1]:find("133888", 1, true), "with its icon")
        assert.truthy(rows[1][2]:find("3 · 75%", 1, true))
        assert.are.equal(0.75, rows[1][3])
        assert.truthy(rows[2][2]:find("1 · 25%", 1, true))
        assert.are.equal(0.25, rows[2][3])
    end)

    it("keeps an item's name on one line, the new mark with the numbers", function()
        local client, window = fishing()
        client:catch(ITEMS.snapper)
        local row = window.rows[1]
        assert.is_false(row.left.wordWrap)
        assert.is_nil(row.left.text:find(client.Addon.L.NEW, 1, true))
        assert.truthy(row.right.text:find(client.Addon.L.NEW, 1, true))
        client:moveTo(MAPS.elwynn, "Stone Cairn Lake"):moveTo(MAPS.elwynn, "Crystal Lake")
        assert.are.equal("1 · 100%", row.right.text)
    end)

    it("makes room for the title, subtitle and buttons, and for the rows, at any text size", function()
        local client, window = fishing()
        client:catch(ITEMS.snapper, ITEMS.smallfish)
        local function top(i)
            return -window.rows[i].bar.points[1][5]
        end
        -- At 12 points (the title 14), each line a quarter higher than its size, rounded up.
        assert.are.equal(64, top(1))
        assert.are.equal(16, window.rows[1].bar.height)
        assert.are.equal(64 + 16 + 2, top(2))
        assert.are.equal(64 + 2 * (16 + 2) + 8, window.frame.height)
        client.Addon:SetAppearanceSetting("fontSize", 20)
        assert.are.equal(94, top(1))
        assert.are.equal(25, window.rows[1].bar.height)
        assert.are.equal(94 + 25 + 2, top(2))
        assert.are.equal(25, window.buttons.session.height)
        assert.are.equal(94 + 2 * (25 + 2) + 8, window.frame.height)
    end)

    it("follows the player into another subzone", function()
        local client, window = fishing()
        client:catch(ITEMS.snapper):moveTo(MAPS.elwynn, "Stone Cairn Lake")
        assert.are.equal("Stone Cairn Lake", window.title.text)
        assert.are.same({}, shownRows(window))
        assert.is_true(window.empty:IsShown())
        assert.are.equal(client.Addon.L.NOTHING_HERE, window.empty.text)
    end)

    it("shows the whole zone in zone scope", function()
        local client, window = fishing()
        client:catch(ITEMS.snapper):moveTo(MAPS.elwynn, "Stone Cairn Lake"):catch(ITEMS.smallfish)
        client:slash("scope zone")
        assert.are.equal("Elwynn Forest", window.title.text)
        assert.are.equal("2 caught · 2/2 kinds", window.subtitle.text)
        assert.are.equal(2, #shownRows(window))
    end)

    it("says where it is when the map is unknown", function()
        local client, window = fishing()
        client:moveTo(nil, "")
        assert.are.equal(client.Addon.L.UNKNOWN_PLACE, window.title.text)
    end)

    it("switches between session, character and account with its buttons", function()
        local saved = {
            global = {
                chars = {
                    ["Alt - Doomhowl"] = {
                        zones = { [MAPS.elwynn] = { [AREAS.crystalLake] = { [ITEMS.sickly] = 5 } } },
                    },
                },
            },
        }
        local client, window = fishing({ saved = saved })
        client:catch(ITEMS.snapper)
        assert.are.equal(1, #shownRows(window), "the session by default")
        window.buttons.account.scripts.OnClick(window.buttons.account)
        assert.are.equal("account", client.Addon.db.profile.view)
        assert.are.equal(2, #shownRows(window))
        assert.is_true(window.buttons.account.selected)
        assert.is_false(window.buttons.session.selected)
        client:slash("view char")
        assert.are.equal(1, #shownRows(window))
    end)

    it("shows at most its row count, then how many more", function()
        local client, window = fishing()
        client:catch(ITEMS.snapper, ITEMS.smallfish, ITEMS.sickly)
        client.Addon.db.profile.rows = 2
        client.Addon:UpdateCatchWindow()
        assert.are.equal(2, #shownRows(window))
        assert.is_true(window.more:IsShown())
        assert.are.equal("and 1 more", window.more.text)
    end)

    it("sizes each view button to its label, so none is cut off", function()
        local _, window = fishing()
        local buttons = window.buttons
        assert.is_true(buttons.char.width > buttons.account.width, "Character is wider than All")
        assert.are.equal(buttons.char.label:GetStringWidth() + 8, buttons.char.width)
        assert.are.equal(buttons.account.label:GetStringWidth() + 8, buttons.account.width)
    end)

    it("lets clicks through to the world, except on its buttons", function()
        local _, window = fishing()
        assert.is_false(window.frame.mouse)
    end)

    describe("in Edit Mode", function()
        it("is a frame of its own, with scale and opacity in its dialog", function()
            local client, window = fishing()
            local entry = client.editMode.frames[window.frame]
            assert.is_table(entry)
            assert.are.equal(client.Addon.L.WINDOW_CATCHES, entry.name)
            assert.are.same({ point = "RIGHT", x = -60, y = 120 }, entry.default)
            assert.is_table(client:editModeSetting(window.frame, client.Addon.L.SCALE))
            assert.is_table(client:editModeSetting(window.frame, client.Addon.L.OPACITY))
        end)

        it("takes its spot, scale and opacity from the layout, the defaults in a new one", function()
            local client, window = fishing()
            client:loadLayout("Modern")
            assert.are.same({ "RIGHT", UIParent, "RIGHT", -60, 120 }, window.frame.points[1])
            assert.are.equal(1, window.frame.scale)
            assert.are.equal(0, window.frame.backdropColor[4], "see-through, as Fishbringer")
        end)

        it("keeps where it was moved to and its settings per layout", function()
            local client, window = fishing()
            client:loadLayout("Modern")
            client:moveInEditMode(window.frame, "TOPLEFT", 100, -200)
            client:editModeSetting(window.frame, client.Addon.L.SCALE).set("Modern", 1.5)
            client:editModeSetting(window.frame, client.Addon.L.OPACITY).set("Modern", 0.3)
            assert.are.equal(1.5, window.frame.scale)
            assert.are.equal(0.3, window.frame.backdropColor[4])
            assert.are.equal(1.5, client:editModeSetting(window.frame, client.Addon.L.SCALE).get("Modern"))

            client:loadLayout("Classic")
            assert.are.same({ "RIGHT", UIParent, "RIGHT", -60, 120 }, window.frame.points[1])
            assert.are.equal(1, window.frame.scale)
            client:loadLayout("Modern")
            assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, -200 }, window.frame.points[1])
            assert.are.equal(1.5, window.frame.scale)
        end)

        it("comes back to its layout's spot after a reload", function()
            local saved = {
                profiles = { Default = { layouts = { Modern = { catches = { point = "TOP", x = 5, y = -50 } } } } },
            }
            local client = NewClient({ saved = saved }):login():loadLayout("Modern")
            assert.are.same({ "TOP", UIParent, "TOP", 5, -50 }, client.Addon.catchWindow.frame.points[1])
        end)

        it("shows while Edit Mode is open, so it can be moved, then follows the pole again", function()
            local client = NewClient():login()
            local frame = client.Addon.catchWindow.frame
            client:enterEditMode()
            assert.is_true(frame:IsShown())
            client:exitEditMode()
            assert.is_false(frame:IsShown())
        end)
    end)

    describe("with ElvUI", function()
        local client, window, E

        ---The options' window box.
        local function general()
            local registry = LibStub("AceConfigRegistry-3.0")
            local root = registry:GetOptionsTable("FishCatchVisualizer", "dialog", "test-1")
            return root.args.general.args.window.args
        end
        local function start(profile)
            client = NewClient({ elvui = true, saved = profile and { profiles = { Default = profile } } }):login()
            window, E = client.Addon.catchWindow, ElvUI[1]
        end

        before_each(function()
            start()
        end)
        after_each(function()
            assert.are.same({}, client.errors)
        end)

        it("has a mover of ElvUI's, as large as the window is", function()
            local _, holder = next(E.CreatedMovers)
            assert.are.equal(client.Addon.L.WINDOW_CATCHES, holder.mover.text)
            assert.are.same({ "RIGHT", UIParent, "RIGHT", -60, 120 }, holder.originPoint)
            assert.are.equal(holder.parent, select(2, window.frame:GetPoint(1)))
            assert.is_nil(client.editMode.frames[window.frame])
            window.frame:SetHeight(200)
            assert.are.equal(200, holder.parent.height)
        end)

        it("shows while it can be moved, by the button too", function()
            assert.is_false(general().move.hidden())
            general().move.func()
            assert.is_true(window.frame:IsShown())
            general().move.func()
            assert.is_false(window.frame:IsShown())
        end)

        it("has its size and opacity in the options", function()
            general().scale.set(nil, 1.5)
            general().alpha.set(nil, 0.3)
            assert.are.equal(1.5, window.frame.scale)
            assert.are.equal(0.3, window.frame.backdropColor[4])
            assert.are.equal(1.5, general().scale.get())
            assert.are.equal(0.3, general().alpha.get())
            local _, holder = next(E.CreatedMovers)
            assert.are.equal(1.5 * window.frame.width, holder.parent.width)
        end)

        it("is moved in Edit Mode if you say so, after a reload", function()
            local option = general().mover
            assert.is_false(option.hidden())
            assert.are.same({ elvui = "ElvUI", editmode = "Edit Mode" }, option.values())
            assert.are.equal("elvui", option.get())
            option.set({ "mover" }, "editmode")
            assert.are.equal(1, client.reloads)
            start({ mover = "editmode" })
            assert.is_nil(next(E.CreatedMovers))
            assert.is_table(client.editMode.frames[window.frame])
            assert.is_true(general().move.hidden())
        end)

        it("forgets a place the other addon lets go of", function()
            local place = window.place.options
            place.set("elsewhere", { point = "TOP", relPoint = "CENTER", x = 1, y = 2 })
            assert.are.equal("CENTER", place.get("elsewhere").relPoint)
            place.set("elsewhere", nil)
            assert.is_nil(place.get("elsewhere"))
            assert.is_nil(place.get("nowhere"))
        end)
    end)
end)
