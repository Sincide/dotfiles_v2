{ config, pkgs, lib, ... }:
{
  # System-wide Ollama by default; switch to user service later if desired
  services.ollama.enable = true;
}


