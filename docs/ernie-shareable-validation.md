# What only Ernie’s Pi can prove

These checks need the real Pi 3B+ and (tr)uSDX. The OptiPlex can only
lint scripts and run config-generation tests.

1. Flash a **shareable** image (not your personal KG9NI card). Use a
   spare SD so the running KG9NI-5 station is untouched.  
2. Put a test `station.conf` on the boot partition with a **throwaway**
   callsign/password (not your real web password if the card may be
   shared).  
3. Boot the Pi with Ethernet. Confirm hostname and LinBPQ banner show
   the throwaway callsign.  
4. Plug in the (tr)uSDX: **VOX off**. Confirm `kg9ni5-cat-bridge` and
   `kg9ni5-rigctld` are active (`systemctl status …`).  
5. Start QtSoundModem path; send a local `C 1 TEST` (or equivalent) and
   confirm the packet is heard cleanly.  
6. Reboot once; confirm services return without re-reading secrets from
   the boot partition (`station.conf` should have been renamed
   `.applied-…`).  
7. Optional: wipe `station.conf` before boot and use the **:9091** web
   form instead; confirm it writes the file and applies.  
8. Confirm **openNMSmodem** is **not** pre-baked as a mystery binary;
   install/build only via the documented first-use script.  
9. When satisfied, securely erase the test card. Do **not** upload the
   image anywhere unless you explicitly ask later.
