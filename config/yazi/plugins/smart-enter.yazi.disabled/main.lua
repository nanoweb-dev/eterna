local emit = ya.manager_emit or ya.emit

local get_target = ya.sync(function(st)
	local h = cx.active.current.hovered
	if not h then
		return nil
	end
	return {
		url = tostring(h.url),
		name = h.name or "",
		is_dir = h.cha.is_dir,
		mime = h.mime,
	}
end)

local function is_text_or_no_ext(target)
	local name = target.name
	if not name or name == "" then
		return true
	end

	-- Files without extension (e.g. Makefile, Dockerfile, LICENSE, README, test1, test2)
	-- or dotfiles without extra extension (e.g. .env, .bashrc, .gitignore)
	local ext = name:match("%.([^.]+)$")
	if not ext or ext == "" or (name:sub(1, 1) == "." and not name:sub(2):find("%.")) then
		return true
	end

	ext = ext:lower()
	local text_exts = {
		txt = true, md = true, markdown = true, rst = true, log = true,
		conf = true, cfg = true, cnf = true, ini = true, env = true,
		sh = true, bash = true, zsh = true, fish = true, ksh = true,
		json = true, yaml = true, yml = true, toml = true, xml = true,
		csv = true, tsv = true, sql = true, properties = true, service = true, socket = true,
		py = true, js = true, ts = true, jsx = true, tsx = true, vue = true, svelte = true,
		html = true, htm = true, css = true, scss = true, sass = true, less = true,
		c = true, cpp = true, cc = true, cxx = true, h = true, hpp = true,
		rs = true, go = true, java = true, kt = true, php = true, lua = true,
		pl = true, rb = true, swift = true, dart = true, zig = true, nim = true,
		diff = true, patch = true, gitignore = true, gitconfig = true, dockerignore = true,
	}
	if text_exts[ext] then
		return true
	end

	local mime = target.mime
	if mime and (mime:find("^text/") or mime:find("json") or mime:find("javascript") or mime:find("xml")) then
		return true
	end

	return false
end

local function entry(self, job)
	local target = get_target()
	if not target then
		return
	end

	-- 1. Directory -> enter directory
	if target.is_dir then
		emit("enter", {})
		return
	end

	-- 2. Text file or file without extension -> open in micro directly via native open
	if is_text_or_no_ext(target) then
		emit("open", {})
		return
	end

	-- 3. Non-text formats -> interactive open menu
	emit("open", { interactive = true })
end

return { entry = entry }
