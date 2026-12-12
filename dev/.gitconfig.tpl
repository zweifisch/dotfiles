[user]
    email = #{email}
    name = #{fullname}
[alias]
    st = status -sb
    u = add -u
    ci = commit
    br = branch
    co = checkout
    amend = commit --amend -C HEAD
    d = difftool
    purr = pull --rebase
    standup = !git log --since yesterday --author `git config user.email` --pretty=short
    unstage = reset HEAD --
    lol = log --graph --decorate --oneline
    lola = log --graph --decorate --oneline --all
    lg = log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr)%C(bold blue)<%an>%Creset' --abbrev-commit
    shallow-clone = clone --depth 1
    recent-br = for-each-ref --sort=-committerdate refs/heads/
    w = worktree
[http]
[color]
	ui = true
[push]
	default = simple
[diff]
	tool = vimdiff
[difftool]
	prompt = false
