-- Plain-text composer check for herdr-core terminals.
--
-- `hc read` gives a screen as plain text with no styling, so a dim placeholder cannot be
-- told from text a person typed. herdr-core's own send guard holds only draft_wait seconds after
-- a person's last key and then pastes onto an unsent draft and presses Enter (live test,
-- 2026-11-28). So this check is deliberately conservative: a composer is "empty" only
-- when the agent's known layout shows nothing after its prompt (or one exact, known
-- placeholder). Any other text is "text" (possibly a person's draft); an unknown agent
-- or layout is "unknown". Callers wake only on "empty".
local M = {}

local WS = '[%s\194\160]' -- spaces and NBSP

local function trim(s)
	s = s:gsub('^' .. WS .. '+', '')
	s = s:gsub(WS .. '+$', '')
	return s
end

local function starts(s, prefix) return trim(s):sub(1, #prefix) == prefix end

-- Each herdr-core agent name maps to a known composer layout.
M.kinds = { ['claude-code'] = 'claude', claude = 'claude', codex = 'codex', grok = 'grok', antigravity = 'agy' }

local prompts = { claude = '❯', agy = '>', codex = '›', grok = '│' }
-- Exact placeholder texts an empty composer shows. Antigravity shows its permission mode
-- (shift+tab cycles these four; Antigravity CLI 1.5.19).
local placeholders = {
	codex = { ['Ask Codex to do anything'] = true },
	agy = {
		['Auto mode: edits & safe commands auto-approved (shift+tab to cycle)'] = true,
		['Accept-edits mode: file edits auto-approved (shift+tab to cycle)'] = true,
		['Plan mode: research & plan only (shift+tab to cycle)'] = true,
		['Best-of-N mode: parallel arms, /model to pick models (shift+tab to cycle)'] = true,
	},
}

local function rows(text)
	local out = {}
	for line in (text:gsub('\r', '') .. '\n'):gmatch('(.-)\n') do out[#out + 1] = line end
	while #out > 0 and trim(out[#out]) == '' do out[#out] = nil end
	return out
end

-- The text after the prompt glyph on row r, or nil when r is not this layout's prompt row.
local function content(kind, r)
	local t = trim(r)
	if kind == 'grok' then
		local body = t:match('^│' .. WS .. '*❯(.*)$')
		if not body then return nil end
		return trim((trim(body):gsub('│$', '')))
	end
	local glyph = prompts[kind]
	if t:sub(1, #glyph) ~= glyph then return nil end
	return trim(t:sub(#glyph + 1))
end

function M.state(agent, text)
	local kind = M.kinds[agent or '']
	if not kind then return 'unknown', 'unsupported agent: ' .. tostring(agent) end
	local r = rows(text or '')
	local i
	for n = #r, 1, -1 do
		if content(kind, r[n]) then i = n; break end
	end
	if not i then return 'unknown', 'no ' .. kind .. ' composer on screen' end
	local body, above, below = content(kind, r[i]), r[i - 1] or '', r[i + 1] or ''
	if kind == 'claude' or kind == 'agy' then
		if not starts(above, '─') then return 'unknown', 'composer is not below a rule' end
		-- A row after the prompt row that is not the closing rule is more draft text.
		if not starts(below, '─') then return 'text', 'composer spans several rows' end
	elseif kind == 'grok' then
		if not starts(above, '╭') then return 'unknown', 'composer box has no top edge' end
		if not starts(below, '╰') then return 'text', 'composer spans several rows' end
	elseif kind == 'codex' then
		if trim(below) ~= '' then return 'text', 'composer spans several rows' end
	end
	if placeholders[kind] and placeholders[kind][body] then return 'empty', 'known placeholder' end
	if body == '' then return 'empty', 'prompt only' end
	return 'text', 'composer holds text (possibly a draft)'
end

return M
