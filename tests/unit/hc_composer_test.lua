-- hc_composer against synthetic plain-text screens shaped like each agent's composer.
local root = arg[1]
package.path = root .. '/skills/llmsend/scripts/?.lua;' .. package.path
local c = require('hc_composer')
local count = 0
local function eq(want, agent, screen, label)
	local got, why = c.state(agent, screen)
	assert(want == got, label .. ': expected ' .. want .. ', got ' .. tostring(got) .. ' (' .. tostring(why) .. ')')
	count = count + 1
end
local nb = '\194\160'
local function claude(body, extra)
	return 'earlier output\n❯ an old prompt in the transcript\n\n'
		.. '──────────────────────────\n❯ ' .. body .. '   \n' .. (extra or '')
		.. '──────────────────────────\n  /project (main) Opus 5.5\n  ⏵⏵ bypass permissions on\n'
end
local function agy(body) return 'reply\n──────────\n>' .. body .. '\n──────────\n? for shortcuts\n' end
local function codex(body, next_row)
	return '  Worked for 4m\n\n› ' .. body .. '\n' .. (next_row or '') .. '\n  model · ~/project · yolo\n  ? for shortcuts\n'
end
local function grok(body, extra)
	return '  ⠙ Thinking\n ╭──────────────╮\n │ ❯ ' .. body .. '            │\n' .. (extra or '') .. ' ╰──────────────╯\n\n Ctrl+.:shortcuts\n'
end

-- Empty composers.
eq('empty', 'claude-code', claude(''), 'claude prompt only')
eq('empty', 'claude-code', claude(nb), 'claude prompt with NBSP')
eq('empty', 'antigravity', agy(''), 'agy prompt only')
eq('empty', 'codex', codex(''), 'codex prompt only')
eq('empty', 'codex', codex('Ask Codex to do anything'), 'codex known placeholder')
eq('empty', 'grok', grok(''), 'grok prompt only')

-- Anything typed (or a placeholder that plain text cannot prove is one) is a possible draft.
eq('text', 'claude-code', claude('push it'), 'claude text: draft or suggestion, indistinguishable')
eq('text', 'claude-code', claude('first line', '  second line\n'), 'claude multi-row draft')
eq('text', 'claude-code', claude('', '  typed after a newline\n'), 'claude draft whose first row is blank')
eq('text', 'antigravity', agy(' half typed'), 'agy draft')
eq('text', 'antigravity', 'reply\n──────────\n>\n  typed after a newline\n──────────\n', 'agy draft whose first row is blank')
eq('text', 'codex', codex('fix the build'), 'codex draft')
eq('text', 'codex', codex('Ask Codex to do anything else'), 'codex: only the exact placeholder is empty')
eq('text', 'codex', codex('', '  continuation'), 'codex multi-row draft')
eq('text', 'grok', grok('draft 日本語'), 'grok draft')
eq('text', 'grok', grok('', ' │   more │\n'), 'grok multi-row draft')

-- Unknown agents and layouts never count as empty.
eq('unknown', 'probe', claude(''), 'unsupported agent')
eq('unknown', nil, claude(''), 'missing agent')
eq('unknown', 'claude-code', 'just output\nno composer here\n', 'no composer')
eq('unknown', 'claude-code', 'transcript\n❯ \n──────\n', 'claude prompt without a rule above')
eq('unknown', 'grok', ' │ ❯  │\n ╰──╯\n', 'grok box without a top edge')
eq('unknown', 'codex', '', 'empty screen')

print('hc-composer: ' .. count .. ' assertions passed')
