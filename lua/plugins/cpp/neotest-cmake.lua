local runners = require 'code.utils.test-runners'

local function run(args)
  require('neotest').cmake.run(args)
end

local function run_all(buf)
  require 'code.utils.save-all-writable-buffers'()
  local neotest = require 'neotest'
  local root = require('neotest-cmake').root(vim.api.nvim_buf_get_name(buf))
  neotest.cmake.run { root, adapter = 'neotest-cmake:' .. root }
end

local function build_and_discover(buf)
  local neotest = require 'neotest'
  require('code.home.cmake').build(buf, function(context)
    require('nio').run(function()
      local ok, result = pcall(require('neotest-cmake').discover, context)
      require('nio').scheduler()
      if not ok then
        vim.notify('CMake test discovery failed: ' .. tostring(result), vim.log.levels.ERROR)
        return
      end
      neotest.cmake.refresh(context.root)
      vim.notify(('Discovered %d GoogleTest binaries, %d cases in %s'):format(result.binaries, result.cases, result.build_dir))
    end)
  end, true)
end

local mappings = {
  {
    '<leader>iC',
    function()
      require('neotest').summary.toggle()
    end,
    'CMake tests (Neotest summary)',
  },
  { '<leader>iA', run_all, 'CMake run all tests (Neotest)' },
  { '<leader>iB', build_and_discover, 'CMake configure, build and discover tests' },
  {
    '<leader>iX',
    function()
      require('neotest').run.stop()
    end,
    'CMake stop tests (Neotest)',
  },
}

local function update_runner(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  local enabled = vim.bo[buf].filetype == 'cpp'
    and vim.bo[buf].buftype == ''
    and path ~= ''
    and vim.fs.root(path, { 'CMakeLists.txt', 'CMakePresets.json' }) ~= nil

  if enabled then
    if runners[buf] == run then
      return
    end
    runners[buf] = run
    for _, mapping in ipairs(mappings) do
      vim.keymap.set('n', mapping[1], function()
        mapping[2](buf)
      end, { buffer = buf, desc = mapping[3] })
    end
  elseif runners[buf] == run then
    runners[buf] = nil
    for _, mapping in ipairs(mappings) do
      vim.keymap.del('n', mapping[1], { buffer = buf })
    end
  end
end

return {
  'nvim-neotest/neotest',
  dependencies = {
    { 'mjrogozinski/neotest-cmake', dir = vim.fn.expand '~/Developer/lua/neotest-cmake' },
  },
  init = function()
    local group = vim.api.nvim_create_augroup('NeotestCMakeBuffers', { clear = true })
    vim.api.nvim_create_autocmd({ 'FileType', 'BufEnter', 'BufFilePost' }, {
      group = group,
      callback = function(event)
        update_runner(event.buf)
      end,
    })
    vim.api.nvim_create_autocmd('BufWipeout', {
      group = group,
      callback = function(event)
        if runners[event.buf] == run then
          runners[event.buf] = nil
        end
      end,
    })
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) then
        update_runner(buf)
      end
    end
  end,
  opts = function(_, opts)
    opts.consumers = vim.tbl_extend('force', opts.consumers or {}, {
      cmake = require 'neotest-cmake.consumer',
    })
    opts.adapters = opts.adapters or {}
    table.insert(
      opts.adapters,
      require 'neotest-cmake' {
        build_dir = function(root)
          local database = vim.uv.fs_realpath(root .. '/compile_commands.json')
          local build = database and vim.fs.dirname(database)
          return build and vim.uv.fs_stat(build .. '/CMakeCache.txt') and build or 'build'
        end,
        config = vim.g.cpp_cmake_config or '',
      }
    )
  end,
}
