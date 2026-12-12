from collections import defaultdict
import select
import subprocess
from resources import sample, report, summary

records = defaultdict(list)
for order in [('objc', 'rust', 'swift', 'hosting'), ('hosting', 'swift', 'rust', 'objc'),
              ('swift', 'hosting', 'objc', 'rust')]:
    for language in order:
        with subprocess.Popen(['./' + language], stdout=subprocess.PIPE) as process:
            for phase in ['app', 'status', 'shown', 'hidden', 'closed']:
                assert select.select([process.stdout], [], [], 20)[0]
                assert process.stdout.readline().decode().strip() == phase
                records[language + '.' + phase].append(sample(process.pid))
            assert process.wait(timeout=10) == 0

for key in sorted(records):
    report(key, summary(records[key]))
