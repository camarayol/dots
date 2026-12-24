-- https://cmp.saghen.dev/configuration/reference.html
local M = {
    src     = 'https://github.com/saghen/blink.cmp',
    version = vim.version.range('*'),
    depends = {
        'https://github.com/saghen/blink.lib',
        'https://github.com/L3MON4D3/LuaSnip',
    },
    events  = { 'InsertEnter', 'CmdlineEnter' },
}

M.config = function()
    require('blink.cmp').setup {
        completion = {
            -- list = { selection = { preselect = true, auto_insert = function(ctx) return ctx.mode == 'cmdline' end } },
            list = { selection = { preselect = true, auto_insert = true } },
            accept = {
                create_undo_point = false,
                auto_brackets = {
                    enabled = true,
                    -- https://github.com/Saghen/blink.cmp/issues/359
                    -- force_allow_filetypes = { 'rust' },
                }
            },
            menu = { min_width = 30, max_height = 20, draw = { treesitter = { 'lsp' }, columns = { { 'kind_icon' }, { 'label' }, { 'kind' } } } },
            documentation = {
                auto_show = true,
                auto_show_delay_ms = 50,
                update_delay_ms = 50,
                treesitter_highlighting = true,
                window = { min_width = 30, max_width = 80, max_height = 60 }
            },
            ghost_text = { enabled = false },
        },
        signature = { enabled = true },
        keymap = {
            preset     = 'none',
            ['<Esc>']  = {
                'hide',
                function()
                    if require('luasnip').in_snippet() then
                        vim.schedule(function() require('luasnip').unlink_current() end)
                        return true
                    end
                end,
                'fallback',
            },
            ['<M-l>']  = { 'show', 'show_documentation', 'hide_documentation' },

            ['<Tab>']  = {
                function()
                    if require('luasnip').choice_active() then
                        vim.schedule(function() require('luasnip').change_choice(1) end)
                        return true
                    end
                end,
                function(cmp) return cmp.snippet_active() and cmp.accept() or cmp.select_and_accept() end,
                -- fallback will trigger <C-i> keymaps
                function() return vim.keycode('<Tab>') end
            },

            ['<Down>'] = { 'select_next', 'fallback' },
            ['<M-j>']  = { 'select_next', 'fallback' },
            ['<Up>']   = { 'select_prev', 'fallback' },
            ['<M-k>']  = { 'select_prev', 'fallback' },

            ['<M-n>']  = { 'snippet_forward', 'fallback' },
            ['<M-p>']  = { 'snippet_backward', 'fallback' },

            ['<C-j>']  = { 'scroll_documentation_down', 'fallback' },
            ['<C-k>']  = { 'scroll_documentation_up', 'fallback' },
        },
        cmdline = {
            enabled = true,
            completion = { menu = { auto_show = true } },
            keymap = {
                preset     = 'none',
                -- <Esc> fallback will automatic execution commands.
                ['<Tab>']  = { 'accept', 'fallback' },
                ['<Down>'] = { 'select_next', 'fallback' },
                ['<M-j>']  = { 'select_next', 'fallback' },
                ['<Up>']   = { 'select_prev', 'fallback' },
                ['<M-k>']  = { 'select_prev', 'fallback' },
            }
        },
        snippets = { preset = 'luasnip' },
        appearance = { nerd_font_variant = 'mono' },
        sources = {
            default = { 'snippets', 'path', 'buffer', 'lsp' },
            providers = {
                path = { opts = { show_hidden_files_by_default = true } },
                --- fix like ':set syntax=' accept 'lua' become ':set lua' instead of ':set syntax=lua'
                cmdline = {
                    transform_items = function(ctx, items)
                        if ctx.mode ~= 'cmdline' then return items end

                        local before = ctx.line:sub(1, ctx.cursor[2])
                        if not before:match('^%s*set%a*%s') then return items end

                        local arg = before:match('%S*$') or ''
                        local prefix = arg:match('^([^=]+=)')
                        if not prefix then return items end

                        for _, item in ipairs(items) do
                            local edit = item.textEdit
                            if edit and edit.newText and not vim.startswith(edit.newText, prefix) then
                                edit.newText = prefix .. edit.newText
                            end
                        end

                        return items
                    end,
                },
            }
        },
    }
end

return M
