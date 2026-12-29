return {
	"rest-nvim/rest.nvim",
	build = false,       -- skip the luarocks/rockspec build that breaks on tree-sitter-http
	ft = "http",
	cmd = "Rest",
	dependencies = {
		"nvim-neotest/nvim-nio",
		"j-hui/fidget.nvim",
	},
}
