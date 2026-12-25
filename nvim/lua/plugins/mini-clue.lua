local M = {
    src = 'https://github.com/nvim-mini/mini.clue',
    events = { 'VimEnter' },
}

M.config = vim.schedule_wrap(function()
    local miniclue = require('mini.clue')
    miniclue.setup {
        window = { delay = 100, config = { width = 'auto', title_pos = 'center' } },
        triggers = {
            { mode = { 'n', 'x' }, keys = '<Leader>' },
            { mode = { 'n', 'x' }, keys = 'z' },
            { mode = { 'n', 'x' }, keys = 'g' },
            { mode = { 'n', 'x' }, keys = '"' },
            { mode = { 'n', 'x' }, keys = "'" },
            { mode = { 'n', 'x' }, keys = '`' },
            { mode = 'n',          keys = '<Bslash>' },
            { mode = 'n',          keys = '<C-w>' },
            { mode = 'n',          keys = 'ys' },
            { mode = 'n',          keys = '[' },
            { mode = 'n',          keys = ']' },
            { mode = 'n',          keys = 'm' },
            { mode = 'n',          keys = 'd' },
            { mode = 'n',          keys = 'v' },
            { mode = 'x',          keys = 'i' },
            { mode = 'x',          keys = 'a' },
            { mode = { 'i', 'c' }, keys = '<C-r>' },
        },
        clues = {
            miniclue.gen_clues.square_brackets(),
            miniclue.gen_clues.g(),
            miniclue.gen_clues.marks(),
            miniclue.gen_clues.registers(),
            miniclue.gen_clues.windows(),
            miniclue.gen_clues.z(),
            {
                { mode = 'n', keys = 'diw', desc = 'Delete inner word' },
                { mode = 'n', keys = 'daw', desc = 'Delete a word' },
                { mode = 'n', keys = 'diW', desc = 'Delete inner WORD' },
                { mode = 'n', keys = 'daW', desc = 'Delete a WORD' },
                { mode = 'n', keys = 'dib', desc = 'Delete inner `(` `)` block' },
                { mode = 'n', keys = 'dab', desc = 'Delete a `(` `)` block' },
                { mode = 'n', keys = 'diB', desc = 'Delete inner `{` `}` block' },
                { mode = 'n', keys = 'daB', desc = 'Delete a `{` `}` block' },

                { mode = 'n', keys = 'viw', desc = 'Select inner word' },
                { mode = 'n', keys = 'vaw', desc = 'Select a word' },
                { mode = 'n', keys = 'viW', desc = 'Select inner WORD' },
                { mode = 'n', keys = 'vaW', desc = 'Select a WORD' },
                { mode = 'n', keys = 'vib', desc = 'Select inner `(` `)` block' },
                { mode = 'n', keys = 'vab', desc = 'Select a `(` `)` block' },
                { mode = 'n', keys = 'viB', desc = 'Select inner `{` `}` block' },
                { mode = 'n', keys = 'vaB', desc = 'Select a `{` `}` block' },
            }
        }
    }

    vim.api.nvim_create_autocmd('TermOpen', {
        group = vim.api.nvim_create_augroup('clue.TermOpen', { clear = true }),
        callback = function(ev)
            if vim.bo[ev.buf].buftype ~= 'terminal' then return end
            miniclue.ensure_buf_triggers(ev.buf)
        end,
    })
end)

return M
