import React, { useEffect, useMemo, useState } from 'react';
import { NavigationContainer } from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { StatusBar } from 'expo-status-bar';
import { Feather } from '@expo/vector-icons';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { Platform, Pressable, SafeAreaView, StyleSheet, Text, View } from 'react-native';
import { CartProvider } from './context/CartContext';
import { AuthProvider, useAuth } from './context/AuthContext';
import { FavoritesProvider } from './context/FavoritesContext';
import { RiderProvider } from './context/RiderContext';
import { AppVariantProvider, getAppVariantConfig, useAppVariant } from './appVariant';
import LoginScreen from './screens/LoginScreen';
import RegisterScreen from './screens/RegisterScreen';
import MenuScreen from './screens/MenuScreen';
import CartScreen from './screens/CartScreen';
import CheckoutScreen from './screens/CheckoutScreen';
import PaymentMethodScreen from './screens/PaymentMethodScreen';
import OrderTrackingScreen from './screens/OrderTrackingScreen';
import OrderConfirmationScreen from './screens/OrderConfirmationScreen';
import ProfileSetupScreen from './screens/ProfileSetupScreen';
import CustomerHistoryScreen from './screens/CustomerHistoryScreen';
import CustomerAccountScreen from './screens/CustomerAccountScreen';
import CustomerFavoritesScreen from './screens/CustomerFavoritesScreen';
import RiderDashboardScreen from './screens/RiderDashboardScreen';
import RiderHistoryScreen from './screens/RiderHistoryScreen';
import RiderNotificationsScreen from './screens/RiderNotificationsScreen';
import RiderEarningsScreen from './screens/RiderEarningsScreen';
import RiderProfileScreen from './screens/RiderProfileScreen';

const Stack = createNativeStackNavigator();
const Tab = createBottomTabNavigator();
const linking = {
  prefixes: ['valcocafe://'],
  config: {
    screens: {
      Main: {
        screens: {
          Coffee: 'menu',
          Food: 'food',
          Search: 'search',
          Cart: 'cart',
          Account: 'account',
        },
      },
      CustomerHistory: 'history',
      CustomerFavorites: 'favorites',
      ProfileSetup: 'profile',
      Checkout: 'checkout',
      PaymentMethod: 'payment-method',
      OrderTracking: 'order-tracking',
      OrderConfirmation: 'order-confirmation',
    },
  },
};

function CustomerTabIcon({ name, color, size, focused }) {
  const [hovered, setHovered] = useState(false);
  const iconColor = hovered && !focused ? '#8f5a14' : color;
  const hoverHandlers = useMemo(() => (
    Platform.OS === 'web'
      ? {
          onMouseEnter: () => setHovered(true),
          onMouseLeave: () => setHovered(false),
        }
      : {}
  ), []);

  const wrapStyle = [
    styles.customerTabIconWrap,
    focused ? styles.customerTabIconWrapActive : null,
    hovered && !focused ? styles.customerTabIconWrapHover : null,
  ];

  return (
    <View style={wrapStyle} {...hoverHandlers}>
      <Feather name={name} size={size} color={iconColor} />
    </View>
  );
}

function RiderTabIcon({ name, color, size }) {
  const [hovered, setHovered] = useState(false);
  const iconColor = hovered ? '#c9922a' : color;
  const hoverHandlers = useMemo(() => (
    Platform.OS === 'web'
      ? {
          onMouseEnter: () => setHovered(true),
          onMouseLeave: () => setHovered(false),
        }
      : {}
  ), []);

  return (
    <View style={[styles.riderTabIconWrap, hovered ? styles.riderTabIconWrapHover : null]} {...hoverHandlers}>
      <Feather name={name} size={size} color={iconColor} />
    </View>
  );
}

function CustomerTabs() {
  return (
    <Tab.Navigator
      screenOptions={{
        headerShown: false,
        tabBarStyle: {
          position: 'absolute',
          left: 14,
          right: 14,
          bottom: 16,
          height: 78,
          paddingTop: 10,
          paddingBottom: 10,
          backgroundColor: '#f6efe5',
          borderTopWidth: 0,
          borderRadius: 26,
          shadowColor: '#24160a',
          shadowOpacity: 0.16,
          shadowRadius: 18,
          shadowOffset: { width: 0, height: 10 },
          elevation: 12,
        },
        tabBarActiveTintColor: '#8f5a14',
        tabBarInactiveTintColor: '#7a6955',
        tabBarLabelStyle: {
          fontSize: 11,
          fontWeight: '700',
          marginTop: 2,
        },
        tabBarItemStyle: {
          borderRadius: 20,
        },
        sceneStyle: {
          backgroundColor: '#0b0908',
        },
      }}
    >
      <Tab.Screen
        name="Coffee"
        component={MenuScreen}
        options={{
          tabBarIcon: ({ color, size, focused }) => <CustomerTabIcon name="coffee" size={size} color={color} focused={focused} />,
        }}
      />
      <Tab.Screen
        name="Food"
        component={MenuScreen}
        options={{
          tabBarIcon: ({ color, size, focused }) => <CustomerTabIcon name="grid" size={size} color={color} focused={focused} />,
        }}
      />
      <Tab.Screen
        name="Search"
        component={MenuScreen}
        options={{
          tabBarIcon: ({ color, size, focused }) => <CustomerTabIcon name="search" size={size} color={color} focused={focused} />,
        }}
      />
      <Tab.Screen
        name="Cart"
        component={CartScreen}
        options={{
          tabBarIcon: ({ color, size, focused }) => <CustomerTabIcon name="shopping-bag" size={size} color={color} focused={focused} />,
        }}
      />
      <Tab.Screen
        name="Account"
        component={CustomerAccountScreen}
        options={{
          tabBarIcon: ({ color, size, focused }) => <CustomerTabIcon name="user" size={size} color={color} focused={focused} />,
        }}
      />
    </Tab.Navigator>
  );
}

function RiderTabs() {
  return (
    <Tab.Navigator
      screenOptions={{
        headerShown: false,
        tabBarStyle: {
          backgroundColor: '#0e0c0a',
          borderTopColor: '#2a2420',
          height: 68,
          paddingBottom: 8,
          paddingTop: 8,
        },
        tabBarActiveTintColor: '#c9922a',
        tabBarInactiveTintColor: '#6b5d4a',
        tabBarLabelStyle: {
          fontSize: 12,
          fontWeight: '700',
        },
      }}
    >
      <Tab.Screen
        name="Dashboard"
        component={RiderDashboardScreen}
        options={{
          headerShown: false,
          tabBarIcon: ({ color, size }) => <RiderTabIcon name="truck" size={size} color={color} />,
        }}
      />
      <Tab.Screen
        name="Alerts"
        component={RiderNotificationsScreen}
        options={{
          headerShown: false,
          tabBarIcon: ({ color, size }) => <RiderTabIcon name="bell" size={size} color={color} />,
        }}
      />
      <Tab.Screen
        name="Earnings"
        component={RiderEarningsScreen}
        options={{
          headerShown: false,
          tabBarIcon: ({ color, size }) => <RiderTabIcon name="credit-card" size={size} color={color} />,
        }}
      />
      <Tab.Screen
        name="History"
        component={RiderHistoryScreen}
        options={{
          headerShown: false,
          tabBarIcon: ({ color, size }) => <RiderTabIcon name="clock" size={size} color={color} />,
        }}
      />
      <Tab.Screen
        name="Profile"
        component={RiderProfileScreen}
        options={{
          headerShown: false,
          tabBarIcon: ({ color, size }) => <RiderTabIcon name="user" size={size} color={color} />,
        }}
      />
    </Tab.Navigator>
  );
}

function AccessMismatchScreen() {
  const { mismatchTitle, mismatchMessage } = useAppVariant();
  const { logout, user } = useAuth();

  return (
    <SafeAreaView style={styles.mismatchScreen}>
      <View style={styles.mismatchCard}>
        <Text style={styles.mismatchEyebrow}>ValcoCafe</Text>
        <Text style={styles.mismatchTitle}>{mismatchTitle}</Text>
        <Text style={styles.mismatchBody}>{mismatchMessage}</Text>
        <Text style={styles.mismatchBodyMuted}>Signed in as {user?.email || 'an unsupported account'}.</Text>
        <Pressable style={styles.mismatchButton} onPress={logout}>
          <Text style={styles.mismatchButtonText}>Sign Out</Text>
        </Pressable>
      </View>
    </SafeAreaView>
  );
}

function RootNavigator() {
  const { token, loading, user, profileComplete } = useAuth();
  const { variant } = useAppVariant();

  if (loading) {
    return null;
  }

  const roleSlug = user?.role?.slug || '';
  const isCustomer = roleSlug === 'customer';
  const isRider = ['delivery_rider', 'admin'].includes(roleSlug);

  let accessMode = 'guest';
  if (token) {
    if (variant === 'customer') {
      accessMode = isCustomer ? 'customer' : 'mismatch';
    } else if (variant === 'rider') {
      accessMode = isRider ? 'rider' : 'mismatch';
    } else if (isRider) {
      accessMode = 'rider';
    } else {
      accessMode = 'customer';
    }
  }

  return (
    <Stack.Navigator
      screenOptions={{
        headerStyle: { backgroundColor: '#0e0c0a' },
        headerTitleStyle: { color: '#e8dcc8' },
        headerTintColor: '#e8dcc8',
      }}
    >
      {accessMode === 'guest' ? (
        <>
          <Stack.Screen name="Login" component={LoginScreen} options={{ headerShown: false }} />
          <Stack.Screen name="Register" component={RegisterScreen} options={{ headerShown: false }} />
        </>
      ) : accessMode === 'mismatch' ? (
        <Stack.Screen name="AccessMismatch" component={AccessMismatchScreen} options={{ headerShown: false }} />
      ) : accessMode === 'rider' ? (
        <Stack.Screen name="Main" component={RiderTabs} options={{ headerShown: false }} />
      ) : profileComplete ? (
        <>
          <Stack.Screen name="Main" component={CustomerTabs} options={{ headerShown: false }} />
          <Stack.Screen name="CustomerHistory" component={CustomerHistoryScreen} options={{ headerShown: false }} />
          <Stack.Screen name="CustomerFavorites" component={CustomerFavoritesScreen} options={{ headerShown: false }} />
          <Stack.Screen name="ProfileSetup" component={ProfileSetupScreen} options={{ headerShown: false }} />
          <Stack.Screen name="Checkout" component={CheckoutScreen} options={{ headerShown: false }} />
          <Stack.Screen name="PaymentMethod" component={PaymentMethodScreen} options={{ headerShown: false }} />
          <Stack.Screen name="OrderTracking" component={OrderTrackingScreen} options={{ headerShown: false }} />
          <Stack.Screen name="OrderConfirmation" component={OrderConfirmationScreen} options={{ title: 'Order Confirmed' }} />
        </>
      ) : (
        <Stack.Screen name="ProfileSetup" component={ProfileSetupScreen} options={{ headerShown: false }} />
      )}
    </Stack.Navigator>
  );
}

function SharedApp({ variant }) {
  const [initialState, setInitialState] = useState();
  const [navReady, setNavReady] = useState(false);
  const { navigationStateKey } = getAppVariantConfig(variant);

  useEffect(() => {
    let mounted = true;

    const restoreState = async () => {
      try {
        const storedState = await AsyncStorage.getItem(navigationStateKey);
        if (storedState && mounted) {
          setInitialState(JSON.parse(storedState));
        }
      } catch {
        // ignore navigation restore issues
      } finally {
        if (mounted) setNavReady(true);
      }
    };

    restoreState();

    return () => {
      mounted = false;
    };
  }, [navigationStateKey]);

  if (!navReady) {
    return null;
  }

  return (
    <AppVariantProvider variant={variant}>
      <AuthProvider>
        <FavoritesProvider>
          <CartProvider>
            <RiderProvider>
              <NavigationContainer
                linking={linking}
                initialState={initialState}
                onStateChange={(state) => {
                  AsyncStorage.setItem(navigationStateKey, JSON.stringify(state)).catch(() => {
                    // ignore navigation persistence issues
                  });
                }}
              >
                <StatusBar style="light" />
                <RootNavigator />
              </NavigationContainer>
            </RiderProvider>
          </CartProvider>
        </FavoritesProvider>
      </AuthProvider>
    </AppVariantProvider>
  );
}

export function createAppRoot({ variant }) {
  return function AppRoot() {
    return <SharedApp variant={variant} />;
  };
}

const styles = StyleSheet.create({
  customerTabIconWrap: {
    width: 40,
    height: 40,
    borderRadius: 20,
    alignItems: 'center',
    justifyContent: 'center',
  },
  customerTabIconWrapActive: {
    backgroundColor: '#fff8ef',
    borderWidth: 1,
    borderColor: '#ead6b8',
  },
  customerTabIconWrapHover: {
    backgroundColor: '#f1e2cb',
  },
  riderTabIconWrap: {
    width: 38,
    height: 38,
    borderRadius: 19,
    alignItems: 'center',
    justifyContent: 'center',
  },
  riderTabIconWrapHover: {
    backgroundColor: 'rgba(201, 146, 42, 0.12)',
  },
  mismatchScreen: {
    flex: 1,
    backgroundColor: '#0e0c0a',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 24,
  },
  mismatchCard: {
    width: '100%',
    maxWidth: 420,
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 24,
  },
  mismatchEyebrow: {
    color: '#c9922a',
    fontWeight: '700',
    letterSpacing: 1.8,
    textTransform: 'uppercase',
    marginBottom: 8,
  },
  mismatchTitle: {
    color: '#e8dcc8',
    fontSize: 24,
    fontWeight: '700',
  },
  mismatchBody: {
    color: '#c7b49a',
    marginTop: 12,
    lineHeight: 22,
  },
  mismatchBodyMuted: {
    color: '#8c7a65',
    marginTop: 8,
    lineHeight: 20,
  },
  mismatchButton: {
    marginTop: 18,
    backgroundColor: '#c9922a',
    paddingVertical: 12,
    borderRadius: 14,
    alignItems: 'center',
  },
  mismatchButtonText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
});
