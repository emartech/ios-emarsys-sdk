#!/bin/bash

function printRevokeWarning {
  printf "WARNING: revoking a Swift package version cannot be fully undone.\n"
  printf " - Consumers may have already resolved '$1', Xcode/SPM caches and Package.resolved files keep the exact commit.\n"
  printf " - Swift Package Index may keep listing '$1' for a while.\n"
  printf " - Never reuse a revoked version number, SPM can reject a re-tagged version pointing to a different commit.\n"
  printf "   Publishing a new patch version is the safer fix.\n\n"
}

function askForSure {
  printRevokeWarning $1
  while true; do
      read -p "Did you mean to revoke '$1' ? " yn
      case $yn in
          [Yy]* ) revoke $1 ; break;;
          [Nn]* ) exit;;
          * ) echo "Please answer yes or no.";;
      esac
  done
}

function revoke {
  VERSION_NUMBER=$1
  printf "revoking $VERSION_NUMBER"

  if GIT_DIR=.git git rev-parse $VERSION_NUMBER >/dev/null 2>&1
  then
      printf "Reverting commit related to $VERSION_NUMBER...\n"
      git revert $VERSION_NUMBER
      git push
      printf "Commit reverted.\n"

      printf "Version tag found, removing tag $VERSION_NUMBER...\n"
      git tag -d $VERSION_NUMBER
      git push origin :refs/tags/$VERSION_NUMBER
      printf "$VERSION_NUMBER tag removed.\n"
      exit
  else
      printf "Can't find $VERSION_NUMBER tag, exiting...\n"
  fi
}

VERSION_NUMBER="$1"
if [ -z $VERSION_NUMBER ]; then
  printf "USAGE: \r\n./revoke <version-number>\n\n";
  LAST_TAG=`git describe --abbrev=0`

  askForSure $LAST_TAG
else
  askForSure $1
fi
