-- [[ Setting options ]]
-- See `:help vim.opt`

-- TODO:
-- - strict bindings for go to next error/todo/... (:Telescope jumplist)
-- - s/kickstart/sensible/
-- - move shortcuts to where plugin is initialized

vim.g.mapleader = '\\'
vim.g.maplocalleader = '\\'

vim.opt.guicursor = ""
vim.opt.number = true
vim.opt.fileencodings = "default"
vim.opt.encoding = "utf8"
vim.opt.langmap = "ФИСВУАПРШОЛДЬТЩЗЙКЫЕГМЦЧНЯЖ;ABCDEFGHIJKLMNOPQRSTUVWXYZ:,фисвуапршолдьтщзйкыегмцчня;abcdefghijklmnopqrstuvwxyz"
vim.opt.textwidth = 0
vim.opt.hlsearch = true
vim.opt.incsearch = true
vim.opt.fileformat = "unix"
vim.opt.wildmenu = true
vim.opt.laststatus = 2
vim.opt.updatetime = 250

-- Current namespace/class/function (treesitter-based, no extra plugins)
function _G.ts_statusline_context()
  local ok, ts_statusline = pcall(require, 'nvim-treesitter.statusline')
  if not ok then
    return ''
  end
  return ts_statusline.statusline {
    indicator_size = 80,
    type_patterns = { 'namespace', 'class', 'struct', 'impl_item', 'mod_item', 'function', 'method' },
    -- The node text is the whole signature, keep only the name
    transform_fn = function(line)
      return (line
        :gsub('%(.*$', '')      -- arguments
        :gsub('%s:[^:].*$', '') -- base classes (but not Foo::bar)
        :gsub('[%s{]+$', '')
        :gsub('^.*[%s%*&]', '') -- return type, keywords
      )
    end,
  } or ''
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
vim.g.have_nerd_font = true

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

-- autoread/autowrite
vim.opt.autowrite = true
vim.opt.autoread = true
vim.cmd([[
  autocmd FocusGained,BufEnter,CursorHold,CursorHoldI,VimResume * if mode() != 'c' | checktime | endif
]])
vim.opt.hidden = true
vim.g.editorconfig = false

if vim.fn.exists('+pastetoggle') == 1 then
  vim.opt.pastetoggle = '<leader>p'
end

-- FIXME: move to the TS section
vim.wo.foldmethod = 'expr'
vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
vim.opt.foldlevel = 1000

-- [[ Basic Keymaps ]]
--  See `:help vim.keymap.set()`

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
vim.keymap.set('n', ']d', vim.diagnostic.goto_next, { desc = "Go to next diagnostic" })
vim.keymap.set('n', '[d', vim.diagnostic.goto_prev, { desc = "Go to previous diagnostic" })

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
  local current = tostring(vim.api.nvim_get_option("mouse"))
  if current == "" then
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
    vim.cmd('ClangdSwitchSourceHeader')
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
-- index. Pickers start the review implicitly.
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

local function review_set(base, head, label)
  review.base, review.head, review.label = base, head, label
  require('gitsigns').change_base(base, true)
  vim.cmd.redrawstatus { bang = true }
end

local function review_start(ref)
  local dir, err = git({ 'rev-parse', '--show-toplevel' })
  if not dir then
    vim.notify(err, vim.log.levels.ERROR)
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
  local base
  base, err = git({ 'merge-base', 'HEAD', ref }, dir)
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

-- Revisions for git diff
local function review_range()
  if not review.base then
    review_start()
  end
  if review.base then
    return { review.base, review.head }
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
  vim.fn.setqflist({}, ' ', { title = 'Review ' .. review.label .. ': ' .. title, items = items })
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
  if not review_range() then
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
vim.api.nvim_create_user_command('ReviewFiles', review_files, { desc = 'Review: changed files' })
vim.api.nvim_create_user_command('ReviewList', function(opts)
  review_list(opts.smods.vertical)
end, { desc = 'Review: changed files in quickfix (:vertical for a side panel)' })
vim.api.nvim_create_user_command('ReviewGrep', function(opts)
  review_grep_files(#opts.fargs > 0 and opts.args or vim.fn.expand('<cword>'), opts.bang)
end, { desc = 'Review: grep [pattern] (default current word) in changed files', bang = true, nargs = '*' })
vim.api.nvim_create_user_command('ReviewAdded', function(opts)
  review_grep_added(opts.args, opts.bang)
end, { desc = 'Review: search added lines', bang = true, nargs = '*' })
vim.api.nvim_create_user_command('ReviewCommits', review_commits, { desc = 'Review: narrow down to commit' })

vim.keymap.set('n', '<leader>gr', '<cmd>Review<CR>', { desc = 'Review: start against default base' })
vim.keymap.set('n', '<leader>gb', ':Review ', { desc = 'Review: start against a ref' })
vim.keymap.set('n', '<leader>gR', '<cmd>Review!<CR>', { desc = 'Review: reset' })
vim.keymap.set('n', '<leader>gf', '<cmd>ReviewFiles<CR>', { desc = 'Review: changed files' })
vim.keymap.set('n', '<leader>gl', '<cmd>ReviewList<CR>', { desc = 'Review: changed files in quickfix' })
vim.keymap.set('n', '<leader>gL', '<cmd>vertical ReviewList<CR>', { desc = 'Review: changed files in vertical quickfix' })
vim.keymap.set('n', '<leader>gg', '<cmd>ReviewGrep<CR>', { desc = 'Review: grep current word in changed files' })
vim.keymap.set('n', '<leader>ga', '<cmd>ReviewAdded<CR>', { desc = 'Review: search added lines' })
vim.keymap.set('n', '<leader>gc', '<cmd>ReviewCommits<CR>', { desc = 'Review: narrow down to commit' })
vim.keymap.set('n', '<leader>gq', review_list_hunks, { desc = 'Review: hunks to quickfix' })



-- [[ Install `lazy.nvim` plugin manager ]]
--    See `:help lazy.nvim.txt` or https://github.com/folke/lazy.nvim for more info
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end ---@diagnostic disable-next-line: undefined-field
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
      vim.keymap.set('n', '<S-F>', ':GGrep<CR>', { desc = '[S]earch current [W]ord' })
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
    branch = '0.2.2',
    dependencies = {
      'nvim-lua/plenary.nvim',
      { -- If encountering errors, see telescope-fzf-native README for installation instructions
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

      -- Enable Telescope extensions if they are installed
      pcall(require('telescope').load_extension, 'fzf')
      pcall(require('telescope').load_extension, 'ui-select')

      -- See `:help telescope.builtin`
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
      vim.keymap.set('n', 'sb', function() builtin.buffers({ sort_lastused = true, ignore_current_buffer = false }) end, { desc = '[ ] Find existing buffers' })
      vim.keymap.set('n', '<leader><leader>', search_keymaps_and_commands, { desc = '[S]earch [K]eymaps and commands' })

      -- Slightly advanced example of overriding default behavior and theme
      vim.keymap.set('n', '<leader>/', function()
        -- You can pass additional configuration to Telescope to change the theme, layout, etc.
        builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
          winblend = 10,
          previewer = false,
        })
      end, { desc = '[/] Fuzzily search in current buffer' })

      -- It's also possible to pass additional configuration options.
      --  See `:help telescope.builtin.live_grep()` for information about particular keys
      vim.keymap.set('n', '<leader>s/', function()
        builtin.live_grep {
          grep_open_files = true,
          prompt_title = 'Live Grep in Open Files',
        }
      end, { desc = '[S]earch [/] in Open Files' })
    end,
  },
  {
    -- Main LSP Configuration
    'neovim/nvim-lspconfig',
    version = 'v1.*',
    dependencies = {
      {
        'williamboman/mason.nvim', opts = {
          PATH = "append",
        }
      },
      'williamboman/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',

      -- Useful status updates for LSP.
      { 'j-hui/fidget.nvim', opts = {} },

      -- Allows extra capabilities provided by nvim-cmp
      'hrsh7th/cmp-nvim-lsp',
    },
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
          map('gI', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')
          map('<leader>D', require('telescope.builtin').lsp_type_definitions, 'Type [D]efinition')
          map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
          map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

          -- This function resolves a difference between neovim nightly (version 0.11) and stable (version 0.10)
          ---@param client vim.lsp.Client
          ---@param method vim.lsp.protocol.Method
          ---@param bufnr? integer some lsp support methods only in specific files
          ---@return boolean
          local function client_supports_method(client, method, bufnr)
            if vim.fn.has 'nvim-0.11' == 1 then
              return client:supports_method(method, bufnr)
            else
              return client.supports_method(method, { bufnr = bufnr })
            end
          end

          local client = vim.lsp.get_client_by_id(event.data.client_id)
          -- The following code creates a keymap to toggle inlay hints in your
          -- code, if the language server you are using supports them
          --
          -- This may be unwanted, since they displace some of your code
          if client and client_supports_method(client, vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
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
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        virtual_text = {
          source = 'if_many',
          spacing = 2,
          format = function(diagnostic)
            local diagnostic_message = {
              [vim.diagnostic.severity.ERROR] = diagnostic.message,
              [vim.diagnostic.severity.WARN] = diagnostic.message,
              [vim.diagnostic.severity.INFO] = diagnostic.message,
              [vim.diagnostic.severity.HINT] = diagnostic.message,
            }
            return diagnostic_message[diagnostic.severity]
          end,
        },
      }

      -- LSP servers and clients are able to communicate to each other what features they support.
      --  By default, Neovim doesn't support everything that is in the LSP specification.
      --  When you add nvim-cmp, luasnip, etc. Neovim now has *more* capabilities.
      --  So, we create new capabilities with nvim cmp, and then broadcast that to the servers.
      local capabilities = vim.lsp.protocol.make_client_capabilities()
      capabilities = vim.tbl_deep_extend('force', capabilities, require('cmp_nvim_lsp').default_capabilities())

      local servers = {
        pyright = {},
        rust_analyzer = {},
        lua_ls = {},

        -- Enable it once it will be presented in archlinux repo
        -- docker_language_server = {},

        -- Banned due to written in TypeScript
        --
        -- bashls = {},
        -- yamlls = {
        --   yaml = {
        --     schemas = {
        --       ["https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/v1.31.1-standalone-strict/all.json"] = "/*.yaml",
        --       ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
        --     }
        --   },
        -- },
      }

      -- Ensure the servers and tools above are installed
      --
      -- To check the current status of installed tools and/or manually install
      -- other tools, you can run
      --    :Mason
      --
      -- `mason` had to be setup earlier: to configure its options see the
      -- `dependencies` table for `nvim-lspconfig` above.
      --
      -- You can add other tools here that you want Mason to install
      -- for you, so that they are available from within Neovim.
      local ensure_installed = vim.tbl_keys(servers or {})
      vim.list_extend(ensure_installed, {
        'stylua', -- Used to format Lua code
      })
      require('mason-tool-installer').setup { ensure_installed = ensure_installed }

      require('mason-lspconfig').setup {
        ensure_installed = {}, -- explicitly set to an empty table (Kickstart populates installs via mason-tool-installer)
        automatic_installation = false,
        handlers = {
          function(server_name)
            local server = servers[server_name] or {}
            -- This handles overriding only values explicitly passed
            -- by the server configuration above. Useful when disabling
            -- certain features of an LSP (for example, turning off formatting for ts_ls)
            server.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server.capabilities or {})
            require('lspconfig')[server_name].setup(server)
          end,
          ["rust_analyzer"] = function()
            require('lspconfig')["rust_analyzer"].setup({
              settings = {
                ["rust-analyzer"] = {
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
          end,
          ["lua_ls"] = function()
            require('lspconfig')["lua_ls"].setup({
              settings = {
                Lua = {
                  -- make the language server recognize "vim" global
                  diagnostics = {
                    globals = { "vim" },
                  },
                },
              },
            })
          end,
        }
      }

      -- Add other plugins that should be installed system-widely
      require('lspconfig').clangd.setup({
        cmd = { "clangd" },
      })
      require('lspconfig').gopls.setup({
        cmd = { "gopls" },
      })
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
      vim.keymap.set('n', 'dn', function ()
        local thread_id = dap.session().thread_id
        dap.step_over({ threadId = thread_id })
      end, { desc = "DAP: Step Over / Next" })
      vim.keymap.set('n', 'ds', function ()
        local thread_id = dap.session().thread_id
        dap.step_into({ threadId = thread_id })
      end, { desc = "DAP: Step Into" })
      vim.keymap.set('n', 'dr', function ()
        local thread_id = dap.session().thread_id
        dap.step_out({ threadId = thread_id })
      end, { desc = "DAP: Step Out / Return" })
      vim.keymap.set('n', 'dD', function ()
          dap.disconnect()
          -- by some reason events does not work
          dapui.close()
          vim.o.mouse = original_mouse_dap
      end, { desc = "DAP: Detach/Disconnect/Terminate" })
      vim.keymap.set('n', 'db', dap.toggle_breakpoint, { desc = "DAP: Toggle breakpoint" })
      vim.keymap.set("n", 'dB', function()
        dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
      end, { desc = "DAP: Conditional Breakpoint" })

      -- Function written with ChatGPT
      vim.keymap.set("n", "da", function()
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
      -- See `:help cmp`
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

          -- For more advanced Luasnip keymaps (e.g. selecting choice nodes, expansion) see:
          --    https://github.com/L3MON4D3/LuaSnip?tab=readme-ov-file#keymaps
        },
        sources = {
          {
            name = 'lazydev',
            -- set group index to 0 to skip loading LuaLS completions as lazydev recommends it
            group_index = 0,
          },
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
    priority = 1000, -- Make sure to load this before all the other start plugins.
    config = function()
      require("catppuccin").setup {
        no_italic = true
      }
      vim.cmd.colorscheme "catppuccin"
    end,
  },

  {
    'nvim-treesitter/nvim-treesitter',
    build = ':TSUpdate',
    -- main = 'nvim-treesitter.configs', -- Sets main module to use for opts
    opts = {
      ensure_installed = { 'bash', 'c', 'cmake', 'diff', 'sql', 'python', 'rust', 'lua', 'markdown', 'markdown_inline', 'vim', 'vimdoc' },
      auto_install = true,
      highlight = {
        enable = true,
        additional_vim_regex_highlighting = { 'ruby' },
      },
      indent = { enable = true, disable = { 'ruby' } },
    },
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
              gitsigns.nav_hunk(direction)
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
}, {
  ui = {
    icons = vim.g.have_nerd_font and {} or {
      cmd = '⌘',
      config = '🛠',
      event = '📅',
      ft = '📂',
      init = '⚙',
      keys = '🗝',
      plugin = '🔌',
      runtime = '💻',
      require = '🌙',
      source = '📄',
      start = '🚀',
      task = '📌',
      lazy = '💤 ',
    },
  },
})

-- vim: ts=2 sts=2 sw=2 et
