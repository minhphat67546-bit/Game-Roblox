-- Synthetic identifiers only. Never copy to runtime CueManifest.
local markers={
    trail_on={name="TEST_TRAIL_ON"}, trail_off={name="TEST_TRAIL_OFF"},
    swing={name="TEST_SWING"}, outcome={name="TEST_RESULT"},
}
return {status="MOCK_ONLY",issue=82,revision="fixture-not-82",actions={
    TEST_SWORD={weapon="sword",heavy=false,markers=markers},
    TEST_HEAVY={weapon="sword",heavy=true,markers=markers},
    TEST_FIST={weapon="fist",heavy=false,markers=markers},
    TEST_EQUIP={weapon="sword",heavy=false,markers={equip={name="TEST_EQUIP"}}},
}}
