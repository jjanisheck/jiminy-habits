# TestFlight releases

The iOS build covers iPhone and iPad. The native Mac build has its own archive. Both use the same [App Store Connect](https://appstoreconnect.apple.com/apps) record.

| Setting | Value |
| --- | --- |
| Apple Developer team | `F8G3UV3DQD` |
| Bundle ID | `com.janisheck.Jiminy` |
| CloudKit container | `iCloud.com.janisheck.Jiminy` |
| Platforms | iOS and macOS |
| Distribution settings | [Configuration/TestFlight.plist](../Configuration/TestFlight.plist) |

## Before uploading

1. Sign in to the team in Xcode. Confirm that App Store Connect lists the bundle ID and both platforms. Apple describes how to [create the app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app).
2. Run the Mac and iPhone tests under **Build and test the Apple app** in the [project guide](../README.md#project-guides).
3. If the data model changed, [initialize the development schema](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices) and verify all [record types](Sync.md) in the [CloudKit Console](https://icloud.developer.apple.com/). Review the changes before [deploying the schema to Production](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema). Production fields and record types are permanent.
4. Check the marketing version and build number in [project.yml](../project.yml). Regenerate with `xcodegen generate` if you change them.

## Archive and upload

From the repository root, choose one platform. Set `platform=macOS` for the Mac build. The archive step runs locally.

```sh
platform=iOS
mkdir -p DerivedData
build_dir=$(mktemp -d "$PWD/DerivedData/TestFlight-XXXXXX")
xcodebuild archive -project Jiminy.xcodeproj -scheme Jiminy \
  -configuration Release -destination "generic/platform=$platform" \
  -archivePath "$build_dir/Jiminy-$platform.xcarchive" \
  -allowProvisioningUpdates
```

When the archive succeeds, run the next command in the same terminal to **upload to Apple**. Xcode handles distribution signing, uses production iCloud, and can adjust the build number. The development entitlements stay in place for local builds.

```sh
xcodebuild -exportArchive -allowProvisioningUpdates \
  -archivePath "$build_dir/Jiminy-$platform.xcarchive" \
  -exportOptionsPlist Configuration/TestFlight.plist \
  -exportPath "$build_dir/upload"
```

Repeat for the other platform. If Apple reports a missing record, check the team and bundle ID before retrying the existing archive.

## Verify in TestFlight

Check each platform's build number and processing status in App Store Connect → TestFlight. Review any warnings before assigning a build to a testing group. An upload does not submit the app for public release.

Install both TestFlight builds under the same Apple Account. Check a habit on one device and verify it appears on the other. Repeat in the opposite direction with a memory and a rating. Check the cloud button on each device for sync errors.
