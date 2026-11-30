{ ... }:
{
  services.openssh.settings = {
    HostKeyAlgorithms = "-ssh-rsa*,rsa-sha2-*";
    PubkeyAcceptedAlgorithms = "-ssh-rsa*,rsa-sha2-*";
    HostbasedAcceptedAlgorithms = "-ssh-rsa*,rsa-sha2-*";
    CASignatureAlgorithms = "-ssh-rsa*,rsa-sha2-*";
  };
}
