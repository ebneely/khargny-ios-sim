# Sign-in for flows 07 / 08 / 09

The Account tab's **Sign in** sheet takes **Email + Password** (no SMS code), so `subflows/sign-in.yaml` uses that path with
the Maestro env vars `EMAIL` and `PASSWORD`. The SMS code only exists on the Create account path (`keyboard-code.yaml`, never completed).

The sheet body is not in the iOS accessibility tree (only its title, Close and "Bottom Sheet"), so the fields are tapped by screen
position, measured on a run-47729650983 screenshot of the sheet on iPhone 16: Email 70%, Password 79%, Sign in button 94%.
Not yet proven by a run: if run 4 still ends without "Sign out", look at `sign-in-filled.png` first (field positions), then at whether
the test account is valid.
