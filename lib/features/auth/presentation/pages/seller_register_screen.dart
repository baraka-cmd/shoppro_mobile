import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../seller/domain/entities/seller_profile.dart';
import '../providers/auth_provider.dart';

class SellerRegisterScreen extends StatefulWidget {
  const SellerRegisterScreen({super.key});

  @override
  State<SellerRegisterScreen> createState() => _SellerRegisterScreenState();
}

class _SellerRegisterScreenState extends State<SellerRegisterScreen>
    with WidgetsBindingObserver {
  static const _draftStorage = FlutterSecureStorage();
  static const _draftStorageKey = 'seller_registration_draft';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmationController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _countryController = TextEditingController(
    text: 'République démocratique du Congo',
  );
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _idNumberController = TextEditingController();

  int _step = 0;
  String? _category;
  String _sellerType = 'individual';
  String _idType = 'cni';
  String? _idDocumentPath;
  String? _businessLicensePath;
  bool _acceptTerms = false;
  bool _acceptSellerTerms = false;
  bool _isLoading = false;
  bool _userEdited = false;
  bool _registrationComplete = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restoreDraft());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_registrationComplete) unawaited(_saveDraft());
    for (final controller in [
      _nameController,
      _emailController,
      _phoneController,
      _passwordController,
      _passwordConfirmationController,
      _shopNameController,
      _descriptionController,
      _countryController,
      _cityController,
      _addressController,
      _businessPhoneController,
      _businessEmailController,
      _idNumberController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(_saveDraft(showError: true));
    }
  }

  Future<void> _restoreDraft() async {
    try {
      final encoded = await _draftStorage.read(key: _draftStorageKey);
      if (encoded == null || !mounted || _userEdited) return;

      final draft = Map<String, dynamic>.from(
        jsonDecode(encoded) as Map<dynamic, dynamic>,
      );
      setState(() {
        _nameController.text = draft['name'] as String? ?? '';
        _emailController.text = draft['email'] as String? ?? '';
        _phoneController.text = draft['phone'] as String? ?? '';
        _shopNameController.text = draft['shop_name'] as String? ?? '';
        _descriptionController.text = draft['description'] as String? ?? '';
        _countryController.text =
            draft['country'] as String? ?? _countryController.text;
        _cityController.text = draft['city'] as String? ?? '';
        _addressController.text = draft['address'] as String? ?? '';
        _businessPhoneController.text = draft['shop_phone'] as String? ?? '';
        _businessEmailController.text = draft['shop_email'] as String? ?? '';
        final category = draft['shop_category'] as String?;
        _category = sellerShopCategoryLabels.containsKey(category)
            ? category
            : null;
        _sellerType = draft['seller_type'] == 'business'
            ? 'business'
            : 'individual';
        _acceptTerms = draft['accept_terms'] == true;
        _acceptSellerTerms = draft['accept_seller_terms'] == true;
        _step = (draft['step'] as int? ?? 0).clamp(0, 3).toInt();
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Le brouillon précédent n’a pas pu être restauré. Vous pouvez continuer ou recommencer.';
        });
      }
    }
  }

  Future<void> _saveDraft({bool showError = false}) async {
    if (_registrationComplete) return;
    try {
      await _draftStorage.write(
        key: _draftStorageKey,
        value: jsonEncode({
          'name': _nameController.text,
          'email': _emailController.text,
          'phone': _phoneController.text,
          'shop_name': _shopNameController.text,
          'shop_category': _category,
          'description': _descriptionController.text,
          'country': _countryController.text,
          'city': _cityController.text,
          'address': _addressController.text,
          'shop_phone': _businessPhoneController.text,
          'shop_email': _businessEmailController.text,
          'seller_type': _sellerType,
          'accept_terms': _acceptTerms,
          'accept_seller_terms': _acceptSellerTerms,
          'step': _step,
        }),
      );
    } catch (_) {
      if (showError && mounted) {
        setState(() {
          _errorMessage =
              'Le brouillon n’a pas pu être sauvegardé sur cet appareil.';
        });
      }
    }
  }

  Future<void> _clearDraft() async {
    try {
      await _draftStorage.delete(key: _draftStorageKey);
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Votre inscription est réussie, mais le brouillon local n’a pas pu être effacé.';
        });
      }
    }
  }

  Future<void> _pickDocument({required bool businessLicense}) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
        allowMultiple: false,
      );
      if (files.isEmpty || !mounted) return;

      final file = files.single;
      if (await file.length() > 5 * 1024 * 1024) {
        setState(
          () => _errorMessage = 'Le document ne peut pas dépasser 5 Mo.',
        );
        return;
      }
      if (file.path == null) {
        setState(() {
          _errorMessage = 'Impossible de lire ce document sur cet appareil.';
        });
        return;
      }

      setState(() {
        if (businessLicense) {
          _businessLicensePath = file.path;
        } else {
          _idDocumentPath = file.path;
        }
        _userEdited = true;
        _errorMessage = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Impossible de sélectionner ou lire ce document.';
        });
      }
    }
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_step == 0 && (!_acceptTerms || !_acceptSellerTerms)) {
      setState(() {
        _errorMessage =
            'Veuillez accepter les conditions générales et les conditions vendeur.';
      });
      return;
    }

    if (_step < 3) {
      setState(() {
        _errorMessage = null;
        _step++;
      });
      unawaited(_saveDraft(showError: true));
      return;
    }

    if (_passwordController.text.isEmpty ||
        _passwordConfirmationController.text.isEmpty) {
      setState(() {
        _step = 0;
        _errorMessage =
            'Saisissez à nouveau votre mot de passe avant de finaliser le brouillon.';
      });
      return;
    }

    if (!_validateKycDetails()) return;
    _submit();
  }

  bool _validateKycDetails() {
    final hasKycDetails =
        _idNumberController.text.trim().isNotEmpty ||
        _idDocumentPath != null ||
        _businessLicensePath != null;
    if (!hasKycDetails) return true;

    if (_idDocumentPath == null) {
      setState(() {
        _errorMessage =
            'Ajoutez le document d’identité pour soumettre votre vérification.';
      });
      return false;
    }
    if (_idNumberController.text.trim().length < 5 ||
        _idNumberController.text.trim().length > 50) {
      setState(() {
        _errorMessage =
            'Le numéro du document doit contenir entre 5 et 50 caractères.';
      });
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_acceptTerms || !_acceptSellerTerms) {
      setState(() {
        _errorMessage =
            'Veuillez accepter les conditions générales et les conditions vendeur.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.registerSeller(
      sellerData: {
        'account_type': 'seller',
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'password': _passwordController.text,
        'password_confirmation': _passwordConfirmationController.text,
        'shop_name': _shopNameController.text.trim(),
        'shop_category': _category,
        'description': _descriptionController.text.trim(),
        'shop_phone': _businessPhoneController.text.trim(),
        if (_businessEmailController.text.trim().isNotEmpty)
          'shop_email': _businessEmailController.text.trim(),
        'country': _countryController.text.trim(),
        'city': _cityController.text.trim(),
        if (_addressController.text.trim().isNotEmpty)
          'address': _addressController.text.trim(),
        'seller_type': _sellerType,
        'accept_terms': true,
        'accept_seller_terms': true,
        if (_idDocumentPath != null) ...{
          'id_type': _idType,
          'id_number': _idNumberController.text.trim(),
          'id_document_path': _idDocumentPath,
        },
        if (_businessLicensePath != null)
          'business_license_path': _businessLicensePath,
      },
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      _registrationComplete = true;
      await _clearDraft();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Votre boutique est créée. Vous pouvez suivre sa vérification dans votre espace vendeur.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        authProvider.getRedirectRoute(),
        (route) => false,
      );
    } else {
      setState(() {
        _errorMessage =
            authProvider.errorMessage ?? 'Impossible de créer votre boutique.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Compte personnel',
      'Informations de la boutique',
      'Localisation et contact',
      'Vérification et création',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          tooltip: _step == 0
              ? 'Retour au choix du compte'
              : 'Étape précédente',
          onPressed: _isLoading
              ? null
              : () {
                  if (_step == 0) {
                    unawaited(_saveDraft());
                    Navigator.of(context).pop();
                  } else {
                    setState(() {
                      _step--;
                      _errorMessage = null;
                    });
                  }
                },
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
        ),
        title: const Text(
          'Créer ma boutique',
          style: TextStyle(
            fontFamily: 'Poppins',
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Étape ${_step + 1} sur 4',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${((_step + 1) * 25)} %',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / 4,
                        minHeight: 6,
                        backgroundColor: AppColors.surface,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      titles[_step],
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _buildStepContent(),
                  ),
                ),
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: _ErrorMessage(message: _errorMessage!),
                ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _continue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            _step == 3 ? 'CRÉER MA BOUTIQUE' : 'CONTINUER',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    return KeyedSubtree(
      key: ValueKey(_step),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: switch (_step) {
          0 => _personalFields(),
          1 => _shopFields(),
          2 => _locationFields(),
          _ => _confirmationFields(),
        },
      ),
    );
  }

  List<Widget> _personalFields() => [
    _field(
      _nameController,
      'Nom complet',
      'Ex. : Jean Dupont',
      validator: Validators.validateName,
      capitalization: TextCapitalization.words,
    ),
    _field(
      _emailController,
      'Adresse email',
      'exemple@email.com',
      keyboardType: TextInputType.emailAddress,
      validator: Validators.validateEmail,
    ),
    _field(
      _phoneController,
      'Téléphone',
      '+243 XXX XXX XXX',
      keyboardType: TextInputType.phone,
      validator: _requiredPhone,
    ),
    _field(
      _passwordController,
      'Mot de passe',
      '8 caractères minimum',
      obscure: true,
      validator: Validators.validatePassword,
    ),
    _field(
      _passwordConfirmationController,
      'Confirmer le mot de passe',
      'Répétez votre mot de passe',
      obscure: true,
      validator: (value) => Validators.validatePasswordConfirmation(
        value,
        _passwordController.text,
      ),
    ),
    _termsCheckbox(
      value: _acceptTerms,
      label: 'J’accepte les conditions générales de ShopPro.',
      onChanged: (value) => setState(() {
        _userEdited = true;
        _acceptTerms = value;
      }),
    ),
    _termsCheckbox(
      value: _acceptSellerTerms,
      label: 'J’accepte les conditions applicables aux vendeurs.',
      onChanged: (value) => setState(() {
        _userEdited = true;
        _acceptSellerTerms = value;
      }),
    ),
    const SizedBox(height: 12),
  ];

  List<Widget> _shopFields() => [
    _field(
      _shopNameController,
      'Nom de la boutique',
      'Ex. : Boutique Excellence',
      validator: Validators.validateName,
    ),
    const Text(
      'Catégorie principale',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(
      value: _category,
      decoration: _inputDecoration('Choisissez votre activité'),
      items: sellerShopCategoryLabels.entries
          .map(
            (category) => DropdownMenuItem(
              value: category.key,
              child: Text(category.value),
            ),
          )
          .toList(),
      onChanged: (value) => setState(() {
        _userEdited = true;
        _category = value;
      }),
      validator: (value) => value == null ? 'Choisissez une catégorie' : null,
    ),
    const SizedBox(height: 18),
    _field(
      _descriptionController,
      'Description',
      'Présentez votre boutique en quelques mots',
      maxLines: 4,
      validator: (value) {
        if (value == null || value.trim().length < 10) {
          return 'Ajoutez une courte description (10 caractères minimum).';
        }
        return null;
      },
    ),
    const Text(
      'Le logo et la bannière pourront être ajoutés après la création.',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: AppColors.textSecondary,
      ),
    ),
    const SizedBox(height: 20),
  ];

  List<Widget> _locationFields() => [
    _field(
      _countryController,
      'Pays',
      'Pays',
      validator: _required,
      capitalization: TextCapitalization.words,
    ),
    _field(
      _cityController,
      'Ville',
      'Ex. : Goma',
      validator: _required,
      capitalization: TextCapitalization.words,
    ),
    _field(
      _addressController,
      'Adresse physique (facultatif)',
      'Adresse utilisée pour les contacts et la livraison',
      capitalization: TextCapitalization.sentences,
    ),
    _field(
      _businessPhoneController,
      'Téléphone professionnel',
      '+243 XXX XXX XXX',
      keyboardType: TextInputType.phone,
      validator: _requiredPhone,
    ),
    _field(
      _businessEmailController,
      'Email professionnel (facultatif)',
      'contact@boutique.com',
      keyboardType: TextInputType.emailAddress,
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        return Validators.validateEmail(value);
      },
    ),
  ];

  List<Widget> _confirmationFields() => [
    const Text(
      'Vérifiez les informations de votre compte et de votre boutique avant de continuer.',
      style: TextStyle(
        fontFamily: 'Poppins',
        color: AppColors.textSecondary,
        height: 1.5,
      ),
    ),
    const SizedBox(height: 16),
    _summary('Compte', _nameController.text),
    _summary('Boutique', _shopNameController.text),
    _summary('Catégorie', sellerShopCategoryLabels[_category] ?? ''),
    _summary(
      'Localisation',
      '${_cityController.text.trim()}, ${_countryController.text.trim()}',
    ),
    _summary('Téléphone professionnel', _businessPhoneController.text),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      value: _sellerType,
      decoration: _inputDecoration('Type de vendeur'),
      items: const [
        DropdownMenuItem(value: 'individual', child: Text('Particulier')),
        DropdownMenuItem(value: 'business', child: Text('Entreprise')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _userEdited = true;
            _sellerType = value;
            if (value != 'business') _businessLicensePath = null;
          });
        }
      },
    ),
    const SizedBox(height: 8),
    const Text(
      'Vérification d’identité (facultatif maintenant)',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(
      value: _idType,
      decoration: _inputDecoration('Type de pièce d’identité'),
      items: const [
        DropdownMenuItem(
          value: 'cni',
          child: Text('Carte nationale d’identité'),
        ),
        DropdownMenuItem(value: 'passport', child: Text('Passeport')),
        DropdownMenuItem(value: 'license', child: Text('Permis de conduire')),
        DropdownMenuItem(value: 'residence', child: Text('Carte de séjour')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _userEdited = true;
            _idType = value;
          });
        }
      },
    ),
    const SizedBox(height: 12),
    _field(
      _idNumberController,
      'Numéro du document (facultatif)',
      'Entre 5 et 50 caractères si vous joignez la pièce',
      validator: (value) {
        if (_idDocumentPath == null) return null;
        if (value == null ||
            value.trim().length < 5 ||
            value.trim().length > 50) {
          return 'Le numéro doit contenir entre 5 et 50 caractères.';
        }
        return null;
      },
    ),
    _documentPicker(
      label: 'Joindre une pièce d’identité',
      path: _idDocumentPath,
      onPressed: () => _pickDocument(businessLicense: false),
    ),
    if (_sellerType == 'business')
      _documentPicker(
        label: 'Joindre un registre de commerce (facultatif)',
        path: _businessLicensePath,
        onPressed: () => _pickDocument(businessLicense: true),
      ),
    const SizedBox(height: 12),
    const Text(
      'Vous pourrez compléter votre dossier KYC depuis votre espace vendeur. La publication des produits reste soumise à la vérification.',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: AppColors.textSecondary,
        height: 1.5,
      ),
    ),
    const SizedBox(height: 12),
  ];

  Widget _documentPicker({
    required String label,
    required String? path,
    required VoidCallback onPressed,
  }) {
    final fileName = path?.split(RegExp(r'[\\/]')).last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton.icon(
        onPressed: _isLoading ? null : onPressed,
        icon: const Icon(Icons.attach_file),
        label: Text(fileName ?? label, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
    bool obscure = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        obscureText: obscure,
        maxLines: obscure ? 1 : maxLines,
        onChanged: (_) => _userEdited = true,
        validator: validator,
        decoration: _inputDecoration(label, hint: hint),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _summary(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _termsCheckbox({
    required bool value,
    required String label,
    required ValueChanged<bool> onChanged,
  }) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: (checked) => onChanged(checked ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire';
    }
    return null;
  }

  String? _requiredPhone(String? value) {
    final required = _required(value);
    if (required != null) return required;
    return Validators.validatePhone(value);
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontFamily: 'Poppins',
          color: AppColors.errorDark,
          fontSize: 12,
        ),
      ),
    );
  }
}
