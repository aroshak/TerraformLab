# We strongly recommend using the required_providers block to set the
# Azure Provider source and version being used
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0.0"
    }
  }
}

# Configure the Microsoft Azure Provider
provider "azurerm" {
  features {}
}

# 1. Create a resource group
resource "azurerm_resource_group" "Test_RG" {
  name     = "Test-VM-ResourceGroup"
  location = "Australia East"
}

# 2. Create a virtual network
resource "azurerm_virtual_network" "Test_VNet" {
  name                = "Test-VNet"
  resource_group_name = azurerm_resource_group.Test_RG.name
  location            = azurerm_resource_group.Test_RG.location
  address_space       = ["10.0.0.0/16"]
}

# 3. Create a subnet
resource "azurerm_subnet" "Test_Subnet" {
  name                 = "Test-Subnet"
  resource_group_name  = azurerm_resource_group.Test_RG.name
  virtual_network_name = azurerm_virtual_network.Test_VNet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 4. Create a Public IP Address
resource "azurerm_public_ip" "Test_PublicIP" {
  name                = "Test-PublicIP"
  resource_group_name = azurerm_resource_group.Test_RG.name
  location            = azurerm_resource_group.Test_RG.location
  allocation_method   = "Static"
}

# 5. Create a Network Security Group (Firewall)
resource "azurerm_network_security_group" "Test_NSG" {
  name                = "Test-NSG"
  location            = azurerm_resource_group.Test_RG.location
  resource_group_name = azurerm_resource_group.Test_RG.name

  security_rule {
    name                       = "AllowSSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 6. Create a Network Interface (Virtual NIC)
resource "azurerm_network_interface" "Test_NIC" {
  name                = "Test-NIC"
  location            = azurerm_resource_group.Test_RG.location
  resource_group_name = azurerm_resource_group.Test_RG.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.Test_Subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.Test_PublicIP.id
  }
}

# 7. Associate the NSG with the NIC
resource "azurerm_network_interface_security_group_association" "Test_NIC_NSG_Assoc" {
  network_interface_id      = azurerm_network_interface.Test_NIC.id
  network_security_group_id = azurerm_network_security_group.Test_NSG.id
}

# 8. Create the Virtual Machine
resource "azurerm_linux_virtual_machine" "Test_VM" {
  name                            = "Test-VM"
  resource_group_name             = azurerm_resource_group.Test_RG.name
  location                        = azurerm_resource_group.Test_RG.location
  size                            = "Standard_B1s" # This is a small, cheap size for testing
  admin_username                  = "azureuser"
  admin_password                  = "Password1234!" # Change this to a strong password!
  disable_password_authentication = false           # Set to true if using SSH keys

  network_interface_ids = [
    azurerm_network_interface.Test_NIC.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}