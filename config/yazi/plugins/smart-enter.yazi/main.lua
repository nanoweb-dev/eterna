--- @sync entry
local M = {}

function M:entry()
	local h = cx.active.current.hovered
	if h and h.cha.is_dir then
		(ya.emit or ya.manager_emit)("enter", {})
	else
		(ya.emit or ya.manager_emit)("open", {})
	end
end

return M
