// lib/core/widgets/app_text_field.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

/// Champ de saisie de l'application.
///
/// Le libellé est posé **au-dessus** du champ plutôt qu'en label flottant :
/// il reste lisible une fois le champ rempli, et les formulaires longs se
/// parcourent plus vite.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.validator,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.prefixIcon,
    this.suffix,
    this.onTap,
    this.onChanged,
    this.onFieldSubmitted,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.focusNode,
    this.isRequired = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final IconData? prefixIcon;
  final Widget? suffix;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final FocusNode? focusNode;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
          child: RichText(
            text: TextSpan(
              text: label,
              style: context.texts.labelMedium?.copyWith(color: tokens.textSecondary),
              children: [
                if (isRequired)
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: context.colors.error),
                  ),
              ],
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          focusNode: focusNode,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          validator: validator,
          readOnly: readOnly,
          enabled: enabled,
          autofocus: autofocus,
          maxLines: obscureText ? 1 : maxLines,
          minLines: minLines,
          maxLength: maxLength,
          onTap: onTap,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          style: context.texts.bodyLarge,
          cursorColor: context.colors.primary,
          decoration: InputDecoration(
            hintText: hint,
            helperText: helper,
            helperMaxLines: 2,
            counterText: '',
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
            prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 24),
            suffixIcon: suffix,
            // Un champ en lecture seule qui ouvre un sélecteur ne doit pas
            // avoir l'air désactivé : on garde le fond normal.
            fillColor: enabled ? tokens.surfaceMuted : tokens.surfaceMuted.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

/// Champ non éditable qui ouvre un sélecteur (date, heure, liste).
///
/// Il reprend exactement l'habillage d'[AppTextField] pour qu'un formulaire
/// mêlant saisie libre et sélecteurs reste visuellement homogène.
class AppPickerField extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = 'Sélectionner',
    this.icon,
    this.onClear,
    this.errorText,
    this.isRequired = false,
    this.helper,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;
  final String placeholder;
  final IconData? icon;
  final VoidCallback? onClear;
  final String? errorText;
  final bool isRequired;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final hasValue = value != null && value!.isNotEmpty;
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
          child: RichText(
            text: TextSpan(
              text: label,
              style: context.texts.labelMedium?.copyWith(color: tokens.textSecondary),
              children: [
                if (isRequired)
                  TextSpan(text: ' *', style: TextStyle(color: context.colors.error)),
              ],
            ),
          ),
        ),
        Material(
          color: tokens.surfaceMuted,
          borderRadius: AppRadius.mdAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: hasError ? context.colors.error : tokens.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: tokens.textSecondary),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: Text(
                        hasValue ? value! : placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hasValue
                            ? context.texts.bodyLarge
                            : context.texts.bodyMedium?.copyWith(color: tokens.textTertiary),
                      ),
                    ),
                    if (hasValue && onClear != null)
                      GestureDetector(
                        onTap: onClear,
                        child: Icon(Icons.close_rounded, size: 18, color: tokens.textSecondary),
                      )
                    else
                      Icon(Icons.expand_more_rounded, size: 20, color: tokens.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
            child: Text(errorText!, style: context.texts.bodySmall?.copyWith(
              color: context.colors.error,
            )),
          )
        else if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
            child: Text(helper!, style: context.texts.bodySmall),
          ),
      ],
    );
  }
}
