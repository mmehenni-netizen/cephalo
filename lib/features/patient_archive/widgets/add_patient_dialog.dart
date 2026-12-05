import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/database/time_utils.dart';
import '../data/patient.dart';
import 'birth_date_field.dart';
import 'gender_selector.dart';

/// Validated patient fields returned from [AddPatientDialog].
typedef PatientFormInput = ({
  String fullName,
  String familyName,
  String address,
  String gender,
  String? birthDate,
});

/// Returns validated [PatientFormInput], or null if cancelled.
class AddPatientDialog extends StatefulWidget {
  const AddPatientDialog({super.key, this.initialPatient});

  final Patient? initialPatient;

  @override
  State<AddPatientDialog> createState() => _AddPatientDialogState();
}

class _AddPatientDialogState extends State<AddPatientDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _familyName = TextEditingController();
  final _address = TextEditingController();
  String? _gender;
  DateTime? _birthDate;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialPatient;
    if (existing != null) {
      _name.text = existing.fullName;
      _familyName.text = existing.familyName;
      _address.text = existing.address;
      _gender = existing.gender;
      _birthDate = existing.birthDate;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _familyName.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop<PatientFormInput>(context, (
      fullName: _name.text.trim(),
      familyName: _familyName.text.trim(),
      address: _address.text.trim(),
      gender: _gender!,
      birthDate: _birthDate == null ? null : TimeUtils.formatYmd(_birthDate!),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialPatient != null;
    return AlertDialog(
      backgroundColor: AppColors.sidebarSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      ),
      title: Text(
        isEdit ? 'Edit Patient' : 'Add Patient',
        style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppConstants.spacingSmall),
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Full name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final trimmed = (v ?? '').trim();
                    if (trimmed.isEmpty) return 'Enter the patient name';
                    if (trimmed.length > 150) return 'Maximum 150 characters';
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingMedium),
                TextFormField(
                  controller: _familyName,
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Family name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMedium),
                TextFormField(
                  controller: _address,
                  maxLength: 500,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMedium),
                GenderSelector(
                  initialValue: _gender,
                  onChanged: (v) => _gender = v,
                ),
                const SizedBox(height: AppConstants.spacingMedium),
                BirthDateField(
                  value: _birthDate,
                  onChanged: (d) => setState(() => _birthDate = d),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brandBlue,
            foregroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            ),
          ),
          child: const Text('Save Patient'),
        ),
      ],
    );
  }
}
