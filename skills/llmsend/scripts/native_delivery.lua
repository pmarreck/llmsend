-- Native thread delivery policy. The RPC port owns transport and deadlines.
local M={}

-- For a verified daemon client without a UUID in its argv, accept only one
-- loaded project thread. Persisted and loaded are independent queries.
local function project_thread(rpc,project,loaded)
	local cursor,found
	for _=1,16 do
		local reply=rpc.request('thread/list',{cursor=cursor,limit=100,cwd=project,useStateDbOnly=true})
		if not reply or type(reply.data)~='table' then return nil,'native-project-list-unavailable' end
		for _,thread in ipairs(reply.data) do
			if thread.cwd==project and loaded[thread.id] then
				if found and found~=thread.id then return nil,'native-project-ambiguous' end
				found=thread.id
			end
		end
		cursor=type(reply.nextCursor)=='string' and reply.nextCursor or nil
		if not cursor then return found,'native-thread-not-loaded' end
	end
	return nil,'native-project-list-unavailable'
end

function M.new(rpc,target)
	local initialized=false
	local function verify()
		if not initialized then
			local reply=rpc.request('initialize',{clientInfo={name='llmsend',version='1'}})
			if not reply then return false,'native-initialize-failed' end
			rpc.notify('initialized',{})
			initialized=true
		end
		local cursor,loaded=nil,{}
		for _=1,16 do
			local reply=rpc.request('thread/loaded/list',{cursor=cursor,limit=100})
			if not reply or type(reply.data)~='table' then return false,'native-registry-unavailable' end
			for _,id in ipairs(reply.data) do loaded[id]=true end
			if target.thread and loaded[target.thread] then break end
			cursor=type(reply.nextCursor)=='string' and reply.nextCursor or nil
			if not cursor then break end
		end
		local id,reason=target.thread
		if not id then
			if cursor then return false,'native-registry-unavailable' end
			id,reason=project_thread(rpc,target.project,loaded)
		end
		if not id or not loaded[id] then return false,reason or 'native-thread-not-loaded' end
		local reply=rpc.request('thread/read',{threadId=id,includeTurns=false})
		local thread=reply and reply.thread
		if not thread or thread.id~=id or thread.cwd~=target.project then return false,'native-identity-mismatch' end
		if not thread.status or thread.status.type~='idle' then return false,'native-thread-not-idle' end
		return true,id
	end
	return {verify=verify,deliver=function(message,operation)
		local valid,id=verify()
		if not valid then return {status='deferred',reason=id} end
		local reply=rpc.request('turn/start',{threadId=id,clientUserMessageId=operation,
			input={{type='text',text=message}}})
		if not reply or not reply.turn or type(reply.turn.id)~='string' then
			return {status='unconfirmed',reason='native-acceptance-unconfirmed'}
		end
		return {status='delivered',receipt=reply.turn.id}
	end}
end
return M
