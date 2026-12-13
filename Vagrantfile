# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|

  # Ubuntu 24.04
  config.vm.box = "bento/ubuntu-24.04"

  # Hostname
  config.vm.hostname = "webserver"

  # Private IP address
  config.vm.network "private_network", ip: "192.168.56.20"

  # Additional ports available for automatic collision correction
  config.vm.usable_port_range = (30000..30100)

  # Shared folder
  config.vm.synced_folder ".", "/vagrant"

  # VirtualBox configuration
  config.vm.provider "virtualbox" do |vb|
    vb.memory = 2048
    vb.cpus = 2
  end

end
