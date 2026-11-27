#!/bin/bash

function die() {
    local msg=$1
    echo "ERROR: $msg"
    exit 1
}

perlenv=perl-5.42.0@patchperl-packing

cd $(dirname $0)

eval "$(perlbrew init-in-bash)"
perlbrew use ${perlenv}

if [[ $? -eq 0 ]]; then
    echo "-- Using to $perlenv"
else
    echo "Require a perl+lib installation named exactly $perlenv"
    exit 1
fi

git clean -d -f
git pull

cpanm Devel::PatchPerl App::FatPacker || die "Failed to install dependencies"

hash -r

if [[ "$PERLBREW_ROOT/bin/patchperl" == $(which patchperl) ]]; then
    echo "The patch of patchperl does not look right, abort"
    exit 1
fi

(
    echo "#!/usr/bin/env perl"
    fatpack pack `which patchperl` | grep -v '^#!'
) > patchperl

chmod +x patchperl

(
    grep "File/pushd.pm"       patchperl >/dev/null && \
    grep "Module/Pluggable.pm" patchperl >/dev/null && \
    grep "Devel/PatchPerl.pm"  patchperl >/dev/null
) || die "The content of of fatpack-ed perl seems insuficcient."

versions=$(perl -MApp::FatPacker -MDevel::PatchPerl -e 'print "patchperl: " . Devel::PatchPerl->VERSION . ", fatpacker: " . App::FatPacker->VERSION . "\n"')

git add patchperl

git_changed=$(git status --porcelain patchperl | grep patchperl)

if [[ "$git_changed" == "" ]]; then
    echo "Nothing changed. Skip committing."
    exit 0
else
    git commit -m "rebuild with $versions"
    git push
    git clean -d -f
    git pull
fi

