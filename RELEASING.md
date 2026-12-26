# Releasing a version

For the maintainer. Testers find everything in the [README](README.md).

GitHub builds the APK from the [public source code](https://github.com/duc985/northstar-offroad-navigation), signs it with the
release key and puts it into a **draft release**. Obtainium and visitors don't see drafts: nothing reaches the testers before
someone presses **Publish release**.

1. In the source code, in one pull request: raise `versionName` and `versionCode`, add `changelogs/<versionCode>.txt`, bring the user
   guide up to date. When everything else is in it, add the label `screenshots`: it takes the pictures of the guide and commits them
   to the pull request (about 15 minutes, only once per version). Then merge to `main`.
2. Here: **[Actions › Release](../../actions/workflows/release.yml) › Run workflow** (works on a phone too).
   Tests, lint and the build take about ten minutes.
3. The run then waits: **Review deployments › release › Approve and deploy**. Only now is the key used.
4. The new draft is in [Releases](../../releases). Install its APK on your own device, and edit the text.
   The [user guide](https://northstar-offroad-navigation-and-dashboard.readthedocs.io/en/latest/) updates itself with every
   change on `main` of the source code.
5. **Edit draft › Publish release.** Obtainium now offers the version to the testers.
6. Tag the same commit in the source code, see [below](#tag-in-the-source-code). The workflow can't do this: it has no write
   access there.

Problem found in step 4? Delete the draft, fix it, and start again with a new version number. That is why the tag comes last.

The workflow stops by itself if a test fails, the version is already published, the changelog is missing, the APK carries the
wrong app id or version, or the key is not the release key (certificate SHA-256
`990c3c98d1704a95143ca11482ba63d4a659aefae35cd4c83d31f27b7e893393`).

## Tag in the source code

Every published version gets a tag `v<version>` in the source code, on exactly the commit its APK was built from. F-Droid is meant to
find new versions by these tags. The commit stands at the end of the release text, behind "Source code"; `main` may already be further.

In a browser, also on a phone:

1. Open this address with the version and the full commit filled in (the link behind "Source code" ends with it):

   ```
   https://github.com/duc985/northstar-offroad-navigation/releases/new?tag=v<version>&target=<commit>&title=Northstar+<version>
   ```
2. Check the tag and that **Target** shows the commit, not `main`. GitHub documents this address only for branches: if the target is
   wrong, choose the commit under **Target › Recent commits**, or use git. Then write "APK: https://github.com/duc985/northstar-releases/releases/tag/v<version>" into the
   description and press **Publish release**. GitHub creates the tag with it.

With git instead, in a copy of the source code:

```sh
git fetch origin
git tag v<version> <commit>
git push origin v<version>
```

Check: `https://github.com/duc985/northstar-offroad-navigation/tree/v<version>` opens, and `versionName` in
`app/build.gradle.kts` there is the version. Never move a tag once it is published.

## Setting up the key (once)

The key and its password are secret: they belong only into the two fields below, never into a file of this repository, an issue or a chat.
GitHub stores them encrypted and never shows them again, so keep your own backup.

1. **[Settings › Environments](../../settings/environments) › New environment**, name `release`.
2. Tick **Required reviewers**, add yourself, **Save protection rules**. Leave **Prevent self-review** off.
3. **Deployment branches and tags › Selected branches and tags › Add rule**: `main`.
4. On the PC, in PowerShell, copy the keystore to the clipboard:

   ```powershell
   $d = "$env:USERPROFILE\AndroidBuild\keystore"
   $name = Split-Path (Select-String "$d\keystore.properties" -Pattern '^\s*storeFile\s*=\s*(\S.*)$').Matches[0].Groups[1].Value.Trim() -Leaf
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$d\$name")) | Set-Clipboard
   ```

   Then **Environment secrets › Add environment secret**, name `KEYSTORE_BASE64`, paste, save.
5. Copy the password file the same way and save it as a second secret, `KEYSTORE_PROPERTIES`:

   ```powershell
   Get-Content "$env:USERPROFILE\AndroidBuild\keystore\keystore.properties" -Raw | Set-Clipboard
   ```

6. Empty the clipboard: `Set-Clipboard ' '`, and with clipboard history on, **Win+V › Clear all**.

## How the key is protected

- It belongs to the environment `release`: only a run on `main` that you have approved can read it.
- The job that runs Gradle, its plugins and the source code never gets it. The signing job runs only the scripts in `.github/scripts`
  and Android's `apksigner`.
- Before approving, check that the run was started by you or on your request.
