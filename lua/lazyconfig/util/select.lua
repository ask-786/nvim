local M = {}

-- Motions for the far end of the selection. `grow` moves it away from the
-- cursor, `shrink` brings it back.
local motions = {
	word = {
		[1] = { grow = 'e', shrink = 'w' },
		[-1] = { grow = 'b', shrink = 'ge' },
	},
	char = {
		[1] = { grow = 'l', shrink = 'l' },
		[-1] = { grow = 'h', shrink = 'h' },
	},
}

---Whether position `a` comes before position `b` ({ row, col } pairs)
local function before(a, b)
	return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
end

---Returns a mapping that moves the far end of the selection while the cursor
---stays put, starting a selection first when in normal mode. Running it all in
---one callback avoids redrawing the cursor at the far end.
---@param kind 'word' | 'char'
---@param direction 1 | -1
---@return function
M.select = function(kind, direction)
	return function()
		local count = vim.v.count1
		local view = vim.fn.winsaveview()
		local cursor = vim.api.nvim_win_get_cursor(0)

		if vim.fn.mode() == 'n' then
			vim.cmd('normal! v')
			-- Going forward, the letter under the cursor is the first one
			if kind == 'char' and direction == 1 then
				count = count - 1
			end
		end

		-- Separate commands, as a failed motion cancels the rest of a `normal!`
		vim.cmd('normal! o')
		for _ = 1, count do
			local far = vim.api.nvim_win_get_cursor(0)
			local shrinking
			if direction == 1 then
				shrinking = before(far, cursor)
			else
				shrinking = before(cursor, far)
			end

			local motion = motions[kind][direction]
			vim.cmd('normal! ' .. (shrinking and motion.shrink or motion.grow))

			-- Stop at the cursor instead of jumping past it
			if shrinking then
				local new = vim.api.nvim_win_get_cursor(0)
				if before(new, cursor) ~= before(far, cursor) then
					vim.api.nvim_win_set_cursor(0, cursor)
				end
			end
		end
		vim.cmd('normal! o')

		vim.fn.winrestview(view)
	end
end

return M
