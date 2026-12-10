import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';

class BaseDropdown extends StatefulWidget {
  // Data
  final List<String> items;
  final String? selectedValue;
  final ValueChanged<String?> onChanged;

  // Text
  final String? hintText;
  final String? errorText;

  // State
  final bool enabled;

  // Icons
  final Widget? prefixIcon;
  final BoxConstraints? prefixIconConstraints;
  final double? iconSize;
  final Color? iconColor;

  // Text styling
  final double fontSize;
  final double? errorFontSize;
  final int? errorMaxLines;

  final Color? textColor;
  final Color? hintColor;
  final Color? errorTextColor;

  // Border styling
  final double borderRadius;
  final double borderWidth;

  final Color? borderColor;
  final Color? focusedBorderColor;
  final Color? errorBorderColor;
  final Color? focusedErrorBorderColor;

  final bool isSquare;

  // Field styling
  final double? height;
  final double verticalContentPadding;
  final EdgeInsets? contentPadding;

  final Color? fieldColor;
  final Color? fillColor;
  final Color? borderlayerColor;

  // Dropdown overlay styling
  final Color? overlayColor;
  final Color? overlayBorderColor;

  final double? overlayWidth;
  final double? overlayHeight;

  final double? overlayBorderRadius;
  final Offset? overlayOffset;

  const BaseDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.selectedValue,
    this.hintText,
    this.errorText,

    // State
    this.enabled = true,

    // Icons
    this.prefixIcon,
    this.prefixIconConstraints,
    this.iconSize = 24,
    this.iconColor,

    // Text
    this.fontSize = 16,
    this.errorFontSize = 12,
    this.errorMaxLines,
    this.textColor,
    this.hintColor,
    this.errorTextColor,

    // Border
    this.borderRadius = 28,
    this.borderWidth = 1.5,
    this.borderColor,
    this.focusedBorderColor,
    this.errorBorderColor,
    this.focusedErrorBorderColor,
    this.isSquare = false,

    // Field
    this.height,
    this.verticalContentPadding = 16,
    this.contentPadding,
    this.fieldColor,
    this.fillColor,
    this.borderlayerColor,

    // Overlay
    this.overlayColor,
    this.overlayBorderColor,
    this.overlayWidth,
    this.overlayHeight = 300,
    this.overlayBorderRadius,
    this.overlayOffset,
  });

  @override
  State<BaseDropdown> createState() => _BaseDropdownState();
}

class _BaseDropdownState extends State<BaseDropdown> {
  late final ValueNotifier<String?> _selectedValueNotifier;

  // ─────────────────────────────────────
  // Validate selected value
  // ─────────────────────────────────────

  String? _getValidSelectedValue(String? value) {
    if (value == null || !widget.items.contains(value)) {
      return null;
    }

    return value;
  }

  @override
  void initState() {
    super.initState();

    _selectedValueNotifier = ValueNotifier<String?>(
      _getValidSelectedValue(widget.selectedValue),
    );
  }

  // ─────────────────────────────────────
  // Update pre-filled value
  // ─────────────────────────────────────

  @override
  void didUpdateWidget(covariant BaseDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.selectedValue != widget.selectedValue ||
        oldWidget.items != widget.items) {
      final newValue = _getValidSelectedValue(
        widget.selectedValue,
      );

      if (_selectedValueNotifier.value != newValue) {
        _selectedValueNotifier.value = newValue;
      }
    }
  }

  @override
  void dispose() {
    _selectedValueNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ─────────────────────────────────────
    // Common styling
    // ─────────────────────────────────────

    final double effectiveRadius =
        widget.isSquare ? 0 : widget.borderRadius;

    final Color effectiveBorderColor =
        widget.borderColor ??
        widget.borderlayerColor ??
        AppPalette.inputBorderColor;

    final Color effectiveFocusedBorderColor =
        widget.focusedBorderColor ??
        AppPalette.inputFocusedBorderColor;

    final Color effectiveErrorBorderColor =
        widget.errorBorderColor ??
        AppPalette.errorBorderColor;

    final Color effectiveTextColor =
        widget.textColor ??
        AppPalette.authTextPrimaryColor;

    final Color effectiveHintColor =
        widget.hintColor ??
        AppPalette.hintTextColor;

    final Color effectiveFillColor =
        widget.fillColor ??
        widget.fieldColor ??
        AppPalette.authCardSurfaceColor;

    final Color effectiveIconColor =
        widget.iconColor ??
        AppPalette.inputIconColor;

    final Color effectiveOverlayColor =
        widget.overlayColor ??
        AppPalette.authCardSurfaceColor;

    final double effectiveOverlayRadius =
        widget.overlayBorderRadius ?? effectiveRadius;

    // Prevent duplicate dropdown values.
    final items = widget.items.toSet().toList();

    final bool isEnabled =
        widget.enabled && items.isNotEmpty;

    // ─────────────────────────────────────
    // Common border
    // ─────────────────────────────────────

    OutlineInputBorder buildBorder(Color color) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          effectiveRadius,
        ),
        borderSide: BorderSide(
          color: color,
          width: widget.borderWidth,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Get the complete dropdown field width.
        final double fieldWidth =
            constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width - 40;

        final double menuWidth =
            widget.overlayWidth ?? fieldWidth;

        // Compensate for the prefix icon position.
        final Offset effectiveOffset =
            widget.overlayOffset ??
            Offset(
              widget.prefixIcon != null ? -32 : 0,
              -6,
            );

        return SizedBox(
          width: fieldWidth,
          child: ScrollConfiguration(
            behavior:
                const MaterialScrollBehavior().copyWith(
              scrollbars: false,
            ),
            child: ScrollbarTheme(
              data: ScrollbarThemeData(
                thumbVisibility:
                    const WidgetStatePropertyAll(true),

                thumbColor: WidgetStatePropertyAll(
                  AppPalette.inputBorderColor,
                ),

                thickness:
                    const WidgetStatePropertyAll(5),

                radius: const Radius.circular(8),
              ),

              child: DropdownButtonFormField2<String>(
                valueListenable: _selectedValueNotifier,

                isExpanded: true,

                // ─────────────────────────────
                // Selection
                // ─────────────────────────────

                onChanged: isEnabled
                    ? (String? value) {
                        _selectedValueNotifier.value = value;

                        widget.onChanged(value);
                      }
                    : null,

                // ─────────────────────────────
                // Hint
                // ─────────────────────────────

                hint: Text(
                  widget.hintText ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: widget.fontSize,
                    color: effectiveHintColor,
                  ),
                ),

                // ─────────────────────────────
                // Dropdown items
                // ─────────────────────────────

                items: items.map((item) {
                  return DropdownItem<String>(
                    value: item,
                    height: 48,
                    child: Text(
                      item,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        color: effectiveTextColor,
                      ),
                    ),
                  );
                }).toList(),

                // ─────────────────────────────
                // Selected item
                // ─────────────────────────────

                selectedItemBuilder: (context) {
                  return items.map((item) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: widget.fontSize,
                          color: effectiveTextColor,
                        ),
                      ),
                    );
                  }).toList();
                },

                // ─────────────────────────────
                // Input decoration
                // Same as BaseTextfield
                // ─────────────────────────────

                decoration: InputDecoration(
                  isDense: true,

                  filled: true,
                  fillColor: effectiveFillColor,

                  prefixIcon: widget.prefixIcon,

                  prefixIconConstraints:
                      widget.prefixIconConstraints ??
                      const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),

                  errorText: widget.errorText,
                  errorMaxLines: widget.errorMaxLines,

                  errorStyle: TextStyle(
                    fontSize: widget.errorFontSize,
                    color: widget.errorTextColor ??
                        AppPalette.errorText,
                  ),

                  contentPadding:
                      widget.contentPadding ??
                      EdgeInsets.fromLTRB(
                        16,
                        widget.verticalContentPadding,
                        16,
                        widget.verticalContentPadding,
                      ),

                  border: buildBorder(
                    effectiveBorderColor,
                  ),

                  enabledBorder: buildBorder(
                    effectiveBorderColor,
                  ),

                  focusedBorder: buildBorder(
                    effectiveFocusedBorderColor,
                  ),

                  disabledBorder: buildBorder(
                    effectiveBorderColor.withValues(
                      alpha: 0.5,
                    ),
                  ),

                  errorBorder: buildBorder(
                    effectiveErrorBorderColor,
                  ),

                  focusedErrorBorder: buildBorder(
                    widget.focusedErrorBorderColor ??
                        effectiveErrorBorderColor,
                  ),
                ),

                // ─────────────────────────────
                // Button style
                // ─────────────────────────────

                buttonStyleData: FormFieldButtonStyleData(
                  height: widget.height,
                  padding: EdgeInsets.zero,
                ),

                // ─────────────────────────────
                // Centred dropdown overlay
                // ─────────────────────────────

                dropdownStyleData: DropdownStyleData(
                  // Match complete input field width.
                  width: menuWidth,

                  maxHeight: widget.overlayHeight,

                  // Horizontal and vertical positioning.
                  offset: effectiveOffset,

                  isOverButton: false,

                  elevation: 4,

                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                  ),

                  scrollPadding:
                      const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),

                  decoration: BoxDecoration(
                    color: effectiveOverlayColor,

                    borderRadius: BorderRadius.circular(
                      effectiveOverlayRadius,
                    ),

                    border: Border.all(
                      color: widget.overlayBorderColor ??
                          effectiveBorderColor,

                      width: widget.borderWidth,
                    ),
                  ),
                ),

                // ─────────────────────────────
                // Menu item styling
                // ─────────────────────────────

                menuItemStyleData: MenuItemStyleData(
                  overlayColor: WidgetStateProperty.all(
                    AppPalette.primaryBlue.withValues(
                      alpha: 0.08,
                    ),
                  ),
                ),

                // ─────────────────────────────
                // Dropdown arrow
                // ─────────────────────────────

                iconStyleData: IconStyleData(
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: widget.iconSize,
                  ),

                  iconEnabledColor: effectiveIconColor,

                  iconDisabledColor:
                      effectiveIconColor.withValues(
                    alpha: 0.5,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}