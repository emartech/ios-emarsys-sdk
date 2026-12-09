[![REUSE status](https://api.reuse.software/badge/github.com/emartech/ios-emarsys-sdk)](https://api.reuse.software/info/github.com/emartech/ios-emarsys-sdk)
#### Contents
- [What is the Emarsys SDK?](#what-is-the-emarsys-sdk "What is EmarsysSDK?")
- [Sample app](#sample-app "Sample app")
- [Setup](#setup "Setup")
    - [Installation with Swift Package Manager](#1-installation-with-swift-package-manager "Swift Package Manager")
    - [Installation with CocoaPods (deprecated)](#2-installation-with-cocoapods-deprecated "CocoaPods")
    - [Requirements](#3-requirements "Requirements")
- [Documentation](https://github.com/emartech/ios-emarsys-sdk/wiki "Wiki")
- [DeepLink](https://github.com/emartech/ios-emarsys-sdk/wiki/deeplink "DeepLink")
- [Glossary](https://github.com/emartech/ios-emarsys-sdk/wiki/glossary "Glossary")
- [Migrate from MobileEngage](https://github.com/emartech/ios-emarsys-sdk/wiki/migrate-from-mobile-engage "Migration guide")
- [Rich Push Notifications](https://github.com/emartech/ios-emarsys-sdk/wiki/rich-push-notifications "Rich Push notifications")

## What is the Emarsys SDK?

The Emarsys SDK enables you to use Mobile Engage and Predict in a very straightforward way. By incorporating the SDK in your app, we, among others, support you in handling credentials, API calls, tracking of opens and events as well as logins and logouts in the app.

The Emarsys SDK is open-sourced to enhance transparency and to remove privacy concerns. This also means that you will always be up-to-date with what we are working on.

Using the SDK is also beneficial from the product aspect: it simply makes it much easier to send push messages through your app. Please always use the latest version of the SDK in your app.

## Sample app
We created a sample application to help in the integration and give an example. Find instructions for the build process [here](https://github.com/emartech/ios-emarsys-sdk/tree/master/Emarsys%20Sample "Sample app").

## Setup
### 1. Installation with Swift Package Manager
Swift Package Manager is the recommended way to integrate the Emarsys SDK.

#### 1.1 Add package in Xcode
Select your project and under Package Dependencies add the package repository url: https://github.com/emartech/ios-emarsys-sdk.git

Select the latest released version of the Emarsys SDK with the `Up to Next Major Version` dependency rule.

#### 1.2 Add libraries to targets
On the next page select the libraries you want to use and add them to the correct target, for example (based on our Sample app):

- `EmarsysSDKLibrary` to your app target, e.g. `EmarsysSample`
- `EmarsysNotificationExtensionLibrary` to your Notification Service Extension target, e.g. `NotificationService`

### 2. Installation with CocoaPods (deprecated)
> `Note`
>
> CocoaPods trunk has become read-only, so new versions of the Emarsys SDK are no longer published there. The last version available on CocoaPods trunk will not receive any updates.
>
> Please migrate to [Swift Package Manager](#1-installation-with-swift-package-manager "Swift Package Manager") as soon as possible. CocoaPods support through git is only kept temporarily to help the transition.

#### 2.1 Install CocoaPods
CocoaPods is a dependency manager for iOS, which automates and simplifies the process of using 3rd-party libraries.
You can install it with the following command:

`$ gem install cocoapods`

#### 2.2 Podfile
To integrate new versions of the Emarsys SDK into your Xcode project using CocoaPods, reference them directly from our git repository in your Podfile:
```ruby
platform :ios, '15.0'

target "<TargetName>" do
	pod 'EmarsysSDK', :git => 'https://github.com/emartech/ios-emarsys-sdk.git', :tag => '<latest_released_version_of_emarsys-sdk>'
end

target "<NotificationServiceExtensionTargetName>" do
	pod 'EmarsysNotificationService', :git => 'https://github.com/emartech/ios-emarsys-sdk.git', :tag => '<latest_released_version_of_emarsys-sdk>'
end
```
> Wherever you see <TargetName> or anything similar in <> brackets, you should change those according to your own naming convention or add a value valid for the context.

#### 2.3 Install Pods
After creating the Podfile, you need to execute the command below to download dependencies:
`pod install`

### 3. Requirements
* The iOS target should be iOS 11 or higher.
* In order to be able to send push messages to your app, you need to have certifications from Apple Push Notification service (APNs).

> `Note`
>
> For further information about how to use our SDK please visit our [Documentation](https://github.com/emartech/ios-emarsys-sdk/wiki "Wiki")

