-- Usage: luajit hc_composer_cli.lua AGENT < screen.txt
-- Prints "STATE<TAB>REASON" for a plain-text screen from `hc read`.
local directory = arg[0]:match('^(.*)/') or '.'
package.path = directory .. '/?.lua;' .. package.path
local state, reason = require('hc_composer').state(arg[1], io.read('*a'))
io.write(state, '\t', reason, '\n')
