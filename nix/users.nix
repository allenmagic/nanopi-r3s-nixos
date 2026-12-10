# 用户、SSH、时区与基础区域设置。
{ ... }:
{
  # 密钥在镜像阶段注入；mutableUsers=true 保证 /etc/shadow 注入可存活。
  users.mutableUsers = true;

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "yes";
      PasswordAuthentication = true;
    };
  };

  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "C.UTF-8";
  services.timesyncd.enable = true;
}