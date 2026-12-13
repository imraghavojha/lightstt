"""Verify containment and evidence when focus changes at a system call."""

from target_race import exercise


def safe(mode, row, routes, warning):
    posted, original, other = row
    # The new frontmost control remains the key view and must never receive
    # either keystroke, a paste action or any text. Both clients independently
    # require the original pasteboard content, even if there was a post.
    if other or routes[1] != 300000 or routes[0] // 100000 != 2:
        return False
    if mode == 0:
        # We still have control before the final guard.
        return routes[0] == 200000 and posted == original == 0 and warning == 1
    if mode == 1:
        # The system took control between the checks and Cmd-V. It can route
        # that key to the prior process without ever invoking paste. Require
        # one command there, a submitted history receipt and a warning.
        if routes[0] // 1000 != 211 or warning != 1:
            return False
        return (posted, original) in ((10, 0), (10, 11), (11, 11))
    # After a confirmed insertion the already-authorized Return may only
    # arrive once, at the originally verified target.
    return posted == 11 and original == 111 and warning == 0


exercise(safe)
