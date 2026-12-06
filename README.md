# khargny-ios-sim

iPhone Simulator checks for the 5argny app, run on GitHub's free macOS runners (free because this repo is public).

- **No app code lives here.** The unsigned Simulator build comes from Codemagic (`ios-simulator` workflow in the app repo) through a short-lived link stored in the `APP_URL` secret.
- **Results are encrypted** with the owner's [age](https://age-encryption.org) key before upload, so screenshots, video and logs are unreadable to anyone else.
- `scripts/walk.sh` opens the app in English and Arabic, light and dark, normal and largest text, and screenshots each. Maestro flows in `flows/` run after that.

Run: `pwsh scripts/check.ps1` on the owner's PC (needs `CODEMAGIC_TOKEN`, `gh`, `age` and the key in `~/.khargny-ios-sim/key.txt`).
