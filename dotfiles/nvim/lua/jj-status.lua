-- On-demand snapshot of `jj diff --summary` with per-file diagnostic counts.
-- Diagnostics come from loaded buffers with an attached LSP only; files that
-- haven't been analyzed show "–" so "clean" and "unknown" look different.
local M = {}

local STATUS_HL = { M = "DiagnosticWarn", A = "DiagnosticOk", D = "DiagnosticError", R = "DiagnosticInfo", C = "DiagnosticInfo" }

local function parse(line)
  local status, path = line:match("^(%a) (.+)$")
  if not status then return end
  -- Renames look like "R src/{old => new}.lua" or "R old => new"
  local prefix, new, suffix = path:match("^(.-){.- => (.-)}(.*)$")
  if prefix then
    path = prefix .. new .. suffix
  else
    path = path:match(" => (.+)$") or path
  end
  return status, path
end

local function diag_counts(abs)
  local buf = vim.fn.bufnr(abs)
  if buf == -1 or not vim.api.nvim_buf_is_loaded(buf) or #vim.lsp.get_clients({ bufnr = buf }) == 0 then
    return nil
  end
  local c = vim.diagnostic.count(buf)
  return { err = c[vim.diagnostic.severity.ERROR] or 0, warn = c[vim.diagnostic.severity.WARN] or 0 }
end

function M.open()
  local res = vim.system({ "jj", "--no-pager", "--color=never", "diff", "--summary" }, { text = true }):wait()
  if res.code ~= 0 then
    return vim.notify("jj diff failed: " .. (res.stderr or ""), vim.log.levels.ERROR)
  end

  local cwd = vim.fn.getcwd()
  local items = {}
  for _, line in ipairs(vim.split(res.stdout, "\n", { trimempty = true })) do
    local status, path = parse(line)
    if status then
      local abs = vim.fs.joinpath(cwd, path)
      local d = diag_counts(abs)
      items[#items + 1] = {
        text = path,
        file = abs,
        status = status,
        diag = d,
        -- errors first, then warnings, then unknown, then clean
        sort_key = d and (d.err > 0 and 0 or d.warn > 0 and 1 or 3) or 2,
      }
    end
  end

  if #items == 0 then
    return vim.notify("jj: no changes", vim.log.levels.INFO)
  end
  table.sort(items, function(a, b)
    if a.sort_key ~= b.sort_key then return a.sort_key < b.sort_key end
    return a.text < b.text
  end)
  for i, item in ipairs(items) do item.idx = i end

  Snacks.picker({
    title = "JJ status (diagnostics)",
    items = items,
    format = function(item, picker)
      local icons = picker.opts.icons.diagnostics
      local ret = { { item.status .. " ", STATUS_HL[item.status] or "Normal" } }
      ret[#ret + 1] = { item.text }
      ret[#ret + 1] = { " " }
      if not item.diag then
        ret[#ret + 1] = { "–", "Comment" }
      else
        if item.diag.err > 0 then ret[#ret + 1] = { icons.Error .. item.diag.err .. " ", "DiagnosticError" } end
        if item.diag.warn > 0 then ret[#ret + 1] = { icons.Warn .. item.diag.warn, "DiagnosticWarn" } end
      end
      return ret
    end,
    preview = function(ctx)
      local item = ctx.item
      if not item then return end
      local fileset = 'file:"' .. item.text:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
      Snacks.picker.preview.cmd(
        { "jj", "--no-pager", "--color=never", "diff", "--git", fileset },
        ctx,
        { ft = "diff" }
      )
    end,
    confirm = "jump",
  })
end

return M
