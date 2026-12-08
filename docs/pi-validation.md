# What only a real Pi can prove

**Status: even after these checks, treat RF as dummy-load / lab until you
do separate on-air RX and connect tests.** This list does **not** claim
on-air capability.

These checks need the real Pi 3B+ and (tr)uSDX. The OptiPlex can only
lint scripts and run config-generation tests.

1. Flash a **shareable** image (not a personalized production card). Use a
   spare SD so the running production station is untouched.  
2. Put a test `station.conf` on the boot partition with a **throwaway**
   callsign/password (not your real web password if the card may be
   shared).  
3. Boot the Pi with Ethernet. Confirm hostname and LinBPQ banner show
   the throwaway callsign.  
4. Plug in the (tr)uSDX: **VOX off**. Confirm `station-cat-bridge` and
   `station-rigctld` are active (`systemctl status …`).  
5. Start QtSoundModem path; with the radio on a **dummy load**, send a
   local `C 1 TEST` (or equivalent) and confirm the packet is heard
   cleanly locally. That is **not** an on-air proof.  
6. Reboot once; confirm services return without re-reading secrets from
   the boot partition (`station.conf` should have been renamed
   `.applied-…`).  
7. Optional: wipe `station.conf` before boot and use the **:9091** web
   form instead; confirm it writes the file and applies.  
8. Confirm **openNMSmodem** is present under `~/modems/opennmsmodem/` with
   a **`LICENSE.md`** (MIT) next to the binary, and that
   `select-modem.sh opennmsmodem` starts (registered build).  
9. When satisfied, securely erase the test card. Do **not** upload the
   image anywhere unless you explicitly ask later.
