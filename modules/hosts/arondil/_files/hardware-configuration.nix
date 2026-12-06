{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ "amdgpu" ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];
  boot.kernelParams = [ "amdgpu.runpm=0" ];      # RX 9070 can't wake from BACO once the dock switches away and leaves it headless; display stays dark until reboot

  hardware.amdgpu.opencl.enable = true;
  # hardware.amdgpu.amdvlk.enable = true;
  nixpkgs.config.rocmSupport = true;
  # Prebuilt ROCm wheels (e.g. jax_rocm7_plugin) load their libs from /opt/rocm/lib.
  systemd.tmpfiles.rules =
    let
      rocm = pkgs.symlinkJoin {
        name = "rocm";
        paths =
          (with pkgs.rocmPackages; [
            clr
            rocm-runtime
            rocm-comgr
            rocm-core
            rocm-smi
            hipblas
            hipblaslt
            hipsolver
            hipsparse
            hipsparselt
            miopen
            rccl
            rocsolver
            rocsparse
            rocprofiler-register
            rocprofiler-sdk
            roctracer
          ])
          ++ [ pkgs.numactl ];
      };
    in
    [ "L+ /opt/rocm - - - - ${rocm}" ];
  # ROCm segfaults enumerating the Raphael iGPU (gfx1036), so expose only the RX 9070 XT.
  environment.sessionVariables.ROCR_VISIBLE_DEVICES = "0";

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/918035b4-4f41-468b-8a10-f45afacbfad3";
    fsType = "ext4";
  };

  fileSystems."/boot/efi" = {
    device = "/dev/disk/by-uuid/C0B4-35E4";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.eno1.useDHCP = lib.mkDefault true;
  # networking.interfaces.vboxnet0.useDHCP = lib.mkDefault true;
  # networking.interfaces.wlp8s0.useDHCP = lib.mkDefault true;
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
