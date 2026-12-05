BK=../../src/bk

all: html

html: man2html.tcl BitKeeper_SN_Blue.png BitKeeper_SN_SVC_Blue.png
	mkdir -p www
	$(RM) www/*
	$(BK) tclsh man2html.tcl
	cp *.png *.js *.css www

.PHONY: clean
clean:
	rm -rf www

clobber: clean
	-bk clean
