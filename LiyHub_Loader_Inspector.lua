-- Read-only LiyHub loader inspector. Does not execute downloaded code.
local url = "https://api.liyhub.xyz/loader"
local success, result = pcall(function()
    return game:HttpGet(url)
end)
if success and type(result) == "string" then
    print("[LiyHub Inspector] Response length:", #result)
    print("[LiyHub Inspector] First 500 characters:")
    print(result:sub(1, 500))
else
    warn("[LiyHub Inspector] Request failed:", tostring(result))
end
