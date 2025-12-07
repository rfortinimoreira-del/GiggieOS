#!/bin/bash
set -euo pipefail

if [ ! -f image.img ]; then
  echo "image.img not found. Run ./build.sh or make first."
  exit 1
fi

qemu-system-i386 -fda image.img -boot a -m 16M
