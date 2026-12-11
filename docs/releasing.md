# Releasing Pop Stack

## The signing key

Android only installs an update if it is signed with the same key as the
installed app. Losing the key means existing players must uninstall
(losing their stats) to update; leaking it lets someone publish a fake
update. So:

- The keystore lives outside the repo: `~/keys/pop-stack-release.jks`
  (owner-only permissions). `*.jks` and `key.properties` are git-ignored.
- Keep a backup of the keystore **and its password** somewhere safe, such
  as a password manager. There is no way to recover either.

## Certificate fingerprint

Every official Pop Stack APK is signed by this certificate (SHA-256):

```
4f9bf1662c97b5e7c9ddfee5b02b1d1d9e3604fe2f6f3f8d7ed20ad063e70c7c
```

The release workflow refuses to publish an APK signed by anything else.

## Local release builds

Copy `android/key.properties.example` to `android/key.properties` and fill
in the path, alias and passwords. Then:

```sh
flutter build apk --release --split-per-abi
```

Without `key.properties` (or the environment variables below), release
builds are signed with the **debug** key. That's fine for testing on your
own phone; never publish such a build.

Check who signed an APK:

```sh
$ANDROID_HOME/build-tools/*/apksigner verify --print-certs app-release.apk
```

## CI (GitHub Actions)

The build reads the same values from environment variables, filled from
repository secrets:

| Secret | Value |
|---|---|
| `POPSTACK_KEYSTORE_BASE64` | `base64 -w0 ~/keys/pop-stack-release.jks` |
| `POPSTACK_KEYSTORE_PASSWORD` | keystore password |
| `POPSTACK_KEY_ALIAS` | `popstack` |
| `POPSTACK_KEY_PASSWORD` | key password (often the same as the keystore's) |

The workflow decodes the keystore to a temporary file and points
`POPSTACK_KEYSTORE` at it.

## Publishing a release

1. Bump `version:` in `pubspec.yaml` (e.g. `1.0.1+2`; the number after `+`
   must go up every release, or Android refuses the update).
2. Commit, then tag and push: `git tag v1.0.1 && git push origin v1.0.1`.
3. The Release workflow tests, builds signed APKs (arm64, armv7, x86_64)
   and an unsigned iOS `.ipa`, checks the signer, and creates a **draft**
   GitHub release with the files and checksums.
4. Review the draft on GitHub and publish it.

Most phones want the `arm64-v8a` APK. The `.ipa` is unsigned: iPhone users
install it with AltStore or Sideloadly, which sign it with their own Apple
ID.
