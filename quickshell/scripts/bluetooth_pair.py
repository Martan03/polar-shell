#!/usr/bin/env python3
import signal
import sys

from gi.repository import Gio, GLib, GLibUnix


def call(bus, path, interface, method, args=None):
    return bus.call_sync(
        "org.bluez",
        path,
        interface,
        method,
        args,
        None,
        Gio.DBusCallFlags.NONE,
        60000,
        None,
    )


def register_audio_agent(bus, path):
    agent = "/org/polar/HeadphoneAgent"
    interface = Gio.DBusNodeInfo.new_for_xml("""
        <node><interface name="org.bluez.Agent1">
            <method name="Release"/>
            <method name="Cancel"/>
            <method name="RequestAuthorization"><arg type="o" direction="in"/></method>
        </interface></node>
    """).interfaces[0]

    def respond(connection, sender, object_path, name, method, params, reply):
        if method == "RequestAuthorization" and params.unpack()[0] != path:
            reply.return_dbus_error("org.bluez.Error.Rejected", "Unexpected device")
        else:
            reply.return_value(None)

    bus.register_object(agent, interface, respond, None, None)
    call(
        bus,
        "/org/bluez",
        "org.bluez.AgentManager1",
        "RegisterAgent",
        GLib.Variant("(os)", (agent, "NoInputNoOutput")),
    )


def pair(bus, path):
    loop = GLib.MainLoop()
    result = None

    def finished(connection, response):
        nonlocal result
        result = response
        loop.quit()

    def cancel():
        bus.call(
            "org.bluez",
            path,
            "org.bluez.Device1",
            "CancelPairing",
            None,
            None,
            Gio.DBusCallFlags.NONE,
            5000,
            None,
            None,
        )
        return GLib.SOURCE_REMOVE

    GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, cancel)
    bus.call(
        "org.bluez",
        path,
        "org.bluez.Device1",
        "Pair",
        None,
        None,
        Gio.DBusCallFlags.NONE,
        60000,
        None,
        finished,
    )
    loop.run()
    bus.call_finish(result)


def main(path, icon):
    def bonded():
        result = call(
            bus,
            path,
            "org.freedesktop.DBus.Properties",
            "Get",
            GLib.Variant("(ss)", ("org.bluez.Device1", "Bonded")),
        )
        return result.unpack()[0]

    stage = "Pairing failed"
    try:
        bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
        if not bonded():
            if icon in ("audio-headset", "audio-headphones", "audio-card"):
                register_audio_agent(bus, path)
            pair(bus, path)
            if not bonded():
                sys.exit(
                    "No bond saved. Put the device back in pairing mode and retry."
                )

        stage = "Paired, but connection failed"
        print("connecting", flush=True)
        call(bus, path, "org.bluez.Device1", "Connect")
    except GLib.Error as error:
        name = Gio.DBusError.get_remote_error(error)
        if name == "org.freedesktop.DBus.Error.UnknownObject":
            sys.exit("Device unavailable. Put it in pairing mode and refresh the list.")
        if name == "org.bluez.Error.AuthenticationCanceled":
            sys.exit(0)
        sys.exit(f"{stage} — {error.message.split(': ', 1)[-1]}")


if __name__ == "__main__":
    main(*sys.argv[1:])
