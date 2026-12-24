@echo off
setlocal
set "mojang=%APPDATA%\Minecraft Bedrock\Users\Shared\games\com.mojang"

if not exist "%mojang%\." (
    echo Minecraft data folder not found: %mojang%
    exit /b 1
)

for %%D in (development_behavior_packs development_resource_packs development_skin_packs) do (
    if exist "%mojang%\%%D\craftcity" (
        rmdir /s /q "%mojang%\%%D\craftcity" || exit /b 1
    )
)

set "destination=%mojang%\development_resource_packs\craftcity"
mkdir "%destination%" || exit /b 1
copy /y "%~dp0manifest.json" "%destination%\" >nul || exit /b 1
copy /y "%~dp0pack_icon.png" "%destination%\" >nul || exit /b 1
xcopy "%~dp0texts" "%destination%\texts\" /e /i /y /q >nul || exit /b 1
xcopy "%~dp0textures" "%destination%\textures\" /e /i /y /q >nul || exit /b 1

set "destination=%mojang%\development_behavior_packs\craftcity"
xcopy "%~dp0behavior_pack" "%destination%\" /e /i /y /q >nul || exit /b 1
copy /y "%~dp0pack_icon.png" "%destination%\" >nul || exit /b 1

echo CraftCity resource and behavior packs installed.
echo Restart Minecraft and activate CraftCity Behavior in your world.
