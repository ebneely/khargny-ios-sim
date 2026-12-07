# Sign-in for flows 07 / 08 / 09

The Account tab's **Sign in** sheet takes **Email + Password** (no SMS code), so `subflows/sign-in.yaml` uses that path with
the Maestro env vars `EMAIL` and `PASSWORD`. The SMS code only exists on the Create account path (`keyboard-code.yaml`, never completed).

The fields and the button are tapped by their own text (Email, Password, Sign in). Success is the signed-in-only "Delete account" row.

`TEST_EMAIL` / `TEST_PASSWORD` must belong to an account that **already exists** and has a **verified phone**. In run 47741989063
the app answered "Wrong email or password" to the configured pair, so 07 / 08 / 09 stay red until the secrets hold a real account.
