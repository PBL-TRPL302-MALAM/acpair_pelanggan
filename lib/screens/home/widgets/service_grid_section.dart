import 'package:flutter/material.dart';
import '../../../data/mock_home_data.dart';
import '../../../theme/app_colors.dart';

class ServiceGridSection extends StatelessWidget {
  final Function(ServiceCategoryItem category)? onCategoryTap;
  final VoidCallback? onPilihJadwalkanTap;

  const ServiceGridSection({
    super.key,
    this.onCategoryTap,
    this.onPilihJadwalkanTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 17,
                    color: AppColors.textHeadline,
                  ),
                  children: [
                    TextSpan(
                      text: 'Pilih Layanan ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    TextSpan(
                      text: '(Katalog Lengkap)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onPilihJadwalkanTap,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Pilih & Jadwalkan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // 4 Category Buttons Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: MockHomeRepository.categories.map((item) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () => onCategoryTap?.call(item),
                  borderRadius: BorderRadius.circular(18),
                  child: Column(
                    children: [
                      // Squircle Icon Container
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: item.backgroundColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: item.iconColor.withValues(alpha: 0.15),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: item.iconColor.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            item.icon,
                            color: item.iconColor,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Category Label
                      Text(
                        item.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
