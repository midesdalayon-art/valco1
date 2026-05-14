import React, { useMemo, useState } from 'react';
import { FlatList, Pressable, StyleSheet, Text, TextInput, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { getValenciaAddressSuggestions } from '../data/valenciaAddresses';

export default function ValenciaAddressInput({
  value,
  onChangeText,
  placeholder = 'Street, barangay, city',
  label = 'Home Address / Saved Address',
  error,
}) {
  const [focused, setFocused] = useState(false);

  const suggestions = useMemo(() => getValenciaAddressSuggestions(value), [value]);

  const showSuggestions = focused && suggestions.length > 0;

  return (
    <View style={styles.wrapper}>
      <Text style={styles.label}>{label}</Text>
      <View style={[styles.inputShell, error ? styles.inputShellError : null]}>
        <TextInput
          style={styles.input}
          placeholder={placeholder}
          placeholderTextColor="#6b5d4a"
          value={value}
          onChangeText={onChangeText}
          onFocus={() => setFocused(true)}
          onBlur={() => setFocused(false)}
          autoCapitalize="words"
          autoCorrect={false}
          multiline
        />
        <Feather name="map-pin" size={16} color="#d8a548" style={styles.icon} />
      </View>

      {showSuggestions ? (
        <View style={styles.dropdown}>
          <FlatList
            keyboardShouldPersistTaps="handled"
            data={suggestions}
            keyExtractor={(item) => item.label}
            renderItem={({ item }) => (
              <Pressable
                style={styles.option}
                onPressIn={() => onChangeText(item.label)}
              >
                <Text style={styles.optionTitle}>{item.label}</Text>
                <Text style={styles.optionSubtitle}>
                  {item.kind === 'barangay' ? 'Barangay' : item.kind === 'street' ? 'Street' : item.kind === 'purok' ? 'Purok' : 'Landmark'}
                </Text>
              </Pressable>
            )}
          />
        </View>
      ) : null}

      {error ? <Text style={styles.error}>{error}</Text> : <Text style={styles.helper}>Only Valencia City, Bukidnon addresses are accepted.</Text>}
    </View>
  );
}

const styles = StyleSheet.create({
  wrapper: {
    gap: 8,
  },
  label: {
    color: '#6b5d4a',
    textTransform: 'uppercase',
    letterSpacing: 1.8,
    fontSize: 11,
  },
  inputShell: {
    position: 'relative',
    backgroundColor: '#0f0d0b',
    borderWidth: 1,
    borderColor: '#2a2420',
    borderRadius: 12,
  },
  inputShellError: {
    borderColor: '#b85b4f',
  },
  input: {
    minHeight: 92,
    padding: 12,
    paddingRight: 36,
    color: '#e8dcc8',
    textAlignVertical: 'top',
  },
  icon: {
    position: 'absolute',
    right: 12,
    top: 14,
  },
  dropdown: {
    maxHeight: 220,
    borderWidth: 1,
    borderColor: '#2a2420',
    borderRadius: 12,
    backgroundColor: '#15110f',
    overflow: 'hidden',
  },
  option: {
    paddingHorizontal: 12,
    paddingVertical: 10,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: '#2a2420',
  },
  optionTitle: {
    color: '#f1e4d0',
    fontWeight: '700',
    marginBottom: 2,
  },
  optionSubtitle: {
    color: '#8f7a63',
    fontSize: 12,
  },
  helper: {
    color: '#8f7a63',
    fontSize: 12,
  },
  error: {
    color: '#f4b4a4',
    fontSize: 12,
  },
});
