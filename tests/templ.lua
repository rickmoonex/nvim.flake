-- Run with the built nvim: nvim --headless -c 'luafile tests/templ.lua'
local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
vim.fn.writefile({ "module example.com/templ-test", "", "go 1.23" }, dir .. "/go.mod")
vim.fn.writefile({ "package main", "", "templ Hello(name string) {", "<div>Hello { name }</div>", "}" }, dir .. "/example.templ")
vim.cmd.edit(vim.fn.fnameescape(dir .. "/example.templ"))

local function client(name)
	return vim.lsp.get_clients({ bufnr = 0, name = name })[1]
end

assert(vim.bo.filetype == "templ")
assert(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()])
assert(vim.wait(20000, function() return client("templ") and client("html") and client("emmet_language_server") end, 100))

local format = vim.lsp.buf.format
vim.lsp.buf.format = function(opts)
	assert(opts.filter({ name = "templ" }))
	assert(not opts.filter({ name = "html" }))
	format(opts)
end
vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<leader>gf", true, false, true), "xt", false)
assert(vim.api.nvim_buf_get_lines(0, 3, 4, false)[1]:match("^\t<div>"))

vim.api.nvim_buf_set_lines(0, 3, 4, false, { "\t<div>" })
local namespace = vim.lsp.diagnostic.get_namespace(client("templ").id)
assert(vim.wait(15000, function() return #vim.diagnostic.get(0, { namespace = namespace }) > 0 end, 100))

vim.fn.delete(dir, "rf")
print("templ support OK")
vim.cmd("qa!")
