# HW and OS information 

My Hivemapper Bee LTE + WiFi used customised OAK SOM Pro S3 module (64Gb eMMC), embedded Linux OS like Luxonis, based on Yocto project. 

## Design and Security Concerns

The Bee's design, while robust in hardware execution, raises several concerns about usability, durability, and security, particularly for a device intended for widespread deployment in mapping applications:

* Wi-Fi Configuration Limitations: The device operates exclusively in Access Point (AP) mode without an option to switch to client mode for connecting to existing Wi-Fi networks. While most smartphones support hotspot functionality, this design forces reliance on mobile data or additional hardware, such as a Type-C Ethernet adapter, for network connectivity. A client mode option would greatly enhance flexibility, especially for stationary setups or integration with home or vehicle Wi-Fi networks, reducing dependency on LTE or phone storage.
* Security Vulnerabilities: The default Wi-Fi password is generic and lacks prompts for customization, exposing the device to unauthorized access. Device also attempts connect to any open Wi-Fi network. More alarmingly, SSH root access is enabled without password authentication, allowing unrestricted shell entry. In a mass-deployed scenario, such as mapping fleets, this could enable remote exploitation, malware injection, or denial-of-service attacks. Implementing mandatory credential setup during initial configuration or disabling non-essential services would significantly mitigate these risks.
* eMMC Durability Concerns: I am particularly concerned about the use of eMMC for both booting and active video recording. eMMC storage, while fast and reliable for boot operations, has a limited number of write cycles, which can be quickly exhausted in applications involving continuous video recording (e.g., several hours daily). This risks premature wear of the 64GB eMMC on the OAK SOM Pro-S3, which is not user-replaceable due to its custom integration. A more robust approach would be to support external storage, such as a USB-SSD connected via the Type-C port, for video archiving. This would preserve the eMMC for system-critical tasks and extend the device's lifespan, especially for high-endurance use cases. Adding a High Endurance microSD card slot, as seen in other embedded systems, could have been a cost-effective alternative to enhance storage flexibility.
* Battery for GNSS: mainboard have place for battery population, but cradle is unsoldered. This causes some offense, for a device over 700$, got a savings of a dime a dozen?

These design choices suggest a focus on core functionality at the expense of user configurability, durability, and security. 

# General upgrade method

Client app "Bee Maps" uploaded firmware into /data as .raucb file, consist fip.bin and core.mender (in TGZ archive). Total Commander can extract TGZ from . raucb, if you need it. Unpacked files performed to install via /usr/bin/os-update script, that rewrite both system partitions with sequentially reboot.

# Proposed Method for Generating Firmware Backup Dumps

For those with a functional Bee, creating a partition dump is straightforward and non-destructive. Access the device via SSH (default root access, no password required—more on security below). Use BusyBox's dd command to image key partitions, storing the output in /data for easy retrieval. For example:

* Dump the system partition (adjust based on actual block device, e.g., /dev/mmcblk1p11):dd if=/dev/block/bootdevice/by-name/system\_a of=/data/system\_a\_dump.img bs=4M
* Similarly for boot and syshash partitions, possible need for flashboot flashall.
* Transfer the dump via WinSCP or SCP from a host machine:scp root@<device\_ip>:/data/system\_a\_dump.img .

This process leverages the device's built-in tools and avoids risks, provided the partition names are verified (e.g., via `lsblk` or `fdisk -l`). 

Everyone can backup full firmware and use it for recovery via flashtool (https://docs.google.com/document/d/1r3en4EqgDG3hum8o5yS1DJ5vSCb6aNqyA38tIM8723U/edit?tab=t.0#heading=h.xush1yeo9n1f). Need just use "force" parameter with flashall command, due system.img by default can't be verified. 

After recovery and upgrade firmware my disk layout looks like this:   
```console  
## Device             Start       End   Sectors  Size Type
/dev/mmcblk1p1      2048     67583     65536   32M Linux reserved            # FIP, really used \~1.7MiB
/dev/mmcblk1p2     67584     68607      1024  512K Linux reserved
/dev/mmcblk1p3     68608     69631      1024  512K Linux reserved
/dev/mmcblk1p4     69632    593919    524288  256M Linux filesystem          # boot_a     /uboot
/dev/mmcblk1p5    593920   6885375   6291456    3G Linux root (ARM-64)       # system_a   / 
/dev/mmcblk1p6   6885376   7147519    262144  128M Linux reserved            # syshash_a 
/dev/mmcblk1p7   7147520   7671807    524288  256M Linux filesystem          # boot_b
/dev/mmcblk1p8   7671808  13963263   6291456    3G Linux root (ARM-64)       # system_b
/dev/mmcblk1p9  13963264  14225407    262144  128M Linux reserved            # syshash_b
/dev/mmcblk1p10 14225408  14356479    131072   64M Linux filesystem          # verity     /factory
/dev/mmcblk1p11 14356480 124190686 109834207 52.4G Linux filesystem          # /data

```

Mounted rootfs now from p5. If you need backup, follow next steps:

1. Connect via SSH as root, no password required by default
2. Attach Type-C USB drive 16G+ to "Data" port
3. Mount them to /mnt/usb or /data/backup (mkdir before)
4. Check your active slot, if rootfs mounted from p5 is A, else is B.
5. Make image dumps, using next commands (example for A): 
```console  
  dd if=/dev/mmcblk1p1 of=/mnt/usb/fip-bee.bin bs=1024 count=1800 
  dd if=/dev/mmcblk1p4 of=/mnt/usb/boot.img bs=1048576 
  dd if=/dev/mmcblk1p5 of=/mnt/usb/system.img bs=1048576 status=progress 
  dd if=/dev/mmcblk1p6 of=/mnt/usb/syshash.img bs=1048576
```

6. Disable swap and make copy of data, after cleaning all video files: 
```console
  swapoff /data/swap 
   tar --bzip -cvf /mnt/usb/data.tar.bzip2 /data
 ``` 
7. For recovery need data.img, you can build it in any Linux as 4GiB: 
 ```console
 dd if=/dev/zero of=data.img bs=1048576 count=4092 
 mkfs.ext4 data.img mkdir /data && mount data.img /data && cd / 
 tar --bzip -xvf data.tar.bzip2 umount /data
 ```
# Security impovements

You need to be careful and accurate so as not to lose access to the device. Always backup ALL files before changing to USB drive or via SCP. Also I recommend having a Type-C Ethernet adapter on hand for direct access if you forget your Wi-Fi password.

1. Change default Wi-Fi password best with edit /etc/hostapd.conf (better with nano). After app "Bee Maps" can't connect automatically, and parallel use both Wi-Fi and Cellular networks, but can access to devices with manuall connection. 
2. root loging without password can be disabled in /etc/ssh/sshd\_config, but before need setup password via passwd. Also you can make \~/.ssh and write your public key into \~/.ssh/authorized\_keys Best regards, Aleksandr Petrov


# Enable Wi-Fi client

1. Configure networks in /etc/wpa_supplicant/wpa_supplicant-wlp1s0f1.conf
2. Start daemon: systemctl enable wpa_supplicant@wlp1s0f1 && systemctl start wpa_supplicant@wlp1s0f1
3. Try to connect: ifup wlp1s0f1


# Install xtables (iptables)

If you need add Wireless AP functionality (with active LTE connection), required install iptables and configure forwading/masquerade rules. Due package management unavailable on embedded OS, I found manual way (works with versions 5.7.88 - 5.9.3):

1. Download required packages from Debian repository: iptables_1.8.7-1_arm64.deb  libip4tc2_1.8.7-1_arm64.deb  libip6tc2_1.8.7-1_arm64.deb  libnftnl11_1.1.9-1_arm64.deb  libxtables-dev_1.8.7-1_arm64.deb  libxtables12_1.8.7-1_arm64.deb
2. Unpack deb files via dpkg-deb, into /usr/lib
3. Create rules file /etc/iptables.d/rules.v4 (sample have in repository)


