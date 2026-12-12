# Reference numbers for the companion

`main.labels` and `supplement.labels` hold the `\newlabel` lines of the compiled manuscript and supplement: the
number and page of every labelled section, figure, table, equation and statement. `website/companion/build.py` reads
them to print the right number where a companion page refers to the manuscript or the supplement.

`make companion-refs` rewrites both files from `paper/main.aux` and `paper/supplement.aux` after a compilation
(`make pdf`). The files hold no text of the manuscript.
