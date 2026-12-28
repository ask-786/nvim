local M = {}

---@class SwapSpan
---@field from integer 0-indexed start byte (inclusive)
---@field to integer 0-indexed end byte (exclusive)

-- `\k` follows 'iskeyword', so a "word" is the same thing `*` and `iw` use.
-- `.` matches a full character, including multibyte and composing ones.
local patterns = { word = [[\k\+]], char = '.' }

---@param line string
---@param pattern string
---@return SwapSpan[]
local function get_spans(line, pattern)
	local spans, pos = {}, 0
	while pos < #line do
		local match = vim.fn.matchstrpos(line, pattern, pos)
		if match[2] < 0 then
			break
		end
		table.insert(spans, { from = match[2], to = match[3] })
		pos = match[3]
	end
	return spans
end

---@param kind 'word' | 'char'
---@param direction 1 | -1
---@param count integer
local function swap(kind, direction, count)
	if not vim.bo.modifiable then
		vim.notify('Buffer is not modifiable', vim.log.levels.WARN)
		return
	end

	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	local line = vim.api.nvim_get_current_line()
	local spans = get_spans(line, patterns[kind])

	-- Span under the cursor, or the next one when between words (like <cword>)
	local current
	for i, span in ipairs(spans) do
		if col < span.to then
			current = i
			break
		end
	end

	local target = current
		and math.max(1, math.min(#spans, current + direction * count))
	if not current or target == current then
		vim.notify(('No %s to swap with'):format(kind), vim.log.levels.INFO)
		return
	end

	-- Move the current text to the target slot and shift the ones in between,
	-- leaving the separators (spaces, commas, ...) where they are.
	local texts = {}
	for i, span in ipairs(spans) do
		texts[i] = line:sub(span.from + 1, span.to)
	end
	table.insert(texts, target, table.remove(texts, current))

	local first, last = math.min(current, target), math.max(current, target)
	local start = spans[first].from
	local result, new_col = '', start
	for i = first, last do
		if i > first then
			result = result .. line:sub(spans[i - 1].to + 1, spans[i].from)
		end
		if i == target then
			new_col = start + #result
		end
		result = result .. texts[i]
	end

	vim.api.nvim_buf_set_text(
		0,
		row - 1,
		start,
		row - 1,
		spans[last].to,
		{ result }
	)

	-- Follow the moved text, keeping the cursor's place inside it
	local offset = math.max(0, col - spans[current].from)
	vim.api.nvim_win_set_cursor(0, { row, new_col + offset })
end

---Returns an `expr` mapping that swaps the word/char under the cursor with its
---neighbour on the same line. Goes through 'operatorfunc' so `.` repeats it.
---@param kind 'word' | 'char'
---@param direction 1 | -1
---@return fun(): string
M.swap = function(kind, direction)
	return function()
		local count = vim.v.count1
		M.operatorfunc = function()
			swap(kind, direction, count)
		end
		vim.o.operatorfunc = 'v:lua.require\'lazyconfig.util.swap\'.operatorfunc'
		-- `l` is a dummy motion that keeps the cursor in place; the count lands on
		-- it harmlessly, since the real one is captured above
		return 'g@l'
	end
end

return M
