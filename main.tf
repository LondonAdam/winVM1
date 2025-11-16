terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=3.0.0"
    }
  }
}

# Configure the Microsoft Azure Provider
provider "azurerm" {
  features {}
}

terraform {
  backend "azurerm" {
    resource_group_name  = "rgHTTnonProdAdmin"
    storage_account_name = "tfstatehttdev"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}

resource "azurerm_resource_group" "rgDestroyMe" {
  name     = "rgDestroyMern"
  location = "UK South"
  tags     = { enviroment = "dev" }
}

resource "azurerm_virtual_network" "demo-vm" {
  name                = "demo-network"
  location            = azurerm_resource_group.rgDestroyMe.location
  resource_group_name = azurerm_resource_group.rgDestroyMe.name
  address_space       = ["10.233.0.0/16"]
  tags                = { enviroment = "dev" }
}

resource "azurerm_subnet" "demo-subnet" {
  name                 = "demo-sub"
  resource_group_name  = azurerm_resource_group.rgDestroyMe.name
  virtual_network_name = azurerm_virtual_network.demo-vm.name
  address_prefixes     = ["10.233.1.0/24"]
}
resource "azurerm_network_security_group" "demo-sg" {
  name                = "demo-sg"
  location            = azurerm_resource_group.rgDestroyMe.location
  resource_group_name = azurerm_resource_group.rgDestroyMe.name

  tags = {
    environment = "dev"
  }
}

resource "azurerm_network_security_rule" "demo-dev-rule" {
  name                       = "demo-dev-rule"
  priority                   = 100
  direction                  = "Inbound"
  access                     = "Allow"
  protocol                   = "*"
  source_port_range          = "*"
  destination_port_range     = "*"
  # source_address_prefix      = "86.190.0.0/16"
  source_address_prefix      = "*"
  destination_address_prefix = "*"
  resource_group_name        = azurerm_resource_group.rgDestroyMe.name

  network_security_group_name = azurerm_network_security_group.demo-sg.name
}

resource "azurerm_subnet_network_security_group_association" "demo-sga" {
  subnet_id                 = azurerm_subnet.demo-subnet.id
  network_security_group_id = azurerm_network_security_group.demo-sg.id
}

resource "azurerm_public_ip" "demoipPub" {
  name                = "demoPubIP1"
  location            = azurerm_resource_group.rgDestroyMe.location
  resource_group_name = azurerm_resource_group.rgDestroyMe.name
  allocation_method   = "Dynamic"

  tags = {
    environment = "Dev"
  }
}

resource "azurerm_network_interface" "demo-nic" {
  name                = "demo-nic"
  location            = azurerm_resource_group.rgDestroyMe.location
  resource_group_name = azurerm_resource_group.rgDestroyMe.name
  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.demo-subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.demoipPub.id
  }
  tags = {
    environment = "Dev"
  }
}

resource "azurerm_windows_virtual_machine" "demo-vm" {
  name                = "demovm1"
  location            = azurerm_resource_group.rgDestroyMe.location
  resource_group_name = azurerm_resource_group.rgDestroyMe.name
  size                = "Standard_F2"
  admin_username      = "change!!"
  admin_password      = "change!!!"


  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2019-Datacenter"
    version   = "latest"
  }

 
  network_interface_ids = [
    azurerm_network_interface.demo-nic.id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
 
  tags = {
    environment = "Dev"
  }
}

data "azurerm_public_ip" "demo_ip_data" {
  name                = azurerm_public_ip.demoipPub.name
  resource_group_name = azurerm_resource_group.rgDestroyMe.name
}

output "instance_ip_addr" {
  value = "${azurerm_windows_virtual_machine.demo-vm.name}: ${data.azurerm_public_ip.demo_ip_data.ip_address} "
}
