#!/usr/bin/env nix-shell
#!nix-shell -i python3 -p "python3.withPackages (p: [ p.pygobject3 ])"
# Re-encrypt every persistent GNOME keyring of the calling user from the old
# keyring password (sops, /run/secrets) to a new one read from stdin.
# Run on each host BEFORE deploying the rotated sops secret:
#   printf %s "$NEW" | scripts/rekey-keyrings.py
import os
import sys

from gi.repository import Gio, GLib

# keyring.nix feeds the daemon "$(cat file)", which drops trailing newlines
old = open(f"/run/secrets/keyring_password_{os.environ['USER']}", "rb").read().rstrip(b"\n")
new = sys.stdin.buffer.read().rstrip(b"\n")
if not new:
    sys.exit("empty new password on stdin")

bus = Gio.bus_get_sync(Gio.BusType.SESSION)


def call(path, iface, method, args, ret):
    return bus.call_sync(
        "org.freedesktop.secrets", path, iface, method, args,
        GLib.VariantType(ret), Gio.DBusCallFlags.NONE, -1,
    ).unpack()


svc = "/org/freedesktop/secrets"
_, session = call(svc, "org.freedesktop.Secret.Service", "OpenSession",
                  GLib.Variant("(sv)", ("plain", GLib.Variant("s", ""))), "(vo)")
(cols,) = call(svc, "org.freedesktop.DBus.Properties", "Get",
               GLib.Variant("(ss)", ("org.freedesktop.Secret.Service", "Collections")), "(v)")

failed = False
for col in cols:
    if col.endswith("/session"):  # in-memory, no password
        continue
    try:
        call(svc, "org.gnome.keyring.InternalUnsupportedGuiltRiddenInterface",
             "ChangeWithMasterPassword",
             GLib.Variant("(o(oayays)(oayays))", (
                 col, (session, b"", old, "text/plain"), (session, b"", new, "text/plain"))),
             "()")
        print(f"ok   {col}")
    except GLib.Error as e:
        failed = True
        print(f"FAIL {col}: {e.message}", file=sys.stderr)
sys.exit(failed)
