-- [[ Setting options ]]

-- TODO:
-- - strict bindings for go to next error/todo/... (:Telescope jumplist)
-- - move shortcuts to where plugin is initialized

vim.g.mapleader = '\\'
vim.g.maplocalleader = '\\'

vim.opt.guicursor = ""
vim.opt.number = true
vim.opt.fileencodings = "default"
vim.opt.langmap = "ФИСВУАПРШОЛДЬТЩЗЙКЫЕГМЦЧНЯЖ;ABCDEFGHIJKLMNOPQRSTUVWXYZ:,фисвуапршолдьтщзйкыегмцчня;abcdefghijklmnopqrstuvwxyz"
vim.opt.textwidth = 0
vim.opt.fileformat = "unix"
vim.opt.updatetime = 250

-- Current namespace/class/function
local ts_context_types = { 'namespace', 'class', 'struct', 'impl_item', 'mod_item', 'function', 'method' }
-- The first line of the node is the whole signature, keep only the name
local function ts_context_name(node)
  local row, col = node:start()
  local line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1] or ''
  return (vim.trim(line:sub(col + 1))
    :gsub('%(.*$', '')      -- arguments
    :gsub('%s:[^:].*$', '') -- base classes (but not Foo::bar)
    :gsub('[%s{]+$', '')
    :gsub('^.*[%s%*&]', '') -- return type, keywords
  )
end
function _G.ts_statusline_context()
  local ok, node = pcall(vim.treesitter.get_node)
  if not ok then
    return ''
  end
  local names = {}
  while node do
    local type = node:type()
    for _, pattern in ipairs(ts_context_types) do
      if type:find(pattern) then
        local name = ts_context_name(node)
        if name ~= '' then
          table.insert(names, 1, name)
        end
        break
      end
    end
    node = node:parent()
  end
  local context = table.concat(names, ' -> ')
  return #context > 80 and '...' .. context:sub(-80) or context
end

-- Statusline colors have to be derived from the active colorscheme:
-- a raw group like Function has Normal's bg, which would render as a box
local function statusline_context_hl()
  local sl = vim.api.nvim_get_hl(0, { name = 'StatusLine', link = false })
  local fn = vim.api.nvim_get_hl(0, { name = 'Function', link = false })
  vim.api.nvim_set_hl(0, 'StatusLineContext', { fg = fn.fg, bg = sl.bg, bold = true })
end
statusline_context_hl()
vim.api.nvim_create_autocmd('ColorScheme', { callback = statusline_context_hl })

local review = {}
function _G.review_statusline()
  return review.label and ('[review ' .. review.label .. '] ') or ''
end

vim.opt.statusline = "%<%f %h%m%r %{v:lua.review_statusline()}%#StatusLineContext#%{v:lua.ts_statusline_context()}%*%=%-14.(%l,%c%V%) %P"

-- It is already in status line
vim.opt.showmode = false
-- vim.opt.wildcharm = "<Tab>"
-- vim.opt.splitbelow = true

vim.opt.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

vim.opt.inccommand = ''

vim.opt.ignorecase = true
vim.opt.smartcase = true

vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.swapfile = false

vim.opt.wildignore:append({
  "*/.git/**", "*/.hg/**", "*/.svn/**", "*/.cmake**", "*/.bld**",
  "*/build/**", "*/__pycache__/**", "*/.egg-info/**",
  "*.exe", "*.so", "*.dll", "*.a", "*.o",
  "*.la", "*.lo", "*.pc", "*.in",
  "*.sw[poa]",
  "*.zip", "*.rar", "*.tgz", "*.gz", "*.tar", "*.zst", "*.bgz",
  "*.pyc", "*.whl"
})

vim.opt.autowrite = true
vim.cmd([[
  autocmd FocusGained,BufEnter,CursorHold,CursorHoldI,VimResume * if mode() != 'c' | checktime | endif
]])
vim.g.editorconfig = false

-- FIXME: move to the TS section
vim.wo.foldmethod = 'expr'
vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
vim.opt.foldlevel = 1000

-- [[ Basic Keymaps ]]

vim.keymap.set('n', '<leader>q', '<cmd>q<CR>', { desc = 'Quit' })
-- `:bdelete` closes the window unless it is the only one (e.g. with a terminal
-- split open), so switch every window to another listed buffer first.
local function delete_buffer(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  if vim.bo[buf].modified then
    vim.cmd.bdelete(tostring(buf))
    return
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if vim.wo[win].winfixbuf then
      if #vim.api.nvim_tabpage_list_wins(vim.api.nvim_win_get_tabpage(win)) > 1 then
        vim.api.nvim_win_close(win, false)
        goto continue
      end
      vim.wo[win].winfixbuf = false
    end
    vim.api.nvim_win_call(win, function()
      local alt = vim.fn.bufnr('#')
      if alt > 0 and alt ~= buf and vim.fn.buflisted(alt) == 1 then
        vim.cmd.buffer(tostring(alt))
      else
        pcall(vim.cmd.bprevious)
      end
    end)
    ::continue::
  end
  -- 'bufhidden' (e.g. netrw, blame) may have already taken care of it
  if vim.api.nvim_buf_is_valid(buf) and (vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].buflisted) then
    vim.cmd.bdelete(tostring(buf))
  end
end
vim.keymap.set('n', '<leader>d', delete_buffer, { desc = 'Close buffer' })
vim.keymap.set('n', '<leader>c', '<cmd>close<CR>', { desc = 'Close window' })
vim.keymap.set('n', '<leader>C', '<cmd>close!<CR>', { desc = 'Close window (forcefully)' })
vim.keymap.set('n', '<leader>w', '<cmd>write!<CR>', { desc = 'Save buffer forcefully' })
vim.keymap.set('n', '<leader>x', '<cmd>xit!<CR>', { desc = 'Save buffer and exit forcefully' })
vim.keymap.set('n', '<leader>B', '<cmd>Gitsigns blame<CR>', { desc = 'Git blame' })
vim.keymap.set('n', '<F1>', '<cmd>setlocal spell!<CR>', { desc = 'Enable spell check' })
vim.keymap.set('i', '<F1>', '<cmd>setlocal spell!<CR>', { desc = 'Enable spell check' })
-- Clear highlights on search when pressing <Esc> in normal mode
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })

vim.keymap.set('n', 'Q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })

vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })
vim.keymap.set('n', '<leader>n', function()
  vim.wo.number = not vim.wo.number
  if vim.wo.number then
    vim.wo.signcolumn = "yes"
  else
    vim.wo.signcolumn = "no"
  end
end, { desc = 'Toggle line number and sign column' })
-- Keep visual selection after indenting
vim.keymap.set("v", "<", "<gv", { noremap = true, silent = true, desc = 'Dedent and keep selection' })
vim.keymap.set("v", ">", ">gv", { noremap = true, silent = true, desc = 'Indent and keep selection' })

vim.keymap.set('n', '<C-w><C-w>', '<C-w><C-p>', { noremap = true, silent = true, desc = 'Go to previous window' })


-- Disable mouse by default
vim.opt.mouse = ""
vim.keymap.set('n', '<leader>m', function()
  if vim.o.mouse == "" then
    vim.opt.mouse = "a"
    print("Mouse enabled")
  else
    vim.opt.mouse = ""
    print("Mouse disabled")
  end
end, { desc = "Toggle mouse" })

local function smart_switch()
  local ft = vim.bo.filetype
  local fname = vim.api.nvim_buf_get_name(0)

  if ft == 'c' or ft == 'cpp' or ft == 'objc' or ft == 'objcpp' then
    vim.cmd('LspClangdSwitchSourceHeader')
    return
  end

  -- Handle cases with test-related paths
  if fname:match("[/\\]tests?[/\\]") then
    local alt_extensions = { 'sql', 'sh', 'expect', 'reference' }

    -- Strip .j2 suffix if present to get the actual extension
    local has_j2 = fname:match("%.j2$") ~= nil
    local fname_without_j2 = fname:gsub("%.j2$", "")
    local current_ext = fname_without_j2:match("^.+%.([^.]+)$")
    local base = fname_without_j2:gsub("%.[^%.]+$", "")  -- strip current extension

    for _, ext in ipairs(alt_extensions) do
      if ext ~= current_ext then
        -- Try both with and without .j2 suffix
        local alt_file_plain = base .. '.' .. ext
        local alt_file_j2 = base .. '.' .. ext .. '.j2'

        -- Try the opposite suffix first (if current has .j2, try without first and vice versa)
        local candidates = has_j2 and {alt_file_plain, alt_file_j2} or {alt_file_j2, alt_file_plain}

        for _, alt_file in ipairs(candidates) do
          if vim.fn.filereadable(alt_file) == 1 then
            vim.cmd('edit ' .. vim.fn.fnameescape(alt_file))
            return
          end
        end
      end
    end
  end

  print("No alternative file found.")
end
vim.keymap.set('n', 'gh', smart_switch, { desc = 'Smart source/header or test file switch' })

-- [[ Review of topic branches ]]
--
-- :Review [ref] pins merge-base(HEAD, ref) as the base for gitsigns (signs,
-- hunk navigation) and for the pickers below, :Review! resets it back to the
-- index. Without a review the pickers show unstaged changes.
--
-- :ReviewStaged is the review of the index (HEAD..index), gitsigns is left as
-- is for it, since it already has signs for staged hunks.
--
-- The changes are base..worktree, or base..head once narrowed down to a
-- commit (gitsigns cannot do the latter, so it still compares with worktree).
local function git(args, cwd)
  local res = vim.system(vim.list_extend({ 'git' }, args), { cwd = cwd, text = true }):wait()
  if res.code ~= 0 then
    return nil, vim.trim(res.stderr)
  end
  return vim.trim(res.stdout)
end

-- The base makes sense only for the repository of the review, while gitsigns
-- can change it either for the current buffer or for all of them, and the
-- latter fails on buffers from other repositories (i.e. submodules).
local function review_sync_buffer(buf)
  local status = vim.b[buf].gitsigns_status_dict
  -- The summary of hunks is there only once the buffer is attached
  if vim.bo[buf].buftype ~= '' or not status or status.added == nil then
    return
  end
  local base = status.root == review.dir and review.base or nil
  if vim.b[buf].review_base == base then
    return
  end
  vim.b[buf].review_base = base
  vim.api.nvim_buf_call(buf, function()
    require('gitsigns').change_base(base, false, function() end)
  end)
end
vim.api.nvim_create_autocmd('User', {
  pattern = 'GitSignsUpdate',
  callback = function(args)
    -- There is no buffer for the updates of the HEAD of cwd
    if args.data then
      review_sync_buffer(args.data.buffer)
    end
  end,
})

local function review_set(base, head, label, staged)
  review.base, review.head, review.label, review.staged = base, head, label, staged
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      review_sync_buffer(buf)
    end
  end
  vim.cmd.redrawstatus { bang = true }
end

local function review_toplevel()
  local dir, err = git({ 'rev-parse', '--show-toplevel' })
  if not dir then
    vim.notify(err, vim.log.levels.ERROR)
  end
  return dir
end

local function review_start(ref)
  local dir = review_toplevel()
  if not dir then
    return
  end
  if not ref or ref == '' then
    -- @{upstream} of a topic branch is usually the topic branch itself
    for _, candidate in ipairs({ 'upstream/HEAD', 'upstream/master', 'upstream/main', 'origin/HEAD', 'origin/master', 'origin/main' }) do
      if git({ 'rev-parse', '--verify', '--quiet', candidate .. '^{commit}' }, dir) then
        ref = candidate
        break
      end
    end
    if not ref then
      vim.notify('Review: no default base found, use :Review <ref>', vim.log.levels.ERROR)
      return
    end
  end
  local base, err = git({ 'merge-base', 'HEAD', ref }, dir)
  if not base then
    vim.notify('Review: ' .. (err ~= '' and err or 'no merge base with ' .. ref), vim.log.levels.ERROR)
    return
  end
  review.dir, review.root = dir, base
  review_set(base, nil, ref)
end

local function review_reset()
  review.dir, review.root = nil, nil
  review_set(nil, nil, nil)
end

local function review_start_staged()
  review_reset()
  review_set(nil, nil, 'staged', true)
end

-- Arguments for git diff (none without a review, i.e. unstaged changes)
local function review_range()
  if not review.base then
    review.dir = review_toplevel()
  end
  if review.dir then
    return review.staged and { '--cached' } or { review.base, review.head }
  end
end

local function review_hunks(range)
  local hunks, file, header = {}, nil, false
  local patch = git(vim.list_extend({
    '-c', 'core.quotePath=false', 'diff', '--no-renames', '-U0', '--no-color', '--diff-filter=d', '--src-prefix=a/', '--dst-prefix=b/',
  }, range), review.dir) or ''
  -- The header of the file diff cannot be confused with the content, since
  -- the latter is always prefixed. Paths with spaces have a trailing tab.
  for line in vim.gsplit(patch, '\n', { plain = true }) do
    if vim.startswith(line, 'diff --git ') then
      header = true
    elseif header and vim.startswith(line, '+++ b/') then
      file = line:sub(7):gsub('\t$', '')
    elseif vim.startswith(line, '@@ ') then
      header = false
      table.insert(hunks, { file = file, lnum = math.max(tonumber(line:match('^@@ %S+ %+(%d+)')), 1), text = line })
    end
  end
  return hunks
end

local function review_shortstat(range)
  return git(vim.list_extend({ 'diff', '--shortstat' }, range), review.dir) or ''
end

local function review_quickfix(title, items, vertical)
  vim.fn.setqflist({}, ' ', { title = 'Review ' .. (review.label or 'unstaged') .. ': ' .. title, items = items })
  vim.cmd(vertical and 'vertical copen 60' or 'copen')
end

-- diff --stat and the list of changed files at once
local function review_files()
  local range = review_range()
  if not range then
    return
  end
  local dir = review.dir
  local diff = 'git diff --no-renames ' .. table.concat(range, ' ')
  local actions = { ['ctrl-t'] = 'tab split', ['ctrl-x'] = 'split', ['ctrl-v'] = 'vsplit' }
  vim.fn['fzf#run'](vim.fn['fzf#wrap']({
    source = diff .. ' --numstat',
    dir = dir,
    ['sink*'] = function(lines)
      local key = table.remove(lines, 1)
      for _, line in ipairs(lines) do
        local path = dir .. '/' .. line:match('^[^\t]*\t[^\t]*\t(.*)$')
        -- Deleted files are only for the preview
        if vim.uv.fs_stat(path) then
          if actions[key] then
            vim.cmd(actions[key])
          end
          vim.cmd.edit(vim.fn.fnameescape(vim.fn.fnamemodify(path, ':.')))
        end
      end
    end,
    options = {
      '--multi', '--prompt', 'ReviewFiles> ',
      '--header', review_shortstat(range),
      '--delimiter', '\t', '--nth', '3..',
      '--expect', 'ctrl-t,ctrl-x,ctrl-v',
      '--preview', diff .. ' --color=always -- {3}',
    },
  }))
end

-- The same as review_files(), but as a persistent list (quickfix), each file
-- points to its first hunk
local function review_list(vertical)
  local range = review_range()
  if not range then
    return
  end
  local dir = review.dir

  local first_hunk = {}
  for _, hunk in ipairs(review_hunks(range)) do
    first_hunk[hunk.file] = first_hunk[hunk.file] or hunk.lnum
  end

  local items = {}
  local numstat = git(vim.list_extend({ '-c', 'core.quotePath=false', 'diff', '--no-renames', '--numstat' }, range), dir) or ''
  for line in vim.gsplit(numstat, '\n', { plain = true, trimempty = true }) do
    local added, deleted, path = line:match('^(%S+)\t(%S+)\t(.*)$')
    local stat = added == '-' and 'binary' or ('+' .. added .. ' -' .. deleted)
    if vim.uv.fs_stat(dir .. '/' .. path) then
      table.insert(items, { filename = dir .. '/' .. path, lnum = first_hunk[path] or 1, text = stat })
    else
      table.insert(items, { text = path .. ' (deleted) ' .. stat })
    end
  end
  review_quickfix(review_shortstat(range), items, vertical)
end

local function review_list_hunks()
  local range = review_range()
  if not range then
    return
  end
  local items = {}
  for _, hunk in ipairs(review_hunks(range)) do
    if vim.uv.fs_stat(review.dir .. '/' .. hunk.file) then
      table.insert(items, { filename = review.dir .. '/' .. hunk.file, lnum = hunk.lnum, text = hunk.text })
    end
  end
  review_quickfix(#items .. ' hunks', items)
end

-- Revision buffers are not files (no LSP), so the worktree is preferred for
-- the right side of the diff. Once narrowed down to a commit, or for staged
-- changes, this is possible only if the files have not been changed since.
local function review_head_in_worktree(paths)
  if not review.head and not review.staged then
    return true
  end
  local args = { '--literal-pathspecs', 'diff', '--quiet' }
  if review.head then
    table.insert(args, review.head)
  end
  table.insert(args, '--')
  return git(vim.list_extend(args, paths), review.dir) ~= nil
end

-- Side-by-side diff of the current file (toggle). If both sides have to be
-- revisions it is opened in a separate tab.
local function review_diff()
  if vim.t.review_diff then
    vim.cmd.tabclose()
    return
  end
  local closed = false
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.startswith(vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)), 'gitsigns://') then
      vim.api.nvim_win_close(win, false)
      closed = true
    end
  end
  if closed or not review_range() then
    return
  end

  local gitsigns = require('gitsigns')
  local base, head = review.base, review.head
  if review.staged then
    base, head = 'HEAD', ''
  end
  if review_head_in_worktree({ vim.api.nvim_buf_get_name(0) }) then
    gitsigns.diffthis(base, { vertical = true })
    return
  end
  gitsigns.show(head .. ':%', { open = 'tabnew' }, function()
    -- It fails silently if the buffer is not attached
    if vim.startswith(vim.api.nvim_buf_get_name(0), 'gitsigns://') then
      vim.t.review_diff = true
      gitsigns.diffthis(base, { vertical = true })
    end
  end)
end

-- File tree with side-by-side diffs for the whole review
local function review_panel()
  local range = review_range()
  if not range then
    return
  end
  local gitsigns = require('gitsigns')
  if review.head then
    local files = vim.split(
      git(vim.list_extend({ 'diff', '-z', '--name-only', '--no-renames' }, range), review.dir) or '',
      '\0', { trimempty = true }
    )
    if #files > 0 and review_head_in_worktree(files) then
      gitsigns.diff(review.base, vim.tbl_map(function(file)
        return ':(top,literal)' .. file
      end, files))
      return
    end
  end
  -- The default one is HEAD..worktree, with staged and unstaged sections
  gitsigns.diff(review.base and table.concat(range, '..') or nil)
end

local function review_grep(command, options, bang)
  vim.fn['fzf#vim#grep'](
    command,
    vim.fn['fzf#vim#with_preview']({ dir = review.dir, options = options }),
    bang and 1 or 0
  )
end

local function review_grep_files(query, bang)
  local range = review_range()
  if not range then
    return
  end
  review_grep(
    'git diff -z --name-only --no-renames --diff-filter=d ' .. table.concat(range, ' ')
      .. ' | xargs -0 -r git grep --line-number --color=always -e ' .. vim.fn['fzf#shellescape'](query) .. ' --',
    { '--prompt', 'ReviewGrep> ' },
    bang
  )
end

-- The same parsing as in review_hunks()
local review_added_awk = [[
/^diff --git / { header = 1; next }
header && /^\+\+\+ b\// { file = substr($0, 7); sub(/\t$/, "", file); next }
/^@@ / { header = 0; match($0, /\+[0-9]+/); line = substr($0, RSTART + 1, RLENGTH - 1); next }
!header && /^\+/ { print file ":" line++ ":" substr($0, 2) }
]]

local function review_grep_added(query, bang)
  local range = review_range()
  if not range then
    return
  end
  review_grep(
    'git -c core.quotePath=false diff -U0 --no-color --no-renames --diff-filter=d --src-prefix=a/ --dst-prefix=b/ ' .. table.concat(range, ' ')
      .. ' | awk ' .. vim.fn['fzf#shellescape'](review_added_awk),
    { '--prompt', 'ReviewAdded> ', '--query', query },
    bang
  )
end

-- Narrow the review down to the selected commit
local function review_commits()
  if not review.base then
    review_start()
  end
  if not review.base then
    return
  end
  local dir = review.dir
  vim.fn['fzf#run'](vim.fn['fzf#wrap']({
    source = 'git log --reverse --oneline --color=always ' .. review.root .. '..HEAD',
    dir = dir,
    sink = function(line)
      local commit = line:match('^%x+')
      local revs, err = git({ 'rev-parse', commit .. '^', commit }, dir)
      if not revs then
        vim.notify('Review: ' .. err, vim.log.levels.ERROR)
        return
      end
      local base, head = unpack(vim.split(revs, '\n'))
      review_set(base, head, commit)
    end,
    options = {
      '--ansi', '--no-sort', '--prompt', 'ReviewCommits> ',
      '--preview', 'git show --stat --patch --color=always {1}',
    },
  }))
end

vim.api.nvim_create_user_command('Review', function(opts)
  if opts.bang then
    review_reset()
  else
    review_start(opts.args)
  end
end, {
  desc = 'Review: start against [ref] (default base if omitted), ! to reset',
  bang = true,
  nargs = '?',
  complete = function(lead)
    local refs = git({ 'for-each-ref', '--format=%(refname:short)', 'refs/heads', 'refs/remotes', 'refs/tags' }) or ''
    return vim.tbl_filter(function(ref)
      return vim.startswith(ref, lead)
    end, vim.split(refs, '\n', { trimempty = true }))
  end,
})
vim.api.nvim_create_user_command('ReviewStaged', review_start_staged, { desc = 'Review: start for staged changes' })
vim.api.nvim_create_user_command('ReviewFiles', review_files, { desc = 'Review: changed files' })
vim.api.nvim_create_user_command('ReviewList', function(opts)
  review_list(opts.smods.vertical)
end, { desc = 'Review: changed files in quickfix (:vertical for a side panel)' })
vim.api.nvim_create_user_command('ReviewDiff', review_diff, { desc = 'Review: side-by-side diff of the current file (toggle)' })
vim.api.nvim_create_user_command('ReviewPanel', review_panel, { desc = 'Review: file tree with side-by-side diffs' })
vim.api.nvim_create_user_command('ReviewGrep', function(opts)
  review_grep_files(#opts.fargs > 0 and opts.args or vim.fn.expand('<cword>'), opts.bang)
end, { desc = 'Review: grep [pattern] (default current word) in changed files', bang = true, nargs = '*' })
vim.api.nvim_create_user_command('ReviewAdded', function(opts)
  review_grep_added(opts.args, opts.bang)
end, { desc = 'Review: search added lines', bang = true, nargs = '*' })
vim.api.nvim_create_user_command('ReviewCommits', review_commits, { desc = 'Review: narrow down to commit' })

vim.keymap.set('n', '<leader>gr', '<cmd>Review<CR>', { desc = 'Review: start against default base' })
vim.keymap.set('n', '<leader>gb', ':Review ', { desc = 'Review: start against a ref' })
vim.keymap.set('n', '<leader>gs', '<cmd>ReviewStaged<CR>', { desc = 'Review: start for staged changes' })
vim.keymap.set('n', '<leader>gR', '<cmd>Review!<CR>', { desc = 'Review: reset' })
vim.keymap.set('n', '<leader>gf', '<cmd>ReviewFiles<CR>', { desc = 'Review: changed files' })
vim.keymap.set('n', '<leader>gl', '<cmd>ReviewList<CR>', { desc = 'Review: changed files in quickfix' })
vim.keymap.set('n', '<leader>gL', '<cmd>vertical ReviewList<CR>', { desc = 'Review: changed files in vertical quickfix' })
vim.keymap.set('n', '<leader>gd', '<cmd>ReviewDiff<CR>', { desc = 'Review: side-by-side diff of the current file (toggle)' })
vim.keymap.set('n', '<leader>gD', '<cmd>ReviewPanel<CR>', { desc = 'Review: file tree with side-by-side diffs' })
vim.keymap.set('n', '<leader>gg', '<cmd>ReviewGrep<CR>', { desc = 'Review: grep current word in changed files' })
vim.keymap.set('n', '<leader>ga', '<cmd>ReviewAdded<CR>', { desc = 'Review: search added lines' })
vim.keymap.set('n', '<leader>gc', '<cmd>ReviewCommits<CR>', { desc = 'Review: narrow down to commit' })
vim.keymap.set('n', '<leader>gq', review_list_hunks, { desc = 'Review: hunks to quickfix' })



-- [[ Install `lazy.nvim` plugin manager ]]
--    See `:help lazy.nvim.txt` or https://github.com/folke/lazy.nvim for more info
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

require('lazy').setup({
  'tpope/vim-sleuth', -- Detect tabstop and shiftwidth automatically

  -- telescope is slower then fzf, so for now fzf will be used for hot path,
  -- at least until the following will be resolved:
  --
  -- - https://github.com/nvim-telescope/telescope.nvim/issues/1423
  -- - https://github.com/nvim-telescope/telescope.nvim/pull/1491
  {
    'junegunn/fzf.vim',
    dependencies = {
      {
        'junegunn/fzf',
        build = function()
          vim.fn['fzf#install']()
        end,
      }
    },
    config = function()
      vim.keymap.set('n', '<C-p>', ':GFiles<CR>', { desc = '[S]earch [F]iles in Git index' })
      vim.keymap.set('n', 'sf', ':Files<CR>', { desc = '[S]earch [F]iles' })

      vim.api.nvim_create_user_command("GGrep", function(opts)
        local query

        if #opts.fargs > 0 then
          query = table.concat(opts.fargs, " ")
        else
          query = vim.fn.expand("<cword>")
        end

        local escaped = vim.fn["fzf#shellescape"](query)
        local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]

        vim.fn["fzf#vim#grep"](
          "git grep --line-number -- " .. escaped,
          vim.fn["fzf#vim#with_preview"]({ dir = git_root }),
          opts.bang and 1 or 0
        )
      end, {
        desc = 'git grep [pattern] (default current word)',
        bang = true,
        nargs = "*"
      })
      vim.keymap.set('n', '<S-F>', ':GGrep<CR>', { desc = 'git grep current word' })
      -- :Buffers hardcodes its sink, so wrap it to add ctrl-d (delete selected buffers)
      local buffer_actions = { ['ctrl-t'] = 'tab split', ['ctrl-x'] = 'split', ['ctrl-v'] = 'vsplit' }
      local function pick_buffer()
        vim.fn['fzf#vim#buffers']('', {
          ['sink*'] = function(lines)
            local key = table.remove(lines, 1)
            local bufs = vim.tbl_map(function(line)
              return tonumber(vim.split(line, '\t')[3]:match('%[(%d+)%]'))
            end, lines)
            if key == 'ctrl-d' then
              for _, buf in ipairs(bufs) do
                delete_buffer(buf)
              end
              vim.schedule(pick_buffer)
              return
            end
            if #bufs == 0 then
              return
            end
            if buffer_actions[key] then
              vim.cmd(buffer_actions[key])
            end
            vim.cmd.buffer(tostring(bufs[1]))
          end,
          options = { '--multi', '--expect', 'ctrl-d,ctrl-t,ctrl-x,ctrl-v' },
        })
      end
      vim.keymap.set('n', '<leader>b', pick_buffer, { desc = 'Search current [b]uffers' })
    end
  },

  { -- Fuzzy Finder (files, lsp, etc)
    'nvim-telescope/telescope.nvim',
    event = 'VimEnter',
    tag = 'v0.2.2',
    dependencies = {
      'nvim-lua/plenary.nvim',
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        build = 'make',
        cond = function()
          return vim.fn.executable 'make' == 1
        end,
      },
      { 'nvim-telescope/telescope-ui-select.nvim' },
    },
    config = function()
      require('telescope').setup {
        defaults = {
          -- telescope is slower then fzf, I found this [2], but does not looks like it helps a lot.
          --   [1]: https://github.com/LunarVim/LunarVim/issues/3562
          path_display = nil,
          mappings = {
            i = {
              ['<c-k>'] = 'move_selection_previous',
              ['<c-j>'] = 'move_selection_next',
            },
          },
        },
        extensions = {
          ['ui-select'] = {
            require('telescope.themes').get_dropdown(),
          },
        },
      }

      pcall(require('telescope').load_extension, 'fzf')
      pcall(require('telescope').load_extension, 'ui-select')

      local builtin = require 'telescope.builtin'
      -- builtin.keymaps plus user commands, to have one place to look things up
      local function search_keymaps_and_commands()
        local utils = require('telescope.utils')
        local actions = require('telescope.actions')
        local results, seen, width_lhs = {}, {}, 0
        local function add(entry)
          table.insert(results, entry)
          width_lhs = math.max(width_lhs, #utils.display_termcodes(entry.lhs))
        end
        for _, mode in ipairs({ 'n', 'i', 'c', 'x' }) do
          for _, keymaps in ipairs({ vim.api.nvim_get_keymap(mode), vim.api.nvim_buf_get_keymap(0, mode) }) do
            for _, keymap in ipairs(keymaps) do
              local key = keymap.buffer .. keymap.mode .. keymap.lhs
              if not seen[key] then
                seen[key] = true
                add(keymap)
              end
            end
          end
        end
        for _, commands in ipairs({ vim.api.nvim_get_commands({}), vim.api.nvim_buf_get_commands(0, {}) }) do
          for name, command in pairs(commands) do
            if type(name) == 'string' then
              -- Shaped as a keymap to reuse the entry maker
              add({ mode = ':', lhs = name, desc = command.definition, noremap = 0, buffer = 0, command = command })
            end
          end
        end

        local opts = { width_lhs = width_lhs + 1 }
        require('telescope.pickers').new(opts, {
          prompt_title = 'Key Maps and Commands',
          finder = require('telescope.finders').new_table {
            results = results,
            entry_maker = require('telescope.make_entry').gen_from_keymaps(opts),
          },
          sorter = require('telescope.config').values.generic_sorter(opts),
          attach_mappings = function(prompt_bufnr)
            actions.select_default:replace(function()
              local selection = require('telescope.actions.state').get_selected_entry()
              if not selection then
                return
              end
              local value = selection.value
              actions.close(prompt_bufnr)
              if value.command then
                vim.cmd.stopinsert()
                local keys = ':' .. value.lhs .. (value.command.nargs == '0' and '<CR>' or ' ')
                vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), 'nt', false)
              else
                vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(value.lhs, true, false, true), 't', true)
              end
            end)
            return true
          end,
        }):find()
      end
      vim.keymap.set('n', 'sk', search_keymaps_and_commands, { desc = '[S]earch [K]eymaps and commands' })
      vim.keymap.set('n', 'ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
      vim.keymap.set('n', 'sg', builtin.live_grep, { desc = '[S]earch by [G]rep' })
      vim.keymap.set('n', 'sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
      vim.keymap.set('n', 'sr', builtin.resume, { desc = '[S]earch [R]esume' })
      vim.keymap.set('n', 's.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
      vim.keymap.set('n', 'sb', function() builtin.buffers({ sort_lastused = true, ignore_current_buffer = false }) end, { desc = '[S]earch [B]uffers' })
      vim.keymap.set('n', '<leader><leader>', search_keymaps_and_commands, { desc = '[S]earch [K]eymaps and commands' })

      vim.keymap.set('n', '<leader>/', function()
        builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
          winblend = 10,
          previewer = false,
        })
      end, { desc = '[/] Fuzzily search in current buffer' })

      vim.keymap.set('n', '<leader>s/', function()
        builtin.live_grep {
          grep_open_files = true,
          prompt_title = 'Live Grep in Open Files',
        }
      end, { desc = '[S]earch [/] in Open Files' })
    end,
  },
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      {
        'williamboman/mason.nvim', opts = {
          PATH = "append",
        }
      },
      'williamboman/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',

      { 'j-hui/fidget.nvim', opts = {} },

      -- Allows extra capabilities provided by nvim-cmp
      'hrsh7th/cmp-nvim-lsp',
    },
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('grr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
          map('gI', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')
          map('<leader>D', require('telescope.builtin').lsp_type_definitions, 'Type [D]efinition')
          map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')

          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end
        end,
      })

      -- Diagnostic Config
      -- See :help vim.diagnostic.Opts
      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        },
        virtual_text = {
          source = 'if_many',
          spacing = 2,
        },
      }

      vim.lsp.config('*', {
        capabilities = require('cmp_nvim_lsp').default_capabilities(),
      })
      vim.lsp.config('rust_analyzer', {
        settings = {
          ['rust-analyzer'] = {
            cargo = {
              allFeatures = true,
            },
            -- checkOnSave = {
            --   allFeatures = true,
            --   command = "clippy",
            -- },
          },
        },
      })
      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            -- make the language server recognize "vim" global
            diagnostics = {
              globals = { 'vim' },
            },
          },
        },
      })

      -- To check the current status of installed tools and/or manually install
      -- other tools, you can run
      --    :Mason
      --
      -- `mason` had to be setup earlier: to configure its options see the
      -- `dependencies` table for `nvim-lspconfig` above.
      require('mason-tool-installer').setup {
        ensure_installed = {
          'pyright',
          'rust_analyzer',
          'lua_ls',
          -- Enable it once it will be presented in archlinux repo
          -- 'docker_language_server',
          --
          -- Banned due to written in TypeScript: bashls, yamlls

          'stylua', -- Used to format Lua code
          'tree-sitter-cli', -- Used by nvim-treesitter to build parsers
        },
      }
      -- Enables (vim.lsp.enable()) everything that is installed via mason
      require('mason-lspconfig').setup {}

      -- Servers that should be installed system-widely
      vim.lsp.enable({ 'clangd', 'gopls' })
    end,
  },

  {
    "mfussenegger/nvim-dap",
    dependencies = {
      -- Known issues: https://github.com/rcarriga/nvim-dap-ui/issues/429#issuecomment-3029327715
      "rcarriga/nvim-dap-ui",
      "theHamsta/nvim-dap-virtual-text",
      "nvim-neotest/nvim-nio",
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")
      local original_mouse_dap = vim.o.mouse

      -- Disable auto breakpoints for exceptions
      local pre_run_commands = {
        'breakpoint name configure --disable cpp_exception',
      }
      -- NOTE: this is likely does not work
      local post_run_commands = {
        'process handle -p true -s false -n false SIGWINCH',
        'process handle -p true -s false -n false SIGUSR1',
        'process handle -p true -s false -n false SIGUSR2',
      };
      if vim.fn.has("linux") == 1 then
        local rtmin = vim.fn.system("kill -l SIGRTMIN"):gsub("%s+", "");
        table.insert(post_run_commands, ('process handle -p true -s false -n false %s'):format(rtmin))
      end

      dap.adapters.lldb = {
        type = 'executable',
        command = 'codelldb',
        name = "lldb"
      }
      dap.configurations.cpp = {
        {
          name = "Launch",
          type = "lldb",
          request = "launch",
          program = function()
            return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file')
          end,
          cwd = '${workspaceFolder}',
          stopOnEntry = false,
          args = {},
          preRunCommands = pre_run_commands,
          postRunCommands = post_run_commands,
        },
      }
      -- Optional for C and Rust to reuse same config
      dap.configurations.c = dap.configurations.cpp
      dap.configurations.rust = dap.configurations.cpp

      vim.keymap.set('n', 'du', dap.up, { desc = "DAP: Up" })
      vim.keymap.set('n', 'dU', dap.down, { desc = "DAP: Down" })
      vim.keymap.set('n', 'dc', dap.continue, { desc = "DAP: Continue" })
      -- NOTE: keys should not shadow motions/text objects for d (da, db, dn, dj, ...)
      vim.keymap.set('n', 'dO', function() dap.step_over() end, { desc = "DAP: Step Over / Next" })
      vim.keymap.set('n', 'ds', function() dap.step_into() end, { desc = "DAP: Step Into" })
      vim.keymap.set('n', 'dr', function() dap.step_out() end, { desc = "DAP: Step Out / Return" })
      vim.keymap.set('n', 'dD', function ()
          dap.disconnect()
          -- by some reason events does not work
          dapui.close()
          vim.o.mouse = original_mouse_dap
      end, { desc = "DAP: Detach/Disconnect/Terminate" })
      vim.keymap.set('n', 'dx', dap.toggle_breakpoint, { desc = "DAP: Toggle breakpoint" })
      vim.keymap.set("n", 'dX', function()
        dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
      end, { desc = "DAP: Conditional Breakpoint" })

      -- Function written with ChatGPT
      vim.keymap.set("n", "dA", function()
        local Job = require("plenary.job")
        local pickers = require("telescope.pickers")
        local finders = require("telescope.finders")
        local conf = require("telescope.config").values
        local actions = require("telescope.actions")
        local action_state = require("telescope.actions.state")

        Job:new({
          command = "ps",
          args = { "-U", os.getenv("USER"), "-o", "pid=,command=" },
          on_exit = function(j)
            local output = j:result()
            local processes = {}

            for _, line in ipairs(output) do
              local pid, cmd = line:match("^%s*(%d+)%s+(.+)$")
              if pid and cmd then
                table.insert(processes, { pid = pid, cmd = cmd })
              end
            end

            vim.schedule(function()
              pickers.new({}, {
                prompt_title = "Attach to Process",
                finder = finders.new_table({
                  results = processes,
                  entry_maker = function(entry)
                    return {
                      value = entry,
                      display = entry.pid .. " - " .. entry.cmd,
                      ordinal = entry.cmd,
                    }
                  end,
                }),
                sorter = conf.generic_sorter({}),
                attach_mappings = function(prompt_bufnr, map)
                  actions.select_default:replace(function()
                    local selection = action_state.get_selected_entry()
                    if selection then
                      require("dap").run({
                        type = "lldb",
                        request = "attach",
                        pid = tonumber(selection.value.pid),
                        name = "Attach to process",
                        -- Disable auto breakpoints for exceptions
                        preRunCommands = pre_run_commands,
                        postRunCommands = post_run_commands,
                      })
                    end
                    -- Only close after we’ve safely accessed the selection
                    actions.close(prompt_bufnr)
                  end)
                  return true
                end,
              }):find()
            end)
          end,
        }):start()
      end, { desc = "DAP: Attach to Process (fuzzy)" })

      dapui.setup({
        mappings = {
          expand = "+",
          open = { "<CR>", "<2-LeftMouse>" },
          remove = "d",
          edit = "e",
          repl = "r",
        },
        layouts = {
          {
            -- You can change the order of elements in the sidebar
            elements = {
              { id = "repl", size = 0.2 },
              { id = "stacks", size = 0.5 },
              { id = "scopes", size = 0.2 },
              { id = "breakpoints", size = 0.1 },
              -- Watches are not regular thing
              { id = "watches", size = 00.01 },
              -- Useless
              -- { id = "console", size = 0.1 },
            },
            size = 100,
            position = "right",
          },
          -- {
          --   elements = { "repl", "console" },
          --   size = 80,
          --   position = "right",
          -- },
        },
      })
      dap.listeners.after.event_initialized["dapui_config"] = function()
        dapui.open()
        original_mouse_dap = vim.o.mouse
        vim.o.mouse = 'a'
      end
      dap.listeners.before.event_terminated["dapui_config"] = function()
        dapui.close()
        vim.o.mouse = original_mouse_dap
      end
      dap.listeners.before.event_exited["dapui_config"] = function()
        dapui.close()
        vim.o.mouse = original_mouse_dap
      end

      require("nvim-dap-virtual-text").setup()
    end
  },

  { -- Autocompletion
    'hrsh7th/nvim-cmp',
    event = 'InsertEnter',
    dependencies = {
      -- Snippet Engine & its associated nvim-cmp source
      'L3MON4D3/LuaSnip',
      'saadparwaiz1/cmp_luasnip',

      'hrsh7th/cmp-nvim-lsp',
      'hrsh7th/cmp-path',
      'hrsh7th/cmp-nvim-lsp-signature-help',
    },
    config = function()
      local cmp = require 'cmp'
      local luasnip = require 'luasnip'
      luasnip.config.setup {}

      cmp.setup {
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        completion = { completeopt = 'menu,menuone,noinsert' },

        sorting = {
          priority_weight = 2,
          comparators = {
            -- Below is the default comparitor list and order for nvim-cmp
            cmp.config.compare.offset,
            -- cmp.config.compare.scopes, --this is commented in nvim-cmp too
            cmp.config.compare.exact,
            cmp.config.compare.score,
            cmp.config.compare.recently_used,
            cmp.config.compare.locality,
            cmp.config.compare.kind,
            cmp.config.compare.sort_text,
            cmp.config.compare.length,
            cmp.config.compare.order,
          },
        },

        -- For more info `:help ins-completion`, "they" are telling that it is really good!
        mapping = cmp.mapping.preset.insert {
          ['<C-n>'] = cmp.mapping.select_next_item(),
          ['<C-p>'] = cmp.mapping.select_prev_item(),

          -- Scroll the documentation window [b]ack / [f]orward
          -- FIXME: not a useful shortcut
          ['<C-b>'] = cmp.mapping.scroll_docs(-4),
          ['<C-f>'] = cmp.mapping.scroll_docs(4),

          -- Accept ([y]es) the completion.
          ['<C-y>'] = cmp.mapping.confirm { select = true },
          ['<C-j>'] = cmp.mapping.confirm { select = true },
          ['<CR>'] = cmp.mapping.confirm { select = true },

          ['<C-Space>'] = cmp.mapping.complete {},
        },
        sources = {
          { name = 'nvim_lsp' },
          { name = 'luasnip' },
          { name = 'path' },
          { name = 'nvim_lsp_signature_help' },
        },
      }
    end,
  },

  {
    "catppuccin/nvim",
    priority = 1000,
    config = function()
      require("catppuccin").setup {
        no_italic = true
      }
      vim.cmd.colorscheme "catppuccin"
    end,
  },

  {
    'nvim-treesitter/nvim-treesitter',
    lazy = false,
    build = ':TSUpdate',
    config = function()
      local ts = require('nvim-treesitter')
      -- Parsers are built with tree-sitter CLI, which is installed by mason,
      -- so it is not there yet on the very first start
      local function can_install()
        return vim.fn.executable('tree-sitter') == 1
      end
      if can_install() then
        ts.install({ 'bash', 'c', 'cmake', 'diff', 'sql', 'python', 'rust', 'lua', 'markdown', 'markdown_inline', 'vim', 'vimdoc' })
      end

      local function start(buf, lang)
        if not vim.api.nvim_buf_is_valid(buf) or not pcall(vim.treesitter.start, buf, lang) then
          return false
        end
        if vim.treesitter.query.get(lang, 'indents') then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
        return true
      end

      -- Concurrent install() of the same parser blocks (vim.wait()) until the first one finishes
      local installing = {}
      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('treesitter-start', { clear = true }),
        callback = function(ev)
          local lang = vim.treesitter.language.get_lang(ev.match) or ev.match
          if start(ev.buf, lang) then
            return
          end
          if installing[lang] then
            table.insert(installing[lang], ev.buf)
            return
          end
          if not can_install() or not vim.list_contains(ts.get_available(), lang) then
            return
          end
          installing[lang] = { ev.buf }
          ts.install({ lang }):await(vim.schedule_wrap(function()
            local bufs = installing[lang]
            installing[lang] = nil
            for _, buf in ipairs(bufs) do
              start(buf, lang)
            end
          end))
        end,
      })
    end,
  },

  {
    'folke/todo-comments.nvim',
    event = 'VimEnter',
    dependencies = { 'nvim-lua/plenary.nvim' },
    opts = {
      signs = false,
      FIX = { alt = { "FIXME", "BUG", "XXX" } },
      NOTE = { alt = { "INFO" } },
      highlight = {
        pattern = [[.*<(KEYWORDS)\s*[^:]*\s*:]],
      },
    }
  },

  {
    'lewis6991/gitsigns.nvim',
    opts = {
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
      on_attach = function(buf)
        local gitsigns = require('gitsigns')
        local function map(keys, func, desc)
          vim.keymap.set('n', keys, func, { buffer = buf, desc = 'Git: ' .. desc })
        end
        local function nav(key, direction)
          map(key, function()
            if vim.wo.diff then
              vim.cmd.normal { key, bang = true }
            else
              gitsigns.nav_hunk(direction, { target = review.staged and 'staged' or nil })
            end
          end, direction .. ' hunk')
        end
        nav(']c', 'next')
        nav('[c', 'prev')
        map('<leader>gp', gitsigns.preview_hunk_inline, 'Preview hunk')
      end,
    },
  },

  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    config = function()
      require('claudecode').setup()

      local original_mouse = vim.o.mouse
      local claude_buf = nil

      vim.api.nvim_create_autocmd("TermOpen", {
        callback = function(ev)
          local cmd = vim.api.nvim_buf_get_name(ev.buf)
          if cmd:match("claude") or cmd:match("opencode") then
            original_mouse = vim.o.mouse
            vim.o.mouse = 'a'
            claude_buf = ev.buf
          end
        end,
      })

      vim.api.nvim_create_autocmd("TermClose", {
        callback = function(ev)
          if ev.buf == claude_buf then
            vim.o.mouse = original_mouse
            claude_buf = nil
          end
        end,
      })
    end,
    keys = {
      { "<leader>a", nil, desc = "AI agents" },
      {
        "<leader>ac",
        function()
          require('claudecode.terminal').setup(nil, nil, nil)
          vim.cmd.ClaudeCode()
        end,
        desc = "Toggle Claude",
      },
      {
        "<leader>ao",
        function()
          -- opencode skips the lock file (and its authToken) when the port comes from env
          require('claudecode.terminal').setup(nil, "opencode", { CLAUDE_CODE_SSE_PORT = "" })
          vim.cmd.ClaudeCode()
        end,
        desc = "Toggle opencode",
      },
      { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
      { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
      { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
      { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
      { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
      {
        "<leader>as",
        "<cmd>ClaudeCodeTreeAdd<cr>",
        desc = "Add file",
        ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw" },
      },
      -- Diff management
      { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
      { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
    },
  },
})

vim.keymap.set('n', '<leader>U', '<cmd>Lazy sync<CR><cmd>MasonToolsUpdate<CR>', { desc = 'Update plugins (Lazy sync) and mason tools' })

-- vim: ts=2 sts=2 sw=2 et
