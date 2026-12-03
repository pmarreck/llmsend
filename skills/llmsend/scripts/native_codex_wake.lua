local directory=arg[0]:match('^(.*)/') or '.'
package.path=directory..'/?.lua;'..package.path
local socket,project,thread,operation,note,dry,timeout=unpack(arg)
local json=require('cjson.safe')
local rpc,reason=require('unix_rpc').connect(socket,tonumber(timeout))
if not rpc then
	print(assert(json.encode({status='deferred',reason=reason})))
	return
end
local native=require('native_delivery').new(rpc,{project=project,thread=thread~='' and thread or nil})
local result
if dry=='1' then
	local verified,why=native.verify()
	result=verified and {status='dry-run'} or {status='deferred',reason=why}
elseif require('lfs').attributes(note,'mode')~='file' then
	result={status='note-gone'}
else
	result=native.deliver('📬 LLMsend note for you: read and process '..note,operation)
	if result.status=='delivered' then result.status='submitted' end
end
rpc.close()
print(assert(json.encode(result)))
