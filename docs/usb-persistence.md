# Kixu Linux on a persistent USB stick

Kixu's ISO is a live image. Writing it byte-for-byte to a USB stick makes it bootable, but the live filesystem itself is read-only and changes are not automatically kept.

SliTaz provides a **frugal USB mode** that creates a persistent `/home` directory and configures BIOS/UEFI boot.

## Important warning

The frugal installation erases the whole USB disk selected in Tazinst. Back up its contents first. Identify the whole disk (for example, `/dev/sdb`), not a partition such as `/dev/sdb1`. Never guess the device name.

## Prepare the persistent USB

1. Boot the Kixu live ISO.
2. Open a root shell.
3. List disks and identify the target USB carefully:

   ```sh
   tazinst list disks
   ```

4. Configure frugal mode and the whole USB disk. Replace the example device only after checking the disk list:

   ```sh
   tazinst set mode frugal
   tazinst set disk /dev/sdb
   tazinst check
   tazinst plan
   ```

5. Read the plan carefully. Only proceed when it names the intended USB disk:

   ```sh
   tazinst execute
   ```

6. Reboot from that USB stick. Your files in `/home` are persistent.
7. After installing extra packages or changing system settings that should also survive reboot, run:

   ```sh
   tazinst writefs
   ```

The `kixu-save` command is a small convenience wrapper for the final save step.

## Notes

- This process is different from copying the ISO onto a USB stick.
- The frugal USB is the persistence setup; it is not a Windows-style installer.
- The ISO targets x86_64 machines. Secure Boot may need to be disabled.
- Always test on a spare USB drive before relying on it for important work.
