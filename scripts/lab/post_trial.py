"""Paired stop and post-delivery CPU on two live releases, AB then BA."""

import re
import time


def profile(App, report, usage, receiver, timebase):
    apps = {}
    try:
        names = ["twin", "candidate"]
        for name in names:
            apps[name] = App(name)
            report(name + ".cost.cold", apps[name].take())
        plan = ["brief", "short", "brief", "short", "medium"] * 12
        for i, key in enumerate(plan):
            for name in names if i % 2 == 0 else names[::-1]:
                product = apps[name]
                offset = product.log.stat().st_size
                before = product.sample()
                timing = product.take(key, start_idle=True)
                start, sample = product.visible_start
                time.sleep(max(0.0, start + 1.74 - time.monotonic()))
                end = product.sample()
                with product.log.open("rb") as log:
                    log.seek(offset)
                    events = log.read()
                    orders = events.count(b"panel-ordered-front")
                assert orders == (1 if name == "candidate" else 2)
                report(name + ".cost.parts", [i, timing, usage(before, end), usage(sample, end), [orders]])
        assert all(app.counter == len(plan) + 1 for app in apps.values())
        assert receiver.count == 2 * (len(plan) + 1)
        report("cost.complete", [receiver.count, 0])
    finally:
        for product in apps.values():
            product.quit()
