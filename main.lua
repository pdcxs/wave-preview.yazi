local M = {}

function M:peek(job)
	local start = os.clock()
	local cache = ya.file_cache(job)
	if not cache then
		return
	end

	local png = cache .. ".png"

	local cha = fs.cha(Url(png))
	if not cha or cha.len < 100 then
		ya.dbg("Cache miss or invalid → force preload in peek")
		self:preload(job) -- 直接在 peek 里调用 preload
	end

	cha = fs.cha(Url(png))
	if cha and cha.len > 100 then
		ya.image_show(Url(png), job.area)
		ya.preview_widgets(job, {})
	else
		ya.text("Failed to generate waveform", job.area)
	end

	ya.sleep(math.max(0, 0.1 + start - os.clock()))
end

function M:seek(job, units)
	local h = cx.active.current.hovered
	if h and h.url == job.file.url then
		local step = ya.clamp(-1, units, 1)
		ya.manager_emit("peek", { math.max(0, cx.active.preview.skip + step), only_if = job.file.url })
	end
end

function M:preload(job)
	ya.dbg("Preloading audio-preview, skip = " .. tostring(job.skip or 0))

	local cache = ya.file_cache(job)
	if not cache then
		return 2
	end

	local png_cache = cache .. ".png"
	local url_str = tostring(job.file.url)
	local real_path = url_str:gsub("^search://[^/]+/", "")

	ya.err("Generating waveform ... " .. tostring(job.file.url))

	local cmd = string.format(
		'ffmpeg -i "%s" -filter_complex "color=c=black:s=800x200[bg];[0:a]showwavespic=s=800x200:colors=cyan[wave];[bg][wave]overlay" -frames:v 1 -y "%s" 2>nul',
		real_path,
		png_cache
	)

	local ok, err = os.execute(cmd)
	if ok then
		ya.dbg("Waveform generated OK")
		return 1
	else
		ya.err("ffmpeg failed: " .. tostring(err))
		return 2
	end
end

return M
