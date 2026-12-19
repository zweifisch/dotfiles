setup-rbenv() {
    git clone git://github.com/sstephenson/rbenv.git ~/.rbenv
    mkdir -p ~/.rbenv/plugins
    git clone git://github.com/sstephenson/ruby-build.git ~/.rbenv/plugins/ruby-build
}

setup-pyenv() {
    git clone git://github.com/yyuu/pyenv.git ~/.pyenv
    sudo apt-get install libncursesw5-dev libreadline6-dev libssl-dev libgdbm-dev libc6-dev libsqlite3-dev liblzma-dev libz-dev libbz2-dev
}

setup-nvm() {
    git clone https://github.com/nvm-sh/nvm.git ~/.nvm
}

setup-gvm() {
    bash < <(curl -s -S -L https://raw.githubusercontent.com/moovweb/gvm/master/binscripts/gvm-installer)
}

setup-git-extra() {
    cd /tmp && git clone --depth 1 https://github.com/visionmedia/git-extras.git && cd git-extras && sudo make install
}

setup-boot() {
    wget -c https://github.com/boot-clj/boot/releases/download/v2-r1/boot.sh -O boot
    chmod +x boot && sudo mv boot /usr/local/bin
}

setup-cask() {
    curl -fsSL https://raw.githubusercontent.com/cask/cask/master/go | python
}

setup-kotlin() {
    version=1.2.61
    wget -c https://github.com/JetBrains/kotlin/releases/download/v$version/kotlin-compiler-$version.zip
    rm -rf ~/.kotlinc
    unzip kotlin-compiler-$version.zip && mv kotlinc ~/.kotlinc && rm kotlin-compiler-$version.zip
}

setup-idea() {
    wget -c https://download-cf.jetbrains.com/idea/ideaIC-2017.3-no-jdk.tar.gz -O idea.tar.gz
    mkdir -p ~/.idea
    tar xaf idea.tar.gz --strip-components=1 -C ~/.idea
}

alias idea=~/.idea/bin/idea.sh

alias android-studio=~/.setup/android-studio/bin/studio.sh

setup-vagrant() {
	version=1.7.4
	wget -c https://dl.bintray.com/mitchellh/vagrant/vagrant_${version}_x86_64.deb
	sudo dpkg -i vagrant_${version}_x86_64.deb
}

setup-watchman() {
    git clone -- https://github.com/facebook/watchman.git
    cd watchman
    git checkout v4.6.0  # the latest stable release
    ./autogen.sh
    ./configure
    make
    sudo make install
}

setup-lfe() {
    startdir=`pwd`
    mkdir -p "$HOME/.setup"
    git clone --depth 1 "https://github.com/rvirding/lfe.git" && \
    cd lfe && make compile && sudo make install
    cd $startdir
}

alias pip-install='pip install -r requirements.txt -i http://pypi.douban.com/simple'

box-self-upgrade() {
    curl "https://raw.githubusercontent.com/andreafabrizi/Dropbox-Uploader/master/dropbox_uploader.sh" -o $(which box)
}

alias get-prezto='git clone --recursive https://github.com/sorin-ionescu/prezto.git ~/.zprezto'


setup-ipython() {
    sudo apt-get install gfortran libblas-dev liblapack-dev
    pip install ipython \
    pandas \
    matplotlib \
    scipy \
    seaborn \
    patsy \
    statsmodels \
    PyMC \
    scikits.bootstrap
}

setup-kawa() {
    mkdir -p ~/.install/kawa
    wget -c ftp://ftp.gnu.org/pub/gnu/kawa/kawa-2.0.jar -O ~/.install/kawa/kawa.jar
}

kawa() {
    java -cp ~/.install/kawa/kawa.jar kawa.repl
}

setup-quicklisp() {
    tdir=`mktemp -d`
    cd $tdir
    curl -O https://beta.quicklisp.org/quicklisp.lisp
    curl -O https://beta.quicklisp.org/quicklisp.lisp.asc
    gpg --verify quicklisp.lisp.asc quicklisp.lisp
    sbcl --load quicklisp.lisp
    cd -
}

setup-dwb(){
    mkdir -p ~/.setup/dwb
    cd ~/.setup/dwb
    wget -c https://bitbucket.org/portix/dwb/get/master.tar.bz2
    tar xaf master.tar.bz2 --strip-components=1 -C source
    cd source
    sudo make install
}

setup-zaw(){
    git clone --depth 1 https://github.com/zsh-users/zaw ~/.zaw
}
