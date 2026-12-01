package.path="./miuread.koplugin/?.lua;"..package.path
local paths={
    ["/data/prefetch/book/1-clean.epub"]="file",
    ["/data/prefetch/book/2-notes.txt"]="file",
    ["/data/prefetch/book/3-online.epub"]="file",
    ["/data/prefetch/book/4-clean.epub"]="directory",
    ["/data/prefetch/book/document-online.pdf"]="file",
    ["/data/prefetch/alias"]="link",
    ["/books/ordinary.epub"]="file",
}
local function attributes(path,key)
    local mode=paths[path]
    if key=="mode" then return mode end
    return mode and {mode=mode,size=100} or nil
end
package.loaded["libs/libkoreader-lfs"]={attributes=attributes,symlinkattributes=attributes}
package.loaded["miuread.json"]={encode=function(value) return value end,decode=function(value) return value end}
package.loaded["miuread.subprocess_hygiene"]={close_inherited_sockets=function() end}
package.loaded["ui/uimanager"]={scheduleIn=function() end}
package.loaded.logger={}
local launches=0
package.loaded["ffi/util"]={
    runInSubProcess=function(task) launches=launches+1; task(); return launches end,
    isSubProcessDone=function() return true end,
}
local U=require("miuread.util")
local payload
U.atomic_write=function(_,value) payload=value; return true end
U.read_file=function() return payload end
local original_remove=os.remove
os.remove=function(path) paths[path]=nil; return true end

local Store={data_dir="/data",prefetch_dir="/data/prefetch",cache_books_dir="/data/cache",
    covers_dir="/data/covers",temp_dir="/data/tmp",books_root=function() return "/books" end}
local task=require("miuread.cache_cleanup_task"):new(Store)
local policy={mode="prefetch_delete"}
local result
local function done(value) result=value end
for _,path in ipairs({"/data/prefetch/book/3-online.epub","/data/prefetch/book/document-online.pdf",
    "/data/prefetch/book/4-clean.epub","/data/prefetch/../5-clean.epub",
    "/data/prefetch/alias/1-clean.epub","/books/ordinary.epub"}) do
    assert(task:start({path},done,policy) and not result.ok and launches==0,path)
end
assert(task:start({"/data/prefetch/book/1-clean.epub","/data/prefetch/book/2-notes.txt"},done,policy))
task:_finish(task.job)
assert(result.ok and result.removed==2 and result.freed_bytes==200)
assert(paths["/books/ordinary.epub"] and paths["/data/prefetch/book/3-online.epub"])
os.remove=original_remove
