import re
import time

def profile(App, report, usage, receiver, timebase):
    product = App('candidate')
    try:
        product.take()
        plan = ['brief', 'short', 'brief', 'short', 'medium'] * 8
        for i, key in enumerate(plan):
            offset = product.log.stat().st_size
            before = product.sample()
            timing = product.take(key, start_idle=True)
            start, sample = product.visible_start
            time.sleep(max(0.,start + 1.74 - time.monotonic()))
            end = product.sample()
            with product.log.open('rb') as log:
                log.seek(offset)
                values=[list(map(int,x)) for x in re.findall(rb'MEASURE (\d+) (\d+) (\d+) (\d+) (\d+) (\d+)', log.read())]
            anchor, = [x for x in values if x[0]==0]
            assert {0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19} <= set(x[0] for x in values)
            def us(tick):
                return round((tick-anchor[1])*timebase/1000)
            rows = [[code,us(ts),us(te),round(cost/1000),round((initial-anchor[4])/1000),
                     round((last-anchor[4])/1000)] for code,ts,te,cost,initial,last in values]
            report('cost.parts', [i, timing,usage(before,end),usage(sample,end),rows])
        assert product.counter == receiver.count == len(plan)+1
        report('cost.complete',[receiver.count,0])
    finally:
        product.quit()
