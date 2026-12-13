import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

//model data hewan
class PetListing {
  final String id;
  final String ownerId;
  final String ownerName;
  final String name;
  final String species;
  final String breed;
  final String age;
  final String gender;
  final String description;
  final String listingType; // Adopsi, Rehoming, Breeder
  final String priceLabel;
  final String location;
  final List<String> photoUrls;
  final List<String> screeningQuestions;

  const PetListing({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.name,
    required this.species,
    required this.breed,
    required this.age,
    required this.gender,
    required this.description,
    required this.listingType,
    required this.priceLabel,
    required this.location,
    this.photoUrls = const [],
    this.screeningQuestions = const [],
  });

  //konversi data dari row supabase
  factory PetListing.fromMap(Map<String, dynamic> map) {
    return PetListing(
      id: map['id'].toString(),
      ownerId: (map['owner_id'] ?? '').toString(),
      ownerName: (map['owner_name'] ?? 'Pemilik').toString(),
      name: (map['name'] ?? '').toString(),
      species: (map['species'] ?? '').toString(),
      breed: (map['breed'] ?? '').toString(),
      age: (map['age'] ?? '').toString(),
      gender: (map['gender'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      listingType: (map['listing_type'] ?? 'Adopsi').toString(),
      priceLabel: (map['price_label'] ?? 'Gratis').toString(),
      location: (map['location'] ?? '').toString(),
      photoUrls: List<String>.from(map['photo_urls'] ?? []),
      screeningQuestions: List<String>.from(map['screening_questions'] ?? []),
    );
  }
}

class PetCard extends StatelessWidget {
  final PetListing pet;
  final VoidCallback onTap;

  const PetCard({
    super.key,
    required this.pet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAdoption = pet.listingType == 'Adopsi';
    final coverUrl = pet.photoUrls.isNotEmpty ? pet.photoUrls.first : null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //bagian foto hewan dan label tujuan listing
            Stack(
              children: [
                Container(
                  height: 140,
                  width: double.infinity,
                  color: AppColors.surfaceVariant,
                  child: coverUrl != null
                      ? Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.pets_rounded,
                            size: 40,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : const Icon(
                          Icons.pets_rounded,
                          size: 40,
                          color: AppColors.textSecondary,
                        ),
                ),

                //badge tujuan listing
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isAdoption ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      pet.listingType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isAdoption ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            //bagian info ringkas hewan
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    //nama hewan
                    Text(
                      pet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),

                    //ras dan usia
                    Text(
                      '${pet.breed} • ${pet.age}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const Spacer(),

                    //harga atau status gratis
                    Text(
                      pet.priceLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),

                    //lokasi kota
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            pet.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}