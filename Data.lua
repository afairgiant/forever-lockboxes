local _, ns = ...

-- World objects that need lockpicking, by game object ID (works in every game language).
ns.LOCKBOX_IDS = {
  [123330] = true, [123331] = true, [123332] = true, [123333] = true, -- Buccaneer's Strongbox
  [178244] = true, [178245] = true, [178246] = true,                  -- Practice Lockbox
  [179486] = true, [179488] = true, [179490] = true,                  -- Battered Footlocker
  [179487] = true, [179489] = true, [179491] = true,                  -- Waterlogged Footlocker
  [179492] = true, [179494] = true, [179496] = true,                  -- Dented Footlocker
  [179493] = true, [179497] = true,                                   -- Mossy Footlocker
  [179498] = true,                                                    -- Scarlet Footlocker
  [656157] = true,                                                    -- Syndicate Footlocker (Forever)
}

-- English names, for boxes not listed above (Forever adds new ones). Lower case.
ns.LOCKBOX_WORDS = { "footlocker", "strongbox", "lockbox" }
