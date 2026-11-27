"""Patch Flutter 3.50 gen-l10n's deprecated default delegate imports.

Flutter 3.50 still generates a convenience delegate list using the old
flutter_localizations exports. The app uses explicit delegates from the
extracted UI packages; this patch keeps the generated convenience list
compatible too, so generated code stays analyzer-clean.
"""

import os
from pathlib import Path
import re
import stat
import tempfile

GENERATED_FILE = Path(__file__).parents[1] / "lib/l10n/app_localizations.dart"
LEGACY_IMPORT = "import 'package:flutter_localizations/flutter_localizations.dart';"
INTL_IMPORT = "import 'package:intl/intl.dart' as intl;"
MATERIAL_IMPORT = (
    "import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;"
)
CURRENT_IMPORTS = """import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;"""
EXPECTED_DELEGATES = (
    re.compile(r"(?m)^\s*GlobalMaterialLocalizations\.delegate,\s*$"),
    re.compile(r"(?m)^\s*GlobalCupertinoLocalizations\.delegate,\s*$"),
)


def replace_once(source: str, old: str, new: str, *, label: str) -> str:
    count = source.count(old)
    if count != 1:
        raise SystemExit(
            f"Unexpected generated localization structure in {GENERATED_FILE}: "
            f"expected one {label}, found {count}. No file was changed."
        )
    return source.replace(old, new, 1)


def atomic_write(source: str) -> None:
    original_mode = stat.S_IMODE(GENERATED_FILE.stat().st_mode)
    temp_name: str | None = None
    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            encoding="utf-8",
            dir=GENERATED_FILE.parent,
            prefix=f".{GENERATED_FILE.name}.",
            suffix=".tmp",
            delete=False,
        ) as temp_file:
            temp_name = temp_file.name
            temp_file.write(source)
        os.chmod(temp_name, original_mode)
        os.replace(temp_name, GENERATED_FILE)
    finally:
        if temp_name is not None:
            Path(temp_name).unlink(missing_ok=True)


def validate_delegate_entries(source: str) -> None:
    if any(len(pattern.findall(source)) != 1 for pattern in EXPECTED_DELEGATES):
        raise SystemExit(
            f"Unexpected generated localization structure in {GENERATED_FILE}: "
            "expected exactly one Material and Cupertino delegate entry. "
            "No file was changed."
        )


def main() -> None:
    source = GENERATED_FILE.read_text(encoding="utf-8")
    if MATERIAL_IMPORT in source and LEGACY_IMPORT not in source:
        validate_delegate_entries(source)
        if (
            "package:cupertino_ui/cupertino_ui.dart" not in source
            or "show GlobalCupertinoLocalizations" not in source
            or "show GlobalWidgetsLocalizations" not in source
        ):
            raise SystemExit(
                f"Unexpected patched imports in {GENERATED_FILE}; inspect before "
                "patching. No file was changed."
            )
        print("Localization delegates already use material_ui/cupertino_ui.")
        return

    validate_delegate_entries(source)

    updated = replace_once(
        source, LEGACY_IMPORT, CURRENT_IMPORTS, label="legacy localization import"
    )
    updated = replace_once(
        updated,
        INTL_IMPORT,
        f"{INTL_IMPORT}\n{MATERIAL_IMPORT}",
        label="intl import",
    )
    if LEGACY_IMPORT in updated or MATERIAL_IMPORT not in updated:
        raise SystemExit(
            f"Localization patch validation failed for {GENERATED_FILE}. "
            "No file was changed."
        )
    atomic_write(updated)
    print(f"Updated localization delegate imports in {GENERATED_FILE}.")


if __name__ == "__main__":
    main()
