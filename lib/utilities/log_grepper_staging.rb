#!/usr/bin/env ruby -w

log_file = "/home/rails/apps/transtechindia_shipx_staging/current/log/staging.log"
out = `grep "###" #{log_file}`
puts out
