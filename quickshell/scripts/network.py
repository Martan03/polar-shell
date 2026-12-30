#!/usr/bin/env python3
import json
import sys

try:
    import gi

    gi.require_version("NM", "1.0")
    from gi.repository import NM, GLib
except (ImportError, ValueError):
    sys.exit("Install PyGObject and libnm to load network settings.")


def addresses(connection):
    if not connection:
        return {}

    ipv4 = connection.get_ip4_config()
    ipv6 = connection.get_ip6_config()
    return {
        "ip": ", ".join(a.get_address() for a in ipv4.get_addresses()) if ipv4 else "",
        "ipv6": ", ".join(a.get_address() for a in ipv6.get_addresses())
        if ipv6
        else "",
        "gateway": ipv4.get_gateway() if ipv4 else "",
        "dns": ", ".join(ipv4.get_nameservers()) if ipv4 else "",
    }


def security(ap):
    flags = ap.get_rsn_flags() | ap.get_wpa_flags()
    keys = getattr(NM, "80211ApSecurityFlags")

    if flags & (keys.KEY_MGMT_802_1X | keys.KEY_MGMT_EAP_SUITE_B_192):
        return "Enterprise"
    if flags & keys.KEY_MGMT_SAE:
        return "WPA3"
    if flags & keys.KEY_MGMT_PSK:
        return "WPA2" if ap.get_rsn_flags() else "WPA"
    if flags & (keys.KEY_MGMT_OWE | keys.KEY_MGMT_OWE_TM):
        return "Enhanced open"
    if ap.get_flags() & getattr(NM, "80211ApFlags").PRIVACY:
        return "WEP"
    return "Open"


def wifi_networks(device):
    active = device.get_active_access_point()
    profiles = device.get_available_connections()

    networks = {}
    for ap in device.get_access_points():
        ssid = ap.get_ssid()
        if not ssid or not ssid.get_size():
            continue

        name = NM.utils_ssid_to_utf8(ssid.get_data())
        auth = security(ap)
        key = (name, auth)
        connected = ap == active

        previous = networks.get(key)
        if previous and (
            previous["connected"]
            or (not connected and previous["signal"] >= ap.get_strength())
        ):
            continue

        profile = next((p for p in profiles if ap.connection_valid(p)), None)
        networks[key] = {
            "name": name,
            "bssid": ap.get_bssid(),
            "signal": ap.get_strength(),
            "security": auth,
            "connected": connected,
            "uuid": profile.get_uuid() if profile else "",
        }

    return sorted(
        networks.values(), key=lambda n: (not n["connected"], -n["signal"], n["name"])
    )


def snapshot(client):
    wired, wifi, vpns = [], [], []
    enabled = client.wireless_get_enabled()

    for device in client.get_devices():
        if not isinstance(device, (NM.DeviceEthernet, NM.DeviceWifi)):
            continue

        active = device.get_active_connection()
        state = device.get_state()
        connected = state == NM.DeviceState.ACTIVATED
        info = {
            "iface": device.get_iface(),
            "managed": device.get_managed(),
            "name": active.get_id() if active else "",
            "connected": connected,
            "connecting": NM.DeviceState.PREPARE <= state < NM.DeviceState.ACTIVATED,
            **addresses(active),
        }

        if isinstance(device, NM.DeviceEthernet):
            wired.append(
                {**info, "carrier": device.get_carrier(), "speed": device.get_speed()}
            )
        else:
            wifi.append({**info, "networks": wifi_networks(device) if enabled else []})

    saved_wifi = []
    active_profiles = {c.get_uuid(): c for c in client.get_active_connections()}
    for profile in client.get_connections():
        kind = profile.get_connection_type()
        if kind == NM.SETTING_WIRELESS_SETTING_NAME:
            wireless = profile.get_setting_wireless()
            if wireless.get_mode() == "ap":
                continue

            ssid = wireless.get_ssid()
            saved_wifi.append(
                {
                    "name": profile.get_id(),
                    "ssid": NM.utils_ssid_to_utf8(ssid.get_data()) if ssid else "",
                    "uuid": profile.get_uuid(),
                    "active": profile.get_uuid() in active_profiles,
                }
            )
            continue

        if kind not in ("vpn", "wireguard"):
            continue

        active = active_profiles.get(profile.get_uuid())
        state = active.get_state() if active else None
        vpns.append(
            {
                "name": profile.get_id(),
                "uuid": profile.get_uuid(),
                "type": "WireGuard" if kind == "wireguard" else "VPN",
                "connected": state == NM.ActiveConnectionState.ACTIVATED,
                "connecting": state == NM.ActiveConnectionState.ACTIVATING,
                **addresses(active),
            }
        )

    return {
        "wired": wired,
        "wifi": wifi,
        "savedWifi": sorted(
            saved_wifi, key=lambda p: (not p["active"], p["name"].casefold())
        ),
        "enabled": enabled,
        "hardwareEnabled": client.wireless_hardware_get_enabled(),
        "vpns": sorted(vpns, key=lambda p: p["name"].casefold()),
    }


if __name__ == "__main__":
    try:
        client = NM.Client.new(None)
        if not client.get_nm_running():
            sys.exit("NetworkManager is not running.")
        print(json.dumps(snapshot(client)))
    except GLib.Error:
        sys.exit("Could not reach NetworkManager. Check the system service.")
