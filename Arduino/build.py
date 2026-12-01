#!/usr/bin/env python3
"""Compile MYMS with the pinned BLE fix; upload only with --upload --port."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
HCI_SHA256 = '8a74bc8d33f5b676c05c382ca7e19f7f5549e2e5ecfebb0b4f52ff8549513a6f'
MAC_CLI = Path('/Applications/Arduino IDE.app/Contents/Resources/app/lib/backend/resources/arduino-cli')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cli', default=shutil.which('arduino-cli') or str(MAC_CLI))
    parser.add_argument('--library', type=Path, default=Path.home() / 'Documents/Arduino/libraries/ArduinoBLE')
    parser.add_argument('--upload', action='store_true')
    parser.add_argument('--port', help='USB port, for example /dev/cu.usbmodem101 or COM5')
    args = parser.parse_args()
    if args.upload and not args.port:
        parser.error('--upload requires --port')
    source = args.library / 'src/utility/HCI.cpp'
    if not source.is_file():
        parser.error('ArduinoBLE is not installed at --library')
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != HCI_SHA256:
        parser.error('Unexpected HCI.cpp; the BLE fix is pinned to the verified source hash. See BLE-BUILD.md.')
    text = raw.decode('utf-8').replace('\r\n', '\n')
    signature = 'void HCIClass::handleNumCompPkts(uint16_t /*handle*/, uint16_t numPkts)\n{'
    disconnect = 'ATT.removeConnection(disconnComplete->handle, disconnComplete->reason);'
    if signature not in text or disconnect not in text:
        parser.error('Unexpected BLE implementation; patch not applied')
    # Keep installed libraries intact; patch only the project-local build copy.
    library = ROOT / 'build/arduino-libraries/ArduinoBLE'
    shutil.copytree(args.library, library, dirs_exist_ok=True)
    text = text.replace(signature, 'void HCIClass::handleNumCompPkts(uint16_t handle, uint16_t numPkts)\n{\n'
                        '  uint8_t peerAddress[6];\n'
                        '  if (!ATT.getPeerAddr(handle, peerAddress) || numPkts == 0) return;')
    text = text.replace(disconnect, disconnect + '\n    if (!ATT.connected()) _pendingPkt = 0;')
    (library / 'src/utility/HCI.cpp').write_text(text)
    output = ROOT / 'build/arduino-firmware'
    fqbn = 'arduino:mbed_nano:nano33ble'
    subprocess.run([args.cli, 'compile', '--fqbn', fqbn, '--library', str(library),
                    '--output-dir', str(output), str(ROOT / 'Arduino/MYMS')], check=True)
    if args.upload:
        subprocess.run([args.cli, 'upload', '--fqbn', fqbn, '--port', args.port,
                        '--input-dir', str(output)], check=True)


if __name__ == '__main__':
    main()
