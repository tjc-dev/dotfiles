tern.command({
	id = "toggle",
	title = "Toggle Git block",
	icon = "branch",
	run = function(cx)
		local focused = cx.session:focused()
		if not focused then
			return
		end

		local tab = cx.session:tab_of(focused)
		if not tab then
			return
		end

		local git_pane
		for _, pane in cx.session:panes() do
			if pane.tab == tab and pane.kind == "git" then
				git_pane = pane.pane
				if git_pane == focused then
					break
				end
			end
		end

		if git_pane then
			cx.layout:close(git_pane)
		else
			cx:command("new_git_block")
		end
	end,
})

tern.chrome.widget("toggle", {
	name = "Git Block Toggle",
	icon = "branch",
	render = function()
		return { text = "Git", title = "Toggle Git block", command = "plugin.git-toggle.toggle" }
	end,
})
