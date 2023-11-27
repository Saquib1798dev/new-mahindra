#!/bin/sh
# 
# Extracts all requests that took more than 4s and generate the output on stdout
# The output will be pipe separated text file and can be loaded to xls/spread sheet.
#
# Usage: extract_timing.sh <list of log/gz files to be processed>
#
#
grepString="Completed in ([0-9]+[0-9]|[4-9])[0-9][0-9][0-9]ms"
for i in $*
do
  zcat -f ${i} | egrep --label="${i%%.gz}" -H "${grepString}" | sed 's/^\(.*\):Completed in \([0-9]*\)ms.*\((.*)\) | \([0-9]*\).*\[\(.*\)\].*/\1|\2|\3|\5/'|sed 's/(DB:/(View: 0, DB:/'|sed 's/(View: \([0-9]*\), DB: \([0-9]*\))/\1|\2/'|sed 's/page=[0-9]*//' | sed 's/id=[0-9]*/id=:id/' | sed 's/\/[0-9][0-9]*\([?\/]\)/\/:id\1/g'| sed 's/\/[0-9][0-9]*$/\/:id/'| sed 's/?$//' | sed 's/www\.//'
done
