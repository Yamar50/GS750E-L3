# SPDX-License-Identifier: GPL-2.0-only
include $(TOPDIR)/rules.mk

PKG_NAME:=gs750e-onlinkd
PKG_VERSION:=0.2.0
PKG_RELEASE:=3
PKG_LICENSE:=GPL-2.0-only
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/gs750e-onlinkd
  SECTION:=net
  CATEGORY:=Network
  TITLE:=GS750E connected IPv4/IPv6 host-route offload manager
  DEPENDS:=@TARGET_realtek_rtl839x
endef

define Package/gs750e-onlinkd/description
  Represent resolved neighbors as IPv4 self-gateway and direct IPv6 host routes.
  IPv6 acceleration requires direct /128 driver support. Trusted destination-only
  routing; not a firewall/NAT offload service. Disabled until configured.
endef

define Package/gs750e-onlinkd/conffiles
/etc/config/gs750e_onlink
endef

define Build/Prepare
	$(INSTALL_DIR) $(PKG_BUILD_DIR)
	$(CP) ./src/onlinkd.c $(PKG_BUILD_DIR)/
endef

define Build/Compile
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_CPPFLAGS) -std=c11 -Wall -Wextra -Werror \
		-o $(PKG_BUILD_DIR)/gs750e-onlinkd $(PKG_BUILD_DIR)/onlinkd.c $(TARGET_LDFLAGS)
endef

define Package/gs750e-onlinkd/install
	$(INSTALL_DIR) $(1)/usr/sbin $(1)/etc/init.d $(1)/etc/config
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/gs750e-onlinkd $(1)/usr/sbin/
	$(INSTALL_BIN) ./files/gs750e-onlinkd.init $(1)/etc/init.d/gs750e-onlinkd
	$(INSTALL_CONF) ./files/gs750e_onlink.config $(1)/etc/config/gs750e_onlink
endef

$(eval $(call BuildPackage,gs750e-onlinkd))
