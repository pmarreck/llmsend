-- herdr-core delivery for the reminder runtime (the idle-agent supervisor).
--
-- Wakes a configured herdr-core agent through hc-notify --wake, which types only into
-- an idle or done agent whose composer read empty twice, cancels inside herdr-core's
-- draft hold, and records one attempt per note per terminal. The supervisor therefore
-- wakes once per note: it points at the oldest pending note not yet attempted, and when
-- every pending note was attempted it settles without typing. The owner authorized
-- these scheduled wakes on 2026-11-30 (see SKILL.md). run(args) executes hc-notify and
-- returns its exit code and stdout; it is a port so tests can script it.
local json=require('cjson.safe')
local M={}

function M.new(target,run,timeout)
	local adapter={}

	-- A plain notice resolves the agent (live, unambiguous) without typing anything.
	function adapter.verify()
		if run({target.agent,'llmsend reminder check'})==0 then return true end
		return false,'hc-agent-unavailable'
	end

	function adapter.deliver(_,_,names)
		for _,name in ipairs(names or {}) do
			local code,out=run({target.agent,'--wake',target.project..'/inbox/'..name,'--timeout',tostring(timeout())})
			local reply=json.decode(out or '')
			local status=type(reply)=='table' and reply.status or nil
			local reason=type(reply)=='table' and type(reply.reason)=='string' and reply.reason or nil
			if code==0 and status=='already-attempted' then
				-- Once per note: try the next pending note.
			elseif code==0 and status=='submitted' then
				return {status='delivered',receipt=name}
			elseif code==3 then
				return {status='deferred',reason=reason or 'hc-wake-deferred'}
			elseif code==4 then
				return {status='unconfirmed',reason=reason or 'hc-wake-unconfirmed'}
			else
				return {status='failed',reason=reason or ('hc-notify exited '..tostring(code))}
			end
		end
		return {status='already-attempted'}
	end

	return adapter
end

return M
