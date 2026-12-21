# Godot-Importeinstellungen für erzeugte Modelltexturen (benutzt von build_model_textures.py und impostor.py).

from pathlib import Path


def write_import_settings(path: Path, is_normal: bool, has_alpha: bool) -> None:
    """Legt die .import-Datei an, falls sie fehlt: für die Grafikkarte komprimiert, mit Mipmaps.
    Den Rest ergänzt Godot beim nächsten Import."""
    import_path = path.with_name(path.name + ".import")
    if import_path.exists():
        return
    import_path.write_text(
        '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
        "compress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\n"
        f"compress/normal_map={1 if is_normal else 2}\n"
        f"mipmaps/preserve_alpha_test_coverage={'true' if has_alpha else 'false'}\n"
        "mipmaps/alpha_test_threshold=0.4\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n",
        encoding="utf-8", newline="\n")
