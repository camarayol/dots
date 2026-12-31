local M = {
    src    = 'https://github.com/folke/flash.nvim',
    events = { 'CursorMoved' },
}

M.config = function()
    require('flash').setup {
        labels = 'asdfghjklqwertyuiopzxcvbnm',
        search = { mode = 'fuzzy' },
        jump   = { pos = 'end' },
        label  = {
            uppercase = false,
            style     = 'inline',
            rainbow   = { enabled = true, shade = 5 },
        },
        modes  = {
            search = { enabled = false },
            char   = { enabled = false },
        },
        prompt = {
            enabled = true,
            prefix  = { { '> ', 'FlashPromptIcon' } },
        },
    }

    core.sk('n', '<Leader>j', require('flash').jump, { desc = 'flash.nvim jump' })
end

return M
