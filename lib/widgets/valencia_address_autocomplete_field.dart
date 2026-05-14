import 'dart:async';

import 'package:flutter/material.dart';

import '../data/valencia_address_catalog.dart';
import '../services/geoapify_address_service.dart';

class ValenciaAddressAutocompleteField extends StatefulWidget {
  const ValenciaAddressAutocompleteField({
    super.key,
    required this.controller,
    this.labelText = 'Full Address',
    this.hintText = 'Street, barangay, city',
    this.validator,
    this.requireSelection = true,
  });

  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final String? Function(String?)? validator;
  final bool requireSelection;

  @override
  State<ValenciaAddressAutocompleteField> createState() =>
      _ValenciaAddressAutocompleteFieldState();
}

class _ValenciaAddressAutocompleteFieldState
    extends State<ValenciaAddressAutocompleteField> {
  final FocusNode _focusNode = FocusNode();
  final GeoapifyAddressService _addressService = GeoapifyAddressService();
  List<String> _options = const [];
  bool _loading = false;
  int _requestId = 0;
  Timer? _debounce;
  Timer? _blurTimer;
  String? _selectedAddress;

  @override
  void initState() {
    super.initState();
    _options = getValenciaAddressOptions().take(12).toList();
    final initialText = widget.controller.text.trim();
    if (initialText.isNotEmpty && isAllowedValenciaAddress(initialText)) {
      _selectedAddress = initialText;
    }
    _focusNode.addListener(_handleFocusChange);
    widget.controller.addListener(_handleTextChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    widget.controller.removeListener(_handleTextChange);
    _debounce?.cancel();
    _blurTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    _blurTimer?.cancel();
    if (!_focusNode.hasFocus) {
      _blurTimer = Timer(const Duration(milliseconds: 180), () {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {});
  }

  void _handleTextChange() {
    final currentText = widget.controller.text.trim();
    if (_selectedAddress != null && currentText != _selectedAddress) {
      _selectedAddress = null;
    }
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _loadSuggestions(widget.controller.text),
    );
  }

  Future<void> _loadSuggestions(String query) async {
    final requestId = ++_requestId;
    setState(() => _loading = true);

    final suggestions = await _addressService.fetchValenciaAddressSuggestions(
      query,
    );

    if (!mounted || requestId != _requestId) return;
    setState(() {
      _options = suggestions;
      _loading = false;
    });
  }

  void _selectOption(String value) {
    _debounce?.cancel();
    _blurTimer?.cancel();
    _selectedAddress = value;
    widget.controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    FocusScope.of(context).unfocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final showOptions = _focusNode.hasFocus && (_loading || _options.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          validator: (value) {
            final externalError = widget.validator?.call(value);
            if (externalError != null) return externalError;

            final text = value?.trim() ?? '';
            if (widget.requireSelection &&
                text.isNotEmpty &&
                text != _selectedAddress) {
              return 'Please choose an address from the dropdown.';
            }

            return null;
          },
          minLines: 3,
          maxLines: 4,
          keyboardType: TextInputType.multiline,
          textAlignVertical: TextAlignVertical.top,
          style: const TextStyle(fontSize: 14, height: 1.35),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            labelText: widget.labelText.trim().isEmpty
                ? null
                : widget.labelText,
            hintText: widget.hintText,
            alignLabelWithHint: true,
            contentPadding: const EdgeInsets.fromLTRB(16, 18, 48, 16),
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.location_on_outlined),
          ),
        ),
        if (showOptions)
          Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF15110F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF2A2420)),
            ),
            constraints: const BoxConstraints(maxHeight: 240),
            child: _loading && _options.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Searching Valencia City addresses...',
                      style: TextStyle(color: Color(0xFF8F7A63)),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _options.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final option = _options[index];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (_) => _selectOption(option),
                        child: ListTile(
                          dense: true,
                          title: Text(
                            option,
                            softWrap: true,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFF1E4D0),
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          subtitle: const Text(
                            'Valencia City, Bukidnon',
                            style: TextStyle(color: Color(0xFF8F7A63)),
                          ),
                        ),
                      );
                    },
                  ),
          ),
      ],
    );
  }
}
