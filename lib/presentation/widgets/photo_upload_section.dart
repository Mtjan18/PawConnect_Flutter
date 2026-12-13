import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class PhotoUploadSection extends StatelessWidget {
  final List<Uint8List> photoBytesList;
  final int maxPhotos;
  final bool isScanningAi;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onAiScanTap;

  const PhotoUploadSection({
    super.key,
    required this.photoBytesList,
    this.maxPhotos = 10,
    this.isScanningAi = false,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onAiScanTap,
  });

  @override
  Widget build(BuildContext context) {
    final canAddMore = photoBytesList.length < maxPhotos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        //header foto dan tombol ai smart fill
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  'Foto Hewan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${photoBytesList.length}/$maxPhotos',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: photoBytesList.length == maxPhotos
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            //tombol ai smart fill
            OutlinedButton.icon(
              onPressed: isScanningAi ? null : onAiScanTap,
              icon: isScanningAi
                  ? const SizedBox(
                      height: 13,
                      width: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_outlined, size: 15),
              label: Text(
                isScanningAi ? 'Memindai...' : 'AI Smart Fill',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: AppColors.primarySoft.withOpacity(0.45),
                side: BorderSide(color: AppColors.primary.withOpacity(0.35)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        //deretan slot upload foto horizontal (maksimal 10)
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: canAddMore ? photoBytesList.length + 1 : photoBytesList.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              //tombol tambah foto
              if (canAddMore && index == 0) {
                return InkWell(
                  onTap: onAddPhoto,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 1.2,
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          color: AppColors.primary,
                          size: 26,
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Tambah Foto',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final photoIndex = canAddMore ? index - 1 : index;
              final isCover = photoIndex == 0;

              //preview foto asli dari galeri
              return Stack(
                children: [
                  Container(
                    width: 100,
                    height: 104,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCover ? AppColors.primary : AppColors.border,
                        width: isCover ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.memory(
                      photoBytesList[photoIndex],
                      fit: BoxFit.cover,
                    ),
                  ),

                  //label foto utama
                  if (isCover)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Utama',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                  //tombol hapus foto
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => onRemovePhoto(photoIndex),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}