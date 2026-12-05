#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
CHECK_DIR=$(mktemp -d /tmp/little-discoveries-check.XXXXXX)
python3 - "$CHECK_DIR/main.swift" <<'PY'
import sys
from pathlib import Path
source = Path('LittleDiscoveries/LittleDiscoveriesApp.swift').read_text()
models = source[source.index('struct Demo:'):source.index('@MainActor final class DemoStore')]
matcher = source[source.index('enum DemoMatcher'):source.index('struct QuestionView')]
ai_source = Path('LittleDiscoveries/OnDeviceAI.swift').read_text()
ai_context = ai_source[ai_source.index('enum AIContext'):ai_source.index('@available(iOS 26.0, *)')]
Path(sys.argv[1]).write_text('import Foundation\n' + models + matcher + ai_context + Path('tests/validate_catalog.swift').read_text())
PY
swiftc -module-cache-path "$CHECK_DIR/cache" "$CHECK_DIR/main.swift" -o "$CHECK_DIR/validate"
"$CHECK_DIR/validate"
