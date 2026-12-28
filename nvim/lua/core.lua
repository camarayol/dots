--- @diagnostic disable: lowercase-global, unused-local
core = {}

core.group = vim.api.nvim_create_augroup('core.default', { clear = true })

function core.hasfeature(feature)
    return vim.fn.has(feature) == 1
end

function core.hasmcursor()
    local ns = vim.api.nvim_create_namespace("nvim.multicursor")
    local marks = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {})
    return #marks > 0
end

function core.set_options(opts)
    for t, o in pairs(opts) do
        for k, v in pairs(o) do vim[t][k] = v end
    end
end

--- @param opts? vim.keymap.set.Opts
function core.sk(mode, lhs, rhs, opts)
    opts = vim.tbl_extend('force', { noremap = true, silent = true }, opts or {})

    if type(rhs) == 'function' then opts.callback, rhs = rhs, '' end

    local buf = opts.buf; opts.buf = nil

    if buf then
        vim.api.nvim_buf_set_keymap(buf, mode, lhs, rhs, opts)
    else
        vim.api.nvim_set_keymap(mode, lhs, rhs, opts)
    end
end

function core.set_keymaps(keymaps)
    for i, v in ipairs(keymaps) do
        for _, mode in ipairs(type(v.modes) == 'string' and { v.modes } or v.modes) do
            core.sk(mode, v.lhs, v.rhs, v.opts)
        end
    end
end

--- @class core.hl
--- @field [string] vim.api.keyset.highlight
--- @param hl core.hl
function core.hl(hl)
    for name, val in pairs(hl) do vim.api.nvim_set_hl(0, name, val) end
end

function core.get_visual_text()
    local mode = vim.fn.mode()
    if mode ~= 'v' and mode ~= 'V' and mode ~= '\22' then return '' end
    local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
    return table.concat(lines, '\n')
end

return core
