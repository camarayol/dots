local M = {
    src     = 'https://github.com/L3MON4D3/LuaSnip',
    version = vim.version.range('*'),
    events  = { 'InsertEnter' },
}

M.build = function(ev)
    vim.system({ 'make', 'install_jsregexp' }, { cwd = ev.path, text = true, timeout = 300 },
        vim.schedule_wrap(function(ret)
            vim.api.nvim_echo({
                ret.code == 0 and { 'LuaSnip: build success!', 'DiagnosticOk' }
                               or { 'LuaSnip: build failed!\n' .. ret.stderr, 'DiagnosticError' }
            }, true, { verbose = true })
        end))
end

M.config = function()
    local luasnip = require('luasnip')
    local types   = require('luasnip.util.types')

    luasnip.setup {
        update_events = 'TextChanged,TextChangedI',
        delete_check_events = 'TextChanged',
        ext_opts = {
            [types.snippet] = {
                active = { sign_text = '│', sign_hl_group = 'Keyword' },
            },
            [types.choiceNode] = {
                active = { virt_text = { { '<Tab>', 'Comment' } } },
            },
        }
    }

    vim.api.nvim_create_autocmd('InsertLeave', {
        group = vim.api.nvim_create_augroup('luasnip.InsertLeave', { clear = true }),
        callback = function(ev)
            local nodes = require('luasnip.session').current_nodes
            while nodes[ev.buf] do
                luasnip.unlink_current()
            end
        end
    })

    require('luasnip.loaders.from_lua').lazy_load { paths = vim.fn.stdpath('config') .. '/snippets' }

    vim.api.nvim_create_user_command('LuaSnipEditSnippetFiles', require("luasnip.loaders").edit_snippet_files)
end

return M
