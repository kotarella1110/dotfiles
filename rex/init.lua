rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+alt+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+alt+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+alt+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+alt+l", "pane.focus", { direction = "right" })
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+alt+[", "client.tab.previous")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+alt+]", "client.tab.next")
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+alt+c", "client.tab.new")
rex.bind("ctrl+alt+d", "pane.split", { direction = "right" })
rex.bind("ctrl+b>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })
rex.bind("ctrl+alt+shift+d", "pane.split", { direction = "down" })
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+alt+z", "pane.zoom")

-- rex-worktrunk: worktree ごとにセッションを分ける
-- https://github.com/haxybaxy/rex-worktrunk
-- 新しいセッションは、上に Claude Code と reviewr、下にシェルを並べる
local has_worktrunk, worktrunk = pcall(require, "rex-worktrunk")
if has_worktrunk then
  -- シェルを開いてコマンドを打ち込む。終了してもシェルが残る
  local function pane(path, input)
    return rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      options = { cwd = path, initial_input = input },
    }
  end

  worktrunk.setup{
    base = "@", -- 新しいブランチは、今いるブランチから切る
    layout = function(_, path)
      return rex.layout.vertical(0.75,
        rex.layout.horizontal(0.5,
          pane(path, 'bash "$HOME/.config/rex/claude-here.sh"\r'),
          pane(path, '"$HOME/.local/state/herdr/plugins/persiyanov.reviewr/bin/herdr-reviewr" .\r')),
        pane(path))
    end,
  }

  rex.bind("ctrl+b>shift+g", "worktree")        -- 作成・切り替え（herdr と同じ）
  rex.bind("ctrl+b>shift+k", "worktree_remove") -- 削除（herdr と同じ）
end
