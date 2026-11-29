import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../models/service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pro_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/app_text_field.dart';

/// Formulaire pour AJOUTER un service ([service] == null) ou le MODIFIER.
class ServiceFormPage extends StatefulWidget {
  final Service? service;
  const ServiceFormPage({super.key, this.service});

  @override
  State<ServiceFormPage> createState() => _ServiceFormPageState();
}

class _ServiceFormPageState extends State<ServiceFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _descCtrl;
  late String _category;
  late bool _featured;
  String? _imagePath;
  bool _saving = false;

  bool get _editing => widget.service != null;

  @override
  void initState() {
    super.initState();
    // En modification, on pré-remplit les champs avec le service existant
    final s = widget.service;
    _nameCtrl = TextEditingController(text: s?.name ?? '');
    _priceCtrl = TextEditingController(text: s == null ? '' : '${s.price}');
    _durationCtrl = TextEditingController(text: s == null ? '' : '${s.duration}');
    _descCtrl = TextEditingController(text: s?.description ?? '');
    _category = s?.category ?? Service.categories.first;
    _featured = s?.isFeatured ?? false;
    _imagePath = s?.imagePath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _durationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  /// Choisit une photo dans la galerie (package image_picker).
  Future<void> _pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 80);
    if (picked == null) return;

    // On copie la photo dans le dossier de l'application :
    // le fichier d'origine est temporaire et peut disparaître.
    final dir = await getApplicationDocumentsDirectory();
    final name =
        'service_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}';
    final saved = await File(picked.path).copy(p.join(dir.path, name));
    if (!mounted) return;
    setState(() => _imagePath = saved.path);
  }

  String? _required(String? v, String message) =>
      (v == null || v.trim().isEmpty) ? message : null;

  String? _validatePrice(String? v) {
    final value = double.tryParse((v ?? '').replaceAll(',', '.'));
    return (value == null || value <= 0) ? 'Prix invalide.' : null;
  }

  String? _validateDuration(String? v) {
    final value = int.tryParse(v ?? '');
    return (value == null || value <= 0) ? 'Durée invalide.' : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final proId = context.read<AuthProvider>().user!.id!;
    final pro = context.read<ProProvider>();
    setState(() => _saving = true);

    final service = Service(
      id: widget.service?.id, // null = nouveau service
      proId: proId,
      name: _nameCtrl.text.trim(),
      category: _category,
      description: _descCtrl.text.trim(),
      price: double.parse(_priceCtrl.text.replaceAll(',', '.')),
      duration: int.parse(_durationCtrl.text),
      imagePath: _imagePath,
      isFeatured: _featured,
      rating: widget.service?.rating ?? 0,
    );
    final error = await pro.saveService(service, proId);

    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      NotificationService.show(context, error);
      return;
    }
    Navigator.of(context).pop();
  }

  /// Zone cliquable pour la photo.
  Widget _photoPicker() {
    final path = _imagePath;
    final hasImage = path != null && File(path).existsSync();
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 140,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.lightBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary),
        ),
        child: hasImage
            ? ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(File(path), fit: BoxFit.cover),
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                  SizedBox(height: 6),
                  Text('Ajouter une photo',
                      style: TextStyle(
                          color: AppColors.primary, fontWeight: FontWeight.w700)),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(_editing ? 'Modifier le service' : 'Nouveau service'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          _photoPicker(),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  controller: _nameCtrl,
                  hint: 'Nom du service',
                  textInputAction: TextInputAction.next,
                  validator: (v) => _required(v, 'Saisissez le nom du service.'),
                ),
                const SizedBox(height: 16),
                const Text('Catégorie',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in Service.categories)
                      ChoiceChip(
                        label: Text(c),
                        selected: _category == c,
                        selectedColor: AppColors.lightBg,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _priceCtrl,
                        hint: 'Prix (DT)',
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        validator: _validatePrice,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppTextField(
                        controller: _durationCtrl,
                        hint: 'Durée (min)',
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        validator: _validateDuration,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _descCtrl,
                  hint: 'Description',
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Interrupteur "service phare" : mis en avant sur l'accueil des clients
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Service phare'),
            subtitle: const Text('Affiché en premier sur l\'accueil'),
            value: _featured,
            onChanged: (v) => setState(() => _featured = v),
          ),
          const SizedBox(height: 8),
          AppButton(label: 'Enregistrer', loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}