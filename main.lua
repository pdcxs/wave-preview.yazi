local M = {}

local function format_duration(sec)
	sec = tonumber(sec)
	if not sec then
		return "00:00"
	end
	local s = math.floor(sec)
	local m = math.floor(s / 60)
	s = s % 60
	return string.format("%02d:%02d", m, s)
end

function M:preload(job)
	ya.dbg("Preloading audio-preview, skip = " .. tostring(job.skip or 0))

	local cache_url = ya.file_cache(job)
	if not cache_url then
		ya.err("ya.file_cache returned nil")
		return 2
	end

	local png_url = Url(tostring(cache_url) .. ".png")
	local png_path = tostring(png_url)

	ya.err("png_url: " .. png_path)

	if fs.cha(png_url) then
		ya.err("Cache exists, skipping generation")
		return 1
	end

	local url_str = tostring(job.file.url)
	local real_path = url_str:gsub("^search://[^/]+/", "")
	ya.err("Real path for ffmpeg: " .. real_path)

	local probe_child = Command("ffprobe")
		:arg("-v")
		:arg("error")
		:arg("-show_entries")
		:arg("format=duration")
		:arg("-of")
		:arg("default=noprint_wrappers=1:nokey=1")
		:arg(real_path)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:spawn()

	if not probe_child then
		ya.err("Spawn ffprobe failed")
		return 2
	end

	local probe_out = probe_child:wait_with_output()
	if not probe_out or not probe_out.status.success then
		ya.err("ffprobe failed, exit code: " .. (probe_out and probe_out.status.code or "nil"))
		if probe_out and probe_out.stderr then
			ya.err("ffprobe stderr:\n" .. probe_out.stderr)
		end
		return 2
	end

	local duration_sec = probe_out.stdout and probe_out.stdout:match("[%d%.]+") or nil
	local duration_str = format_duration(duration_sec)
	ya.err("Duration: " .. duration_str)

	local duration_escaped = duration_str:gsub(":", "\\:")
	local filter_complex = string.format(
		"color=c=black:s=800x200[bg];[0:a]showwavespic=s=800x200:colors=cyan[wave];[bg][wave]overlay,drawtext=fontfile=C\\\\:/Windows/Fonts/times.ttf:fontcolor=white:fontsize=28:text='Duration\\: %s':x=(w-text_w)-10:y=(h-text_h)-10[v]",
		duration_escaped
	)

	local cmd = string.format(
		'ffmpeg -i "%s" -filter_complex "%s" -map "[v]" -frames:v 1 -y "%s" 2>nul >nul',
		real_path,
		filter_complex,
		png_path
	)
	ya.err("Executing: " .. cmd)

	local ok = os.execute(cmd)
	if ok then
		ya.err("Generation done: png written with duration overlay")
		return 1
	else
		ya.err("ffmpeg failed, exit code: " .. tostring(ok))
		return 2
	end
end

function M:peek(job)
	local area = job.area
	if area.h < 5 then
		return
	end

	local cache_url = ya.file_cache(job)
	if not cache_url then
		ya.preview_widget(job, ui.Text("No cache available"))
		return
	end

	local png_url = Url(tostring(cache_url) .. ".png")
	if fs.cha(png_url) then
		ya.image_show(png_url, area)
	else
		ya.preview_widget(job, ui.Text("Generating waveform..."))
	end
end

function M:seek(job, units)
	local h = cx.active.current.hovered
	if h and h.url == job.file.url then
		local step = ya.clamp(-1, units, 1)
		ya.emit("peek", { math.max(0, cx.active.preview.skip + step), only_if = job.file.url })
	end
end

return M
