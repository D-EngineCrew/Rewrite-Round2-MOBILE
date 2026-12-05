-- Version Android de TransparentWindow.lua (Trinity).
-- En Windows hacia transparente el color 0x131313 con FFI; aqui lo hace mobile.WindowFX
-- (shader chroma-key + tu wallpaper detras, a pantalla completa).
local function setT(v)
    setPropertyFromClass('mobile.WindowFX', 'transparent', v)
end

function onStepHit()
    -- mismos tramos que el script original de PC
    setT((curStep >= 3840 and curStep < 4320) or (curStep >= 4816 and curStep < 4858))
end

function onGameOver() setT(false) end
function onDestroy() setT(false) end
