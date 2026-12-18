-- Filetype detection
vim.filetype.add({
  extension = {
    djot = "djot",
    apns = "apns",
  },
})

-- Inlay hints and Copilot suggestions
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
    end
    if client and client.name == "copilot" then
      vim.lsp.inline_completion.enable(true)
    end
  end,
})

-- Eslint auto fix on save
local base_on_attach = vim.lsp.config.eslint.on_attach
vim.lsp.config("eslint", {
  on_attach = function(client, bufnr)
    if not base_on_attach then return end

    base_on_attach(client, bufnr)
    vim.api.nvim_create_autocmd("BufWritePre", {
      buffer = bufnr,
      command = "LspEslintFixAll",
    })
  end,
})

-- Forward attention codes from terminal buffers (e.g. Claude Code in sidekick) to
-- the outer terminal. Neovim swallows them otherwise, so Zellij's inbox only sees
-- the pane go quiet. OSC 9 / 99 / 777 are notifications ("needs you"); OSC 9;4 is
-- progress ("working" / done). OSC 7501 is the program-status protocol that Claude
-- Code 2.1.295+ uses (idle / working / done / blocked / error) and Zellij reads natively.
-- OSC 0 / 2 is the window title Claude sets to the session's topic. Zellij names the tab
-- after it, so pass it on, but only from sidekick CLIs so plain shells don't rename the tab.
local osc_forward = vim.api.nvim_create_augroup("osc_forward", { clear = true })
local progress_bufs = {}
local status_bufs = {}
local title_bufs = {}

vim.api.nvim_create_autocmd("TermRequest", {
  group = osc_forward,
  callback = function(ev)
    local seq = ev.data.sequence
    if seq:match("^\27%]7501;%?") then
      -- Claude Code probes "OSC 7501 ; ?" at startup and only reports status if the
      -- terminal answers. Neovim doesn't, so answer for the outer terminal (Zellij).
      local chan = vim.bo[ev.buf].channel
      if chan and chan > 0 then pcall(vim.api.nvim_chan_send, chan, "\27]7501;?\27\\") end
    elseif seq:match("^\27%]7501;") then
      local state = seq:match("state=(%a+)")
      if state then status_bufs[ev.buf] = (state ~= "clear" and state ~= "idle") or nil end
      vim.api.nvim_ui_send(seq .. (ev.data.terminator or "\27\\"))
    elseif seq:match("^\27%]9;") or seq:match("^\27%]99;") or seq:match("^\27%]777;notify;") then
      local state = seq:match("^\27%]9;4;(%d)")
      if state then progress_bufs[ev.buf] = state ~= "0" or nil end
      vim.api.nvim_ui_send(seq .. (ev.data.terminator or "\a"))
    elseif seq:match("^\27%][02];") and vim.b[ev.buf].sidekick_cli then
      title_bufs[ev.buf] = true
      vim.api.nvim_ui_send(seq .. (ev.data.terminator or "\a"))
    end
  end,
})

-- A terminal that dies mid-task never sends "done", so clear its progress/status
vim.api.nvim_create_autocmd({ "TermClose", "BufWipeout" }, {
  group = osc_forward,
  callback = function(ev)
    if progress_bufs[ev.buf] then
      progress_bufs[ev.buf] = nil
      vim.api.nvim_ui_send("\27]9;4;0;\a")
    end
    if status_bufs[ev.buf] then
      status_bufs[ev.buf] = nil
      vim.api.nvim_ui_send("\27]7501;state=clear\27\\")
    end
    if title_bufs[ev.buf] then
      title_bufs[ev.buf] = nil
      vim.api.nvim_ui_send("\27]2;\a")
    end
  end,
})
