# -------------------------------------------------------------
# LINFO1131 - Project 2024: TrOzn: Battle for The Grid
# Group Number: <GROUP_NUMBER>
# Student 1: <NOMA1> - <NAME1>
# Student 2: <NOMA2> - <NAME2>
# -------------------------------------------------------------

UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
	OZC = /Applications/Mozart2.app/Contents/Resources/bin/ozc
	OZENGINE = /Applications/Mozart2.app/Contents/Resources/bin/ozengine
else
	OZC = ozc
	OZENGINE = ozengine
endif

all:
	$(OZC) -c Input.oz -o "Input.ozf"
	$(OZC) -c AgentManager.oz
	$(OZC) -c Graphics.oz
	$(OZC) -c Main.oz
	$(OZC) -c TrOzn022Human.oz
	$(OZC) -c TrOzn022Basic.oz


run:
	$(OZENGINE) Main.ozf

clean:
	rm -f Input.ozf AgentManager.ozf Graphics.ozf Main.ozf TrOzn022Human.ozf TrOzn022Basic.ozf 
