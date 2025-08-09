{ config, pkgs, lib, userName ? "martin", ... }:
{
  virtualisation.libvirtd.enable = true;

  # Install virt-manager explicitly (some systems lack a module toggle)
  environment.systemPackages = [ pkgs.virt-manager ];

  users.users.${userName}.extraGroups = [ "kvm" "libvirt" ];
}


