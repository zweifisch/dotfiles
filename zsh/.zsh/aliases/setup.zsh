setup-git-extra() {
    cd /tmp && git clone --depth 1 https://github.com/visionmedia/git-extras.git && cd git-extras && sudo make install
}

alias idea=~/.idea/bin/idea.sh

alias android-studio=~/.setup/android-studio/bin/studio.sh

setup-lfe() {
    startdir=`pwd`
    mkdir -p "$HOME/.setup"
    git clone --depth 1 "https://github.com/rvirding/lfe.git" && \
    cd lfe && make compile && sudo make install
    cd $startdir
}

alias pip-install='python3 -m pip install -r requirements.txt'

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

setup-quicklisp() {
    tdir=`mktemp -d`
    cd $tdir
    curl -O https://beta.quicklisp.org/quicklisp.lisp
    curl -O https://beta.quicklisp.org/quicklisp.lisp.asc
    gpg --verify quicklisp.lisp.asc quicklisp.lisp &&
        sbcl --load quicklisp.lisp
    cd -
}
