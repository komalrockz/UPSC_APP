1. Run sql/examination_schema.sql in development Supabase SQL Editor BEFORE updating Flutter.
2. Run sql/examination_demo_seed.sql. Requires the previous DEMO_V0102 seed. Expect five rows of two questions each.
3. Extract lib and assets into existing Flutter project, run flutter analyze lib and launch as usual.
4. Home > Year & Subject Wise > Indian Polity > 2026 > Rajyaseva Pre or Combine Pre; 2024 > Group C Pre. History 2025 and Geography 2024 also have two questions each.
5. All 19 years are selectable. Empty years show a clear empty state. Existing questions and attempts are unchanged. Demo examination associations are not historical PYQ claims.
6. Cleanup SQL removes demo associations only. Admin UI for managing examination mappings is not included; use SQL editor for now. Legacy question exam_year remains unchanged; this tile uses examination occurrence years.
