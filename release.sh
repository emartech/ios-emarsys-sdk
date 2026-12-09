#!/bin/bash

SPM_SCHEMES=("EmarsysSDKLibrary" "EmarsysNotificationExtensionLibrary")
SPM_BUILD_DESTINATION="generic/platform=iOS"

function askForSure {
  while true; do
      read -p "Did you mean to release EmarsysSDK and EmarsysNotificationService '$1'? " yn
        case $yn in
            [Yy]* ) release $1 ; break;;
            [Nn]* ) exit;;
            * ) echo "Please answer yes or no.";;
        esac
  done
}

function buildSwiftPackageSchemes {
  local packageDirectory="$1"

  for scheme in "${SPM_SCHEMES[@]}"; do
    printf "Validating Swift package scheme $scheme...\n"
    if ! (cd "$packageDirectory" && xcodebuild -scheme "$scheme" \
                                               -destination "$SPM_BUILD_DESTINATION" \
                                               -derivedDataPath "$packageDirectory/DerivedData" \
                                               build -quiet); then
      printf "Swift package validation failed for $scheme.\n"
      return 1
    fi
  done
}

function validateSwiftPackage {
  local packageDirectory
  packageDirectory=$(mktemp -d)

  cp Package.swift "$packageDirectory/"
  cp -R Sources "$packageDirectory/"

  buildSwiftPackageSchemes "$packageDirectory"
  local validationResult=$?

  rm -rf "$packageDirectory"
  return $validationResult
}

function generatePodspec {
  local templateFile="$1"
  local podspecFile="$2"
  local versionNumber="$3"

  local template
  template="`cat $templateFile`"
  local podspec="${template/<VERSION_NUMBER>/$versionNumber}"
  podspec="${podspec/<COMMIT_REF>/:tag => spec.version}"
  printf "$podspec" > "$podspecFile"
}

function release {
  VERSION_NUMBER="$1"
  if GIT_DIR=.git git rev-parse $VERSION_NUMBER >/dev/null 2>&1
  then
      printf "Version tag already exist, exiting...\n"
      exit
  fi

  printf "Releasing version $VERSION_NUMBER\n";

  if ! validateSwiftPackage; then
    printf "Release aborted, nothing has been committed or pushed.\n"
    exit 1
  fi

  printf "#define EMARSYS_SDK_VERSION @\"$VERSION_NUMBER\"" > Sources/Private/EmarsysSDKVersion.h

  generatePodspec EmarsysSDK.podspec.template EmarsysSDK.podspec $VERSION_NUMBER
  generatePodspec EmarsysNotificationService.podspec.template EmarsysNotificationService.podspec $VERSION_NUMBER

  git add Sources/Private/EmarsysSDKVersion.h
  git add EmarsysNotificationService.podspec
  git add EmarsysSDK.podspec
  git commit -m "chore(release): version set to $VERSION_NUMBER"
  git tag -a "$VERSION_NUMBER" -m "$VERSION_NUMBER"

  git push
  git push origin $VERSION_NUMBER

  if [ -z "$(git ls-remote --tags origin "refs/tags/$VERSION_NUMBER")" ]; then
    printf "Tag $VERSION_NUMBER not found on origin, please check the push manually.\n"
    exit 1
  fi

  printf "[$VERSION_NUMBER] released to Swift Package Manager, Swift Package Index will pick up the new tag automatically. Go eat some cookies."
}

if [ -z $1 ]; then
  printf "USAGE: \r\n./release <version-number>\n";
  exit
else
  askForSure $1
fi
