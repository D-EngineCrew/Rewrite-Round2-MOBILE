-- Version Android: el "glitch de ventana" sacude el juego sobre tu wallpaper.
function onEvent(name, value1, value2, strumTime)
    if name ~= "MajinWindowGlitchThing" then return end
    if strumTime <= (checkpointTime or 0) then return end
    if windowFuckery == false then return end
    callMethodFromClass('mobile.WindowFX', 'kick', {230 + getRandomFloat(-50, 50), getRandomFloat(-50, 50)})
end
