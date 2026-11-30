-- herdr-core delivery for the reminder runtime, against a scripted hc-notify runner.
local root=arg[1]
package.path=root..'/skills/llmsend/scripts/?.lua;'..package.path
local hc=require('hc_delivery')
local count=0
local function eq(want,got,label)
	assert(want==got,label..': expected '..tostring(want)..', got '..tostring(got)); count=count+1
end
local target={project='/p',agent='proj'}
-- Each scripted reply is {exit code, stdout}; every call's arguments are recorded.
local function runner(replies)
	local r={calls={}}
	function r.run(args)
		r.calls[#r.calls+1]=table.concat(args,' ')
		local reply=table.remove(replies,1) or {1,''}
		return reply[1],reply[2]
	end
	return r
end
local function adapter(replies)
	local r=runner(replies)
	return hc.new(target,r.run,function() return 20 end),r
end

-- verify resolves the agent without typing (hc-notify's plain notice).
local a,r=adapter({{0,''}})
eq(true,(a.verify()),'a live agent verifies')
eq('proj llmsend reminder check',r.calls[1],'verify sends only a notice, never --wake')
a=adapter({{1,''}})
local ok,why=a.verify()
eq(false,ok,'an unresolvable agent does not verify'); eq('hc-agent-unavailable',why,'verify says why')

-- deliver wakes on the oldest note not yet attempted on this terminal.
a,r=adapter({{0,'{"status":"already-attempted"}'},{0,'{"status":"submitted"}'}})
local out=a.deliver('ignored','op:1',{'a.md','b.md','c.md'})
eq('delivered',out.status,'a submitted wake is delivered'); eq('b.md',out.receipt,'the receipt names the woken note')
eq('proj --wake /p/inbox/a.md --timeout 20',r.calls[1],'the oldest note is tried first')
eq('proj --wake /p/inbox/b.md --timeout 20',r.calls[2],'an attempted note is skipped')
eq(2,#r.calls,'nothing after the wake')

-- Once per note: when every pending note was attempted, nothing is typed.
a,r=adapter({{0,'{"status":"already-attempted"}'},{0,'{"status":"already-attempted"}'}})
out=a.deliver('ignored','op:2',{'a.md','b.md'})
eq('already-attempted',out.status,'all notes attempted settles without a wake'); eq(2,#r.calls,'each note checked once')

-- hc-notify's outcomes map onto the runtime's: deferral stops at that note.
a,r=adapter({{3,'{"status":"deferred","reason":"t5 is working, not idle or done"}'}})
out=a.deliver('ignored','op:3',{'a.md','b.md'})
eq('deferred',out.status,'a busy agent defers'); eq('t5 is working, not idle or done',out.reason,'deferral keeps its reason')
eq(1,#r.calls,'a deferral does not try the next note')
a=adapter({{4,'{"status":"unconfirmed","reason":"hc send exited 5"}'}})
out=a.deliver('ignored','op:4',{'a.md'})
eq('unconfirmed',out.status,'an uncertain send is unconfirmed'); eq('hc send exited 5',out.reason,'uncertainty keeps its reason')
a=adapter({{1,'{"status":"error","reason":"note is not a Markdown note in the agent\'s inbox"}'}})
out=a.deliver('ignored','op:5',{'a.md'})
eq('failed',out.status,'a refused note fails'); eq("note is not a Markdown note in the agent's inbox",out.reason,'refusal keeps its reason')
a=adapter({{0,'not json'}})
out=a.deliver('ignored','op:6',{'a.md'})
eq('failed',out.status,'unreadable output fails rather than counting as delivered')
a=adapter({{2,''}})
out=a.deliver('ignored','op:7',{'a.md'})
eq('failed',out.status,'a usage error fails'); eq('hc-notify exited 2',out.reason,'exit code reported')
print('hc-delivery: '..count..' assertions passed')
