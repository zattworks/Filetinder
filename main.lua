
require 'lovefs/lovefs'
--

-- Public swipe progress in range [-1, 1]. -1 = full left, 1 = full right
swipeProgress = 0
-- Distance from center that maps to full +/-1 (tweakable)
swipeMaxDistance = 300
-- Downward gravity (pixels/s^2) applied to particle linear acceleration
particleGravity = 300

-- UI: folder picker (simple text input fallback)
selectedFolderPath = ""
uiBarHeight = 48
openInputActive = false
openInputText = ""

-- Button layout
btnOpen = { x = 12, y = 10, w = 120, h = 28 }

-- lovefs instance
fs = nil

-- Target folder path - change this to any folder path you want to browse
targetFolderPath = "C:\\Users\\lenea\\Downloads"

-- Files array
files = {}
currentFileIndex = 1

function love.load()
    love.window.setTitle("TrashDate - File Tinder")

    -- Load Roboto Medium font
    font_roboto_medium = love.graphics.newFont("assets/Roboto-Medium.ttf", 20)

    img_title = love.graphics.newImage("assets/title_td.png")

    icon_like = love.graphics.newImage("assets/ico_like.png")
    icon_trash = love.graphics.newImage("assets/ico_trash.png")
    
    -- Initialize lovefs with target folder
    fs = lovefs(targetFolderPath)
    
    -- Extract filenames from the loaded files
    if fs and fs.files then
        for _, filename in ipairs(fs.files) do
            table.insert(files, filename)
        end
    end
    
    -- Particle systems for swipe bursts
    ps_trash = love.graphics.newParticleSystem(icon_trash, 100)
    ps_trash:setParticleLifetime(0.3, 0.8)
    ps_trash:setEmissionRate(0)
    ps_trash:setSizes(0.1, 0.2)
    ps_trash:setSpeed(400, 650)
    ps_trash:setLinearAcceleration(-400, -400 + particleGravity, 400, 400 + particleGravity)
    ps_trash:setSpread(2 * math.pi)
    ps_trash:setSpin(-6, 6)

    ps_like = love.graphics.newParticleSystem(icon_like, 100)
    ps_like:setParticleLifetime(0.3, 0.8)
    ps_like:setEmissionRate(0)
    ps_like:setSizes(0.1, 0.2)
    ps_like:setSpeed(400, 650)
    ps_like:setLinearAcceleration(-400, -400 + particleGravity, 400, 400 + particleGravity)
    ps_like:setSpread(2 * math.pi)
    ps_like:setSpin(-6, 6)
    
    -- Card properties
    card = {
        x = 400,
        y = 300,
        w = 300,
        h = 280,
        targetX = 400,
        rotation = 0,
        targetRotation = 0,
        dragging = false,
        dragStartX = 0,
        swiping = false,
        swipeDir = 0,
        fileIndex = 1,
        currentImage = nil
    }
    
    -- Colors for cards
    colors = {
        {0.9, 0.3, 0.3},
        {0.3, 0.6, 0.9},
        {0.3, 0.8, 0.4},
        {0.9, 0.7, 0.2},
        {0.7, 0.3, 0.8},
        {0.3, 0.8, 0.8}
    }
    
    card.color = colors[1]
end




function love.update(dt)
    local speed = 15
    local rotSpeed = 10
    
    if card.swiping then
        -- Animate swipe out
        card.x = card.x + (card.targetX - card.x) * speed * dt
        card.rotation = card.rotation + (card.targetRotation - card.rotation) * rotSpeed * dt
        
        -- Check if swipe is complete
        if math.abs(card.targetX - card.x) < 5 then
            resetCard()
        end
    elseif not card.dragging then
        -- Smooth return to center
        card.x = card.x + (card.targetX - card.x) * speed * dt
        card.rotation = card.rotation + (card.targetRotation - card.rotation) * rotSpeed * dt
    else
        -- Update rotation based on drag position
        local diff = card.x - 400
        card.targetRotation = diff * 0.001
        card.rotation = card.rotation + (card.targetRotation - card.rotation) * rotSpeed * dt
    end

    -- Update public swipeProgress: -1 (left) .. 1 (right)
    swipeProgress = math.max(-1, math.min(1, (card.x - 400) / swipeMaxDistance))
    -- update particle systems
    if ps_trash then ps_trash:update(dt) end
    if ps_like then ps_like:update(dt) end
end

function love.draw()
    love.graphics.setBackgroundColor(0.15, 0.15, 0.2)
    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.draw(img_title, love.graphics.getWidth()/2 - img_title:getWidth()/2*0.25, 30, 0, 0.25, 0.25)
    
    -- Draw swipe indicators: origin at image center, scale influenced by swipeProgress
    local baseScale = 0.4
    local maxIncrease = 0.4
    local trashScale = baseScale + maxIncrease * math.max(0, -swipeProgress)
    local likeScale = baseScale + maxIncrease * math.max(0, swipeProgress)

    local tx, ty = 100, 290
    local lx, ly = 690, 290
    local t_ox, t_oy = icon_trash:getWidth() / 2, icon_trash:getHeight() / 2
    local l_ox, l_oy = icon_like:getWidth() / 2, icon_like:getHeight() / 2

    
    love.graphics.draw(icon_trash, tx, ty, 0, trashScale, trashScale, t_ox, t_oy)
    love.graphics.draw(icon_like, lx, ly,  0, likeScale, likeScale, l_ox, l_oy)
    -- draw particle bursts at icon positions
    if ps_trash then love.graphics.draw(ps_trash, tx, ty) end
    if ps_like then love.graphics.draw(ps_like, lx, ly) end

    -- Draw card
    love.graphics.push()
    love.graphics.translate(card.x, card.y)
    love.graphics.rotate(card.rotation)
    
    -- Card shadow
    love.graphics.setColor(0, 0, 0, 0.3)
    love.graphics.rectangle("fill", -card.w/2 + 5, -card.h/2 + 5, card.w, card.h, 15, 15)
    
    -- Card background
    love.graphics.setColor(card.color)
    love.graphics.rectangle("fill", -card.w/2, -card.h/2, card.w, card.h, 15, 15)
    
    -- Card border
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", -card.w/2, -card.h/2, card.w, card.h, 15, 15)
    
    -- Card text with wrapping
    love.graphics.setFont(font_roboto_medium)
    love.graphics.setColor(1, 1, 1)
    
    -- Draw image if available
    if card.currentImage then
        local imgW = card.currentImage:getWidth()
        local imgH = card.currentImage:getHeight()
        local maxW = card.w - 20
        local maxH = card.h - 20
        local scale = math.min(maxW / imgW, maxH / imgH)
        local scaledW = imgW * scale
        local scaledH = imgH * scale
        -- Position: centered horizontally, bottom-aligned vertically
        local imgX = -scaledW / 2
        local imgY = card.h / 2 - 10 - scaledH
        love.graphics.draw(card.currentImage, imgX, imgY, 0, scale, scale)
    else
        local text = files[card.fileIndex] or "No files"
        local textWidth = card.w - 20  -- Leave padding
        love.graphics.printf(text, -card.w/2 + 10, -card.h/2 + 8, textWidth, "center")
    end
    
    love.graphics.pop()
    
    -- Instructions
    love.graphics.setColor(1, 1, 1, 0.6)
    love.graphics.printf("Drag File or use LEFT/RIGHT arrow keys, Press SPACE to open", 0, 550, 300, "center")
end


function love.mousepressed(x, y, btn)
    if btn == 1 and not card.swiping then
        local dx = x - card.x
        local dy = y - card.y
        
        if math.abs(dx) < card.w/2 and math.abs(dy) < card.h/2 then
            card.dragging = true
            card.dragStartX = x
        end
    end
end

function love.mousemoved(x, y, dx, dy)
    if card.dragging then
        card.x = card.x + dx
    end
end

function love.mousereleased(x, y, btn)
    if btn == 1 and card.dragging then
        card.dragging = false
        
        local diff = card.x - 400
        love.graphics.setColor(1, 1, 1, 0.6)
        local instr = "Drag File or use LEFT/RIGHT arrow keys"
        local font = love.graphics.getFont()
        local itw = font:getWidth(instr)
        love.graphics.print(instr, (love.graphics.getWidth() - itw) / 2, 550)
        if math.abs(diff) > 100 then
            -- Swipe threshold reached
            swipeCard(diff > 0 and 1 or -1)
        else
            -- Return to center
            card.targetX = 400
            card.targetRotation = 0
        end
    end
end

function love.keypressed(key)
    if not card.swiping and not card.dragging then
        if key == "left" then
            swipeCard(-1)
        elseif key == "right" then
            swipeCard(1)
        elseif key == "space" then
            local filePath = fs.current .. fs.sep .. files[card.fileIndex]
            openWithDefaultProgram(filePath)
        end
    end
end

function swipeCard(dir)
    card.swiping = true
    card.swipeDir = dir
    card.targetX = dir > 0 and 900 or -100
    card.targetRotation = dir * 0.3

    -- Emit a short particle burst at the correct icon
    if dir < 0 then
        local filePath = fs.current .. fs.sep .. files[card.fileIndex]
        moveToTrash(filePath)
        if ps_trash then ps_trash:emit(30) end
    else
        if ps_like then ps_like:emit(30) end
    end
end

function resetCard()
    card.swiping = false
    card.x = 400
    card.targetX = 400
    card.rotation = 0
    card.targetRotation = 0
    card.fileIndex = card.fileIndex + 1
    
    -- If we've gone through all files, loop back
    if card.fileIndex > #files then
        card.fileIndex = 1
    end
    
    -- Clear previous image
    card.currentImage = nil
    
    -- Check if current file is an image
    local currentFile = files[card.fileIndex]
    local isImage = isImageFile(currentFile)
    
    if isImage then
        -- Load the image using lovefs
        local imagePath = fs.current .. fs.sep .. currentFile
        
        local success, result = pcall(function()
            return fs:loadImage(imagePath)
        end)
        
        if success then
            card.currentImage = result
            print("Image loaded: " .. currentFile)
        else
            print("Failed to load image: " .. currentFile .. " - " .. tostring(result))
        end
    else
        print("File is not an image: " .. (currentFile or "No files"))
    end
    
    -- Cycle through colors
    local colorIndex = ((card.fileIndex - 1) % #colors) + 1
    card.color = colors[colorIndex]
end

function isImageFile(filename)
    if not filename then return false end
    
    local extension = filename:match("%.([^.]+)$")
    if not extension then return false end
    
    extension = extension:lower()
    local imageExtensions = {
        jpg = true,
        jpeg = true,
        png = true,
        bmp = true
    }
    
    return imageExtensions[extension] or false
end

function moveToTrash(filePath)
    if not filePath then return false end
    
    local ffi = require("ffi")
    local isWindows = ffi.os == "Windows"
    local isOSX = ffi.os == "OSX"
    local isLinux = ffi.os == "Linux"
    
    local success = false
    
    if isWindows then
        -- Windows: Create a temp VBS script to handle unicode filenames properly
        local tempDir = os.getenv("TEMP") or os.getenv("TMP") or "."
        local vbsPath = tempDir .. "\\move_to_trash_" .. math.floor(math.random() * 100000) .. ".vbs"
        
        -- Write VBScript that uses FileSystemObject to move to trash
        local vbsContent = string.format(
            'Set objFSO = CreateObject("Scripting.FileSystemObject")\nSet objShell = CreateObject("Shell.Application")\nSet objFile = objFSO.GetFile("%s")\nobjShell.Namespace(10).MoveHere objFile, 4',
            filePath
        )
        
        local file = io.open(vbsPath, "w")
        if file then
            file:write(vbsContent)
            file:close()
            
            -- Execute the VBS script
            local cmd = string.format('cscript.exe "%s"', vbsPath)
            success = os.execute(cmd) == 0
            
            -- Clean up the temp VBS file
            os.remove(vbsPath)
        else
            print("Failed to create temporary VBS file at: " .. vbsPath)
        end
        
    elseif isOSX then
        -- macOS: Move to Trash using osascript
        local cmd = string.format('osascript -e \'tell app "Finder" to delete POSIX file "%s"\'', filePath:gsub("'", "'\\''"))
        success = os.execute(cmd) == 0
        
    elseif isLinux then
        -- Linux: Use trash-cli with proper unicode handling
        local cmd = string.format('trash-put "%s" 2>/dev/null || rm -f "%s"', filePath:gsub('"', '\\"'), filePath:gsub('"', '\\"'))
        success = os.execute(cmd) == 0
    end
    
    if success then
        print("File moved to trash: " .. filePath)
    else
        print("Failed to move file to trash: " .. filePath)
    end
    
    return success
end

function openWithDefaultProgram(filePath)
    if not filePath then return false end
    
    local ffi = require("ffi")
    local isWindows = ffi.os == "Windows"
    local isOSX = ffi.os == "OSX"
    local isLinux = ffi.os == "Linux"
    
    local success = false
    
    if isWindows then
        -- Windows: Use a temp batch file to handle unicode filenames
        local tempDir = love.filesystem.getSaveDirectory()
        local batPath = tempDir .. "\\open_file.bat"
        
        local batContent = string.format('@echo off\nstart "" "%s"', filePath)
        
        local file = io.open(batPath, "w")
        if file then
            file:write(batContent)
            file:close()
            
            local cmd = string.format('cmd.exe /c "%s"', batPath)
            success = os.execute(cmd) == 0
            
            os.remove(batPath)
        end
        
    elseif isOSX then
        -- macOS: Use open command
        local cmd = string.format('open "%s"', filePath)
        success = os.execute(cmd) == 0
        
    elseif isLinux then
        -- Linux: Use xdg-open
        local cmd = string.format('xdg-open "%s"', filePath:gsub('"', '\\"'))
        success = os.execute(cmd) == 0
    end
    
    if success then
        print("Opening file: " .. filePath)
    else
        print("Failed to open file: " .. filePath)
    end
    
    return success
end