# ValcoCafe Mobile (React Native + Expo)

## Setup
1. Install dependencies:
   ```
   cd mobile
   npm install
   ```
2. Update API base URL:
   - Open `mobile/src/config.js`
   - For Android USB debugging, keep the API on `http://127.0.0.1:8000/api`
     and run `adb reverse tcp:8000 tcp:8000` so the phone forwards localhost
     traffic back to the PC.
   - For a physical phone without USB reverse forwarding, use your machine's
     LAN IP in `API_BASE_URL`, for example:
     ```
     export const API_BASE_URL = 'http://192.168.1.10:8000/api';
     ```
3. Start Expo:
   ```
   npm run start
   ```
4. Open the app on your phone using Expo Go, or run `npm run android` / `npm run ios`.

## USB Debug Shortcut

From the `Valco_cafe` root folder, you can start the backend and mobile app together with:

```powershell
.\run-mobile-usb.ps1
```

## Notes
- The app uses the existing `/menu` and `/orders` endpoints.
- Orders are created as `guest_kiosk` to match the current backend flow.
- For USB debugging, Laravel must run with `php artisan serve --host=0.0.0.0 --port=8000`.
- Without `adb reverse`, the phone cannot access the PC's localhost server.
