CMP = nim
FN = dual
TEST = tests/t$(FN)
# useMalloc routes Nim allocations through the system malloc so valgrind can
# track them; debugger:native keeps symbols for readable stack traces.
VGFLAGS = -d:useMalloc --debugger:native --hints:off
VALGRIND = valgrind --leak-check=full --show-leak-kinds=all \
	--errors-for-leak-kinds=definite,indirect,possible --track-origins=yes \
	--error-exitcode=1

.PHONY: test release valgrind leak doc clean nuke

test:
	$(CMP) c -r --hints:off $(TEST).nim

release:
	$(CMP) c -r -d:release --hints:off $(TEST).nim

valgrind:
	$(CMP) c $(VGFLAGS) -o:$(TEST)_vg $(TEST).nim
	$(VALGRIND) ./$(TEST)_vg

leak: valgrind

doc:
	$(CMP) doc --outdir:./dual/htmldocs ./dual/$(FN).nim

clean:
	rm -f $(TEST) $(TEST)_vg ./dual/dual test

nuke: clean
	rm -rf ./dual/htmldocs
