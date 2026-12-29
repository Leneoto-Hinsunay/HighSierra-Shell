#!/usr/bin/env python3
"""SPIKE 3: act as the global-menu registrar (com.canonical.AppMenu.Registrar) and
log which windows publish an application menu.

This only observes; it renders nothing. Requires python-gobject.

Run (inside Hyprland), then start a Qt app and a GTK app from another terminal:
    ./03-appmenu-registrar.py
    QT_QPA_PLATFORMTHEME=kde dolphin        # or any Qt app that has a menu bar
Questions to answer:
  * Does a Qt app call RegisterWindow? With which window id and menu object path?
  * Does the id mean anything on Wayland, or must windows be matched by sender PID?
    (The log prints the sender's PID so the two can be compared with `hyprctl clients`.)
  * Which apps never register (Firefox, Chromium, GTK4 ...)?
Stop with Ctrl+C. Only one registrar can own the name: stop any other global-menu
service first (for example KDE's appmenu module).
"""
import sys
import time

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

NAME = "com.canonical.AppMenu.Registrar"
PATH = "/com/canonical/AppMenu/Registrar"

XML = """
<node>
  <interface name="com.canonical.AppMenu.Registrar">
    <method name="RegisterWindow">
      <arg type="u" name="windowId" direction="in"/>
      <arg type="o" name="menuObjectPath" direction="in"/>
    </method>
    <method name="UnregisterWindow">
      <arg type="u" name="windowId" direction="in"/>
    </method>
    <method name="GetMenuForWindow">
      <arg type="u" name="windowId" direction="in"/>
      <arg type="s" name="service" direction="out"/>
      <arg type="o" name="menuObjectPath" direction="out"/>
    </method>
    <signal name="WindowRegistered">
      <arg type="u" name="windowId"/>
      <arg type="s" name="service"/>
      <arg type="o" name="menuObjectPath"/>
    </signal>
    <signal name="WindowUnregistered">
      <arg type="u" name="windowId"/>
    </signal>
  </interface>
</node>
"""

registered = {}  # windowId -> (service, menuObjectPath)


def log(message):
    print(f"[{time.strftime('%H:%M:%S')}] {message}", flush=True)


def sender_pid(connection, sender):
    try:
        reply = connection.call_sync(
            "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
            "GetConnectionUnixProcessID", GLib.Variant("(s)", (sender,)), GLib.VariantType("(u)"),
            Gio.DBusCallFlags.NONE, 1000, None,
        )
        return reply.unpack()[0]
    except GLib.Error:
        return None


def on_method_call(connection, sender, object_path, interface_name, method, params, invocation):
    if method == "RegisterWindow":
        window_id, menu_path = params.unpack()
        registered[window_id] = (sender, menu_path)
        log(f"RegisterWindow id={window_id} service={sender} pid={sender_pid(connection, sender)} menu={menu_path}")
        connection.emit_signal(None, PATH, interface_name, "WindowRegistered",
                               GLib.Variant("(uso)", (window_id, sender, menu_path)))
        invocation.return_value(None)
    elif method == "UnregisterWindow":
        (window_id,) = params.unpack()
        registered.pop(window_id, None)
        log(f"UnregisterWindow id={window_id}")
        connection.emit_signal(None, PATH, interface_name, "WindowUnregistered",
                               GLib.Variant("(u)", (window_id,)))
        invocation.return_value(None)
    elif method == "GetMenuForWindow":
        (window_id,) = params.unpack()
        service, menu_path = registered.get(window_id, ("", "/"))
        log(f"GetMenuForWindow id={window_id} -> {service or 'none'} {menu_path}")
        invocation.return_value(GLib.Variant("(so)", (service, menu_path)))
    else:
        invocation.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", method)


def on_bus_acquired(connection, name):
    node = Gio.DBusNodeInfo.new_for_xml(XML)
    connection.register_object(PATH, node.interfaces[0], on_method_call, None, None)


def on_name_acquired(connection, name):
    log(f"owning {name}; waiting for apps (Ctrl+C to stop)")


def on_name_lost(connection, name):
    log(f"could not own {name}; is another global-menu service running?")
    loop.quit()


loop = GLib.MainLoop()
Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE,
                 on_bus_acquired, on_name_acquired, on_name_lost)
try:
    loop.run()
except KeyboardInterrupt:
    sys.exit(0)
