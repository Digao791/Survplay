.PHONY: build train watch compare clean

build:
	alr build

train:
	alr run --args="--train --csv"

watch:
	alr run --args="--watch"

compare:
	python scripts/compare_training.py $(CSV)

clean:
	alr clean