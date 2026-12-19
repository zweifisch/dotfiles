alias g='git'
alias pull='git pull'
alias push='git push'
rb(){
  git checkout $(git for-each-ref --sort=-committerdate refs/heads/ --format='%(refname:short)' | fzf)
}

alias svn-url='svn info | grep -i url | cut -d " " -f 2'

svn-add-all(){
    svn st | grep '^?' | sed 's/^?[ \t]\+//' | xargs -i svn add {}
}

svn-diff-by-extension(){
    exts='';
    for i in "$@"; do
        if [ -z "$exts" ]; then
            exts="$exts -iname \"*.$i\"";
        else
            exts="$exts -o -iname \"*.$i\"";
        fi
    done;
    svn diff $(eval "find -type f $exts")
}

svn-export-changed()
{
    url=$3
    for i in $(svn diff --summarize -r $1:$2 $url| awk '{ print $2 }' | sed -e's/%\([0-9A-F][0-9A-F]\)/\\\\\x\1/g' | xargs echo -e); do
        p=$(echo $i | sed -e 's{'$url/'{{');
        mkdir -p $(dirname $p);
        svn export $i $p;
    done
}

git-sync() {
    message=$1
    if [ -z "$message" ]; then
        message='sync'
    fi
    git add .
    git ci -am "$message"
    git push
}

git-rebase-upstream() {
  current_bf=$(git rev-parse --abbrev-ref HEAD)
  git fetch origin ${current_bf%_*}
  git rebase origin/${current_bf%_*}
}

ignore(){
    touch .gitignore
    cat >> .gitignore <<EOF
*.pyc
node_modules/
*.log
.lock.pid
.module-cache/
.gradle

*.iws
.idea/workspace.xml
.idea/tasks.xml
.idea/vcs.xml

/build/
EOF
    $EDITOR .gitignore
}

uncommited(){
    for gitdir in `find ./ -maxdepth 2 -name .git`;
    do
        workdir=${gitdir%/*};
        echo;
        echo $workdir;
        git --git-dir=$gitdir --work-tree=$workdir status;
    done
}

list-git-repos(){
    for gitdir in `find ./ -maxdepth 2 -name .git`;
    do
        workdir=${gitdir%/*};
        git --git-dir=$gitdir --work-tree=$workdir config --get remote.origin.url
    done
}

github-clone(){
    git clone git@github.com:$1/$2.git
}

bitbucket-username(){
    if [ -z "$BITBUCKET_USERNAME" ]; then
        export BITBUCKET_USERNAME=$(cat $HOME/.bitbucket-username)
    fi
    echo $BITBUCKET_USERNAME
}

bitbucket-passwd(){
    if [ -z "$BITBUCKET_PASSWD" ]; then
        export BITBUCKET_PASSWD=$(cat $HOME/.bitbucket-passwd)
    fi
    echo $BITBUCKET_PASSWD
}

bitbucket-setup(){
    echo -n "username: "
    read username
    echo -n "passwd: "
    read -s password
    echo $username >! $HOME/.bitbucket-username
    echo $password >! $HOME/.bitbucket-passwd
    chmod 600 $HOME/.bitbucket-username
    chmod 600 $HOME/.bitbucket-passwd
}

bitbucket-list(){
    curl -s --user "$(bitbucket-username):$(bitbucket-passwd)" https://api.bitbucket.org/1.0/user/repositories | json | sed -n '/name/ s/^[^:]\+\: \"\([a-zA-Z0-9_-]\+\)\"\,/\1/p'
}

bitbucket-new(){
    name=$1
    is_private=$2
    if [ -z "$is_private" ]; then
        is_private='true'
    fi
    scm=$3
    if [ -z "$scm" ]; then
        scm='git'
    fi
    curl -s --user "$(bitbucket-username):$(bitbucket-passwd)" https://api.bitbucket.org/1.0/repositories/ --data "name=$name;is_private=$is_private;scm=$scm"
}

bitbucket-delete(){
    repo_name=$1
    curl -s -X DELETE --user "$(bitbucket-username):$(bitbucket-passwd)" https://api.bitbucket.org/1.0/repositories/$(bitbucket-username)/$repo_name
}

bitbucket-clone(){
    git clone git@bitbucket.org:$(bitbucket-username)/$1.git
}

bitbucket-add-remote(){
    git remote add origin ssh://git@bitbucket.org/$(bitbucket-username)/$1.git
}

git-date(){
    commit=$1
    date="$2"
    git filter-branch --env-filter \
        'if [ $GIT_COMMIT = $commit ]
         then
            export GIT_AUTHOR_DATE="$date"
            export GIT_COMMITTER_DATE="$date"
         fi'
}

git-amend-date() {
    GIT_COMMITTER_DATE="$1 +0800" git commit --amend -C HEAD --date "$1 +0800"
}

function git-retag {
    git tag -d $1
    git tag $1
    git push origin :refs/tags/$1
    git push --tags
}

git-deltag() {
    git tag -d $1
    git push origin :refs/tags/$1
}

git-cloc() {
    tempdir="$(mktemp -d)"
    git clone --depth 1 "$1" "$tempdir"
    cloc "$tempdir"
}

pr-download() {
  gh pr view --json body --template '{{.body}}' >! pr.md
}

pr-upload() {
  gh pr edit --body-file pr.md
}
