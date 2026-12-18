# Phone tests

For a PR whose remaining proof needs the user's own phone, accounts or eyes: HyperOS behavior, face unlock, how an animation feels. Whatever the emulator or browser can show gets proven there first, so a disconnected phone holds up only these PRs.

1. Hold the PR and carry on with the other items.
2. When the user is ready, install that PR's build on their device with the project's `verify-<app>` skill, or `install-android-locally` when it has none. One item at a time, so the build on the phone is always the one being asked about.
3. Put a **test card** under **Your move**, covering only what is still unproven:

```
**Your move**
#186: the emulator has no face sensor, so this needs your phone.
Installed: the #186 debug build, on the 17T Pro
Try: lock the phone, then unlock it with your face
Expect: the panel never flashes before the home screen
```

4. When they say it works, that is the missing proof, not the word to merge: once the rest of the gate passes, the PR is ready, and it merges when they say "merge". When it doesn't, send their words unchanged with the fix, then give a new card for the new build.
