-- Runs PostInstall on a tree whose symlinks lead outside the install directory once the
-- hook moves things, and checks that nothing out there changed.
-- Usage, from the repository root: lua tests/post_install.lua
local tmp = assert(io.popen("mktemp -d"):read("*l"))

local function sh(command)
	local ok = os.execute("cd '" .. tmp .. "' && " .. command)
	assert(ok == true or ok == 0, "command failed: " .. command)
end

local function read(path)
	local file = assert(io.open(tmp .. "/" .. path))
	local content = file:read("*a")
	file:close()
	return content
end

local function write(path, content)
	local file = assert(io.open(tmp .. "/" .. path, "w"))
	file:write(content)
	file:close()
end

package.preload["util"] = function()
	return {
		getOsName = function()
			return "linux"
		end,
	}
end
RUNTIME = { osType = "linux" }
PLUGIN = {}
dofile("hooks/post_install.lua")

local function install()
	return pcall(PLUGIN.PostInstall, PLUGIN, { rootPath = tmp .. "/root" })
end

-- A normal JAR
sh("mkdir root jar && touch jar/aapt2 && cd jar && zip -qy ../root/aapt2-1.0-linux.jar aapt2")
assert(install())
sh("test -x root/aapt2")

-- A JAR whose `aapt2` is a link to a file outside
sh("rm -rf root jar && mkdir root jar && touch sentinel && chmod 600 sentinel")
sh("ln -s ../sentinel jar/aapt2 && cd jar && zip -qy ../root/aapt2-1.0-linux.jar aapt2")
assert(not install(), "a symlinked aapt2 was accepted")
sh("test ! -x sentinel")

os.execute("rm -rf '" .. tmp .. "'")
print("ok")
