import React from 'react';
import { Platform, StyleSheet, Text, View } from 'react-native';
import { WebView } from 'react-native-webview';

function buildEmbedUrl(address) {
  const query = encodeURIComponent(address || 'Valencia City Bukidnon');
  return `https://maps.google.com/maps?q=${query}&z=15&output=embed`;
}

export default function GoogleMapEmbed({ address, height = 180 }) {
  const url = buildEmbedUrl(address);

  if (Platform.OS === 'web') {
    return (
      <View style={[styles.container, { height }]}>
        <iframe
          title="Google Map Preview"
          src={url}
          style={styles.iframe}
          loading="lazy"
          referrerPolicy="no-referrer-when-downgrade"
        />
      </View>
    );
  }

  return (
    <View style={[styles.container, { height }]}>
      <WebView
        source={{ uri: url }}
        style={styles.webview}
        setSupportMultipleWindows={false}
        javaScriptEnabled
        domStorageEnabled
        startInLoadingState
        renderLoading={() => (
          <View style={styles.loadingState}>
            <Text style={styles.loadingText}>Loading Google Maps...</Text>
          </View>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    overflow: 'hidden',
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#0f0d0b',
  },
  iframe: {
    width: '100%',
    height: '100%',
    border: '0',
  },
  webview: {
    flex: 1,
    backgroundColor: '#0f0d0b',
  },
  loadingState: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#0f0d0b',
  },
  loadingText: {
    color: '#8d7f6d',
    fontSize: 12,
  },
});
