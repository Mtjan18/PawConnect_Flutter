import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/gemini_config.dart';
import '../../core/config/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/photo_upload_section.dart';

class _PickedPhoto {
  final XFile file;
  final Uint8List bytes;

  const _PickedPhoto({required this.file, required this.bytes});
}

class CreateListingPage extends StatefulWidget {
  const CreateListingPage({super.key});

  @override
  State<CreateListingPage> createState() => _CreateListingPageState();
}

class _CreateListingPageState extends State<CreateListingPage> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  //state daftar foto (maksimal 10)
  final List<_PickedPhoto> _photos = [];

  //state tujuan listing
  String _listingType = 'Adopsi';

  //controller input form
  final _nameController = TextEditingController();
  final _speciesController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _districtController = TextEditingController();

  String _gender = 'Jantan';
  String _selectedCity = 'Bandung';
  bool _isScanningAi = false;
  bool _isSubmitting = false;

  //saran cepat jenis hewan
  final List<String> _speciesSuggestions = [
    'Kucing',
    'Anjing',
    'Kelinci',
    'Burung',
    'Reptil',
    'Hamster',
  ];

  //daftar pertanyaan screening default
  final Map<String, bool> _screeningQuestions = {
    'Apakah pernah memelihara hewan sejenis sebelumnya?': true,
    'Apakah tinggal di rumah sendiri atau kos yang mengizinkan hewan?': true,
    'Apakah bersedia menanggung biaya pakan dan perawatan rutin?': true,
  };

  final List<String> _cities = [
    'Bandung',
    'Cimahi',
    'Jakarta',
    'Yogyakarta',
    'Surabaya',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _speciesController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _districtController.dispose();
    super.dispose();
  }

  //pilih foto asli dari galeri (bisa multi pilih hingga total 10)
  Future<void> _handleAddPhoto() async {
    final remaining = 10 - _photos.length;
    if (remaining <= 0) return;

    final pickedFiles = await _picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1280,
    );

    if (pickedFiles.isEmpty) return;

    final limitedFiles = pickedFiles.take(remaining);
    final newItems = <_PickedPhoto>[];

    for (final file in limitedFiles) {
      final bytes = await file.readAsBytes();
      newItems.add(_PickedPhoto(file: file, bytes: bytes));
    }

    if (!mounted) return;
    setState(() {
      _photos.addAll(newItems);
    });
  }

  //hapus foto
  void _handleRemovePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
    });
  }

  //jalankan gemini ai smart fill dari foto pertama
  Future<void> _handleAiSmartFill() async {
    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal 1 foto dulu sebelum memakai AI Smart Fill.'),
        ),
      );
      return;
    }

    setState(() => _isScanningAi = true);

    try {
      final result = await GeminiConfig.analyzePetPhoto(_photos.first.bytes);

      if (!mounted) return;

      //blokir jika terdeteksi satwa dilindungi
      if (result.isProtected) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'Satwa Dilindungi Terdeteksi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            content: Text(
              result.reason.isNotEmpty
                  ? result.reason
                  : 'Hewan ini terdeteksi termasuk satwa yang dilindungi dan tidak dapat diposting.',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
        return;
      }

      //isi otomatis form dari hasil ai
      setState(() {
        if (result.species.isNotEmpty) {
          _speciesController.text = result.species;
        }
        if (result.breed.isNotEmpty) {
          _breedController.text = result.breed;
        }
        if (result.description.isNotEmpty) {
          _descriptionController.text = result.description;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil dan deskripsi berhasil diisi oleh AI.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memindai foto, pastikan API Key Gemini sudah benar.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isScanningAi = false);
      }
    }
  }

  //tambah pertanyaan screening kustom
  void _showAddQuestionDialog() {
    final customQuestionController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Tambah Pertanyaan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: customQuestionController,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Tulis pertanyaan untuk calon adopter...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final text = customQuestionController.text.trim();
              if (text.isNotEmpty) {
                setState(() {
                  _screeningQuestions[text] = true;
                });
              }
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  //upload foto ke storage dan simpan data hewan ke supabase
  Future<void> _submitListing() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi login habis, silakan masuk ulang.')),
      );
      return;
    }

    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 foto hewan.')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      //upload foto ke bucket pet-photos
      final List<String> uploadedUrls = [];
      for (int i = 0; i < _photos.length; i++) {
        final photo = _photos[i];
        final filePath =
            '${user.id}/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        await supabase.storage.from('pet-photos').uploadBinary(
              filePath,
              photo.bytes,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );

        final publicUrl =
            supabase.storage.from('pet-photos').getPublicUrl(filePath);
        uploadedUrls.add(publicUrl);
      }

      //susun lokasi dan harga
      final district = _districtController.text.trim();
      final fullLocation =
          district.isNotEmpty ? '$district, $_selectedCity' : _selectedCity;

      String formattedPrice;
      if (_listingType == 'Adopsi') {
        formattedPrice = 'Gratis';
      } else {
        final rawPrice = _priceController.text.trim();
        formattedPrice = rawPrice.isEmpty ? 'Hubungi Pemilik' : 'Rp $rawPrice';
      }

      //ambil pertanyaan screening yang dicentang
      final activeQuestions = _listingType == 'Breeder'
          ? <String>[]
          : _screeningQuestions.entries
              .where((entry) => entry.value)
              .map((entry) => entry.key)
              .toList();

      final ownerName =
          (user.userMetadata?['full_name'] as String?) ?? 'Pemilik Hewan';

      //simpan data ke tabel pets
      await supabase.from('pets').insert({
        'owner_id': user.id,
        'owner_name': ownerName,
        'name': _nameController.text.trim(),
        'species': _speciesController.text.trim(),
        'breed': _breedController.text.trim(),
        'age': _ageController.text.trim(),
        'gender': _gender,
        'description': _descriptionController.text.trim(),
        'listing_type': _listingType,
        'price_label': formattedPrice,
        'location': fullLocation,
        'photo_urls': uploadedUrls,
        'screening_questions': activeQuestions,
      });

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menayangkan listing: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final showPriceInput = _listingType != 'Adopsi';
    final showScreeningSection =
        _listingType == 'Adopsi' || _listingType == 'Rehoming';

    return Scaffold(
      //header
      appBar: AppBar(
        title: const Text(
          'Pasang Hewan',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            //bagian input foto hewan dan ai smart fill
            PhotoUploadSection(
              photoBytesList: _photos.map((e) => e.bytes).toList(),
              maxPhotos: 10,
              isScanningAi: _isScanningAi,
              onAddPhoto: _handleAddPhoto,
              onRemovePhoto: _handleRemovePhoto,
              onAiScanTap: _handleAiSmartFill,
            ),

            const _SectionDivider(),

            //bagian tujuan listing
            const Text(
              'Tujuan Listing',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildPurposeOption('Adopsi'),
                const SizedBox(width: 8),
                _buildPurposeOption('Rehoming'),
                const SizedBox(width: 8),
                _buildPurposeOption('Breeder'),
              ],
            ),

            const _SectionDivider(),

            //bagian identitas hewan
            const Text(
              'Identitas Hewan',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            //input nama
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Hewan',
                hintText: 'Contoh: Mochi',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama hewan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            //input jenis hewan
            TextFormField(
              controller: _speciesController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Jenis Hewan',
                hintText: 'Contoh: Kucing, Anjing, Gecko, Kadal',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Jenis hewan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),

            //saran cepat jenis hewan
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _speciesSuggestions.map((item) {
                return ActionChip(
                  label: Text(item, style: const TextStyle(fontSize: 12)),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onPressed: () {
                    setState(() => _speciesController.text = item);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            //input ras
            TextFormField(
              controller: _breedController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Ras / Jenis Spesifik',
                hintText: 'Contoh: Persia Medium, Leopard Gecko',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ras hewan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            //pilihan jenis kelamin
            const Text(
              'Jenis Kelamin',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildGenderButton(
                    label: 'Jantan',
                    icon: Icons.male_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildGenderButton(
                    label: 'Betina',
                    icon: Icons.female_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            //input usia
            TextFormField(
              controller: _ageController,
              decoration: const InputDecoration(
                labelText: 'Usia',
                hintText: 'Contoh: 4 bulan, 1 tahun',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Usia hewan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            //input deskripsi
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText:
                    'Tulis kondisi kesehatan (vaksin/steril), sifat, kebiasaan makan, dll.',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Deskripsi hewan wajib diisi';
                }
                return null;
              },
            ),

            //bagian harga (hilang jika adopsi)
            if (showPriceInput) ...[
              const _SectionDivider(),
              Text(
                _listingType == 'Rehoming'
                    ? 'Biaya Pengganti Perawatan'
                    : 'Harga',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'Contoh: 500.000',
                  prefixText: 'Rp ',
                ),
                validator: (value) {
                  if (showPriceInput &&
                      (value == null || value.trim().isEmpty)) {
                    return 'Nominal harga wajib diisi';
                  }
                  return null;
                },
              ),
            ],

            //bagian kuesioner screening
            if (showScreeningSection) ...[
              const _SectionDivider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kuesioner Screening',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _showAddQuestionDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Tambah',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Pertanyaan yang dicentang wajib dijawab calon adopter sebelum chat.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: _screeningQuestions.keys.map((question) {
                    final isChecked = _screeningQuestions[question] ?? false;
                    return CheckboxListTile(
                      value: isChecked,
                      activeColor: AppColors.primary,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        question,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _screeningQuestions[question] = val ?? false;
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ],

            const _SectionDivider(),

            //bagian lokasi
            const Text(
              'Lokasi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _selectedCity,
              decoration: const InputDecoration(
                labelText: 'Kota / Kabupaten',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              items: _cities
                  .map(
                    (city) => DropdownMenuItem(
                      value: city,
                      child: Text(city),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedCity = val);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _districtController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Kecamatan (Opsional)',
                hintText: 'Contoh: Coblong, Sukajadi',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
          ],
        ),
      ),

      //tombol publikasi bawah
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _isSubmitting ? null : _submitListing,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Tayangkan Listing',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  //tombol pilihan tujuan
  Widget _buildPurposeOption(String label) {
    final isSelected = _listingType == label;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _listingType = label),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primarySoft : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  //tombol pilihan kelamin
  Widget _buildGenderButton({
    required String label,
    required IconData icon,
  }) {
    final isSelected = _gender == label;

    return InkWell(
      onTap: () => setState(() => _gender = label),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Divider(height: 1, color: AppColors.border),
    );
  }
}