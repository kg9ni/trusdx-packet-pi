# Image builder

1. On Ubuntu 26.04/resolute:  
   `sudo apt-get install -y qemu-user-binfmt kpartx parted rsync xz-utils wget`  
   (`qemu-user-static` is virtual → use `qemu-user-binfmt`.)  
2. `bash scripts/image/00-check-host.sh`  
3. Fix any BLOCKED/MISSING items (`docs/image-build.md`)  
4. `bash scripts/image/build-image.sh`  
5. Flash `dist/*.img.xz` per `docs/ernie-next-steps.md`  
