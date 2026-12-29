# Blender 3.4.1 Export Standards

- Coordinate system: Y-up (`export_yup=True`), applied transforms (`export_apply=True`), outward normals (`recalc_face_normals`), valid UVs.
- Ground pivot: Base seated cleanly at `y = 0.0` (verified by `validate_glb.py --check-ground`).
- Materials: `2–3` slots per modular building; mipmapped atlases; vertex AO baked into `COLOR`.
- Foliage: Tapered bark trunks/branches + layered alpha-scissor leaf/needle cards (zero icosphere blobs).
