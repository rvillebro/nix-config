# Initial hardware settings for Atlas's Ryzen system and NVMe install.
# Disko supplies the filesystem configuration.
{config, ...}: {
  boot = {
    initrd.availableKernelModules = ["nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod"];
    kernelModules = ["kvm-amd"];
  };

  hardware = {
    enableRedistributableFirmware = true;
    cpu.amd.updateMicrocode = config.hardware.enableRedistributableFirmware;
  };
}
