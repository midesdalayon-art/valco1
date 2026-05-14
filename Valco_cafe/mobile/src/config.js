import { Platform } from 'react-native';

const LOCALHOST_API = 'http://127.0.0.1:8000/api';
const LAN_API = 'http://192.168.1.119:8000/api';

const EXPO_API_BASE_URL = process.env.EXPO_PUBLIC_API_BASE_URL?.trim();

// Android USB debugging should use localhost so `adb reverse` can forward the
// phone's localhost traffic back to the Laravel server on the PC.
// Without `adb reverse tcp:8000 tcp:8000`, the phone cannot reach PC localhost.
const USE_LOCALHOST = Platform.OS === 'web' || (__DEV__ && Platform.OS === 'android');

export const API_BASE_URL = EXPO_API_BASE_URL || (USE_LOCALHOST ? LOCALHOST_API : LAN_API);
