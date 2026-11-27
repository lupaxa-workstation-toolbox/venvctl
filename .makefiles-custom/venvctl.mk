.PHONY: check test

test:
	/bin/bash tests/run_all.sh

check:
	/bin/bash -n src/venvctl
	/bin/bash tests/run_all.sh
