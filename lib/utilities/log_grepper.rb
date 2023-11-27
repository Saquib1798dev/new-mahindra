#!/usr/bin/env ruby -w

log_file = "/home/rails/apps/transtechindia_shipx_production/current/log/production.log"
out = `grep "###" #{log_file}`
puts out
