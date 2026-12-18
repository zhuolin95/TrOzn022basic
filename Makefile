# -------------------------------------------------------------
# LINFO1131 - Project 2026: TrOzn: Battle for The Grid
# Group Number: <22>
# Student 1: <06142400> - <Wu Zhuolin>
# Student 2: <43472200> - <Wu Jiachen>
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
	$(OZC) -c extentions/MapGenerator.oz -o "extentions/MapGenerator.ozf"
	$(OZC) -c Input.oz -o "Input.ozf"
	$(OZC) -c AgentManager.oz
	$(OZC) -c Graphics.oz
	$(OZC) -c Main.oz
	$(OZC) -c TrOzn022Human.oz
	$(OZC) -c TrOzn022Basic.oz


run:
	$(OZENGINE) Main.ozf

clean:
	rm -f Input.ozf AgentManager.ozf Graphics.ozf Main.ozf TrOzn022Human.ozf TrOzn022Basic.ozf extentions/MapGenerator.ozf
