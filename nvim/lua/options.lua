core.set_options {
    g = {
        -- Leader
        mapleader      = vim.keycode('<Space>'),
        maplocalleader = vim.keycode('<Space>'),

        -- Disable plugins
        loaded_netrw            = 1,
        loaded_netrwPlugin      = 1,
        -- netrw_banner         = 0,
        -- netrw_liststyle      = 3,
        -- netrw_winsize        = 25,
        loaded_perl_provider    = 0,
        loaded_ruby_provider    = 0,
        loaded_python3_provider = 0,
        loaded_node_provider    = 0,

        omni_sql_no_default_maps = 1,
    },
    opt = {
        -- Enable FileEncoding
        fileencodings = 'UTF-8,GBK,GB2312',

        -- Enable mouse
        mouse = 'a',
        mousemodel = 'extend',
        mousescroll = 'ver:3,hor:0',

        -- Enable confirm while close unsaved buffer
        confirm = true,

        -- LineNumber
        number = false,
        relativenumber = false,

        updatetime = 300,

        -- Do Not show mode in COMMAND LINE
        showmode = false,
        ruler = false,
        cmdheight = 1,

        scrolloff = 4,
        sidescrolloff = 8,

        -- WhiteSpace display characters
        list = true,
        listchars = { space = ' ', tab = '> ', trail = '·' },

        -- Wrap width
        textwidth   = 160,
        linebreak   = false,
        breakindent = true,

        showtabline = 0,

        laststatus = 3,

        timeoutlen = 200,

        -- TabStop
        tabstop = 4,
        shiftwidth = 4,

        -- Indent
        expandtab = true,
        smartindent = true,
        cinkeys = { ':', '0#', '!<Tab>' },

        termguicolors = true,

        -- Highlight CursorLine
        cursorline = false,

        -- Disable swapfile
        swapfile = false,

        -- Disable backupfile
        writebackup = false,

        -- Always draw the signcolumn
        signcolumn = 'yes',

        -- Highlight when typing search command
        hlsearch = true,
        incsearch = true,

        -- Do Not change screen position while moving through jumplist
        jumpoptions = 'view',

        showcmd = false,

        shortmess = 'ltToOCFIsS',

        -- Rounded window border
        winborder = 'rounded',

        -- Do Not add <EOL> at the end of file
        fixendofline = false,

        foldlevel = 99,
        foldexpr = 'v:lua.vim.treesitter.foldexpr()',
    }
}

---@diagnostic disable-next-line: param-type-mismatch
vim.opt.fillchars:append { diff = ' ', eob = ' ', fold = ' ' }

vim.schedule(function()
    -- Enable system clipboard
    vim.opt.clipboard:append('unnamedplus')

    vim.opt.iskeyword:append('-')

    vim.opt.whichwrap:append('<,>,h,l')

    -- https://neovim.io/doc/user/diagnostic.html#vim.diagnostic
    vim.diagnostic.config {
        severity_sort = true,
        -- vim.diagnostic.severity
        signs = { text = { '', '', '', '' } },
        -- vim.diagnostic.Opts.VirtualText
        virtual_text = { prefix = ' ', virt_text_pos = 'eol' }
    }

    vim.treesitter.language.register('json5', 'json')
end)

---@diagnostic disable-next-line: param-type-mismatch
vim.opt.messagesopt:append { 'maxheight:50', 'pager:<CR>', 'timeout:2000' }

require('vim._core.ui2').enable({
    enable = true,
    msg = {
        targets = {
            progress = 'msg',
        },
        dialog = { height = 0.5 },
        msg    = { height = 0.5 },
        pager  = { height = 0.9 },
    },
})
