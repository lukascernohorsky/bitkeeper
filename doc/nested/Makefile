HTML=html # default to be replaced when makefile is called
include ../../src/host.mk

../www/nested.html: nested.doc ../www/template.html ../bin/pod2html.tcl
	"$(BUILD_TCLSH)" ../bin/pod2html.tcl \
		--title="BitKeeper Nested Overview" \
		--template=../www/template.html -- nested.doc > $@.tmp
	mv $@.tmp $@
install: ../www/nested.html
	-test -d "$(HTML)/images" || mkdir -p "$(HTML)/images"
	cp ../www/images/*.gif ../www/images/*.jpg "$(HTML)/images"
	cp ../www/nested.html "$(HTML)"
