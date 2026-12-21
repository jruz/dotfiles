require("nvim-paredit").setup({
  filetypes = { "scheme" },
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "scheme",
  callback = function(event)
    require("config.scheme-menu")(event.buf)
  end,
})

vim.g.rainbow_delimiters = {
  whitelist = { "scheme" },
}
