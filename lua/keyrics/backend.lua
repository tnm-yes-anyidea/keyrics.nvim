local curl = require('plenary.curl')

local M = {}

-- Equivalent to main.go isMostlyEnglish function
local function is_mostly_english(text)
    if not text or text == "" then
        return false
    end

    local total = 0
    local latin = 0

    -- Iterate over each character in the string
    for i = 1, #text do
        local c = text:sub(i, i)
        -- Check if it is a printable character (ignore whitespace/newlines)
        if c:match("%S") then
            -- Skip punctuation and numbers
            if not c:match("[%p%d]") then
                total = total + 1
                -- Check if it falls within basic ASCII (Latin alphabet)
                if string.byte(c) <= 127 then
                    latin = latin + 1
                end
            end
        end
    end

    if total == 0 then
        return false
    end

    return (latin / total) >= 0.90
end

-- Replaces the Go binary execution
function M.search_lyrics(query, callback)
    local encoded_query = vim.uri_encode(query)
    local api_url = "https://lrclib.net/api/search?q=" .. encoded_query

    curl.get(api_url, {
        accept = "application/json",
        callback = vim.schedule_wrap(function(response)
            if response.status ~= 200 then
                callback({})
                return
            end

            local ok, results = pcall(vim.json.decode, response.body)
            if not ok or type(results) ~= "table" then
                callback({})
                return
            end

            local filtered = {}
            for _, song in ipairs(results) do
                -- LrcLib returns plainLyrics, we check if they exist and are English
                if song.plainLyrics and song.plainLyrics ~= vim.NIL and is_mostly_english(song.plainLyrics) then
                    table.insert(filtered, {
                        trackName = song.trackName,
                        artistName = song.artistName,
                        plainLyrics = song.plainLyrics,
                        syncedLyrics = song.syncedLyrics ~= vim.NIL and song.syncedLyrics or ""
                    })
                end
            end

            callback(filtered)
        end)
    })
end

return M
