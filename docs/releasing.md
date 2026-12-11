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
