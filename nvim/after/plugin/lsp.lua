local group = vim.api.nvim_create_augroup('core.LspDocumentHighlight', { clear = false })

local LspAttach = function(ev)
    vim.bo[ev.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'

    core.sk('n', 'K', vim.lsp.buf.hover, { desc = 'vim.lsp.buf.hover' })
    core.sk('n', 'grn', vim.lsp.buf.rename, { desc = 'vim.lsp.buf.rename' })
    core.sk('n', 'grd', vim.diagnostic.open_float, { desc = 'vim.diagnostic.open_float' })
    core.sk('n', '<M-F>', function() vim.lsp.buf.format { async = true } end, { desc = 'vim.lsp.buf.format' })
    core.sk('v', '<M-F>', function() vim.lsp.buf.format { async = true } end, { desc = 'vim.lsp.buf.format' })

    if next(vim.lsp.get_clients { id = ev.data.client_id, bufnr = ev.buf, method = 'textDocument/documentHighlight' })
    then
        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
            buffer = ev.buf, group = group, callback = vim.lsp.buf.document_highlight,
        })

        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
            buffer = ev.buf, group = group, callback = vim.lsp.buf.clear_references,
        })

        vim.api.nvim_create_autocmd('LspDetach', {
            callback = function(e)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = group, buffer = e.buf }
            end
        })
    end
end

vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('core.LspAttach', { clear = true }),
    callback = LspAttach
})

vim.api.nvim_create_autocmd('LspProgress', {
    group = vim.api.nvim_create_augroup('core.LspProgress', { clear = true }),
    callback = function(ev)
        local value  = ev.data.params.value
        local client = vim.lsp.get_client_by_id(ev.data.client_id)

        if not client or type(value) ~= 'table' then return end

        local id = ('%s.%d.%s'):format(client.name, ev.data.client_id, tostring(ev.data.params.token))

        vim.api.nvim_echo({ { value.title, 'Comment' } }, false, {
            id      = id,
            source  = id,
            kind    = 'progress',
            title   = client.name,
            status  = value.kind == 'end' and 'success' or 'running',
            percent = type(value.percentage) == 'number' and value.percentage or nil,
        })
    end
})

vim.schedule(function()
    vim.lsp.enable { 'lua_ls', 'rust_analyzer', 'clangd', 'tinymist', 'gdscript' }
end)
