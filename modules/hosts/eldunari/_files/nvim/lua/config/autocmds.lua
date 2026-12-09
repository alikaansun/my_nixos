-- luaConfigRC.fileTypes
vim.filetype.add({
  extension = {
    dat = "csv",
    pyxs = "python",
  },
})

-- luaConfigRC.autoSave
vim.api.nvim_create_autocmd({ "FocusLost", "BufLeave", "WinLeave" }, {
  command = "silent! wall",
})
