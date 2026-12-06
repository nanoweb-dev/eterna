local selected_or_hovered = ya.sync(function()
	local tab = cx.active
	local paths = {}
	for _, f in pairs(tab.selected) do
		local u = f.url or f
		paths[#paths + 1] = tostring(u)
	end
	if #paths == 0 and tab.current.hovered then
		local u = tab.current.hovered.url or tab.current.hovered
		paths[1] = tostring(u)
	end
	return paths
end)

return {
	entry = function(self, job)
		local paths = selected_or_hovered()
		if #paths == 0 then
			ya.notify { title = "Корзина", content = "Нет выбранных файлов", timeout = 2, level = "warn" }
			return
		end

		local config_home = os.getenv("YAZI_CONFIG_HOME") or (os.getenv("HOME") .. "/.config/yazi")
		local script = config_home .. "/restore.sh"
		local child, err = Command("bash")
			:arg(script)
			:args(paths)
			:stdout(Command.PIPED)
			:stderr(Command.PIPED)
			:spawn()

		if not child then
			ya.notify { title = "Ошибка", content = "Не удалось запустить restore.sh: " .. tostring(err), timeout = 3, level = "error" }
			return
		end

		local output, wait_err = child:wait_with_output()
		if output and output.status.success() then
			local out_str = output.stdout or ""
			if #out_str > 0 then
				ya.notify { title = "Корзина (Trash)", content = out_str:gsub("\n$", ""), timeout = 4, level = "info" }
			else
				ya.notify { title = "Корзина (Trash)", content = "Файлы успешно восстановлены!", timeout = 3, level = "info" }
			end
		else
			local err_str = (output and output.stderr and #output.stderr > 0) and output.stderr or tostring(wait_err)
			ya.notify { title = "Ошибка восстановления", content = err_str:gsub("\n$", ""), timeout = 4, level = "error" }
		end
	end,
}
