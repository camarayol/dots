require('core')
require('options')

require('packer') {
    require('plugins.blink-cmp'),
    require('plugins.flash'),
    require('plugins.gitsigns'),
    require('plugins.mini-clue'),
    require('plugins.nvim-luasnip'),
    require('plugins.nvim-treesitter'),
    require('plugins.snacks'),
}
