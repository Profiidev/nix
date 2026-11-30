{
  config,
  inputs,
  pkgs,
  ...
}:
{
  nixpkgs = {
    config.cudaCapabilities = [
      "8.9"
      "8.6"
    ]; # RTX 40xx + RTX 30xx
    overlays = [
      inputs.custom-nixpkgs.overlays.cuda
    ];
  };

  environment.systemPackages = with pkgs; [
    libnvidia-container
    egl-wayland
    cudaPackages.cuda_nvrtc
    nvidia-docker
    nvidia-container-toolkit
  ];

  programs.nix-ld.libraries = [
    config.hardware.nvidia.package.lib32
  ];

  hardware.nvidia-container-toolkit.enable = true;
  # driver updates fail NVML until reboot loads the new kernel module; generator runs again at boot
  systemd.services.nvidia-container-toolkit-cdi-generator.restartIfChanged = false;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  # FHS sandboxes (lunar-client, appimages) hide /etc/egl, so NVIDIA EGL
  # loses its wayland/x11 platforms and falls back to llvmpipe
  environment.sessionVariables.__EGL_EXTERNAL_PLATFORM_CONFIG_DIRS = "/run/opengl-driver/share/egl/egl_external_platform.d";

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = false;
    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.latest;
    #package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
    #  version = "580.65.06";
    #  sha256_64bit = "sha256-BLEIZ69YXnZc+/3POe1fS9ESN1vrqwFy6qGHxqpQJP8=";
    #  openSha256 = "sha256-BKe6LQ1ZSrHUOSoV6UCksUE0+TIa0WcCHZv4lagfIgA=";
    #  settingsSha256 = "sha256-9PWmj9qG/Ms8Ol5vLQD3Dlhuw4iaFtVHNC0hSyMCU24=";
    #  usePersistenced = false;
    #};
  };
}
