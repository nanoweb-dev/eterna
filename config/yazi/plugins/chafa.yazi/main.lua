local M = {}

function M:peek(job)
	local path = tostring(job.file.url)
	local w = math.max(10, job.area.w)
	local h = math.max(5, job.area.h)

	local child, err = Command("chafa")
		:args({
			"--probe", "off",
			"--polite", "on",
			"--passthrough", "none",
			"--animate", "off",
			"--symbols", "quad", "-w", "8",
			"-c", "full",
			"-s", string.format("%dx%d", w, h),
			path
		})
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:spawn()

	if not child then
		local text = ui.Text(string.format("Failed to start chafa: %s", err))
		ya.preview_widgets(job, { text:area(job.area) })
		return
	end

	local output, err = child:wait_with_output()
	if output and output.stdout and #output.stdout > 0 then
		local text = ui.Text.parse(output.stdout)
		ya.preview_widgets(job, { text:area(job.area) })
	elseif err then
		local text = ui.Text(string.format("Chafa error: %s", err))
		ya.preview_widgets(job, { text:area(job.area) })
	end
end

function M:seek() end

return M
