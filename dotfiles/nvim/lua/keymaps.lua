local set = vim.keymap.set

-- Clipboard
set({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
set({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from system clipboard" })

-- Grug far
set("n", "<leader>g", "<CMD>GrugFar<CR>", { desc = "Open GrugFar" })

-- Testing
set("n", "<leader>tr", function()
  require("neotest").run.run()
end, { desc = "Run nearest test" })

-- Code
set('n', '<leader>aa', function() require("sidekick.cli").toggle() end,
  { desc = "sidekick toggle cli" })

set('n', '<leader>ac', function() require("sidekick.cli").toggle({ name = "claude" }) end,
  { desc = "sidekick claude" })

-- Pick a past agent thread with `atuin resume`, then reopen it as a sidekick session.
-- `--print` makes atuin emit the resume command instead of running it; we run that
-- command inside a sidekick terminal so it gets the normal split/toggle behavior.
set('n', '<leader>ar', function()
  local out = vim.fn.tempname()
  local buf = vim.api.nvim_create_buf(false, true)
  local w, h = math.floor(vim.o.columns * 0.8), math.floor(vim.o.lines * 0.7)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor", style = "minimal", border = "rounded", title = " atuin resume ",
    width = w, height = h,
    col = math.floor((vim.o.columns - w) / 2), row = math.floor((vim.o.lines - h) / 2),
  })
  vim.fn.jobstart({ "sh", "-c", 'atuin resume --print > "$1"', "sh", out }, {
    term = true,
    on_exit = function()
      if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
      local f = io.open(out, "r")
      if not f then return end
      local cmdline = vim.trim(f:read("a") or "")
      f:close()
      os.remove(out)
      if cmdline == "" then return end -- picker cancelled
      vim.schedule(function()
        local name = "atuin_resume"
        local cli = require("sidekick.config").cli
        cli.tools[name] = { cmd = { "sh", "-c", cmdline }, is_proc = "\\<claude\\>" }
        require("sidekick.cli").show({ name = name, focus = true })
      end)
    end,
  })
  vim.cmd.startinsert()
end, { desc = "sidekick resume (atuin)" })

set('n', '<leader>as', function() require("sidekick.cli").select({ filter = { installed = true } }) end,
  { desc = "Select CLI" })

set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Actions" })
set({ "n", "i", "v" }, "<tab>", function()
  if require("sidekick").nes_jump_or_apply() then
    return
  end

  if vim.lsp.inline_completion.get() then
    return
  end
  return "<tab>"
end, { expr = true, desc = "Goto/Apply Next Edit Suggestion" })

set("n", "g?", function() vim.diagnostic.open_float() end, { desc = "Show Diagnostic" })

-- Get file name
set('n', '<leader>cf', ":let @+=expand('%:.')<cr>", { desc = 'Copy relative path' })
set('n', '<leader>cF', ':let @+=@%<cr>', { desc = 'Copy absolute path' })


-- Mutli-cursor
set({ "v", "x" }, "<leader>s", function() require("multicursor-nvim").matchCursors() end,
  { desc = "[MULTC] All Search Matches" })
set("n", ",", function() require("multicursor-nvim").clearCursors() end, { desc = "[MULTC] Clear Cursors" })

-- Lazygit
-- Using JJ for now

-- Jujutsu UI
set("n", "<M-g>", function()
  if vim.env.ZELLIJ then
    vim.system({
      "zellij", "run",
      "--floating", "--close-on-exit",
      "--width", "90%", "--height", "90%",
      "--name", "jjui",
      "--cwd", vim.fn.getcwd(),
      "--", "jjui",
    })
  else
    Snacks.terminal("jjui", {
      win = {
        style = "lazygit",
      },
    })
  end
end, { desc = "Jujutsu UI" })

-- Snacks
set("n", "<leader>sd", function() Snacks.picker.diagnostics() end, { desc = "Diagnostics" })
set("n", "<leader>jc", function() require("jj.picker").conflict_sections() end, { desc = "JJ conflict sections" })
set("n", "<leader>jj", function() require("jj.picker").status() end, { desc = "Jujutsu status" })
set("n", "<leader>jd", function() require("jj-status").open() end, { desc = "Jujutsu status + diagnostics" })
set("n", "<leader>jh", function() require("jj.picker").file_history() end, { desc = "Jujutsu file history" })
set("n", "<leader>f", function() Snacks.picker.files() end, { desc = "Find Files" })
set("n", "<leader>/", function() Snacks.picker.grep() end, { desc = "Live Grep" })
set("n", "<leader>b", function()
  Snacks.picker.buffers({
    current = false,
    sort_lastused = true,
  })
end, { desc = "Buffers" })
set("n", "<leader>B", function()
  Snacks.picker.buffers({
    current = false,
    sort_lastused = true,
    title = "Diff current buffer with...",
    confirm = function(picker, item)
      picker:close()
      if not item or not item.buf then return end
      vim.cmd("diffthis")
      vim.cmd("vertical sbuffer " .. item.buf)
      vim.cmd("diffthis")
    end,
  })
end, { desc = "Diff with buffer" })
set("n", "gd", function() Snacks.picker.lsp_definitions() end, { desc = "Go to Definition" })
set("n", "gD", function() Snacks.picker.lsp_declarations() end, { desc = "Go to Declaration" })
set("n", "gR", function() Snacks.picker.lsp_references() end, { desc = "Go to References" })
set("n", "gI", function() Snacks.picker.lsp_implementations() end, { desc = "Go to Implementations" })
set("n", "<leader>.", function() Snacks.scratch() end, { desc = "Toggle Scratch Buffer" })
set("n", "<leader>S", function() Snacks.scratch.select() end, { desc = "Select Scratch Buffer" })

-- Flash
set({ "n", "x", "o" }, "gw", function()
  require("flash").jump()
end, { desc = "Flash" })

set({ "n", "x", "o" }, "S", function()
  require("flash").treesitter()
end, { desc = "Flash Treesitter" })

set("o", "r", function()
  require("flash").remote()
end, { desc = "Remote Flash" })

set({ "o", "x" }, "R", function()
  require("flash").treesitter_search()
end, { desc = "Treesitter Search" })

set("c", "<c-s>", function()
  require("flash").toggle()
end, { desc = "Toggle Flash Search" })

-- Package Info Typescript
set("n", "<leader>ns", function() require("package-info").show() end,
  { silent = true, desc = "Show Package Info" })
set("n", "<leader>np", function() require("package-info").change_version() end,
  { silent = true, desc = "Change Package Version" })

-- Plugins
set("n", "<leader>u", function() vim.pack.update() end, { desc = "Update Plugins" })

-- Yazi
set({ "n", "v" }, "<M-y>", "<cmd>Yazi<cr>", {
  desc = "Open yazi at the current file"
})

-- Neovim's terminal can't show images, so run yazi in a zellij pane to get image and
-- mddog previews. The file picked with Enter opens in this Neovim.
set("n", "<M-Y>", function()
  if not vim.env.ZELLIJ then return vim.cmd("Yazi") end
  local chosen = vim.fn.tempname()
  local file = vim.api.nvim_buf_get_name(0)
  local target = vim.uv.fs_stat(file) and file or vim.fn.getcwd()
  vim.system({
    "zellij", "run",
    "--floating", "--close-on-exit", "--block-until-exit",
    "--width", "90%", "--height", "90%",
    "--name", "yazi",
    "--cwd", vim.fn.getcwd(),
    "--", "yazi", "--chooser-file=" .. chosen, target,
  }, {}, vim.schedule_wrap(function()
    if not vim.uv.fs_stat(chosen) then return end
    for _, path in ipairs(vim.fn.readfile(chosen)) do
      vim.cmd.edit(vim.fn.fnameescape(path))
    end
    vim.fn.delete(chosen)
  end))
end, { desc = "Open yazi in a zellij pane (image previews)" })

-- mddog refuses to run inside zellij, so preview in a separate Ghostty window
set("n", "<leader>mp", function()
  local file = vim.api.nvim_buf_get_name(0)
  if vim.fn.has("mac") == 0 then
    return vim.notify("mddog preview is only set up for macOS", vim.log.levels.WARN)
  end
  if not vim.uv.fs_stat(file) then
    return vim.notify("mddog: save the buffer to a file first", vim.log.levels.WARN)
  end
  vim.cmd("silent! update")
  vim.system({
    "open", "-na", "Ghostty", "--args", "--fullscreen=false",
    "-e", "env", "-u", "ZELLIJ", "/opt/homebrew/bin/mdd", file,
  })
end, { desc = "Preview Markdown in mddog" })

set("n", "<leader>cw", "<cmd>Yazi cwd<cr>", {
  desc = "Open the file manager in nvim's working directory"
})

set("n", "<c-up>", "<cmd>Yazi toggle<cr>", {
  desc = "Resume the last yazi session"
})
